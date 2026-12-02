"""The score players see (build prompt 5.3), as a reference implementation.

For a secret word, rank the everyday set (the most frequent displayable words)
by cosine similarity, skipping the secret word's banned forms, and pin the
anchors below. Any clue's similarity is mapped through the same curve, linear
in similarity between anchors. The shown score has one decimal; the 95% check
uses the shown number.
"""

import os

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.path.join(ROOT, ".cache", "words")

EVERYDAY = 50_000
# (rank, score) anchors; rank 0 means similarity 0.
ANCHORS = [(1, 99.0), (15, 95.0), (100, 85.0), (1000, 60.0), (5000, 30.0), (10000, 15.0)]
K95 = 15
TOP_CAP = 99.9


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

    def vec(self, w):
        i = self.index.get(w)
        return None if i is None else self.mat[i]

    def anchors(self, secret, banned):
        v = self.vec(secret)
        sims = self.everyday @ v
        for w in banned:
            i = self.index.get(w)
            if i is not None and i < EVERYDAY:
                sims[i] = -2.0
        order = np.argsort(-sims)
        pts = []
        for r, s in ANCHORS:
            sim = float(sims[order[r - 1]])
            # Keep the curve strictly decreasing and above similarity 0.
            if sim > 0 and (not pts or sim < pts[-1][0]):
                pts.append((sim, s))
        top = [(self.display[i], float(sims[i])) for i in order[:K95]]
        return pts, top

    @staticmethod
    def score(sim, pts):
        # pts: [(sim_at_rank1, 99), (sim_at_rank15, 95), ...] in decreasing sim.
        if sim >= pts[0][0]:
            s1 = pts[0][0]
            if s1 >= 1:
                return TOP_CAP
            return min(TOP_CAP, 99.0 + (sim - s1) / (1 - s1) * 1.0)
        if sim <= 0:
            return 0.0
        curve = pts + [(0.0, 0.0)]
        for (sa, va), (sb, vb) in zip(curve, curve[1:]):
            if sim >= sb:
                if sa == sb:
                    return va
                return vb + (sim - sb) / (sa - sb) * (va - vb)
        return 0.0

    @staticmethod
    def shown(score):
        return round(score + 1e-9, 1)
