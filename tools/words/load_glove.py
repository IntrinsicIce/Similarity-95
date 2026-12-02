"""Converts a GloVe 2024 zip into a numpy cache, keeping only word-like tokens.

    python3 tools/words/load_glove.py <zip> <out_dir> [max_rows]

Rows keep GloVe's order (most frequent first). Kept tokens: lowercase letters,
2-24 long, an inner hyphen or apostrophe allowed. Writes vocab.txt,
vectors.npy (float32) and source.json (file hash, counts).
"""

import hashlib
import json
import os
import re
import sys
import zipfile

import numpy as np

TOKEN = re.compile(r"^[a-z](?:[a-z'-]{0,22}[a-z])?$")


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 22), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    src, out = sys.argv[1], sys.argv[2]
    max_rows = int(sys.argv[3]) if len(sys.argv) > 3 else 700_000
    os.makedirs(out, exist_ok=True)
    words, rows = [], []
    seen = 0
    with zipfile.ZipFile(src) as z:
        name = z.namelist()[0]
        with z.open(name) as fh:
            for raw in fh:
                seen += 1
                line = raw.decode("utf-8", "replace").rstrip("\n")
                sp = line.find(" ")
                w = line[:sp]
                if len(w) < 2 or not TOKEN.match(w) or "--" in w or "''" in w:
                    continue
                if w.count("-") + w.count("'") > 2:
                    continue
                v = np.array(line[sp + 1 :].split(" "), dtype=np.float32)
                if v.shape[0] != 300:
                    continue
                words.append(w)
                rows.append(v)
                if len(words) >= max_rows:
                    break
    mat = np.vstack(rows).astype(np.float32)
    np.save(os.path.join(out, "vectors.npy"), mat)
    with open(os.path.join(out, "vocab.txt"), "w") as fh:
        fh.write("\n".join(words) + "\n")
    meta = {
        "zip": os.path.basename(src),
        "zip_sha256": sha256(src),
        "member": name,
        "rows_read": seen,
        "rows_kept": len(words),
        "dims": int(mat.shape[1]),
    }
    with open(os.path.join(out, "source.json"), "w") as fh:
        json.dump(meta, fh, indent=1)
    print(json.dumps(meta))


if __name__ == "__main__":
    main()
