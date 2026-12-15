"""ElevenLabs Adam voiceover for one "In this town..." reel, one call per beat: python vo.py <slug>.
Writes output/town/<slug>/work/voice_processed.wav (1.35x, +1.17 st) and tl.json (final word timings = raw / 1.35).
Key from ELEVENLABS_API_KEY or the network proxy; never hardcoded."""
import base64, hashlib, json, os, subprocess, sys, urllib.request
import numpy as np, soundfile as sf

SLUG = sys.argv[1]
OUT = f"output/town/{SLUG}/work"
VOICE = "pNInz6obpgDQGcFmaJgB"
# tools/promo/town/<slug>/lines.txt: one beat per line, "<gap after it, final seconds>|<text>"
_rows = [l.split("|", 1) for l in open(f"tools/promo/town/{SLUG}/lines.txt").read().splitlines() if l.strip() and not l.startswith("#")]
GAPS = [float(g) for g, _ in _rows]; LINES = [x.strip() for _, x in _rows]
LEAD = 0.2  # final seconds of silence before beat 1
SPEED = 1.35
KEY = os.environ.get("ELEVENLABS_API_KEY", "proxy-injected")

def tts(text, i):
    cache = f"{OUT}/beat{i:02d}_{hashlib.md5(text.encode()).hexdigest()[:8]}.json"
    if os.path.exists(cache):
        return json.load(open(cache))
    body = json.dumps({"text": text, "model_id": "eleven_multilingual_v2",
        "voice_settings": {"stability": 0.55, "similarity_boost": 0.78, "style": 0.10, "use_speaker_boost": True}}).encode()
    req = urllib.request.Request(f"https://api.elevenlabs.io/v1/text-to-speech/{VOICE}/with-timestamps?output_format=mp3_44100_128",
        data=body, headers={"xi-api-key": KEY, "Content-Type": "application/json"})
    d = json.load(urllib.request.urlopen(req, timeout=120))
    json.dump(d, open(cache, "w"))
    return d

def words(align, text):
    ch, st, en = align["characters"], align["character_start_times_seconds"], align["character_end_times_seconds"]
    out, cur = [], None
    for c, s, e in zip(ch, st, en):
        if c.isspace():
            if cur: out.append(cur); cur = None
            continue
        if cur is None: cur = {"w": "", "s": s, "e": e}
        cur["w"] += c; cur["e"] = e
    if cur: out.append(cur)
    return out

os.makedirs(OUT, exist_ok=True)
clips, sr = [], None
for i, line in enumerate(LINES):
    d = tts(line, i)
    mp3 = f"{OUT}/beat{i:02d}.mp3"
    open(mp3, "wb").write(base64.b64decode(d["audio_base64"]))
    wav = f"{OUT}/beat{i:02d}.wav"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", mp3, wav], check=True)
    a, sr0 = sf.read(wav, always_2d=True); a = a.mean(1)
    sr = sr or sr0; assert sr == sr0
    # trim trailing silence past the last character so gaps are exact
    w = words(d.get("normalized_alignment") or d["alignment"], line)
    end = min(len(a), int((w[-1]["e"] + 0.12) * sr))
    clips.append((a[:end], w))

raw, beats, t = [np.zeros(int(LEAD * SPEED * sr))], [], LEAD * SPEED
for i, (a, w) in enumerate(clips):
    beats.append({"i": i + 1, "text": LINES[i], "start": t, "end": t + len(a) / sr,
                  "words": [{"w": x["w"], "s": t + x["s"], "e": t + x["e"]} for x in w]})
    raw.append(a); t += len(a) / sr
    g = np.zeros(int(GAPS[i] * SPEED * sr)); raw.append(g); t += len(g) / sr
raw = np.concatenate(raw)
sf.write(f"{OUT}/raw_adam.wav", raw, sr)
json.dump({"sr": sr, "beats": beats}, open(f"{OUT}/raw_beats.json", "w"), indent=1)

af = (f"asetrate={sr}*1.07,aresample=48000,atempo=1.2617,highpass=f=85,"
      "acompressor=threshold=-16dB:ratio=3:attack=5:release=60,loudnorm=I=-14:TP=-1.5:LRA=7")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{OUT}/raw_adam.wav", "-af", af,
                "-ar", "48000", "-ac", "2", f"{OUT}/voice_processed.wav"], check=True)
dur = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                                     "-of", "csv=p=0", f"{OUT}/voice_processed.wav"]))
fin = [{"i": b["i"], "text": b["text"], "start": b["start"] / SPEED, "end": b["end"] / SPEED,
        "words": [{"w": x["w"], "s": x["s"] / SPEED, "e": x["e"] / SPEED} for x in b["words"]]} for b in beats]
json.dump({"voice": dur, "total": round(dur + 1.8, 3), "beats": fin}, open(f"{OUT}/tl.json", "w"), indent=1)
print("raw sr", sr, "raw", round(len(raw) / sr, 3), "-> processed", round(dur, 3), "expected", round(len(raw) / sr / SPEED, 3))
for b in fin: print(f'{b["i"]:2d} {b["start"]:6.2f}-{b["end"]:6.2f}  {b["text"]}')
