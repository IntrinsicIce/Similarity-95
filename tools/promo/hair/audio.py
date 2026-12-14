"""SFX for the "In this town, every lie changes your hair colour" reel (48 kHz stereo), timed from
output/hair/work/hair.json with the same cue formulas as tools/promo/hair/scene.html. Writes output/hair/work/sfx.wav."""
import json, sys, wave
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "output/hair/work"
SR = 48000
d = json.load(open(f"{OUT}/hair.json"))
B = {b["i"]: b for b in d["beats"]}
wd = lambda b, i: B[b]["words"][i]["s"]
st = lambda i, dd: B[i]["start"] - dd
T = dict(pinkS=st(2, 0.15), pink=wd(2, 5), greenS=st(3, 0.15), green=wd(3, 5), crowdS=st(4, 0.15), meS=st(5, 0.18), me=wd(5, 1), brown5=wd(5, 6),
    kit=st(6, 0.2), momAsk=wd(6, 2), wasnt=wd(6, 9), still1S=st(7, 0.12), still1=wd(7, 0), school=st(8, 0.2), teacher=wd(8, 2), home=wd(8, 8), still2S=st(9, 0.1), still2=wd(9, 0),
    strut=st(10, 0.18), honest=wd(10, 6), fair=st(11, 0.2), medal=wd(11, 10), q=st(12, 0.15), have=wd(12, 5), neverS=st(13, 0.12), never=wd(13, 2),
    hatS=st(14, 0.12), took=wd(14, 3), hat=wd(14, 6), rev=st(15, 0.1), brownRev=wd(15, 3), whisperS=st(16, 0.15), whisper=wd(16, 4), mix=wd(16, 6), together=wd(16, 9), get=wd(16, 13),
    brownS=st(17, 0.08), brownBig=wd(17, 0), kit2=st(18, 0.18), cookie=wd(18, 6), out=st(19, 0.2))
T["rev2"] = T["brownRev"] + 0.55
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


def noise(dur, fc, decay):
    n = int(dur * SR); t = np.arange(n) / SR
    return lowpass(rs.randn(n), fc) * np.exp(-t / decay) * np.minimum(1, t / 0.002)
def sparkle(f0=1200):  # magic hair poof: a quick rising glitter run
    s = np.zeros(int(0.9 * SR))
    for k, m in enumerate([1, 1.26, 1.5, 2, 2.52, 3]):
        g = ding(f0 * m, 0.5); i = int(k * 0.045 * SR); s[i:i + len(g)] += g[: len(s) - i] * (0.8 - k * 0.08)
    return s
def chirp():
    n = int(0.09 * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(2600 + 1800 * t / 0.09) / SR) * np.sin(np.pi * t / 0.09)
def clap():
    return noise(0.06, 3500, 0.015)
def boing(dur=0.6):
    n = int(dur * SR); t = np.arange(n) / SR
    f = 160 + 120 * np.exp(-t * 6) * np.cos(2 * np.pi * 9 * t)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.25)
def gasp(dur=0.55):
    n = int(dur * SR); t = np.arange(n) / SR; x = rs.randn(n)
    fc = 500 + 2200 * (t / dur); y = np.zeros(n); p = 0.0
    for k in range(n): a = np.exp(-2 * np.pi * fc[k] / SR); p = (1 - a) * x[k] + a * p; y[k] = p
    return y * np.sin(np.pi * t / dur) ** 1.5 * 2.5

# cuts
for c in ["pinkS", "greenS", "meS", "kit", "school", "strut", "fair", "rev2", "kit2"]: add(T[c] - 0.12, whoosh(0.3), 0.3)
add(T["out"] - 0.1, whoosh(0.45), 0.35)
# birdsong on the street and at school
for t0, t1 in [(0, T["kit"]), (T["school"], T["strut"] + 2.0), (T["out"], d["total"])]:
    t = t0 + 0.3
    while t < t1 - 0.2:
        add(t, chirp(), 0.06, rs.uniform(-0.8, 0.8)); add(t + 0.12, chirp(), 0.05, rs.uniform(-0.8, 0.8)); t += rs.uniform(0.6, 1.4)
# the lies: pop as the bubble lands, then the hair poof
for b, h in [("pinkS", "pink"), ("greenS", "green")]:
    add(T[b] + 0.2, pop(0.1, 700), 0.3)
    add(T[h] - 0.02, whoosh(0.25, True), 0.25); add(T[h], sparkle(1200 if h == "pink" else 900), 0.35); add(T[h] + 0.08, thump(0.2, 140), 0.55)
for i in range(8): add(T["crowdS"] + 0.2 + i * 0.2, pop(0.09, 600 + 80 * i), 0.18, (-0.6, 0.6)[i % 2])
add(T["brown5"], ding(880, 0.6), 0.25); add(T["brown5"] + 0.12, ding(1318.5, 0.7), 0.2)
# kitchen: the jar rattle, the denial, still brown
for k in range(6): add(T["momAsk"] + k * 0.08, noise(0.05, 2500, 0.012), 0.25, (-0.3, 0.3)[k % 2])
add(T["wasnt"], pop(0.12, 820), 0.35)
for h in ["still1", "still2"]: add(T[h], chime([523.25, 659.25, 783.99], 1.0), 0.3); add(T[h], thump(0.2, 120), 0.45)
# school
add(T["teacher"] - 0.1, pop(0.12, 640), 0.3); add(T["home"], pop(0.12, 820), 0.35)
# strut: applause
t = T["strut"]
while t < T["fair"] - 0.1: add(t, clap(), rs.uniform(0.15, 0.3), rs.uniform(-0.9, 0.9)); t += rs.uniform(0.02, 0.05)
add(T["honest"], chime([659.25, 830.6, 987.8], 1.2), 0.35)
# fair: medal, applause and confetti
add(T["medal"], thump(0.3, 160), 0.8); add(T["medal"], chime([523.25, 659.25, 783.99, 1046.5], 2.0), 0.5)
t = T["medal"] + 0.1
while t < T["q"]: add(t, clap(), rs.uniform(0.12, 0.25), rs.uniform(-0.9, 0.9)); t += rs.uniform(0.02, 0.05)
for i in range(5): add(T["medal"] + 0.1 + i * 0.07, pop(0.08, 900 + 150 * i), 0.2, (-0.6, 0.6)[i % 2])
add(T["have"] - 0.1, pop(0.12, 600), 0.3); add(T["never"], thump(0.25, 110), 0.6)
# the drumroll as the hat comes off, a crash on the reveal, then the crowd gasps
t, k = T["took"] - 0.3, 0
while t < T["brownRev"] - 0.02:
    g = 0.12 + 0.35 * (t - T["took"] + 0.3) / (T["brownRev"] - T["took"] + 0.3)
    add(t, noise(0.05, 5000, 0.02) * 0.6 + thump(0.05, 200) * 0.4, g, (-0.2, 0.2)[k % 2]); t += 0.045; k += 1
add(T["brownRev"], noise(1.4, 9000, 0.5), 0.45); add(T["brownRev"], thump(0.35, 90), 0.9)
add(T["rev2"], gasp(), 0.4, -0.3); add(T["rev2"] + 0.05, gasp(0.5), 0.35, 0.3)
# the whisper and the colour mix
add(T["whisper"], noise(0.35, 6000, 0.12), 0.18)
for i in range(8): add(T["mix"] + i * 0.07, pop(0.1, 500 + 110 * i), 0.3, (-0.5, 0.5)[i % 2])
add(T["together"], whoosh(0.8, True), 0.3)
add(T["get"], pop(0.15, 500), 0.4)
add(T["brownBig"], thump(0.35, 90), 1.0); add(T["brownBig"] + 0.05, boing(0.7), 0.45); add(T["brownBig"], noise(0.6, 3000, 0.2), 0.25)
# meanwhile, the cookie: three crunches
for k in range(3): add(T["cookie"] + k * 0.16, noise(0.08, 3000, 0.03), 0.5, 0.2)
# outro pops
for i in range(3): add(T["out"] + 0.25 + i * 0.25, pop(0.1, 700 + 250 * i), 0.4)

st2 = np.stack([mixL, mixR], 1)
peak = np.abs(st2).max(); st2 *= 0.89 / peak if peak > 0.89 else 1
w = wave.open(f"{OUT}/sfx.wav", "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((st2 * 32767).astype(np.int16).tobytes()); w.close()
print("sfx", round(N / SR, 2), "s; peak", round(peak, 2))
