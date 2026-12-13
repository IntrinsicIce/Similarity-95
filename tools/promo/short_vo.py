"""The short's voiceover and captions (/brag-slim), with Kokoro-82M (Apache-2.0)
run locally. Each line starts at a time set by the scenes in short.html, and is
sped up if it would run past its window. Writes the voice track (44.1 kHz WAV)
and captions.json (lines with word timings, for the burned-in captions), plus
an .srt for the platforms' own caption upload.

    python tools/promo/short_vo.py <outdir> [voice]
(run in a venv with `kokoro`, `soundfile`, `scipy`)
"""
import json
import sys

import numpy as np
import soundfile as sf
from kokoro import KPipeline
from scipy.signal import resample_poly

OUT = sys.argv[1] if len(sys.argv) > 1 else "brag-output/work"
VOICE = sys.argv[2] if len(sys.argv) > 2 else "af_heart"
SR_IN, SR = 24000, 44100
DUR = 23.0

# (start, window end, spoken text, caption text)
LINES = [
    (0.15, 2.45, "Can you guess my secret word?", "CAN YOU GUESS MY SECRET WORD?"),
    (2.6, 4.2, "The A.I. scores every clue.", "THE AI SCORES EVERY CLUE"),
    (4.35, 5.4, "Got it yet?", "GOT IT YET?"),
    (6.95, 8.4, "Ooh, so close!", "OOH, SO CLOSE!"),
    (9.15, 10.9, "Hit ninety-five! Locked in!", "HIT 95! LOCKED IN!"),
    (11.05, 13.9, "Now they get thirty seconds to guess it.", "NOW THEY GET 30 SECONDS TO GUESS IT"),
    (14.15, 14.95, "Cracked it!", "CRACKED IT!"),
    (15.0, 15.95, "Did you get it?", "DID YOU GET IT?"),
    (16.1, 17.45, "Then roll for twenty-two auras!", "THEN ROLL FOR 22 AURAS!"),
    (17.55, 18.9, "Sovereign!", "SOVEREIGN!"),
    (19.5, 21.2, "Hit ninety-five. Free on [Roblox](/ɹˈOblɑks/).", "HIT 95! FREE ON ROBLOX"),
    (21.3, 22.75, "Can you hit ninety-five?", "CAN YOU HIT 95%?"),
]

pipe = KPipeline(lang_code="a")


def say(text, speed):
    audio, words = [], []
    off = 0.0
    for r in pipe(text, voice=VOICE, speed=speed):
        a = r.audio.numpy()
        for t in r.tokens or []:
            if t.start_ts is not None and t.text.strip() and any(c.isalnum() for c in t.text):
                words.append((t.text, off + t.start_ts, off + (t.end_ts or t.start_ts + 0.2)))
        audio.append(a)
        off += len(a) / SR_IN
    a = np.concatenate(audio)
    # trim the model's silence at the start and end, shifting word times with it
    idx = np.nonzero(np.abs(a) > 0.01)[0]
    lead = max(0, idx[0] - int(0.01 * SR_IN))
    a = a[lead : idx[-1] + int(0.06 * SR_IN)]
    words = [(w, s - lead / SR_IN, e - lead / SR_IN) for w, s, e in words]
    return a, words


track = np.zeros(int(DUR * SR))
caps = []
for start, end, spoken, shown in LINES:
    speed = 1.12
    while True:
        a, words = say(spoken, speed)
        dur = len(a) / SR_IN
        if dur <= end - start or speed >= 1.5:
            break
        speed = min(1.5, speed * (dur / (end - start)) * 1.02)
    a = resample_poly(a, SR, SR_IN)
    i = int(start * SR)
    track[i : i + len(a)] += a[: len(track) - i]
    # captions: the shown words, timed by the spoken words in order (shown and
    # spoken lines have the same number of words; if not, spread them evenly)
    shown_words = shown.split()
    if len(words) == len(shown_words):
        timed = [(sw, start + s, start + e) for sw, (_, s, e) in zip(shown_words, words)]
    else:
        n = len(shown_words)
        timed = [(sw, start + dur * k / n, start + dur * (k + 1) / n) for k, sw in enumerate(shown_words)]
        print(f"note: spread {shown!r} ({len(words)} spoken words)")
    caps.append({"start": round(start, 3), "end": round(start + dur, 3), "words": [{"w": w, "s": round(s, 3), "e": round(e, 3)} for w, s, e in timed]})
    print(f"{start:5.2f}-{start + dur:5.2f} (window {end:5.2f}) speed {speed:.2f}  {spoken}")

track /= max(1e-9, np.max(np.abs(track))) / 0.9
sf.write(f"{OUT}/vo.wav", track, SR)
json.dump(caps, open(f"{OUT}/captions.json", "w"), indent=1)


def stamp(t):
    ms = int(round(t * 1000))
    return f"{ms // 3600000:02d}:{ms // 60000 % 60:02d}:{ms // 1000 % 60:02d},{ms % 1000:03d}"


with open(f"{OUT}/captions.srt", "w") as f:
    for k, c in enumerate(caps, 1):
        end = c["end"] + 0.3 if k == len(caps) else min(c["end"] + 0.3, caps[k]["start"] - 0.02)
        f.write(f"{k}\n{stamp(c['start'])} --> {stamp(end)}\n{' '.join(w['w'] for w in c['words'])}\n\n")
print("wrote vo.wav, captions.json, captions.srt")
