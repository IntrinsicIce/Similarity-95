"""Word forms for a secret word (build prompt 7 and 8.4).

banned(secret): clues the setter may not use: the word, any inflection, its
UK/US spelling, words built from it (SUNLIGHT, SUNFLOWER for SUN) and, for a
compound secret, its parts (LIGHT and HOUSE for LIGHTHOUSE).
accepted(secret): guesses that count as right: the word, its plural or
irregular plural, other inflections, and UK/US spellings.
"""

import json
import os

from lemminflect import getAllInflections, getAllLemmas

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.path.join(ROOT, ".cache", "words")


class Forms:
    def __init__(self, display_words, dictionary):
        self.display = set(display_words)
        self.dictionary = dictionary
        with open(os.path.join(CACHE, "spelling", "package", "data", "british_spellings.json")) as fh:
            uk_to_us = json.load(fh)
        self.uk_to_us = {k.lower(): v.lower() for k, v in uk_to_us.items()}
        self.us_to_uk = {}
        for uk, us in self.uk_to_us.items():
            self.us_to_uk.setdefault(us, []).append(uk)
        # Index displayable words by prefix and suffix for compound lookups.
        self.by_start = {}
        self.by_end = {}
        for w in self.display:
            if len(w) >= 6:
                for k in range(3, len(w) - 2):
                    self.by_start.setdefault(w[:k], []).append(w)
                    self.by_end.setdefault(w[k:], []).append(w)

    def spellings(self, w):
        out = {w}
        if w in self.uk_to_us:
            out.add(self.uk_to_us[w])
        for uk in self.us_to_uk.get(w, []):
            out.add(uk)
        return out

    def inflections(self, w):
        out = {w}
        lemmas = {w}
        for forms in getAllLemmas(w).values():
            lemmas.update(f.lower() for f in forms)
        for lem in lemmas:
            out.add(lem)
            for forms in getAllInflections(lem).values():
                out.update(f.lower() for f in forms)
        more = set()
        for f in out:
            more |= self.spellings(f)
        return out | more

    def is_word(self, w):
        return len(w) >= 3 and (w in self.dictionary or w in self.display)

    def compound_parts(self, w):
        parts = set()
        for k in range(3, len(w) - 2):
            a, b = w[:k], w[k:]
            if self.is_word(a) and self.is_word(b) and a in self.dictionary and b in self.dictionary:
                parts.add(a)
                parts.add(b)
        return parts

    def accepted(self, secret):
        return self.inflections(secret)

    def banned(self, secret):
        core = self.inflections(secret)
        out = set(core)
        for f in core:
            if len(f) < 3:
                continue
            for w in self.by_start.get(f, []):
                rest = w[len(f) :]
                if self._wordish(rest):
                    out.add(w)
            for w in self.by_end.get(f, []):
                rest = w[: len(w) - len(f)]
                if self._wordish(rest):
                    out.add(w)
        for part in self.compound_parts(secret):
            out |= self.inflections(part)
        return out

    def _wordish(self, rest):
        rest = rest.strip("-'")
        if len(rest) < 3:
            return False
        if rest in self.dictionary:
            return True
        for forms in getAllLemmas(rest).values():
            if any(f.lower() in self.dictionary for f in forms):
                return True
        return False
