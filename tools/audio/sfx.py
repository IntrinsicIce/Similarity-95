"""Synthesizes Hit 95!'s own sound effects (no samples; every sound is made
for this game), bright and toy-like to suit Showtime (build prompt 14).
    python3 tools/audio/sfx.py [build/audio]
Writes <name>.ogg (mono 44.1 kHz, peak -1 dB); tools/audio/upload.py uploads
the changed ones into src/shared/SoundIds.luau. Synth helpers from Delivery
Chaos's sfx.py (code only).
  key        a soft typing tick
  whoosh     the clue flying into the Core
  spinup     the Core spinning up (0.6 s, rising)
  score      a bell for the score (played higher the higher the score)
  jackpot    the 95% jackpot: a bright run, a shimmer and a bass hit
  soclose    the SO CLOSE sting (90-94.9%)
  corepick   the Core's pick: a deep thrum into a digital chime
  lockin     a guesser locking in
  drumroll   the drumroll before the reveal (loops)
  flip       a card flipping over
  correct    a right answer: a sparkling major chord
  wrong      a soft buzz
  stage      a new stage: a swish into a chord
  round2     the Round 2 banner: a rising double hit
  fanfare    the results fanfare
  envelope   an envelope opening: a paper rustle and a pop
  lots       the lots drum rattling
  lift       the lift's hum (loops)
  click      a UI tap
  pop        a panel popping open"""
import os, subprocess, sys, wave
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "build/audio"
SR = 44100
rng = np.random.default_rng(95)


def t_of(seconds):
    return np.arange(int(SR * seconds)) / SR


def env(t, attack, decay, hold=0.0):
    e = np.where(t < attack, t / max(attack, 1e-6), np.exp(-np.maximum(t - attack - hold, 0) / decay))
    return e


def tone(freq, t, kind="sine"):
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(freq, t.shape)) / SR
    if kind == "square":
        return np.sign(np.sin(ph)) * 0.6
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if kind == "tri":
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    return np.sin(ph)


def lowpass(x, k):
    # k may change over time (an array as long as x): a sweeping filter
    y = np.empty_like(x)
    ks = np.broadcast_to(np.asarray(k, dtype=float), x.shape)
    acc = 0.0
    for i, v in enumerate(x):
        acc += ks[i] * (v - acc)
        y[i] = acc
    return y


def highpass(x, k):
    return x - lowpass(x, k)


def noise(n):
    return rng.standard_normal(n)


def write(name, out, peak=-1.0):
    out = np.asarray(out, dtype=float)
    out = out / (np.max(np.abs(out)) + 1e-9) * (10 ** (peak / 20))
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((out * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "6",
                    os.path.join(OUT, name + ".ogg")], check=True)
    print("wrote", name)


def loop_fade(x, fade=0.05):
    # crossfade the end into the start so it loops without a click
    n = int(SR * fade)
    head, tail = x[:n].copy(), x[-n:].copy()
    w = np.linspace(0, 1, n)
    x = x[: -n].copy()
    x[:n] = head * w + tail * (1 - w)
    return x




def chord(freqs, t, kind="sine"):
    return sum(tone(f, t, kind) for f in freqs) / len(freqs)


def bell(freq, t, decay=0.6):
    # a bright struck bell: a fundamental, a fifth-ish partial and a high shimmer
    x = tone(freq, t) + 0.5 * tone(freq * 2.76, t) * env(t, 0.001, decay * 0.4) + 0.25 * tone(freq * 5.4, t) * env(t, 0.001, decay * 0.15)
    return x * env(t, 0.002, decay)


def key():
    t = t_of(0.06)
    x = highpass(noise(len(t)), 0.3) * env(t, 0.0005, 0.008) + 0.4 * tone(2400, t) * env(t, 0.0005, 0.01)
    return x


def whoosh():
    t = t_of(0.55)
    k = 0.02 + 0.25 * (t / t[-1])  # the filter opens as it flies
    x = lowpass(noise(len(t)), k) * np.sin(np.pi * t / t[-1]) ** 1.5
    return x + 0.15 * tone(300 + 900 * (t / t[-1]) ** 2, t, "tri") * np.sin(np.pi * t / t[-1])


def spinup():
    t = t_of(0.62)
    f = 120 * (2 ** (2.4 * (t / t[-1]) ** 1.6))  # up about 2.4 octaves
    whir = tone(f, t, "saw") * 0.4 + tone(f * 1.5, t, "tri") * 0.3
    flutter = 1 + 0.35 * np.sin(2 * np.pi * (8 + 30 * t / t[-1]) * t)
    x = lowpass(whir * flutter, 0.12 + 0.3 * t / t[-1]) * (0.3 + 0.7 * t / t[-1])
    return x + lowpass(noise(len(t)), 0.06) * 0.15 * (t / t[-1])


def score():
    t = t_of(1.1)
    return bell(660, t, 0.55)


def jackpot():
    t = t_of(1.9)
    x = np.zeros_like(t)
    notes = [523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0]  # C E G C E G up
    for i, f in enumerate(notes):
        start = int(i * 0.055 * SR)
        tt = t_of(1.9 - i * 0.055)
        x[start:start + len(tt)] += bell(f, tt, 0.7) * 0.6
    shimmer = highpass(noise(len(t)), 0.5) * env(t, 0.25, 0.6) * 0.18 * (1 + np.sin(2 * np.pi * 14 * t))
    bass = tone(65.4 * (1 + 0.5 * np.exp(-t * 30)), t) * env(t, 0.003, 0.35) * 1.2
    return x + shimmer + bass


def soclose():
    t = t_of(0.9)
    a = tone(440, t, "tri") * env(t, 0.005, 0.25) * (t < 0.22)
    b = tone(466.16, t, "tri") * env(np.maximum(t - 0.22, 0), 0.005, 0.5) * (t >= 0.22)  # a semitone up: tense
    trem = 1 + 0.3 * np.sin(2 * np.pi * 9 * t)
    return lowpass((a + b) * trem, 0.35) + 0.2 * bell(1760, t, 0.3)


def corepick():
    t = t_of(1.4)
    thrum = tone(55 * (1 + 0.8 * t / t[-1]), t, "saw") * env(t, 0.15, 0.6, 0.3)
    thrum = lowpass(thrum, 0.04 + 0.1 * t / t[-1])
    chime = np.zeros_like(t)
    for i, f in enumerate([987.77, 1318.5, 1975.5]):
        start = int((0.7 + i * 0.08) * SR)
        tt = t_of(1.4 - 0.7 - i * 0.08)
        chime[start:start + len(tt)] += tone(f, tt, "square") * env(tt, 0.002, 0.18) * 0.25
    return thrum + chime


def lockin():
    t = t_of(0.45)
    click = highpass(noise(len(t)), 0.4) * env(t, 0.0005, 0.006)
    return click + bell(880, t, 0.25) * 0.6 + bell(1318.5, t, 0.2) * 0.4 * (t > 0.06)


def drumroll():
    t = t_of(2.0)
    hits = np.zeros_like(t)
    rate = 22  # hits a second
    for i in range(int(2.0 * rate)):
        s = int(i / rate * SR + rng.integers(-60, 60))
        tt = t_of(0.08)
        e = s + len(tt)
        if 0 <= s and e <= len(t):
            hits[s:e] += lowpass(noise(len(tt)), 0.35) * env(tt, 0.0005, 0.02) * (0.7 + 0.3 * rng.random())
    return loop_fade(hits + 0.2 * lowpass(noise(len(t)), 0.03))


def flip():
    t = t_of(0.25)
    swish = lowpass(noise(len(t)), 0.15 + 0.4 * t / t[-1]) * np.sin(np.pi * t / t[-1]) ** 2
    snap = highpass(noise(len(t)), 0.5) * env(np.maximum(t - 0.17, 0), 0.0005, 0.01) * (t > 0.17)
    return swish + snap


def correct():
    t = t_of(1.2)
    x = np.zeros_like(t)
    for i, f in enumerate([523.25, 659.25, 783.99, 1046.5]):
        start = int(i * 0.03 * SR)
        tt = t_of(1.2 - i * 0.03)
        x[start:start + len(tt)] += bell(f, tt, 0.6) * 0.5
    sparkle = highpass(noise(len(t)), 0.6) * env(t, 0.05, 0.3) * 0.12
    return x + sparkle


def wrong():
    t = t_of(0.5)
    f = 140 * (1 - 0.15 * t / t[-1])
    x = lowpass(tone(f, t, "square") + tone(f * 1.06, t, "square"), 0.12) * env(t, 0.01, 0.25, 0.1)
    return x * 0.8


def stage():
    t = t_of(1.0)
    sw = lowpass(noise(len(t)), 0.05 + 0.3 * t) * np.sin(np.pi * np.minimum(t / 0.4, 1)) ** 2 * (t < 0.4)
    ch = chord([392.0, 493.88, 587.33], t, "tri") * env(np.maximum(t - 0.3, 0), 0.01, 0.4) * (t > 0.3)
    return sw * 0.6 + lowpass(ch, 0.3)


def round2():
    t = t_of(1.3)
    x = np.zeros_like(t)
    for i, base in enumerate([392.0, 523.25]):
        start = int(i * 0.28 * SR)
        tt = t_of(1.3 - i * 0.28)
        hit = chord([base, base * 1.26, base * 1.5], tt, "saw")
        x[start:start + len(tt)] += lowpass(hit, 0.25) * env(tt, 0.005, 0.35) * 0.7
        x[start:start + len(tt)] += tone(base / 4, tt) * env(tt, 0.002, 0.2)
    return x


def fanfare():
    t = t_of(2.4)
    x = np.zeros_like(t)
    seq = [(0.0, 523.25, 0.16), (0.18, 523.25, 0.16), (0.36, 523.25, 0.16), (0.56, 659.25, 0.5), (1.1, 587.33, 0.2), (1.32, 783.99, 1.0)]
    for start_s, f, dur in seq:
        tt = t_of(min(dur + 0.4, 2.4 - start_s))
        s = int(start_s * SR)
        brass = lowpass(tone(f, tt, "saw") + 0.5 * tone(f * 2, tt, "saw"), 0.2) * env(tt, 0.02, dur * 0.8, dur * 0.3)
        x[s:s + len(tt)] += brass * 0.5
    x += 0.4 * tone(65.4, t) * env(np.maximum(t - 1.32, 0), 0.005, 0.5) * (t > 1.32)
    return x


def envelope():
    t = t_of(0.5)
    rustle = lowpass(noise(len(t)), 0.25) * (np.abs(np.sin(2 * np.pi * 18 * t)) ** 3) * env(t, 0.02, 0.2)
    pop = tone(500 * (1 + np.exp(-np.maximum(t - 0.3, 0) * 40)), t) * env(np.maximum(t - 0.3, 0), 0.001, 0.05) * (t > 0.3)
    return rustle * 0.6 + pop


def lots():
    t = t_of(1.2)
    x = np.zeros_like(t)
    for i in range(30):
        s = int(rng.random() * 1.1 * SR)
        tt = t_of(0.05)
        e = min(len(t), s + len(tt))
        x[s:e] += (tone(1200 + 1500 * rng.random(), tt[: e - s]) * env(tt[: e - s], 0.0005, 0.012)) * 0.5
    return x + lowpass(noise(len(t)), 0.08) * 0.15 * np.sin(np.pi * t / t[-1])


def lift():
    t = t_of(2.0)
    x = tone(80, t, "saw") * 0.3 + tone(160, t) * 0.25 + tone(120.5, t, "tri") * 0.2
    return loop_fade(lowpass(x, 0.05) * (1 + 0.1 * np.sin(2 * np.pi * 3 * t)))


def click():
    t = t_of(0.07)
    return tone(1800 * (1 - 0.3 * t / t[-1]), t, "tri") * env(t, 0.0005, 0.015)


def pop():
    t = t_of(0.18)
    return tone(380 * (1 + 2 * np.exp(-t * 35)), t) * env(t, 0.001, 0.05) + highpass(noise(len(t)), 0.5) * env(t, 0.0005, 0.005) * 0.3


def gacha_charge():
    t = t_of(1.15)
    prog = t / t[-1]
    sub = tone(55 + 165 * (prog ** 2.2), t, "saw") * 0.45
    sub = lowpass(sub, 0.04 + 0.28 * prog) * (0.3 + 0.7 * prog)
    air = lowpass(noise(len(t)), 0.03 + 0.32 * (prog ** 1.6)) * (prog ** 1.4) * 0.45
    x = sub + air
    notes = [523.25, 659.25, 783.99, 987.77, 1046.5, 1318.5, 1567.98]
    for i, f in enumerate(notes):
        s = int((0.1 + i * 0.13) * SR)
        tt = t_of(min(0.35, 1.15 - (0.1 + i * 0.13)))
        if len(tt) > 0:
            x[s:s + len(tt)] += bell(f, tt, 0.22) * (0.25 + 0.06 * i)
    return x * np.minimum(1.0, (1.15 - t) / 0.04)


def gacha_step():
    t = t_of(0.32)
    thump = tone(180 * np.exp(-t * 24) + 58, t) * env(t, 0.001, 0.07) * 0.65
    chime = (bell(880, t, 0.18) + 0.55 * bell(1318.5, t, 0.16)) * 0.75
    spark = highpass(noise(len(t)), 0.45) * env(t, 0.0005, 0.018) * 0.25
    return thump + chime + spark


def gacha_break():
    t = t_of(0.95)
    drop = tone(155 * np.exp(-t * 7.5) + 36, t) * env(t, 0.002, 0.45) * 0.95
    crack = highpass(noise(len(t)), 0.32) * env(t, 0.0005, 0.055) * 0.8
    shatter = np.zeros_like(t)
    for i, f in enumerate([1760, 2093, 2637, 3136, 3520, 4186]):
        s = int(i * 0.022 * SR)
        tt = t_of(0.42)
        e = min(len(t), s + len(tt))
        shatter[s:e] += bell(f, tt[: e - s], 0.24) * 0.32
    swell = lowpass(chord([261.63, 392.0, 523.25, 659.25], t, "saw"), 0.08 + 0.3 * (t / t[-1])) * env(t, 0.04, 0.42) * 0.55
    return drop + crack + shatter + swell


def gacha_mythic():
    t = t_of(1.95)
    x = np.zeros_like(t)
    # Booming bass impact + majestic brass major-9th fanfare
    x += tone(120 * np.exp(-t * 9) + 44, t) * env(t, 0.002, 0.5) * 0.85
    ch1 = lowpass(chord([261.63, 329.63, 392.0, 493.88, 587.33], t, "saw"), 0.26) * env(t, 0.02, 0.9, 0.35) * 0.65
    x += ch1
    arp = [523.25, 659.25, 783.99, 987.77, 1046.5, 1318.5, 1567.98, 2093.0]
    for i, f in enumerate(arp):
        s = int((0.05 + i * 0.085) * SR)
        tt = t_of(min(1.1, 1.95 - (0.05 + i * 0.085)))
        if len(tt) > 0:
            x[s:s + len(tt)] += bell(f, tt, 0.55) * 0.38
    return x


def gacha_sovereign():
    t = t_of(2.55)
    x = np.zeros_like(t)
    # Colossal cosmic shockwave drop
    x += tone(140 * np.exp(-t * 5.5) + 34, t) * env(t, 0.003, 0.75) * 0.95
    x += highpass(noise(len(t)), 0.25) * env(t, 0.001, 0.14) * 0.55
    # Shimmering cosmic choir / cathedral chord swell (D major add9 -> radiant lift)
    choir = (
        chord([293.66, 369.99, 440.0, 587.33, 659.25, 880.0], t, "tri") * 0.55
        + lowpass(chord([146.83, 293.66, 440.0, 587.33], t, "saw"), 0.18 + 0.14 * np.sin(np.pi * t / t[-1])) * 0.45
    )
    x += choir * env(t, 0.18, 1.4, 0.55) * 0.72
    # Blazing crystalline celestial cascade
    arp = [587.33, 739.99, 880.0, 1174.66, 1318.5, 1479.98, 1760.0, 2349.32, 2959.96]
    for i, f in enumerate(arp):
        s = int((0.08 + i * 0.11) * SR)
        tt = t_of(min(1.3, 2.55 - (0.08 + i * 0.11)))
        if len(tt) > 0:
            x[s:s + len(tt)] += bell(f, tt, 0.75) * 0.34
    return x


if __name__ == "__main__":
    all_names = [
        "key", "whoosh", "spinup", "score", "jackpot", "soclose", "corepick", "lockin", "drumroll", "flip",
        "correct", "wrong", "stage", "round2", "fanfare", "envelope", "lots", "lift", "click", "pop",
        "gacha_charge", "gacha_step", "gacha_break", "gacha_mythic", "gacha_sovereign",
    ]
    only = sys.argv[2:] if len(sys.argv) > 2 else all_names
    for name in only:
        write(name, globals()[name]())
