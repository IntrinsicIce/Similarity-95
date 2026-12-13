"""Uploads the 3D icons (build/icons3d/*.png, not the contact sheets) to the
owner's Roblox account as Images and writes their ids into
src/shared/IconIds.luau. The API key is added by the container's proxy.
    python3 tools/icons3d/upload.py [build/icons3d]
Already-uploaded textures (same file contents) are skipped: their hashes
live in tools/icons3d/uploaded.json."""
import hashlib, json, os, subprocess, sys, time

FX = sys.argv[1] if len(sys.argv) > 1 else "build/icons3d"
CREATOR = "7677100027"
HERE = os.path.dirname(os.path.abspath(__file__))
STATE = os.path.join(HERE, "uploaded.json")
OUT = os.path.join(HERE, "..", "..", "src", "shared", "IconIds.luau")
API = "https://apis.roblox.com/assets/v1"


def curl(args):
    key = os.environ.get("ROBLOX_API_KEY", "dummy")
    r = subprocess.run(["curl", "-s", "-H", "x-api-key: " + key] + args, capture_output=True, text=True)
    return json.loads(r.stdout or "{}")


def upload(name, path):
    req = json.dumps({
        "assetType": "Image",
        "displayName": "Hit95 icon " + name,
        "description": "Hit 95! icon: " + name,
        "creationContext": {"creator": {"userId": CREATOR}},
    })
    op = curl(["-X", "POST", API + "/assets", "--form-string", "request=" + req,
               "-F", "fileContent=@" + path + ";type=image/png"])
    if "operationId" not in op:
        raise SystemExit("upload of %s failed: %s" % (name, op))
    for _ in range(40):
        done = curl([API + "/operations/" + op["operationId"]])
        if done.get("done"):
            return done["response"]["assetId"]
        time.sleep(1.5)
    raise SystemExit("upload of %s never finished" % name)


state = json.load(open(STATE)) if os.path.exists(STATE) else {}
for f in sorted(os.listdir(FX)):
    if not f.endswith(".png") or f.startswith(("sheet", "context", "four")):  # (contact sheets)
        continue
    name = f[:-4]
    path = os.path.join(FX, f)
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    if state.get(name, {}).get("sha") == digest:
        print("same as before:", name, state[name]["id"])
        continue
    asset = upload(name, path)
    state[name] = {"id": asset, "sha": digest}
    print("uploaded", name, asset)
    json.dump(state, open(STATE, "w"), indent=1, sort_keys=True)

lines = [
    "-- Icon ids (Images on the owner's account): 3D icons, written by",
    "-- tools/icons3d/upload.py from tools/icons3d (one model per icon). Names:",
    "-- hud_*, coin, gem, crate_*, store_*, token_*, aura_<id>, podium_<id>, clue_<id>.",
    "local IconIds = {",
]
for name in sorted(state):
    lines.append("\t%s = %s," % (name, state[name]["id"]))
lines += ["}", "", "-- The rbxassetid for a texture, or nil if it isn't uploaded.",
          "function IconIds.url(name: string): string?",
          "\tlocal id = (IconIds :: any)[name]",
          "\treturn if type(id) == \"number\" and id > 0 then \"rbxassetid://\" .. id else nil",
          "end", "", "return IconIds", ""]
open(OUT, "w").write("\n".join(lines))
print("wrote", os.path.relpath(OUT))
