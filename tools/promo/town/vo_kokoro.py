"""Stand-in voice when ElevenLabs is out of characters: python vo_kokoro.py <slug> [voice].
Same outputs as vo.py (work/voice_processed.wav at 1.35x +1.17 st, tl.json with word timings), so scenes time themselves
the same way; re-run vo.py later and the scenes follow the new timings."""
import json, os, subprocess, sys
import numpy as np, soundfile as sf
from kokoro import KPipeline

SLUG = sys.argv[1]; VOICE = sys.argv[2] if len(sys.argv) > 2 else "am_adam"
OUT = f"output/town/{SLUG}/work"; SPEED = 1.35; LEAD = 0.2; SR = 24000
rows = [l.split("|", 1) for l in open(f"tools/promo/town/{SLUG}/lines.txt").read().splitlines() if l.strip() and not l.startswith("#")]
os.makedirs(OUT, exist_ok=True)
pipe = KPipeline(lang_code="a")
raw, beats, t = [np.zeros(int(LEAD * SPEED * SR))], [], LEAD * SPEED
for i, (gap, text) in enumerate(rows):
    text = text.strip(); audio, words, off = [], [], 0.0
    for r in pipe(text, voice=VOICE, speed=1.0):
        a = r.audio.numpy() if hasattr(r.audio, "numpy") else np.asarray(r.audio)
        for tk in r.tokens or []:
            if tk.start_ts is None or not any(ch.isalnum() for ch in tk.text): continue
            words.append({"w": tk.text, "s": t + off + tk.start_ts, "e": t + off + tk.end_ts})
        audio.append(a); off += len(a) / SR
    a = np.concatenate(audio)
    end = min(len(a), int((words[-1]["e"] - t + 0.12) * SR)); a = a[:end]
    # glue trailing punctuation tokens back on: words are split on spaces in the text
    want = text.split(); merged = []
    for w in want:
        core = "".join(ch for ch in w if ch.isalnum())
        if not core: continue
        if not words: break
        merged.append({**words.pop(0), "w": w})
    beats.append({"i": i + 1, "text": text, "start": t, "end": t + len(a) / SR, "words": merged})
    raw.append(a); t += len(a) / SR
    g = np.zeros(int(float(gap) * SPEED * SR)); raw.append(g); t += len(g) / SR
raw = np.concatenate(raw); sf.write(f"{OUT}/raw_adam.wav", raw, SR)
af = (f"asetrate={SR}*1.07,aresample=48000,atempo=1.2617,highpass=f=85,"
      "acompressor=threshold=-16dB:ratio=3:attack=5:release=60,loudnorm=I=-14:TP=-1.5:LRA=7")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{OUT}/raw_adam.wav", "-af", af, "-ar", "48000", "-ac", "2", f"{OUT}/voice_processed.wav"], check=True)
dur = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f"{OUT}/voice_processed.wav"]))
fin = [{"i": b["i"], "text": b["text"], "start": b["start"] / SPEED, "end": b["end"] / SPEED,
        "words": [{"w": x["w"], "s": x["s"] / SPEED, "e": x["e"] / SPEED} for x in b["words"]]} for b in beats]
json.dump({"voice": dur, "total": round(dur + 1.8, 3), "beats": fin, "stand_in": VOICE}, open(f"{OUT}/tl.json", "w"), indent=1)
for b in fin: print(f'{b["i"]:2d} {b["start"]:6.2f}-{b["end"]:6.2f} n={len(b["words"])} {b["text"]}')
print("total", round(dur + 1.8, 2))
