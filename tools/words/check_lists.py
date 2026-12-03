"""Checks the envelope and practice lists (build prompt 5.2 and 5.5):
every word accepted, an ordinary word (not a name), common, and reachable:
its 95% list (every legal everyday word family at 95% or more) includes at
least MIN_COMMON of the COMMON most frequent words. Writes .cache/words/lists/<list>.tsv with each word's
95% list for reading, and prints the drops.

    python3 tools/words/check_lists.py [list=envelope]
"""

import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from forms import Forms  # noqa: E402
from scale import CACHE, ROOT, Model  # noqa: E402
from feel import dictionary  # noqa: E402

MAX_RANK = 60_000
COMMON = 30_000
MIN_COMMON = 8
MODEL = ("dolma", -1)


def read_list(name):
    cats = []
    with open(os.path.join(ROOT, "data", "words", name + ".txt")) as fh:
        cat = None
        for line in fh:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith("["):
                cat = line.strip("[]")
                continue
            for w in line.split():
                cats.append((w.lower(), cat))
    seen = set()
    out = []
    for w, c in cats:
        if w not in seen:
            seen.add(w)
            out.append((w, c))
    return out


def main():
    name = sys.argv[1] if len(sys.argv) > 1 else "envelope"
    m = Model(*MODEL)
    forms = Forms(m.display, dictionary())
    words = read_list(name)
    os.makedirs(os.path.join(CACHE, "lists"), exist_ok=True)
    kept, drops = [], []
    with open(os.path.join(CACHE, "lists", name + ".tsv"), "w") as fh:
        for w, cat in words:
            i = m.index.get(w)
            if i is None:
                drops.append((w, "not accepted: " + m.rejected.get(w, "unknown")))
                continue
            if m.kind[w] != "dict":
                drops.append((w, "a name, not an ordinary word"))
                continue
            if i >= MAX_RANK:
                drops.append((w, f"rare (rank {i})"))
                continue
            pts, _, top = m.anchors(w, forms.banned(w))
            common = sum(1 for t, _ in top if m.index[t] < COMMON)
            if common < MIN_COMMON:
                drops.append((w, f"only {common} common words in its 95% list"))
                continue
            kept.append((w, cat))
            fh.write(f"{w}\t{cat}\t{i}\t{common}\t{' '.join(t for t, _ in top)}\n")
    print(f"{name}: {len(words)} listed, {len(kept)} kept, {len(drops)} dropped")
    for w, why in drops:
        print(f"  DROP {w}: {why}")
    from collections import Counter

    print(dict(Counter(c for _, c in kept)))


if __name__ == "__main__":
    main()
