"""The score players see, as a reference implementation.

The owner's rule (3 Dec): any number of words can score 95%+ as long as they
meet the similarity requirements (meaning, appearing together, links). So a
clue's score is the higher of two curves:
  * ABS_CURVE: the same for every secret word, from the cosine similarity
    itself, so every strongly related word scores high however many there
    are (MONEY has hundreds; SPONGE a few);
  * the rank curve: the secret word's own closest ideas (word families) are
    always close, so every secret has at least 10 words at 95%+. Anchors are
    pinned at family ranks; linear in similarity between them.
Relation floors from WordNet (relations.py) come on top in the export. The
shown score has one decimal; the 95% check uses the shown number.
"""

import os

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.path.join(ROOT, ".cache", "words")

EVERYDAY = 50_000
# (rank, score) anchors; rank 0 means similarity 0.
# (family rank, score) anchors of the rank curve; rank 0 means similarity 0.
ANCHORS = [(1, 99.9), (15, 95.0), (25, 92.0), (100, 82.0), (1000, 57.0), (5000, 27.0), (10000, 13.0)]
# (cosine similarity, score), the same for every secret word.
ABS_CURVE = [
    (0.0, 0.0),
    (0.15, 20.0),
    (0.30, 52.0),
    (0.40, 72.0),
    (0.50, 87.0),
    (0.56, 92.0),
    (0.62, 95.0),
    (0.75, 97.5),
    (0.90, 99.5),
    (1.0, 99.9),
]
PASS = 95.0
TOP_MIN = 15  # every secret has at least this many word families at 95%+
TOP_MAX = 60  # the 95% list kept per secret (the Core's pick, test bots)
TOP_CAP = 99.9
# Hub words (NOW, GET, THERE, MAKE...) sit close to almost everything in web
# text, so their raw similarity to a secret says little about meaning. Two
# signs together mark one: a dense neighbourhood (mean similarity to its
# HUB_K nearest other word families above HUB_START; real clue words sit at
# or under 0.82: PAY 0.82, CASH 0.81, NECK 0.70; filler 0.89-0.93) and being
# in many words' top-HUB_IN lists (filler 260+; months and weekdays are dense
# but only ~110, since they're close to each other, not to everything). The
# word loses HUB_WEIGHT x the excess density, faded in between HUB_IN_FROM
# and HUB_IN_TO appearances (a CSLS-style hubness correction).
HUB_K = 10
HUB_START = 0.82
HUB_WEIGHT = 4.0
HUB_IN = 50
HUB_IN_FROM = 150
HUB_IN_TO = 250


def family_ids(words):
    """One id per word family: inflections and UK/US spellings share an id."""
    import json

    from lemminflect import getAllLemmas

    with open(os.path.join(CACHE, "spelling", "package", "data", "british_spellings.json")) as fh:
        uk_to_us = {k.lower(): v.lower() for k, v in json.load(fh).items()}
    ids = {}
    out = np.zeros(len(words), dtype=np.int32)
    for i, w in enumerate(words):
        w2 = uk_to_us.get(w, w)
        lemmas = set()
        for forms in getAllLemmas(w2).values():
            lemmas.update(f.lower() for f in forms)
        key = min(lemmas, key=lambda x: (len(x), x)) if lemmas else w2
        key = uk_to_us.get(key, key)
        out[i] = ids.setdefault(key, len(ids))
    return out


class Model:
    def __init__(self, name="wikigiga", remove_pcs=0):
        gdir = os.path.join(CACHE, "glove_" + name)
        vdir = os.path.join(CACHE, "vocab_" + name)
        with open(os.path.join(gdir, "vocab.txt")) as fh:
            self.vocab = [w.strip() for w in fh]
        self.row = {w: i for i, w in enumerate(self.vocab)}
        vecs = np.load(os.path.join(gdir, "vectors.npy"))
        self.display = []
        self.kind = {}
        with open(os.path.join(vdir, "display.tsv")) as fh:
            for line in fh:
                w, r, _, k = line.rstrip("\n").split("\t")
                self.display.append(w)
                self.kind[w] = k
        self.display_set = set(self.display)
        self.rejected = {}
        with open(os.path.join(vdir, "rejected.tsv")) as fh:
            for line in fh:
                w, r, why = line.rstrip("\n").split("\t")
                self.rejected[w] = why
        rows = np.array([self.row[w] for w in self.display])
        mat = vecs[rows].astype(np.float32)
        if remove_pcs < 0:
            # Centre only: subtract the mean of the 100,000 most frequent words.
            mat = mat - mat[:100_000].mean(axis=0)
        if remove_pcs > 0:
            mean = mat[:100_000].mean(axis=0)
            mat = mat - mean
            _, _, vt = np.linalg.svd(mat[:100_000], full_matrices=False)
            top = vt[:remove_pcs]
            mat = mat - (mat @ top.T) @ top
        mat /= np.linalg.norm(mat, axis=1, keepdims=True) + 1e-9
        self.mat = mat
        self.index = {w: i for i, w in enumerate(self.display)}
        self.everyday = mat[:EVERYDAY]
        self.group = family_ids(self.display[:EVERYDAY])
        self.hub = hub_penalty(self.everyday, self.group, os.path.join(gdir, f"hub_{remove_pcs}.npy"))

    def vec(self, w):
        i = self.index.get(w)
        return None if i is None else self.mat[i]

    def anchors(self, secret, banned):
        v = self.vec(secret)
        sims = self.everyday @ v - self.hub
        for w in banned:
            i = self.index.get(w)
            if i is not None and i < EVERYDAY:
                sims[i] = -2.0
        return rank_curve(sims, self.group, self.display)

    @staticmethod
    def score(sim, pts):
        return max(abs_score(sim), rank_score(sim, pts))

    @staticmethod
    def shown(score):
        # Same formula as the game (Engine.shown): one decimal, halves up.
        import math

        return math.floor(score * 10 + 0.5 + 1e-7) / 10


def hub_penalty(everyday, group, cache=None):
    """Per everyday word: what its similarities lose for being a hub (see
    HUB_START). Cached: the full pass is a 50,000 x 50,000 product."""
    if cache and os.path.exists(cache):
        got = np.load(cache)
        if len(got) == len(everyday):
            return got
    n = len(everyday)
    dense = np.zeros(n, dtype=np.float32)
    indeg = np.zeros(n, dtype=np.int32)
    group = np.asarray(group)
    for a in range(0, n, 2000):
        s = everyday[a : a + 2000] @ everyday.T
        rows = np.arange(s.shape[0])
        s[rows, rows + a] = -9.0
        np.add.at(indeg, np.argpartition(-s, HUB_IN, axis=1)[:, :HUB_IN].ravel(), 1)
        cand = np.argpartition(-s, 80, axis=1)[:, :80]
        for r in rows:
            row = cand[r][np.argsort(-s[r, cand[r]])]
            seen = {group[a + r]}
            vals = []
            for j in row:
                g = group[j]
                if g in seen:
                    continue
                seen.add(g)
                vals.append(s[r, j])
                if len(vals) >= HUB_K:
                    break
            dense[a + r] = float(np.mean(vals)) if vals else 0.0
    fade = np.clip((indeg - HUB_IN_FROM) / (HUB_IN_TO - HUB_IN_FROM), 0.0, 1.0)
    pen = (np.maximum(0.0, dense - HUB_START) * HUB_WEIGHT * fade).astype(np.float32)
    if cache:
        np.save(cache, pen)
    return pen


def abs_score(sim):
    """The curve every secret shares (ABS_CURVE), linear between points."""
    if sim <= 0:
        return 0.0
    for (sa, va), (sb, vb) in zip(ABS_CURVE, ABS_CURVE[1:]):
        if sim <= sb:
            return va + (sim - sa) / (sb - sa) * (vb - va)
    return TOP_CAP


def rank_score(sim, pts):
    """The secret's own curve: pts = [(sim at rank 1, 98), (sim at rank 10, 95), ...]."""
    if not pts:
        return 0.0
    s1, v1 = pts[0]
    if sim >= s1:
        if s1 >= 1:
            return TOP_CAP
        return min(TOP_CAP, v1 + (sim - s1) / (1 - s1) * (TOP_CAP - v1))
    if sim <= 0:
        return 0.0
    curve = pts + [(0.0, 0.0)]
    for (sa, va), (sb, vb) in zip(curve, curve[1:]):
        if sim >= sb:
            if sa == sb:
                return va
            return vb + (sim - sb) / (sa - sb) * (va - vb)
    return 0.0


def shown_of(score):
    import math

    return math.floor(score * 10 + 0.5 + 1e-7) / 10


def rank_curve(sims, group, display):
    """Ranks the everyday words by similarity (sims: banned forms at -2), by
    word family (ERUPT, ERUPTED and ERUPTION count once, at their best), and
    returns (pts, ranks, top): the rank curve, the ranks it pins, and the 95%
    list (every family's best word scoring PASS or more, up to TOP_MAX)."""
    order = np.argsort(-sims, kind="stable")
    want = {r for r, _ in ANCHORS}
    last = max(want)
    seen = set()
    at = {}
    fams = []  # (index, sim) of each family's best word, in rank order
    rank = 0
    for i in order:
        if sims[i] <= -1.5:
            break
        g = group[i]
        if g in seen:
            continue
        seen.add(g)
        rank += 1
        if len(fams) < 4 * TOP_MAX:
            fams.append((int(i), float(sims[i])))
        if rank in want:
            at[rank] = float(sims[i])
            if rank == last:
                break
    pts, ranks = [], []
    for r, sc in ANCHORS:
        sim = at.get(r)
        # Keep the curve strictly decreasing and above similarity 0.
        if sim is not None and sim > 0 and (not pts or sim < pts[-1][0]):
            pts.append((sim, sc))
            ranks.append(r)
    top = []
    for i, sim in fams:
        if shown_of(max(abs_score(sim), rank_score(sim, pts))) < PASS:
            break
        top.append((display[i], sim))
        if len(top) >= TOP_MAX:
            break
    return pts, ranks, top
