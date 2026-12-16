"""SFX for one "In this town..." reel (48 kHz stereo): python audio.py <slug>.
Reads output/town/<slug>/work/cues.json (written by render.js from the story's cues(T), so sound and picture share
one timeline): each cue is [t, name, gain=1, pan=0, arg]. Writes output/town/<slug>/work/sfx.wav. All sounds synthesized here."""
import json, sys, wave
import numpy as np
from scipy.signal import lfilter

SLUG = sys.argv[1]; OUT = f"output/town/{SLUG}/work"
SR = 48000
d = json.load(open(f"{OUT}/tl.json")); CUES = json.load(open(f"{OUT}/cues.json"))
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
    a = np.exp(-2 * np.pi * fc / SR); return lfilter([1 - a], [1, -a], x)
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


def coin():
    return ding(1568, 0.5) * 0.7 + np.concatenate([np.zeros(int(0.07 * SR)), ding(2093, 0.5)])[: int(0.5 * SR)] * 0.8
def bell(f=660):  # doorbell / school bell: two notes
    a = ding(f * 1.26, 0.9); b = ding(f, 1.1); s = np.zeros(int(1.5 * SR)); s[: len(a)] += a; i = int(0.35 * SR); s[i:i + len(b)] += b[: len(s) - i]; return s
def ring(dur=1.2, f=1400):  # phone / alarm ring
    n = int(dur * SR); t = np.arange(n) / SR
    return np.sign(np.sin(2 * np.pi * f * t)) * (np.sin(2 * np.pi * 20 * t) > 0) * (((t * 2.5) % 1) < 0.6) * 0.35
def splash():
    s = noise(0.9, 2500, 0.3) * 1.4; th = thump(0.25, 80) * 0.5; s[: len(th)] += th; return s
def crunch():
    s = np.zeros(int(0.5 * SR))
    for k in range(3): g = noise(0.08, 3000, 0.03); i = int(k * 0.16 * SR); s[i:i + len(g)] += g
    return s
def honk():
    return lowpass(tone(330, 0.35, "square") + tone(415, 0.35, "square"), 1800) * env(int(0.35 * SR), 0.01, 0.6) * 0.5
def bark():
    n = int(0.18 * SR); t = np.arange(n) / SR
    return lowpass(tone(420 * np.exp(-t * 4), 0.18, "saw"), 1500) * np.sin(np.pi * t / 0.18) * 1.2
def snore(dur=1.6):
    n = int(dur * SR); t = np.arange(n) / SR
    return lowpass(rs.randn(n) * (0.5 + 0.5 * np.sin(2 * np.pi * 25 * t)), 500) * np.sin(np.pi * t / dur) ** 2 * 1.4
def zap():
    n = int(0.4 * SR); t = np.arange(n) / SR
    return tone(1800 * np.exp(-t * 6) + 200, 0.4, "saw") * np.exp(-t / 0.12) * 0.5
def laugh(f0=170, n=6, rate=6.2):  # cartoon "ha-ha-ha": voiced pulses through two vowel formants
    dur = n / rate + 0.25; N = int(dur * SR); t = np.arange(N) / SR
    f = f0 * (1 + 0.08 * np.sin(2 * np.pi * 0.7 * t)) * np.exp(-t * 0.25)
    ph = 2 * np.pi * np.cumsum(f) / SR; src = sum(np.sin(k * ph) / k for k in range(1, 18)) + 0.25 * rs.randn(N)
    from scipy.signal import lfilter
    def bp(x, fc, q):
        w = 2 * np.pi * fc / SR; al = np.sin(w) / (2 * q); b = [al, 0, -al]; a = [1 + al, -2 * np.cos(w), 1 - al]; return lfilter(b, a, x)
    y = bp(src, 750, 4) + 0.7 * bp(src, 1250, 5) + 0.3 * bp(src, 2600, 6)
    gate = np.zeros(N)
    for i in range(n):
        a0 = i / rate; k = (t - a0) / (0.6 / rate); m = (k > 0) & (k < 1); gate[m] = np.maximum(gate[m], np.sin(np.pi * k[m]) ** 0.7 * (1 - 0.06 * i))
    y = y * gate; return y / (np.abs(y).max() + 1e-9) * 0.8
def stone():  # petrify: gritty crackle + low grind
    n = int(0.7 * SR); t = np.arange(n) / SR; x = rs.randn(n) * (rs.rand(n) < 0.08) * 1.6
    g = lowpass(rs.randn(n), 300) * 2.5
    return (x + g) * np.exp(-t / 0.25) * 0.6
def wobble(dur=0.8):
    n = int(dur * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(500 + 300 * np.sin(2 * np.pi * 7 * t)) / SR) * np.sin(np.pi * t / dur) * 0.6
def sad():  # trombone wah-wah-wahhh
    s = np.zeros(int(2.2 * SR))
    for k, (f, dd) in enumerate([(311, 0.42), (293.7, 0.42), (277.2, 0.42), (261.6, 1.0)]):
        n = int(dd * SR); tt = np.arange(n) / SR; fv = f * (1 + 0.012 * np.sin(2 * np.pi * 5 * tt)) * (1 - (0.03 * tt / dd if k == 3 else 0))
        g = lowpass(tone(fv, dd, "saw"), 1100) * env(n, 0.03, 0.8) * np.minimum(1, (n - np.arange(n)) / (0.05 * SR)); i = int(k * 0.45 * SR); s[i:i + n] += g[: len(s) - i]
    return s * 0.7


# real recordings (CC0, BigSoundBank) from the Shorts-creation repo: [t, "file", gain, pan, {"f": name, "ss": 0, "dur": 1, "rate": 1, "fi": 0.005, "fo": 0.05}]
import os, subprocess
BSB = os.environ.get("BSB", "/home/user/shorts-creation/assets/sounds/bsb")
_fc = {}
def sample(o):
    key = json.dumps(o, sort_keys=True)
    if key in _fc: return _fc[key]
    rate = o.get("rate", 1.0); af = f"asetrate=48000*{rate},aresample=48000" if rate != 1 else "anull"
    cmd = ["ffmpeg", "-nostdin", "-v", "error", "-ss", str(o.get("ss", 0)), "-t", str(o.get("dur", 1.0) * rate), "-i", f"{BSB}/{o['f']}.mp3", "-af", af, "-ac", "1", "-ar", "48000", "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, np.float32).astype(np.float64)
    n = len(x); fi = int(o.get("fi", 0.005) * SR); fo = int(o.get("fo", 0.05) * SR)
    if fi: x[:fi] *= np.linspace(0, 1, min(fi, n))
    if fo and n > fo: x[-fo:] *= np.linspace(1, 0, fo)
    pk = np.abs(x).max() or 1; x = x / pk * 0.8  # every sample at the same peak; cue gain sets the level
    _fc[key] = x; return x

LIB = dict(laugh=lambda a: laugh(*(a or [170, 6, 6.2])), stone=lambda a: stone(), whoosh=lambda a: whoosh(0.3), whoosh_big=lambda a: whoosh(0.5), whoosh_down=lambda a: whoosh(0.35, False), pop=lambda a: pop(0.1, a or 700),
    thump=lambda a: thump(0.22, a or 120), boom=lambda a: thump(0.4, 70), buzz=lambda a: buzz(), ding=lambda a: ding(a or 880, 0.8), tick=lambda a: tick(a or 2400),
    scratch=lambda a: scratch(), growl=lambda a: growl(), sparkle=lambda a: sparkle(a or 1200), chirp=lambda a: chirp(), clap=lambda a: clap(), boing=lambda a: boing(0.6),
    gasp=lambda a: gasp(), crash=lambda a: noise(1.4, 9000, 0.5), hiss=lambda a: noise(0.35, 6000, 0.12), crunch=lambda a: crunch(), coin=lambda a: coin(),
    bell=lambda a: bell(a or 660), ring=lambda a: ring(a or 1.2), splash=lambda a: splash(), honk=lambda a: honk(), bark=lambda a: bark(), snore=lambda a: snore(),
    zap=lambda a: zap(), wobble=lambda a: wobble(), sad=lambda a: sad(), rattle=lambda a: noise(0.05, 2500, 0.012),
    chime=lambda a: chime(a or [523.25, 659.25, 783.99], 1.2), win=lambda a: chime([523.25, 659.25, 783.99, 1046.5], 2.0), minor=lambda a: chime([440, 523.25, 659.25], 1.4))
for c in CUES:
    t0, name = c[0], c[1]; g = c[2] if len(c) > 2 else 1.0; pan = c[3] if len(c) > 3 else 0.0; arg = c[4] if len(c) > 4 else None
    if name == "birds":  # [t0, "birds", gain, pan, t1]
        t = t0 + 0.3
        while t < arg - 0.2: add(t, chirp(), 0.06 * g, rs.uniform(-0.8, 0.8)); add(t + 0.12, chirp(), 0.05 * g, rs.uniform(-0.8, 0.8)); t += rs.uniform(0.6, 1.4)
    elif name == "applause":  # [t0, "applause", gain, pan, t1]
        t = t0
        while t < arg: add(t, clap(), rs.uniform(0.15, 0.3) * g, rs.uniform(-0.9, 0.9)); t += rs.uniform(0.02, 0.05)
    elif name == "drumroll":  # builds to arg
        t, k = t0, 0
        while t < arg - 0.02: gg = 0.12 + 0.35 * (t - t0) / max(0.1, arg - t0); add(t, noise(0.05, 5000, 0.02) * 0.6 + thump(0.05, 200) * 0.4, gg * g, (-0.2, 0.2)[k % 2]); t += 0.045; k += 1
    elif name == "ticks":  # clock ticks every 0.5 s until arg
        t = t0
        while t < arg: add(t, tick(1800), 0.25 * g); t += 0.5
    elif name == "rain":  # steady rain until arg
        n = int((arg - t0) * SR); x = lowpass(rs.randn(n), 5000) - lowpass(rs.randn(n), 400) * 0.3; k = np.arange(n) / SR
        add(t0, x * np.minimum(1, k / 0.6) * np.minimum(1, (arg - t0 - k) / 0.5) * 0.5, g)
    elif name == "file": add(t0, sample(arg), g, pan)
    elif name == "duck": pass  # music drop window, read by mix.sh
    elif name == "hum": add(t0, hum(t0, arg), 0.35 * g)
    elif name == "rise": add(t0, rise(t0, arg), 0.25 * g)
    else: add(t0, LIB[name](arg), g, pan)

st2 = np.stack([mixL, mixR], 1)
peak = np.abs(st2).max(); st2 *= 0.89 / peak if peak > 0.89 else 1
w = wave.open(f"{OUT}/sfx.wav", "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((st2 * 32767).astype(np.int16).tobytes()); w.close()
print("sfx", round(N / SR, 2), "s;", len(CUES), "cues; peak", round(peak, 2))
