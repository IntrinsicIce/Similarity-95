"""SFX for the 'In this town' reel (48 kHz stereo), timed from output/work/town.json
with the same cue formulas as tools/promo/town.html. Writes output/work/sfx.wav."""
import json, sys, wave
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "output/work"
SR = 48000
d = json.load(open(f"{OUT}/town.json"))
B = {b["i"]: b for b in d["beats"]}
wd = lambda b, i: B[b]["words"][i]
T = dict(
    s2=B[2]["start"] - 0.12, whip=B[3]["start"] - 0.06, s3=B[4]["start"] - 0.12, s4=B[5]["start"] - 0.15,
    s5=B[6]["start"] - 0.6, a1=B[6]["start"] - 0.05, a2=B[7]["start"] - 0.05, a3=B[8]["start"] - 0.05,
    slam=B[10]["start"] - 0.1, town2=wd(10, 3)["s"] - 0.08, s7=B[11]["start"] - 0.25,
    fail94=wd(2, 5)["s"], fail96=wd(3, 6)["s"], c9=B[9]["start"],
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

# cuts and stamps
add(T["s2"] - 0.08, whoosh(0.25), 0.35)
add(T["fail94"], buzz(), 0.55); add(T["fail94"], thump(), 0.6)
add(T["whip"] - 0.12, whoosh(0.26, False), 0.45, 0.3)
add(T["fail96"], buzz(0.38, 92), 0.55); add(T["fail96"], thump(), 0.6)
add(T["s3"] - 0.1, whoosh(0.35), 0.35); add(wd(4, 8)["s"] + 0.05, chime([1318.5, 1975.5], 0.8), 0.22)
add(T["s4"] - 0.1, whoosh(0.4), 0.35, -0.2)
# beats 6-10: the meter
add(T["s5"] - 0.1, whoosh(0.3), 0.3)
add(T["a1"], thump(), 0.85); add(T["a1"] + 0.02, buzz(), 0.5)
add(T["a2"], thump(0.2, 100), 0.85); add(T["a2"] + 0.45, thump(0.16, 70), 0.6); add(T["a2"] + 0.9, thump(0.16, 70), 0.45)  # heartbeat
add(T["a3"], thump(), 0.85); add(T["a3"] + 0.02, buzz(0.4, 104), 0.55)
add(T["c9"], hum(T["c9"], T["slam"]), 0.32)
add(T["slam"], thump(0.3, 160), 1.0)
for i, dt in enumerate([0.05, 0.09, 0.14, 0.2, 0.27]): add(T["slam"] + dt, pop(0.1, 900 + 180 * i), 0.35, (-0.6, 0.5, -0.2, 0.7, 0.1)[i])
add(T["slam"] + 0.05, chime([523.25, 659.25, 783.99, 1046.5], 2.2), 0.6)
add(T["town2"], pop(0.12, 1200), 0.4); add(T["town2"], chime([1046.5, 1318.5, 1568.0], 1.2), 0.25)
add(T["s7"], whoosh(0.45), 0.35)
for i in range(3): add(T["s7"] + 0.2 + i * 0.25, pop(0.1, 700 + 250 * i), 0.4)

st = np.stack([mixL, mixR], 1)
peak = np.abs(st).max(); st *= 0.89 / peak if peak > 0.89 else 1
w = wave.open(f"{OUT}/sfx.wav", "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((st * 32767).astype(np.int16).tobytes()); w.close()
print("sfx", round(N / SR, 2), "s; peak before scale", round(peak, 2)); print({k: round(v, 2) for k, v in T.items()})
