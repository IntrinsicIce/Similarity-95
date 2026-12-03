"""Relation floors (the owner's similarity requirements, 3 Dec).

Word vectors measure meaning and words appearing together, but a word that
is rare or mostly used another way on the web can score far lower than its
meaning deserves (MOOLAH for MONEY). WordNet's links lift those to a floor:

  SAME MEANING  a lemma of the secret's own main sense      -> FLOOR_SYNONYM
  LINKED        a category or member of it (hypernym and    -> FLOOR_LINK
                hyponym of a main sense)
  OPPOSITE      an antonym of a main sense                  -> FLOOR_OPPOSITE

A link counts only if the related sense is also one of the CLUE word's own
main senses, so slang and rare senses don't leak in (LETTUCE is listed as
slang for money, but its main sense is the vegetable, so it gets no floor).
A floor never lowers a score, and it only lifts a word the vectors already
see as a little related (export_luau's FLOOR_MIN_SIM), so a wrong link can't
put a stranger at 90%. The vectors still decide everything else (double
meanings, words that go together).

    python3 tools/words/relations.py money sponge shield   (prints the floors)
"""

import os
import sys

import nltk

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
nltk.data.path.insert(0, os.path.join(ROOT, ".cache", "words", "nltk_data"))
from nltk.corpus import wordnet as wn  # noqa: E402

MAIN = 2  # a word's MAIN most used senses count (by WordNet's sense counts)
FLOOR_SYNONYM = 95.0  # (its first sense; other main senses get FLOOR_LINK)
FLOOR_LINK = 90.0
FLOOR_OPPOSITE = 90.0


_main = {}


def main_senses(word):
    """The word's most used senses: ordered by how often this word is used in
    each (WordNet's tagged counts; WordNet's own order can put slang first:
    LETTUCE's first listed sense is "money"). Senses never seen in use only
    count when the word has no counted sense at all."""
    got = _main.get(word)
    if got is not None:
        return got
    scored = []
    for k, s in enumerate(wn.synsets(word)):
        c = 0
        for lem in s.lemmas():
            if lem.name().lower() == word:
                c = lem.count()
        scored.append((-c, k, s))
    scored.sort(key=lambda t: (t[0], t[1]))
    if scored and scored[0][0] < 0:
        got = [s for c, _, s in scored if c < 0][:MAIN]
    else:
        got = [s for _, _, s in scored][:1]
    _main[word] = got
    return got


def _lemmas(synset):
    out = []
    for lem in synset.lemmas():
        name = lem.name().lower()
        if "_" in name or "-" in name or not name.isalpha():
            continue
        out.append(name)
    return out


def floors(word, allowed=None):
    """{clue word: floor} for a secret word. allowed: a set of words that may
    be shown (others are skipped)."""
    out = {}

    def offer(clue, synset, floor):
        if clue == word or (allowed is not None and clue not in allowed):
            return
        if synset not in main_senses(clue):
            return
        if out.get(clue, 0) < floor:
            out[clue] = floor

    for k, s in enumerate(main_senses(word)):
        for clue in _lemmas(s):
            offer(clue, s, FLOOR_SYNONYM if k == 0 else FLOOR_LINK)
        for linked in s.hypernyms() + s.hyponyms() + s.instance_hypernyms() + s.instance_hyponyms():
            for clue in _lemmas(linked):
                offer(clue, linked, FLOOR_LINK)
        for lem in s.lemmas():
            for ant in lem.antonyms():
                name = ant.name().lower()
                if name.isalpha():
                    offer(name, ant.synset(), FLOOR_OPPOSITE)
    return out


if __name__ == "__main__":
    for w in sys.argv[1:]:
        f = floors(w)
        print(w, ", ".join(f"{k} {v:.0f}" for k, v in sorted(f.items(), key=lambda kv: -kv[1])))
