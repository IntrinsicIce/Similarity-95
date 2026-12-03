#!/bin/bash
# tools/mesh/view/sheet.sh <out.jpg> model:Key[:dist] ...  -> a contact sheet of front views
out=$1; shift; files=()
for spec in "$@"; do IFS=: read m k d <<< "$spec"; f=/tmp/meshview_$m.png
  node tools/mesh/view/shoot.js /build/mesh/$m.glb $f front key=$k ${d:-1} >/dev/null && files+=($f); done
python3 - "$out" "${files[@]}" <<'PY'
import sys
from PIL import Image
out, fs = sys.argv[1], sys.argv[2:]
ims = [Image.open(f).convert("RGB").resize((600, 450)) for f in fs]
cols = 3; rows = (len(ims) + cols - 1) // cols
c = Image.new("RGB", (600 * cols, 450 * rows), (200, 210, 220))
for i, im in enumerate(ims): c.paste(im, ((i % cols) * 600, (i // cols) * 450))
c.save(out, quality=88)
PY
