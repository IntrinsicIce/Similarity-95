"""Decides which GloVe tokens the game accepts and shows (build prompt 8.3).

    python3 tools/words/build_vocab.py [glove_cache]

Reads .cache/words/<glove_cache>/ (vocab.txt, vectors.npy), the word sources in
.cache/words and the hand lists in data/words. Writes .cache/words/vocab/:
  display.tsv   word, glove row, rank among displayable words, kind (dict/name)
  rejected.tsv  word, glove row, reason
  report.json   counts per reason
Every rejected token keeps a reason so the game can say why (8.4).
"""

import json
import os
import re
import sys
from collections import Counter

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CACHE = os.path.join(ROOT, ".cache", "words")
DATA = os.path.join(ROOT, "data", "words")

# Non-dictionary tokens must be at least this frequent (GloVe row) to count as
# a "well-known name" (brands, places, games, characters).
NAME_MAX_ROW = 160_000
# A name counts as a person's name when this share of its nearest words are names.
NAME_NEIGHBOUR_FRACTION = 0.5
# Given names with at least this many US births (1880-2016) count as names.
GIVEN_MIN_BIRTHS = 300
# Surnames down to this US Census rank count as names.
SURNAME_MAX_RANK = 40_000

# Substrings that make any token unsafe, whatever else it is.
BAD_SUBSTRINGS = ["fuck", "shit", "cunt", "nigg", "bitch", "whore", "slut", "porn", "dildo", "wank", "twat",
                  "pussy", "rapist", "molest", "pedo", "paedo", "hentai", "nazi", "cocaine", "heroin"]


def read_list(name):
    words = set()
    path = os.path.join(DATA, name)
    with open(path) as fh:
        for line in fh:
            if line.startswith("#"):
                continue
            words.update(w.lower() for w in line.split())
    return words


def load_wordnet():
    import nltk

    nltk.data.path.insert(0, os.path.join(CACHE, "nltk_data"))
    from nltk.corpus import wordnet

    wordnet.ensure_loaded()
    return wordnet


def load_sources():
    src = {}
    with open(os.path.join(CACHE, "wordlist", "package", "words.txt")) as fh:
        src["dict"] = {w.strip().lower() for w in fh if w.strip()}
    with open(os.path.join(CACHE, "naughty", "package", "en.json")) as fh:
        src["naughty"] = {w.lower() for w in json.load(fh) if " " not in w and w.isascii()}
    wn = load_wordnet()
    src["wn"] = wn
    lemmas_lower, lemmas_proper = set(), set()
    for name in wn.all_lemma_names():
        if "_" in name:
            continue
        lemmas_lower.add(name.lower())
    # Proper nouns: lemma names written with a capital in WordNet's data.
    for syn in wn.all_synsets("n"):
        for lem in syn.lemmas():
            n = lem.name()
            if "_" not in n and n[:1].isupper():
                lemmas_proper.add(n.lower())
    src["wn_lower"] = lemmas_lower
    common = set()
    for syn in wn.all_synsets():
        for lem in syn.lemmas():
            n = lem.name()
            if "_" not in n and n[:1].islower():
                common.add(n)
    src["wn_common"] = common
    src["wn_proper"] = lemmas_proper
    # Personal names.
    with open(os.path.join(CACHE, "names", "us-baby-names_1.0.0", "package", "by-name.json")) as fh:
        by_name = json.load(fh)
    given = {n.lower() for n, rows in by_name.items() if sum(r.get("count") or 0 for r in rows) >= GIVEN_MIN_BIRTHS}
    surnames = set()
    with open(os.path.join(CACHE, "names", "pynames", "names-0.3.0", "names", "dist.all.last")) as fh:
        for line in fh:
            parts = line.split()
            if parts and int(parts[3]) <= SURNAME_MAX_RANK:
                surnames.add(parts[0].lower())
    src["given"] = given
    src["surnames"] = surnames
    src["chat"] = read_list("chat_words.txt")
    src["number"] = read_list("number_words.txt")
    src["contact"] = read_list("contact_words.txt")
    src["romance"] = read_list("romance_words.txt")
    src["hate"] = read_list("hate_terms.txt")
    src["blocked"] = read_list("blocked_words.txt")
    src["two_ok"] = read_list("two_letter_allow.txt")
    src["name_allow"] = read_list("name_allow.txt")
    return src


def lemma_of(word):
    from lemminflect import getAllLemmas

    out = {word}
    for forms in getAllLemmas(word).values():
        out.update(f.lower() for f in forms)
    return out


def classify(word, row, src):
    """Returns (shown, kind_or_reason)."""
    if len(word) == 2 and word not in src["two_ok"]:
        return False, "two_letters"
    if any(ch in word for ch in "'-"):
        bare = word.replace("'", "").replace("-", "")
        if word not in src["dict"] and word not in src["wn_lower"]:
            return False, "punctuation"
    else:
        bare = word
    # Substrings catch made-up rude compounds; real dictionary words are
    # exempt (therapist, torpedo, saltwater, wristwatch) and the truly bad
    # ones are on the explicit lists instead.
    if bare not in src["dict"] and bare not in src["wn_lower"]:
        for s in BAD_SUBSTRINGS:
            if s in bare:
                return False, "unsafe"
    forms = lemma_of(bare)
    unsafe = src["naughty"] | src["blocked"] | src["hate"]
    if forms & unsafe:
        return False, "unsafe"
    if forms & src["romance"]:
        return False, "unsafe"
    if bare in src["chat"] or word in src["chat"]:
        return False, "chat"
    if bare in src["number"]:
        return False, "number"
    if bare in src["contact"] or forms & src["contact"]:
        return False, "contact"
    is_dict = bare in src["dict"] or bare in src["wn_lower"]
    is_name = bare in src["given"] or bare in src["surnames"]
    known_entity = bare in src["wn_proper"]
    if is_name and bare not in src["name_allow"] and bare not in src["wn_common"] and not known_entity:
        # Decided later from the word's neighbours (name_check).
        return None, "maybe_name"
    if is_dict:
        return True, "dict"
    if row < NAME_MAX_ROW and good_shape(bare, row):
        return True, "name"
    return False, "not_a_word"


def good_shape(bare, row):
    if re.search(r"(.)\1\1", bare):
        return False
    if re.search(r"[aeiouy]", bare):
        return True
    # Short abbreviations people know (BTS, NFL, BBC) if they are frequent.
    return len(bare) <= 4 and row < 60_000


def name_check(cands, vocab, vecs, src, top=15, limit=150_000):
    """A name whose nearest words are mostly first names or surnames is a
    person's name; one whose neighbours are games, places or clubs is a
    well-known name (Mario, Chelsea, Kong). Returns {word: fraction}."""
    names = src["given"] | src["surnames"]
    n = min(limit, len(vocab))
    base = vecs[:n] / np.linalg.norm(vecs[:n], axis=1, keepdims=True)
    is_name_row = np.array([vocab[i] in names for i in range(n)])
    out = {}
    rows = [r for _, r in cands]
    for start in range(0, len(rows), 2048):
        chunk = rows[start : start + 2048]
        q = vecs[chunk] / np.linalg.norm(vecs[chunk], axis=1, keepdims=True)
        sims = q @ base.T
        for k, r in enumerate(chunk):
            if r < n:
                sims[k, r] = -2
        idx = np.argpartition(-sims, top, axis=1)[:, :top]
        for k, r in enumerate(chunk):
            out[vocab[r]] = float(is_name_row[idx[k]].mean())
    return out


def main():
    glove = sys.argv[1] if len(sys.argv) > 1 else "glove_wikigiga"
    gdir = os.path.join(CACHE, glove)
    with open(os.path.join(gdir, "vocab.txt")) as fh:
        vocab = [w.strip() for w in fh]
    src = load_sources()
    out = os.path.join(CACHE, "vocab_" + glove.replace("glove_", ""))
    os.makedirs(out, exist_ok=True)
    counts = Counter()
    decided = []
    cands = []
    for row, w in enumerate(vocab):
        ok, why = classify(w, row, src)
        decided.append((w, row, ok, why))
        if ok is None:
            cands.append((w, row))
    vecs = np.load(os.path.join(gdir, "vectors.npy"), mmap_mode="r")
    frac = name_check(cands, vocab, np.asarray(vecs), src)
    shown = []
    rejected = []
    name_log = []
    for w, row, ok, why in decided:
        if ok is None:
            f = frac[w]
            name_log.append((w, row, f))
            if f >= NAME_NEIGHBOUR_FRACTION:
                ok, why = False, "personal_name"
            elif row < NAME_MAX_ROW:
                ok, why = True, "name"
            else:
                ok, why = False, "not_a_word"
        counts[why] += 1
        if ok:
            shown.append((w, row, why))
        else:
            rejected.append((w, row, why))
    with open(os.path.join(out, "names.tsv"), "w") as fh:
        for w, row, f in name_log:
            fh.write(f"{w}\t{row}\t{f:.2f}\n")
    with open(os.path.join(out, "display.tsv"), "w") as fh:
        for rank, (w, row, kind) in enumerate(shown):
            fh.write(f"{w}\t{row}\t{rank}\t{kind}\n")
    with open(os.path.join(out, "rejected.tsv"), "w") as fh:
        for w, row, why in rejected:
            fh.write(f"{w}\t{row}\t{why}\n")
    report = {"glove": glove, "tokens": len(vocab), "shown": len(shown), "reasons": dict(counts.most_common())}
    with open(os.path.join(out, "report.json"), "w") as fh:
        json.dump(report, fh, indent=1)
    print(json.dumps(report, indent=1))


if __name__ == "__main__":
    main()
