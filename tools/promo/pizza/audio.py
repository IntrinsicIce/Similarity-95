"""SFX for the "Don't Say Pizza" short (48 kHz stereo), timed from output/pizza/work/pizza.json with the
same cue formulas as tools/promo/pizza/scene.html. Writes output/pizza/work/sfx.wav."""
import json, sys, wave
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "output/pizza/work"
SR = 48000
d = json.load(open(f"{OUT}/pizza.json"))
B = {b["i"]: b for b in d["beats"]}
wd = lambda b, i: B[b]["words"][i]
T = dict(
    s2=B[2]["start"] - 0.18, s3=B[3]["start"] - 0.22, oven=wd(3, 0)["s"], ovenLand=wd(3, 1)["s"] - 0.14, pie=wd(4, 0)["s"], pieLand=wd(4, 1)["s"] - 0.14,
    s4=B[5]["start"] - 0.22, cheese=wd(5, 0)["s"], cheeseLand=wd(5, 1)["s"] - 0.14, locked=wd(5, 4)["s"] - 0.04,
    s5=B[6]["start"] - 0.18, mouse=wd(7, 2)["s"] - 0.05, burger=wd(7, 4)["s"] - 0.05, because=wd(7, 5)["s"] - 0.05,
    s6=B[8]["start"] - 0.25, defended=wd(8, 0)["s"] - 0.05, s7=B[9]["start"] - 0.25, pizzaArr=wd(9, 2)["s"], s8=B[10]["start"] - 0.35,
    starving=wd(1, 9)["s"],
)
N = int((d["total"] + 0.5) * SR)
mixL = np.zeros(N); mixR = np.zeros(N)
rs = np.random.RandomState(95)

def env(n, a, r):
    t = np.arange(n) / SR
    return np.minimum(1, t / max(a, 1e-4)) * np.exp(-t / r)
def add(t0, sig, gain=1.0, pan=0.0):
    i = int(t0 * SR); sig = sig[: max(0, N - i)]
    l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
    mixL[i:i + len(sig)] += sig * gain * l * 1.414; mixR[i:i + len(sig)] += sig * gain * r * 1.414
def lowpass(x, fc):
    a = np.exp(-2 * np.pi * fc / SR); y = np.zeros_like(x); p = 0.0
    for k in range(len(x)): p = (1 - a) * x[k] + a * p; y[k] = p
    return y
def tone(f, dur, kind="sine"):
    t = np.arange(int(dur * SR)) / SR; ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / SR if np.ndim(f) else 2 * np.pi * f * t
    if kind == "sine": return np.sin(ph)
    if kind == "saw": return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if kind == "square": return np.sign(np.sin(ph))
def thump(dur=0.18, f0=120):  # soft percussive click + thump
    n = int(dur * SR); t = np.arange(n) / SR
    body = np.sin(2 * np.pi * np.cumsum(f0 * np.exp(-t * 18) + 45) / SR) * np.exp(-t / 0.07)
    click = lowpass(rs.randn(n), 4000) * np.exp(-t / 0.006)
    return 0.8 * body + 0.5 * click
def buzz(dur=0.34, f=98):  # dull fail buzz
    n = int(dur * SR); s = lowpass(tone(f, dur, "square") + 0.5 * tone(f * 1.01, dur, "saw"), 900)
    return s * env(n, 0.005, 0.5) * np.minimum(1, (n - np.arange(n)) / (0.05 * SR))
def whoosh(dur=0.32, up=True):
    n = int(dur * SR); x = rs.randn(n); t = np.arange(n) / dur / SR
    shape = np.sin(np.pi * t) ** 2
    fc = 600 + 3500 * (t if up else 1 - t)
    y = np.zeros(n); p = 0.0
    for k in range(n): a = np.exp(-2 * np.pi * fc[k] / SR); p = (1 - a) * x[k] + a * p; y[k] = p
    return y * shape * 2.2
def pop(dur=0.12, f0=900):
    n = int(dur * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(f0 * np.exp(-t * 30) + 200) / SR) * np.exp(-t / 0.03)
def chime(freqs, dur=1.6):
    n = int(dur * SR); t = np.arange(n) / SR; s = np.zeros(n)
    for i, f in enumerate(freqs):
        s += (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t / 0.2) + 0.15 * np.sin(2 * np.pi * 3.01 * f * t) * np.exp(-t / 0.1)) * np.exp(-t / (0.9 - i * 0.1))
    return s / len(freqs) * env(n, 0.003, 10)
def hum(t0, t1):  # rising tension synth for the final try
    dur = t1 - t0; n = int(dur * SR); k = np.arange(n) / n
    f = 55 * 2 ** (k * 1.0)  # an octave up
    s = sum(tone(f * m, dur, "saw") * w for m, w in [(1, 0.6), (1.005, 0.5), (2.003, 0.25)])
    s = lowpass(s, 1200) * (0.15 + 0.85 * k ** 1.5)
    trem = 1 + 0.25 * np.sin(2 * np.pi * (4 + 10 * k) * np.arange(n) / SR)
    return s * trem * np.minimum(1, (n - np.arange(n)) / (0.02 * SR))

def ding(f, dur=0.9):
    n = int(dur * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t / 0.15)) * np.exp(-t / 0.35) * env(n, 0.002, 10)
def tick(f=2400):
    n = int(0.03 * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * f * t) * np.exp(-t / 0.006)
def scratch(dur=0.45):
    n = int(dur * SR); t = np.arange(n) / SR; x = rs.randn(n)
    f = 900 + 700 * np.sin(2 * np.pi * 3.2 * t)
    y = np.zeros(n); p = 0.0
    for k in range(n): a = np.exp(-2 * np.pi * f[k] / SR); p = (1 - a) * x[k] + a * p; y[k] = p
    return y * 3.0 * np.minimum(1, t / 0.01) * np.exp(-t / 0.25)
def growl(dur=0.9):
    n = int(dur * SR); t = np.arange(n) / SR
    f = 70 + 25 * np.sin(2 * np.pi * 5.5 * t)
    s = lowpass(tone(f, dur, "saw"), 260) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t))
    return s * np.sin(np.pi * t / dur) ** 2 * 2.2
def rise(t0, t1, f0=300, f1=1200):
    dur = t1 - t0; n = int(dur * SR); k = np.arange(n) / n
    s = tone(f0 * (f1 / f0) ** k, dur, "sine") * (0.2 + 0.8 * k)
    return s * np.minimum(1, (n - np.arange(n)) / (0.01 * SR))

# kitchen
add(T["starving"] + 0.1, growl(), 0.55)
# cuts
for c in ["s2", "s4", "s5", "s7"]: add(T[c] - 0.12, whoosh(0.3), 0.32)
add(T["s8"] - 0.1, whoosh(0.45), 0.35)
# the Core scoring each clue: ticks + a rising tone while it spins, a thump as the score lands
for c, land, big in [("oven", "ovenLand", False), ("pie", "pieLand", False), ("cheese", "cheeseLand", True)]:
    t0, t1 = T[c], T[land]
    k = 0
    while t0 + k * 0.065 < t1 - 0.02:
        add(t0 + k * 0.065, tick(1800 + 90 * k), 0.18, (-0.3, 0.3)[k % 2]); k += 1
    add(t0, rise(t0, t1), 0.12)
    add(t1, thump(0.25, 150 if big else 120), 0.9)
    if big: add(t1, chime([523.25, 659.25, 783.99, 1046.5], 2.0), 0.55)
    else: add(t1 + 0.02, chime([659.25, 830.6], 0.7), 0.22)
for i, dt in enumerate([0.0, 0.07, 0.14, 0.22]): add(T["locked"] + dt, pop(0.1, 800 + 200 * i), 0.3, (-0.5, 0.5, -0.2, 0.3)[i])
# 30 seconds to guess: timer ticks, two wrong buzzers
t = T["s5"] + 0.1
while t < T["s6"] - 0.2: add(t, tick(1500), 0.12); t += 0.19
add(T["mouse"], pop(0.12, 700), 0.35); add(T["mouse"] + 0.4, buzz(0.32, 98), 0.55)
add(T["burger"], pop(0.12, 760), 0.35); add(T["burger"] + 0.4, buzz(0.36, 92), 0.55)
add(T["because"], ding(1318.5, 0.5), 0.2)
# defended
add(T["defended"], thump(0.3, 160), 0.9); add(T["defended"], chime([392.0, 493.9, 587.3, 784.0], 2.0), 0.55)
# porch: doorbell, then the record scratch as everyone turns
add(T["s7"] + 0.05, ding(659.25), 0.45); add(T["s7"] + 0.45, ding(523.25, 1.1), 0.45)
add(T["pizzaArr"] + 0.1, scratch(), 0.45)
# outro pops
for i in range(3): add(T["s8"] + 0.15 + i * 0.25, pop(0.1, 700 + 250 * i), 0.4)

st = np.stack([mixL, mixR], 1)
peak = np.abs(st).max(); st *= 0.89 / peak if peak > 0.89 else 1
w = wave.open(f"{OUT}/sfx.wav", "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((st * 32767).astype(np.int16).tobytes()); w.close()
print("sfx", round(N / SR, 2), "s; peak", round(peak, 2)); print({k: round(v, 2) for k, v in T.items()})
