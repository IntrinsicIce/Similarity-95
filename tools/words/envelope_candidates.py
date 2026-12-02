"""Proposes envelope words (build prompt 5.2): common, concrete English nouns
most 9-year-olds know, grouped by category for the Word Book. The output is
reviewed by hand into data/words/envelope.txt.

    python3 tools/words/envelope_candidates.py [model] > .cache/words/envelope_candidates.tsv
"""

import os
import sys
from collections import defaultdict

sys.path.insert(0, os.path.dirname(__file__))
from scale import CACHE  # noqa: E402

CATS = {
    "noun.animal": "animals",
    "noun.food": "food",
    "noun.plant": "nature",
    "noun.object": "nature",
    "noun.substance": "nature",
    "noun.phenomenon": "nature",
    "noun.artifact": "things",
    "noun.body": "body",
    "noun.location": "places",
}
MAX_RANK = 16_000  # among displayable words


def main():
    model = sys.argv[1] if len(sys.argv) > 1 else "dolma"
    import nltk

    nltk.data.path.insert(0, os.path.join(CACHE, "nltk_data"))
    from nltk.corpus import wordnet as wn

    rank = {}
    with open(os.path.join(CACHE, "vocab_" + model, "display.tsv")) as fh:
        for line in fh:
            w, _, r, kind = line.rstrip("\n").split("\t")
            if kind == "dict":
                rank[w] = int(r)
    out = []
    for w, r in rank.items():
        if r > MAX_RANK or not w.isalpha() or not 3 <= len(w) <= 12:
            continue
        nouns = wn.synsets(w, pos="n")
        if not nouns:
            continue
        first = nouns[0]
        if first.lemmas()[0].name().lower() != w and w not in [l.name().lower() for l in first.lemmas()]:
            continue
        cat = CATS.get(first.lexname())
        if not cat:
            continue
        # Must be mainly a noun: compare tagged-corpus counts.
        ncount = sum(l.count() for s in nouns for l in s.lemmas() if l.name().lower() == w)
        vcount = sum(l.count() for s in wn.synsets(w, pos="v") for l in s.lemmas() if l.name().lower() == w)
        acount = sum(l.count() for s in wn.synsets(w, pos="a") for l in s.lemmas() if l.name().lower() == w)
        if vcount + acount > ncount:
            continue
        # Plural forms are not envelope words (DOGS); WordNet's morphy maps
        # them back to the singular.
        base = wn.morphy(w, wn.NOUN)
        if base and base != w:
            continue
        out.append((cat, r, w, first.lexname(), first.definition()[:60]))
    out.sort()
    by = defaultdict(int)
    for cat, r, w, lex, gloss in out:
        by[cat] += 1
        print(f"{w}\t{cat}\t{r}\t{lex}\t{gloss}")
    print(dict(by), file=sys.stderr)


if __name__ == "__main__":
    main()
