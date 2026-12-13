"""Uploads changed sheets from build/tex as Image assets (Open Cloud; the
proxy adds the key) and writes src/shared/TexIds.luau.
    python3 tools/tex/upload.py
Hashes of uploaded files are kept in tools/tex/uploaded.json, so only new or
changed sheets go up. Files named like previews or sheets are skipped."""
import hashlib, json, os, subprocess, sys, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "build", "tex")
STATE = os.path.join(ROOT, "tools", "tex", "uploaded.json")
OUT = os.path.join(ROOT, "src", "shared", "TexIds.luau")
API = "https://apis.roblox.com"
state = json.load(open(STATE)) if os.path.exists(STATE) else {}


def curl(args):
    key = os.environ.get("ROBLOX_API_KEY", "dummy")
    r = subprocess.run(["curl", "-s", "-H", "x-api-key: " + key] + args, capture_output=True)
    return json.loads(r.stdout or b"{}")


for f in sorted(os.listdir(SRC)):
    if not f.endswith(".png") or "preview" in f or "sheet" in f:
        continue
    name = f[:-4]
    path = os.path.join(SRC, f)
    h = hashlib.sha256(open(path, "rb").read()).hexdigest()
    if state.get(name, {}).get("hash") == h:
        continue
    req = json.dumps({"assetType": "Image", "displayName": "Hit95 " + name, "description": "Hit 95! texture " + name,
                      "creationContext": {"creator": {"userId": "7677100027"}}})
    op = curl(["-X", "POST", API + "/assets/v1/assets", "--form-string", "request=" + req, "-F", "fileContent=@" + path + ";type=image/png"])
    if "operationId" not in op:
        sys.exit("upload failed for %s: %s" % (name, op))
    for _ in range(60):
        d = curl([API + "/assets/v1/operations/" + op["operationId"]])
        if d.get("done"):
            break
        time.sleep(2)
    aid = int(d["response"]["assetId"])
    state[name] = {"hash": h, "id": aid}
    print(name, aid)
    json.dump(state, open(STATE, "w"), indent=1, sort_keys=True)

lines = ["-- Uploaded texture ids (written by tools/tex/upload.py from tools/tex/sheets.js).", "return {"]
for name in sorted(state):
    lines.append("\t%s = %d," % (name, state[name]["id"]))
lines += ["}", ""]
open(OUT, "w").write("\n".join(lines))
print("wrote", os.path.relpath(OUT, ROOT))
