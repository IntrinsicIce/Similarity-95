"""Builds the spelling-help test set (build prompt 8.6): generated keyboard and
phone slips plus common misspellings. Typos that are real words are left out
(real words are never changed).

    python3 tools/words/typos.py > tests/data/typos.json
"""

import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from check_lists import read_list  # noqa: E402
from scale import CACHE  # noqa: E402

ROWS = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
POS = {}
for r, row in enumerate(ROWS):
    for c, ch in enumerate(row):
        POS[ch] = (r, c + r * 0.5)
NEAR = {a: [b for b in POS if b != a and abs(POS[a][0] - POS[b][0]) <= 1 and abs(POS[a][1] - POS[b][1]) <= 1.01] for a in POS}

COMMON = """
elefant:elephant giraf:giraffe girafe:giraffe dinasaur:dinosaur dinosore:dinosaur choclate:chocolate chocolat:chocolate
bananna:banana bannana:banana tomatoe:tomato potatoe:potato strawbery:strawberry brocoli:broccoli brocolli:broccoli
spagetti:spaghetti spageti:spaghetti sandwhich:sandwich sandwitch:sandwich bisket:biscuit biscit:biscuit
fone:phone foto:photo skool:school frend:friend freind:friend libary:library liberry:library peple:people
butiful:beautiful beautifull:beautiful wierd:weird recieve:receive beleive:believe untill:until tommorow:tomorrow
penguine:penguin pengiun:penguin octapus:octopus kangeroo:kangaroo crocadile:crocodile squirel:squirrel
umbrela:umbrella umberella:umbrella helicoptor:helicopter aeroplain:aeroplane vacum:vacuum vaccum:vacuum
calender:calendar diamand:diamond rasberry:raspberry blueberrie:blueberry cucumbar:cucumber lettice:lettuce
cabbige:cabbage carrit:carrot pumkin:pumpkin pinapple:pineapple watermelan:watermelon chiken:chicken
monky:monkey donkee:donkey turtel:turtle rabit:rabbit hampster:hamster dolfin:dolphin wale:whale
pyrimid:pyramid volcanoe:volcano tornadoe:tornado hurricain:hurricane lightening:lightning thunderstorme:thunderstorm
minecrft:minecraft pokemn:pokemon basketbal:basketball footbal:football tenis:tennis gitar:guitar
""".split()


def slips(w, rng):
    out = []
    i = rng.randrange(len(w))
    ch = w[i]
    if ch in NEAR and NEAR[ch]:
        out.append(("near", w[:i] + rng.choice(NEAR[ch]) + w[i + 1 :]))
    if len(w) > 3:
        j = rng.randrange(len(w) - 1)
        out.append(("swap", w[:j] + w[j + 1] + w[j] + w[j + 2 :]))
    k = rng.randrange(1, len(w))
    out.append(("drop", w[:k] + w[k + 1 :]))
    m = rng.randrange(len(w))
    out.append(("double", w[:m] + w[m] + w[m:]))
    if len(w) >= 6:
        a, b = sorted(rng.sample(range(1, len(w)), 2))
        t = w[:a] + w[a + 1 :]
        b -= 1
        if b < len(t) and t[b] in NEAR:
            t = t[:b] + rng.choice(NEAR[t[b]]) + t[b + 1 :]
        out.append(("two", t))
    return out


def main():
    rng = random.Random(8)
    vocab = set()
    ranks = {}
    with open(os.path.join(CACHE, "vocab_dolma", "display.tsv")) as fh:
        for line in fh:
            w, _, r, _ = line.split("\t")
            vocab.add(w)
            ranks[w] = int(r)
    targets = [w for w, _ in read_list("envelope") if w in vocab]
    common = [w for w in ranks if ranks[w] < 15000 and w.isalpha() and len(w) >= 4]
    targets += rng.sample(common, 400)
    cases = []
    for w in targets:
        for kind, t in slips(w, rng):
            if t != w and t not in vocab and t.isalpha():
                cases.append({"typo": t, "want": w, "kind": kind})
    for pair in COMMON:
        t, w = pair.split(":")
        if w in vocab and t not in vocab:
            cases.append({"typo": t, "want": w, "kind": "common"})
    rng.shuffle(cases)
    json.dump(cases[:3000], sys.stdout, indent=0)
    print(f"{len(cases[:3000])} typo cases", file=sys.stderr)


if __name__ == "__main__":
    main()
