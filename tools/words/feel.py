"""Feel test (build prompt 5.5): scores every pair in data/words/feel_pairs.txt
and prints each group's spread.

    python3 tools/words/feel.py [model] [remove_pcs]
"""

import os
import sys
from statistics import median

sys.path.insert(0, os.path.dirname(__file__))
from forms import Forms  # noqa: E402
from scale import ROOT, Model  # noqa: E402


def load_pairs():
    groups = []
    with open(os.path.join(ROOT, "data", "words", "feel_pairs.txt")) as fh:
        for line in fh:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("["):
                name, want = line[1:].split("]")
                groups.append((name, want.strip(), []))
            else:
                a, b = line.split()
                groups[-1][2].append((a, b))
    return groups


def dictionary():
    with open(os.path.join(ROOT, ".cache", "words", "wordlist", "package", "words.txt")) as fh:
        return {w.strip().lower() for w in fh}


def run(name="wikigiga", pcs=0, verbose=True):
    m = Model(name, pcs)
    forms = Forms(m.display, dictionary())
    results = {}
    for gname, want, pairs in load_pairs():
        scores = []
        lines = []
        for a, b in pairs:
            if m.vec(a) is None or m.vec(b) is None:
                lines.append(f"{a}/{b}: MISSING")
                continue
            pts, _, top = m.anchors(a, forms.banned(a))
            sim = float(m.vec(a) @ m.vec(b))
            sc = m.shown(m.score(sim, pts))
            scores.append(sc)
            lines.append(f"{a}/{b} {sc:.1f}")
        results[gname] = scores
        if verbose:
            print(f"[{gname}] want {want}: median {median(scores):.1f} min {min(scores):.1f} max {max(scores):.1f}")
            print("   " + " | ".join(lines))
    return results


if __name__ == "__main__":
    run(sys.argv[1] if len(sys.argv) > 1 else "wikigiga", int(sys.argv[2]) if len(sys.argv) > 2 else 0)
