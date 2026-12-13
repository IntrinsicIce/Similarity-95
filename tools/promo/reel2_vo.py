"""Reel 2, the "in this game, you need to..." explainer: the narration comes
first and sets the timeline. Kokoro-82M (Apache-2.0) run locally.
Writes <out>/vo2.wav, <out>/reel2.json (each line's id, start, end and word
times, the total length) and <out>/reel2.srt.

    python tools/promo/reel2_vo.py <out> [voice]
"""
import json
import sys

import numpy as np
import soundfile as sf
from kokoro import KPipeline
from scipy.signal import resample_poly

OUT = sys.argv[1] if len(sys.argv) > 1 else "brag-output/reel2/work"
VOICE = sys.argv[2] if len(sys.argv) > 2 else "af_bella"
SR_IN, SR = 24000, 44100
SPEED = 1.18

# (id, spoken, caption, pause after in seconds)
RB = "[Roblox](/ɹˈOblɑks/)"
LINES = [
    ("intro", f"In this {RB} game, you get a secret word,", "IN THIS ROBLOX GAME, YOU GET A SECRET WORD,", 0.1),
    ("goal", "and you need to make the A.I. score your clue ninety-five percent.", "AND YOU NEED TO MAKE THE AI SCORE YOUR CLUE 95%|2", 0.15),
    ("catch", "But here's the catch.", "BUT HERE'S THE CATCH.", 0.35),
    ("thirty", "The second you hit ninety-five, everyone else gets thirty seconds to guess your word.", "THE SECOND YOU HIT 95, EVERYONE ELSE GETS 30 SECONDS TO GUESS YOUR WORD.", 0.2),
    ("honey", "So if your word is bee, you can't just say honey,", "SO IF YOUR WORD IS BEE, YOU CAN'T JUST SAY HONEY,", 0.1),
    ("instant", "because they'll get it instantly.", "BECAUSE THEY'LL GET IT INSTANTLY.", 0.4),
    ("sneaky", "You have to be sneaky.", "YOU HAVE TO BE SNEAKY.", 0.25),
    ("stripes", "Stripes. Cold.", "STRIPES. COLD.", 0.45),
    ("sting", "Sting. So close.", "STING. SO CLOSE.", 0.45),
    ("hive", "Hive. Ninety-six point nine! Locked in.", "HIVE. 96.9!|3 LOCKED IN.", 0.2),
    ("pray", "Now pray they don't get it.", "NOW PRAY THEY DON'T GET IT.", 0.3),
    ("wasp", "Wasp? Nope.", "WASP? NOPE.", 0.2),
    ("honey2", "Honey? Nope.", "HONEY? NOPE.", 0.25),
    ("crack", "And this guy gets it with one second left.", "AND THIS GUY GETS IT WITH ONE SECOND LEFT.", 0.3),
    ("hate", "I hate this game.", "I HATE THIS GAME.", 0.5),
    ("name", f"It's called Hit Ninety-Five, and it's free on {RB}.", "IT'S CALLED HIT 95, AND IT'S FREE ON ROBLOX.", 0.15),
    ("ask", "Could you hit ninety-five?", "COULD YOU HIT 95?", 0.0),
]

pipe = KPipeline(lang_code="a")


def say(text):
    audio, words, off = [], [], 0.0
    for r in pipe(text, voice=VOICE, speed=SPEED):
        a = r.audio.numpy()
        for t in r.tokens or []:
            if t.start_ts is not None and any(ch.isalnum() for ch in t.text):
                words.append((t.text, off + t.start_ts, off + (t.end_ts or t.start_ts + 0.2)))
        audio.append(a)
        off += len(a) / SR_IN
    a = np.concatenate(audio)
    idx = np.nonzero(np.abs(a) > 0.01)[0]
    lead = max(0, idx[0] - int(0.01 * SR_IN))
    a = a[lead : idx[-1] + int(0.06 * SR_IN)]
    return a, [(w, s - lead / SR_IN, e - lead / SR_IN) for w, s, e in words]


t = 0.12
pieces, meta = [], []
for lid, spoken, shown, pause in LINES:
    a, words = say(spoken)
    dur = len(a) / SR_IN
    # a shown word "X|n" covers n spoken words (95% = "ninety-five percent")
    sw, spans = [], []
    for w in shown.split():
        name, _, n = w.partition("|")
        sw.append(name)
        spans.append(int(n or 1))
    if len(words) == sum(spans):
        timed, k = [], 0
        for w, n in zip(sw, spans):
            timed.append((w, t + words[k][1], t + words[k + n - 1][2]))
            k += n
    else:
        print(f"note: spreading {lid} ({len(words)} spoken vs {sum(spans)} shown)")
        timed = [(w, t + dur * k / len(sw), t + dur * (k + 1) / len(sw)) for k, w in enumerate(sw)]
    pieces.append((t, a))
    meta.append({"id": lid, "start": round(t, 3), "end": round(t + dur, 3), "words": [{"w": w, "s": round(s, 3), "e": round(e, 3)} for w, s, e in timed]})
    print(f"{lid:8s} {t:6.2f}-{t + dur:6.2f}  {spoken}")
    t += dur + pause

total = round(t + 2.4, 2)  # the outro holds after the last line
track = np.zeros(int(total * SR))
for start, a in pieces:
    a = resample_poly(a, SR, SR_IN)
    i = int(start * SR)
    track[i : i + len(a)] += a[: len(track) - i]
track /= max(1e-9, np.max(np.abs(track))) / 0.9
sf.write(f"{OUT}/vo2.wav", track, SR)
json.dump({"total": total, "lines": meta}, open(f"{OUT}/reel2.json", "w"), indent=1)


def stamp(x):
    ms = int(round(x * 1000))
    return f"{ms // 3600000:02d}:{ms // 60000 % 60:02d}:{ms // 1000 % 60:02d},{ms % 1000:03d}"


with open(f"{OUT}/reel2.srt", "w") as f:
    for k, c in enumerate(meta, 1):
        end = c["end"] + 0.3 if k == len(meta) else min(c["end"] + 0.3, meta[k]["start"] - 0.02)
        f.write(f"{k}\n{stamp(c['start'])} --> {stamp(end)}\n{' '.join(w['w'] for w in c['words'])}\n\n")
print("total", total)
