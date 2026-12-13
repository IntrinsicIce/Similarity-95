"""The short's soundtrack (/brag-slim): original music and effects written as
one piece on one grid (120 BPM, a beat = 0.5 s, C major), timed to the scenes
in tools/promo/short.html. Writes a 23 s stereo WAV.

    python3 tools/promo/short_audio.py brag-output/work/music.wav
"""
import sys
import wave

import numpy as np

SR = 44100
DUR = 23.0
BEAT = 0.5
N = int(SR * DUR)
L = np.zeros(N)
R = np.zeros(N)
rng = np.random.default_rng(95)


def note(n):  # midi -> Hz
    return 440.0 * 2 ** ((n - 69) / 12)


def env(n, a=0.005, d=0.2, s=0.0, r=0.05, hold=None):
    t = np.arange(n) / SR
    e = np.minimum(1, t / max(a, 1e-4))
    if hold is None:
        e *= np.exp(-np.maximum(0, t - a) / max(d, 1e-4)) * (1 - s) + s
    else:
        e *= np.where(t < hold, 1, np.exp(-(t - hold) / max(r, 1e-4)))
    return e


def add(t0, sig, gain=1.0, pan=0.0):
    i = int(t0 * SR)
    if i >= N or i + len(sig) <= 0:
        return
    sig = sig[: N - i] * gain
    L[i : i + len(sig)] += sig * (1 - max(0, pan))
    R[i : i + len(sig)] += sig * (1 + min(0, pan))


def tone(f, dur, wave_="sine", detune=0.0):
    t = np.arange(int(dur * SR)) / SR
    ph = 2 * np.pi * f * t
    if wave_ == "sine":
        s = np.sin(ph)
    elif wave_ == "saw":
        s = 2 * ((f * t) % 1) - 1
    elif wave_ == "square":
        s = np.sign(np.sin(ph))
    elif wave_ == "tri":
        s = 2 * np.abs(2 * ((f * t) % 1) - 1) - 1
    if detune:
        s = 0.5 * s + 0.5 * tone(f * (1 + detune), dur, wave_)
    return s


def lowpass(x, k):
    # one-pole low-pass, k in (0, 1): smaller = darker
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += k * (x[i] - acc)
        y[i] = acc
    return y


def noise(dur):
    return rng.uniform(-1, 1, int(dur * SR))


# ---------------------------------------------------------------- drums
def kick(t, g=0.9):
    n = int(0.35 * SR)
    tt = np.arange(n) / SR
    f = 50 + 110 * np.exp(-tt * 30)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 9)
    add(t, s, g)


def clap(t, g=0.35):
    s = lowpass(noise(0.18), 0.5) * env(int(0.18 * SR), 0.001, 0.05)
    add(t, s, g, -0.1)
    add(t + 0.012, s, g * 0.7, 0.1)


def hat(t, g=0.12, open_=False):
    s = noise(0.25 if open_ else 0.05)
    s = s - lowpass(s, 0.3)
    s *= env(len(s), 0.001, 0.08 if open_ else 0.015)
    add(t, s, g, 0.3)


def crash(t, g=0.35):
    s = noise(1.8)
    s = s - lowpass(s, 0.2)
    add(t, s * env(len(s), 0.002, 0.6), g)


def boom(t, g=0.9):
    n = int(1.2 * SR)
    tt = np.arange(n) / SR
    f = 38 + 80 * np.exp(-tt * 12)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 3)
    s += lowpass(noise(1.2), 0.08) * np.exp(-tt * 6) * 0.6
    add(t, s, g)


# ---------------------------------------------------------------- music
CHORDS = [(48, [60, 64, 67]), (45, [57, 60, 64]), (41, [57, 60, 65]), (43, [55, 59, 62])]  # C Am F G


def bar_chord(t):
    return CHORDS[int(t // 2) % 4]


def stab(t, notes, g=0.11, dur=0.18):
    for n in notes:
        s = tone(note(n), dur, "saw", 0.004)
        s = lowpass(s, 0.25) * env(len(s), 0.004, 0.09)
        add(t, s, g, 0.15 if n % 2 else -0.15)


def bass(t, n, g=0.32, dur=0.22):
    s = tone(note(n), dur, "square")
    s = lowpass(s, 0.06) * env(len(s), 0.004, 0.12)
    add(t, s, g)


def bell(t, n, g=0.16, dur=0.6):
    s = tone(note(n), dur) + 0.4 * tone(note(n) * 2.01, dur) + 0.15 * tone(note(n) * 3.98, dur)
    add(t, s * env(len(s), 0.002, 0.22), g, 0.2)


HOOK = [72, 76, 79, 76, 77, 76, 74, 72]  # a bell hook, one note per beat over 4 bars' pattern


def music(t0, t1, drums=True, stabs=True, hook=True, hats=True):
    b = int(round(t0 / BEAT))
    while b * BEAT < t1 - 1e-6:
        t = b * BEAT
        root, ch = bar_chord(t)
        if drums:
            kick(t)
            if b % 2 == 1:
                clap(t)
        if hats:
            hat(t + BEAT / 2)
            hat(t + BEAT / 4, 0.06)
            hat(t + 3 * BEAT / 4, 0.06)
        bass(t, root)
        bass(t + BEAT / 2, root + 12, 0.22)
        if stabs:
            stab(t + BEAT / 2, ch)
        if hook and b % 2 == 0:
            bell(t, HOOK[(b // 2) % len(HOOK)])
        b += 1


def riser(t0, t1, g=0.25):
    n = int((t1 - t0) * SR)
    tt = np.arange(n) / SR
    f = 300 * (8 ** (tt / (t1 - t0)))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.3 + (noise(t1 - t0) - lowpass(noise(t1 - t0), 0.1)) * 0.5
    add(t0, s * (tt / (t1 - t0)) ** 2, g)


def whoosh(t, g=0.22, dur=0.35, up=True):
    s = noise(dur)
    n = len(s)
    k = np.linspace(0.02, 0.4, n) if up else np.linspace(0.4, 0.02, n)
    y = np.empty(n)
    acc = 0.0
    for i in range(n):
        acc += k[i] * (s[i] - acc)
        y[i] = acc
    add(t, y * np.sin(np.linspace(0, np.pi, n)), g)


def blip(t, n, g=0.12, dur=0.06, w="tri"):
    s = tone(note(n), dur, w)
    add(t, s * env(len(s), 0.001, dur / 2.5), g, 0.1)


def chord_hit(t, notes, g=0.16, dur=1.2):
    for n in notes:
        s = tone(note(n), dur, "saw", 0.006)
        s = lowpass(s, 0.35) * env(len(s), 0.004, dur / 2.5)
        add(t, s, g)
        bell(t, n + 12, g * 0.8, dur)


def ding(t, notes, g=0.2):
    for i, n in enumerate(notes):
        bell(t + i * 0.09, n, g, 0.7)


def buzz(t, g=0.18):
    s = lowpass(tone(note(40), 0.32, "saw", 0.02), 0.12) * env(int(0.32 * SR), 0.004, hold=0.24, r=0.04)
    add(t, s, g)


# ---------------------------------------------------------------- the score
T_CLUES, T_HIT, T_GUESS, T_ROLL, T_OUTRO = 2.5, 9.0, 11.0, 16.0, 19.0
CLUE_LEN = 1.6
CLUES = [("STRIPES", "cold"), ("BUZZ", "warm"), ("STING", "hot"), ("HIVE", "gold")]

# 1 hook: hits on the slams, music in from the first beat
boom(0.1)
crash(0.1, 0.3)
boom(0.6, 0.7)
whoosh(0.95, 0.2)
blip(1.5, 79, 0.14)
blip(1.58, 84, 0.14)
music(0.0, 2.5, hook=False)

# 2 clues: the groove carries on (lighter), typing, sends, counting, landings
music(2.5, 8.5, stabs=False)
for i, (word, band) in enumerate(CLUES):
    c0 = T_CLUES + i * CLUE_LEN
    for j in range(len(word)):
        blip(c0 + (j / len(word)) * 0.42, 96, 0.05, 0.025, "square")
    whoosh(c0 + 0.5, 0.16, 0.25)
    steps = 10
    for k in range(steps):  # the count climbing
        blip(c0 + 0.6 + k * 0.06, 72 + k * (2 if band != "cold" else 1), 0.05, 0.03)
    land = c0 + 1.2
    if band == "cold":
        blip(land, 48, 0.25, 0.25, "sine")
    elif band == "warm":
        ding(land, [72, 76])
    elif band == "hot":
        ding(land, [72, 76, 79], 0.22)
    else:
        ding(land, [72, 76, 79, 84], 0.24)
riser(8.0, 9.0, 0.3)

# 3 HIT 95!: the drop
boom(T_HIT)
crash(T_HIT, 0.45)
chord_hit(T_HIT, [60, 64, 67, 72], 0.14, 1.6)
music(T_HIT, T_GUESS)

# 4 the guess: a tense pulse, the clock, two misses, the crack
music(T_GUESS, T_GUESS + 3.0, stabs=False, hook=False, hats=False)
whoosh(T_GUESS, 0.2)
t = T_GUESS + 0.4
step = 0.25
while t < T_GUESS + 3.0:
    blip(t, 88, 0.07, 0.03, "square")
    t += step
    step = max(0.12, step * 0.94)
buzz(T_GUESS + 1.4)
buzz(T_GUESS + 2.2)
crack = T_GUESS + 3.05
boom(crack, 0.8)
crash(crack, 0.4)
ding(crack, [72, 76, 79, 84, 88], 0.2)
music(crack - 0.05, T_ROLL)

# 5 the roll: reel ticks slowing down, then the landing fanfare
whoosh(T_ROLL, 0.2)
n = 12
for k in range(1, n + 1):
    v = 1 - (1 - k / n) ** (1 / 3)
    blip(T_ROLL + 0.2 + 1.3 * v, 76 + (k % 3) * 3, 0.12, 0.05)
music(T_ROLL, T_ROLL + 1.5, stabs=False, hook=False)
land = T_ROLL + 1.5
boom(land)
crash(land, 0.45)
chord_hit(land, [65, 69, 72, 77], 0.13, 1.4)
music(land, T_OUTRO)

# 6 outro: the name slams, the hook plays out, a final chord
whoosh(T_OUTRO, 0.2)
boom(T_OUTRO + 0.5)
crash(T_OUTRO + 0.5, 0.35)
music(T_OUTRO, 22.0)
chord_hit(22.0, [60, 64, 67, 72], 0.15, 1.0)
kick(22.0)

# ---------------------------------------------------------------- master
mix = np.stack([L, R], 1)
fade = np.ones(N)
fn = int(0.4 * SR)
fade[-fn:] = np.linspace(1, 0, fn)
mix *= fade[:, None]
mix = np.tanh(mix * 1.2) / np.tanh(1.2)  # soft clip
mix /= np.max(np.abs(mix)) + 1e-9
mix *= 0.89
out = sys.argv[1] if len(sys.argv) > 1 else "brag-output/work/music.wav"
with wave.open(out, "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((mix * 32767).astype("<i2").tobytes())
print(out)
