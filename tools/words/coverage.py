"""Coverage test (build prompt 5.5): the share of everyday words and of names
kids know that the game accepts. Prints the misses.

    python3 tools/words/coverage.py [model]
"""

import os
import sys
from collections import defaultdict

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.path.join(ROOT, ".cache", "words")
# Words we block on purpose are not coverage misses.
PURPOSE = {"chat", "number", "contact", "unsafe", "two_letters"}


def load(model):
    vdir = os.path.join(CACHE, "vocab_" + model)
    disp = {l.split("\t")[0] for l in open(os.path.join(vdir, "display.tsv"))}
    rej = {}
    for l in open(os.path.join(vdir, "rejected.tsv")):
        w, _, why = l.rstrip("\n").split("\t")
        rej[w] = why
    return disp, rej


def names():
    out = []
    for l in open(os.path.join(ROOT, "data", "words", "coverage_names.txt")):
        if not l.startswith("#"):
            out += [w.lower() for w in l.split()]
    return list(dict.fromkeys(out))


def everyday(n=3000):
    """The n most common WordNet words that aren't proper nouns, ranked by
    the other model's frequency so the test doesn't grade itself."""
    import nltk

    nltk.data.path.insert(0, os.path.join(CACHE, "nltk_data"))
    from nltk.corpus import wordnet as wn

    counts = defaultdict(int)
    for syn in wn.all_synsets():
        for lem in syn.lemmas():
            n_ = lem.name()
            if "_" in n_ or not n_.isalpha() or not n_.islower():
                continue
            counts[n_] += lem.count()
    ranked = sorted(counts, key=lambda w: -counts[w])
    return [w for w in ranked if len(w) >= 3][:n]


def report(model):
    disp, rej = load(model)
    for label, words in (("everyday", everyday()), ("names", names())):
        miss = [w for w in words if w not in disp and rej.get(w) not in PURPOSE]
        blocked = [w for w in words if rej.get(w) in PURPOSE]
        ok = len(words) - len(miss) - len(blocked)
        denom = len(words) - len(blocked)
        print(f"{model} {label}: {ok}/{denom} = {100 * ok / denom:.1f}% (plus {len(blocked)} blocked on purpose)")
        g = defaultdict(list)
        for w in miss:
            g[rej.get(w, "absent")].append(w)
        for why, ws in g.items():
            print(f"   {why}: {' '.join(ws)}")


if __name__ == "__main__":
    report(sys.argv[1] if len(sys.argv) > 1 else "wikigiga")
