"""Reel 2's music and effects, timed from the narration (reel2.json): the
synth kit of tools/promo/short_audio.py (its functions, not its score) with
a lighter 120 BPM bed, cuts for the jokes, and hits on the beats the story
lands. Writes <work>/music2.wav.

    python3 tools/promo/reel2_audio.py brag-output/reel2/work
"""
import json
import pathlib
import sys
import wave

import numpy as np

WORK = sys.argv[1] if len(sys.argv) > 1 else "brag-output/reel2/work"
R2 = json.load(open(f"{WORK}/reel2.json"))
LN = {l["id"]: l for l in R2["lines"]}
TOTAL = R2["total"]

# load the synth kit (everything above "the score") with this reel's length
kit = pathlib.Path(__file__).with_name("short_audio.py").read_text()
kit = kit.split("# ---------------------------------------------------------------- the score")[0]
kit = kit.replace("DUR = 23.0", f"DUR = {TOTAL}")
ns = {"__name__": "kit"}
exec(compile(kit, "short_audio.py", "exec"), ns)
g = ns
L, R, SR, N = g["L"], g["R"], g["SR"], g["N"]


def word(lid, k):
    w = LN[lid]["words"]
    return w[min(k, len(w) - 1)]["s"]


def bed(t0, t1, **kw):
    # the groove, snapped to the beat grid
    b0 = np.ceil(t0 / 0.5 - 1e-6) * 0.5
    g["music"](b0, t1, **kw)


def scratch(t, gain=0.3):  # a record scratch
    n = int(0.32 * SR)
    tt = np.arange(n) / SR
    f = 900 + 700 * np.sin(2 * np.pi * 9 * tt)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.4 + g["noise"](0.32) * 0.6
    s = s - g["lowpass"](s, 0.2)
    g["add"](t, s * g["env"](n, 0.002, 0.12), gain)


def trombone(t, gain=0.22):  # wah wah wah waaah
    notes = [(58, 0.32), (57, 0.32), (56, 0.32), (55, 1.1)]
    for n, d in notes:
        tt = np.arange(int(d * SR)) / SR
        f = g["note"](n) * (1 + 0.012 * np.sin(2 * np.pi * 6 * tt) * (tt > 0.2))
        s = np.sin(2 * np.pi * np.cumsum(f) / SR)
        s = s + 0.5 * np.sin(2 * 2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sin(3 * 2 * np.pi * np.cumsum(f) / SR)
        s = g["lowpass"](s, 0.15) * g["env"](len(s), 0.03, hold=d - 0.08, r=0.05)
        g["add"](t, s, gain)
        t += d


def rewind(t, gain=0.22):
    n = int(0.45 * SR)
    tt = np.arange(n) / SR
    f = 2400 - 1800 * tt / 0.45
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.3 + g["noise"](0.45) * 0.4
    g["add"](t, s * np.sin(np.linspace(0, np.pi, n)), gain)


blip, ding, boom, crash, whoosh, buzz, chord_hit = (g[k] for k in ("blip", "ding", "boom", "crash", "whoosh", "buzz", "chord_hit"))

# the bed: in from the start, out for the catch, back for the explanation, a
# tense half-time feel while they guess, out for the sad bit, full for the end
bed(0.0, LN["catch"]["start"], stabs=False, hook=False)
scratch(LN["catch"]["start"] - 0.05)
boom(word("catch", 3), 0.9)
bed(LN["thirty"]["start"], LN["sneaky"]["start"], hook=False)
bed(LN["sneaky"]["start"] + 0.45, LN["pray"]["start"], stabs=False)
bed(LN["pray"]["start"], LN["hate"]["start"], stabs=False, hook=False, hats=False)
bed(LN["name"]["start"], TOTAL - 0.6)

# intro: the tap on BEE
blip(word("intro", 7), 84, 0.18, 0.08)
blip(word("intro", 7) + 0.07, 91, 0.16, 0.08)
# goal: the meter climbing to 95
g0, hit = LN["goal"]["start"] + 0.4, word("goal", 10)
for k in range(14):
    blip(g0 + (hit - g0) * (1 - (1 - k / 14) ** 3), 64 + k, 0.06, 0.04)
ding(hit, [72, 76, 79, 84], 0.2)
crash(hit, 0.2)
# thirty: the clock starts
for k in range(8):
    blip(word("thirty", 4) + k * 0.5, 88 if k % 2 == 0 else 83, 0.08, 0.04, "square")
# honey: typed, sent, 99.6 (too good)
send = word("honey", 10)
for k in range(5):
    blip(LN["honey"]["start"] + 0.6 + k * 0.08, 96, 0.05, 0.025, "square")
whoosh(send, 0.15, 0.25)
ding(send + 0.45, [72, 76, 79, 84], 0.22)
# instant: three right answers in a second, then the fail
i0 = LN["instant"]["start"]
for k in range(3):
    ding(i0 + 0.15 + k * 0.12, [79 + k * 2], 0.16)
boom(i0 + 0.6, 0.6)
buzz(i0 + 0.6, 0.22)
# sneaky: rewind
rewind(LN["sneaky"]["start"])
whoosh(LN["sneaky"]["start"] + 0.5, 0.16, 0.3, up=False)
# the three clues
for lid, notes in (("stripes", None), ("sting", [72, 76, 79]), ("hive", None)):
    s0 = LN[lid]["start"] + 0.1
    for k in range(4):
        blip(s0 - 0.22 + k * 0.05, 96, 0.05, 0.025, "square")
    whoosh(s0, 0.12, 0.2)
    land = word(lid, 1) + (0.05 if lid == "hive" else 0)
    if lid == "stripes":
        blip(land, 48, 0.25, 0.25, "sine")
    elif notes:
        ding(land, notes, 0.2)
lock = word("hive", 2)
boom(lock)
crash(lock, 0.4)
chord_hit(lock, [60, 64, 67, 72], 0.13, 1.4)
# the guesses
buzz(word("wasp", 1), 0.22)
buzz(word("honey2", 1), 0.22)
got = word("crack", 3)
boom(got, 0.8)
crash(got, 0.35)
ding(got, [72, 76, 79, 84, 88], 0.2)
# the sad bit
trombone(LN["hate"]["start"] + 0.1)
# the end
boom(word("name", 2))
crash(word("name", 2), 0.3)
chord_hit(TOTAL - 1.2, [60, 64, 67, 72], 0.14, 1.0)

mix = np.stack([L, R], 1)
fn = int(0.5 * SR)
mix[-fn:] *= np.linspace(1, 0, fn)[:, None]
mix = np.tanh(mix * 1.2) / np.tanh(1.2)
mix /= np.max(np.abs(mix)) + 1e-9
mix *= 0.89
with wave.open(f"{WORK}/music2.wav", "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((mix * 32767).astype("<i2").tobytes())
print(f"{WORK}/music2.wav", TOTAL)
