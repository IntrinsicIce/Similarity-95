#!/usr/bin/env bash
# Full pipeline for one reel after vo.py and the story are done: bash tools/promo/town/make.sh <slug>
# render (30 fps) -> sfx from the story's cues -> mix (music + voice-only) -> checks + QA contact sheet.
set -euo pipefail
SLUG=$1; O=output/town/$SLUG; W=$O/work
PY=${PY:-/tmp/claude-0/-home-user/2be27cad-fdbc-5de5-85c4-d11de7f81769/scratchpad/tts/bin/python}
[ -n "${SKIP_RENDER:-}" ] || node tools/promo/town/render.js $SLUG full
$PY tools/promo/town/audio.py $SLUG
bash tools/promo/town/mix.sh $SLUG
for f in $O/${SLUG}_with_music.mp4 $O/${SLUG}_voice_only.mp4; do
  ffprobe -v error -show_entries stream=codec_name,width,height,r_frame_rate,pix_fmt,sample_rate,channels,duration -of compact=p=0:nk=1 $f
  ffmpeg -hide_banner -nostats -i $f -af ebur128=peak=true -f null - 2>&1 | grep -E "^\s+(I:|Peak:)" | tr -s ' ' | tr '\n' ' '; echo
done
DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 $O/${SLUG}_with_music.mp4)
mkdir -p $W/qa_final; rm -f $W/qa_final/*.png
python3 - "$O/${SLUG}_with_music.mp4" "$DUR" "$W" <<'PYEOF'
import subprocess, sys
from PIL import Image
f, dur, w = sys.argv[1], float(sys.argv[2]), sys.argv[3]
ts = [round((dur - 0.3) * (i + 0.5) / 12, 2) for i in range(12)]
ims = []
for t in ts:
    p = f"{w}/qa_final/f_{t:05.2f}.png"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(t), "-i", f, "-frames:v", "1", "-vf", "scale=270:480", p], check=True)
    ims.append(Image.open(p))
o = Image.new("RGB", (6 * 270, 2 * 480))
for i, im in enumerate(ims): o.paste(im, ((i % 6) * 270, (i // 6) * 480))
o.save(f"{w}/qa_final_sheet.jpg", quality=85)
print("qa sheet", f"{w}/qa_final_sheet.jpg")
PYEOF
echo "MADE $SLUG"
