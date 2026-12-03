"""Compresses the word vectors for the game (build prompt 5.4) and measures
fidelity against the full vectors.

Vectors are centred and normalised (as in scale.Model), projected onto the
top `dims` principal components, renormalised, then stored as int8 with one
scale per word: sim = (sum a_i * b_i) * scale_a * scale_b. The game does the
same integer dot product, so anchors computed here with the quantised vectors
match the game exactly.

    python3 tools/words/compress.py fidelity [dims...]
"""

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from check_lists import MODEL, read_list  # noqa: E402
from feel import dictionary  # noqa: E402
from forms import Forms  # noqa: E402
from scale import ANCHORS, EVERYDAY, TOP_MIN as K95, Model  # noqa: E402  (a 2 Dec study, rank scale)

SCALE_BITS = 16  # per-word scale stored as uint16 of (max|v| * 2^16)


def pca_basis(mat, dims, sample=100_000):
    x = mat[:sample]
    _, _, vt = np.linalg.svd(x - x.mean(axis=0), full_matrices=False)
    return vt[:dims].T.astype(np.float32)


def quantise(mat, basis):
    proj = mat @ basis
    proj /= np.linalg.norm(proj, axis=1, keepdims=True) + 1e-9
    peak = np.abs(proj).max(axis=1, keepdims=True)
    q = np.round(proj / peak * 127).astype(np.int8)
    # Scale stored as uint16: peak in [0, 1) times 2^16, then /127 at use.
    s16 = np.clip(np.round(peak[:, 0] * (1 << SCALE_BITS)), 1, 65535).astype(np.uint16)
    return q, s16


def qsims(q, s16, i, rows=None):
    """Similarity of word i to rows (default all), as the game computes it."""
    a = q[i].astype(np.int32)
    block = q if rows is None else q[rows]
    s = block.astype(np.int32) @ a
    sa = s16[i] / (1 << SCALE_BITS) / 127.0
    sb = (s16 if rows is None else s16[rows]) / (1 << SCALE_BITS) / 127.0
    return s * sa * sb


class QModel:
    """Same interface as scale.Model, but scored with the quantised vectors."""

    def __init__(self, base, q, s16):
        self.base = base
        self.q = q
        self.s16 = s16
        self.index = base.index
        self.display = base.display
        self.group = base.group

    def sim(self, a, b):
        i, j = self.index[a], self.index[b]
        return float(qsims(self.q, self.s16, i, [j])[0])

    def anchors(self, secret, banned):
        i = self.index[secret]
        sims = qsims(self.q, self.s16, i, slice(0, EVERYDAY)).astype(np.float64)
        for w in banned:
            k = self.index.get(w)
            if k is not None and k < EVERYDAY:
                sims[k] = -2.0
        return rank_anchors(self, sims)


def rank_anchors(m, sims):
    order = np.argsort(-sims, kind="stable")
    want = {r for r, _ in ANCHORS}
    last = max(want)
    seen, at, top, rank = set(), {}, [], 0
    for i in order:
        if sims[i] <= -1.5:
            break
        g = m.group[i]
        if g in seen:
            continue
        seen.add(g)
        rank += 1
        if rank <= K95:
            top.append((m.display[i], float(sims[i])))
        if rank in want:
            at[rank] = float(sims[i])
            if rank == last:
                break
    pts = []
    for r, s in ANCHORS:
        sim = at.get(r)
        if sim is not None and sim > 0 and (not pts or sim < pts[-1][0]):
            pts.append((sim, s))
    return pts, top


def fidelity(dims_list):
    m = Model(*MODEL)
    forms = Forms(m.display, dictionary())
    secrets = [w for w, _ in read_list("envelope")] + [w for w, _ in read_list("practice")]
    secrets = [w for w in secrets if w in m.index][:500]
    rng = np.random.default_rng(1)
    full = m.mat
    banned = {s: forms.banned(s) for s in secrets}
    ref = {}
    for s in secrets:
        pts, _, top = m.anchors(s, banned[s])
        sims = m.everyday @ m.vec(s)
        near = np.argsort(-sims)[:300]
        far = rng.integers(0, len(m.display), 200)
        clues = [m.display[i] for i in np.concatenate([near, far]) if m.display[i] not in banned[s]]
        shown = [m.shown(m.score(float(full[m.index[c]] @ m.vec(s)), pts)) for c in clues]
        ref[s] = (set(t for t, _ in top), clues, shown)
    for dims in dims_list:
        basis = pca_basis(full, dims)
        q, s16 = quantise(full, basis)
        qm = QModel(m, q, s16)
        same, diffs, agree = 0, [], []
        for s in secrets:
            pts, _, top = qm.anchors(s, banned[s])
            tset, clues, shown = ref[s]
            got = set(t for t, _ in top)
            if got == tset:
                same += 1
            agree.append(len(got & tset) / len(tset))
            for c, sh in zip(clues, shown):
                diffs.append(abs(m.shown(m.score(qm.sim(s, c), pts)) - sh))
        size = q.nbytes + s16.nbytes
        print(
            f"dims {dims}: 95% set identical {100 * same / len(secrets):.1f}%  per-word agreement {100 * np.mean(agree):.1f}%  "
            f"mean score diff {np.mean(diffs):.2f}  p99 {np.percentile(diffs, 99):.2f}  "
            f"vectors {size / 1e6:.1f} MB ({size * 4 / 3 / 1e6:.1f} MB as base64)"
        )


if __name__ == "__main__":
    if sys.argv[1] == "fidelity":
        fidelity([int(x) for x in sys.argv[2:]] or [64, 96, 128])


def kmeans(x, k, iters=18, seed=0):
    rng = np.random.default_rng(seed)
    c = x[rng.choice(len(x), k, replace=False)].copy()
    for _ in range(iters):
        d = (x * x).sum(1, keepdims=True) - 2 * x @ c.T + (c * c).sum(1)
        a = d.argmin(1)
        counts = np.bincount(a, minlength=k)
        sums = np.stack([np.bincount(a, weights=x[:, t], minlength=k) for t in range(x.shape[1])], axis=1)
        empty = counts == 0
        c[~empty] = sums[~empty] / counts[~empty, None]
        if empty.any():
            c[empty] = x[rng.integers(0, len(x), int(empty.sum()))]
    return c


def pq_train(mat, m_sub, k=256, sample=60_000, seed=0):
    rng = np.random.default_rng(seed)
    x = mat[rng.choice(len(mat), min(sample, len(mat)), replace=False)]
    d = mat.shape[1] // m_sub
    return [kmeans(x[:, j * d : (j + 1) * d], k, seed=seed + j) for j in range(m_sub)]


def pq_encode(mat, books):
    d = books[0].shape[1]
    codes = np.zeros((len(mat), len(books)), dtype=np.uint8)
    for j, c in enumerate(books):
        x = mat[:, j * d : (j + 1) * d]
        best = None
        for start in range(0, len(x), 50_000):
            xs = x[start : start + 50_000]
            dist = (xs * xs).sum(1, keepdims=True) - 2 * xs @ c.T + (c * c).sum(1)
            codes[start : start + 50_000, j] = dist.argmin(1)
    return codes


def pq_test(m_list):
    m = Model(*MODEL)
    full = m.mat
    rare = full[EVERYDAY:]
    rng = np.random.default_rng(3)
    secrets = [w for w, _ in read_list("envelope")][:300]
    secrets = [w for w in secrets if w in m.index]
    forms = Forms(m.display, dictionary())
    for m_sub in m_list:
        books = pq_train(rare, m_sub)
        codes = pq_encode(rare, books)
        d = books[0].shape[1]
        recon = np.concatenate([books[j][codes[:, j]] for j in range(m_sub)], axis=1)
        diffs = []
        for s in secrets:
            pts, _, _ = m.anchors(s, forms.banned(s))
            v = m.vec(s)
            exact = rare @ v
            approx = recon @ v
            # The rare words nearest the secret (where errors matter) plus a random sample.
            near = np.argsort(-exact)[:200]
            pick = np.concatenate([near, rng.integers(0, len(rare), 200)])
            for i in pick:
                diffs.append(abs(m.shown(m.score(float(approx[i]), pts)) - m.shown(m.score(float(exact[i]), pts))))
        size = codes.nbytes + sum(b.nbytes for b in books)
        print(f"PQ {m_sub} x {d}d: rare-word score diff mean {np.mean(diffs):.2f} p99 {np.percentile(diffs, 99):.2f}  {size / 1e6:.1f} MB ({size * 4 / 3 / 1e6:.1f} MB base64)")


if __name__ == "__main__" and sys.argv[1] == "pq":
    pq_test([int(x) for x in sys.argv[2:]] or [50, 75, 100])
