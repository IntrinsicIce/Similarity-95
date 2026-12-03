"""Uploads our own sounds (build/audio/*.ogg) to the owner's Roblox account
as Audio and writes their ids into src/shared/SoundIds.luau. The API key is
added by the container's proxy. New audio waits in Roblox's moderation
review before it plays.
    python3 tools/audio/upload.py [build/audio]
Already-uploaded sounds (same contents) are skipped (tools/audio/uploaded.json)."""
import hashlib, json, os, subprocess, sys, time

DIR = sys.argv[1] if len(sys.argv) > 1 else "build/audio"
CREATOR = "7677100027"
HERE = os.path.dirname(os.path.abspath(__file__))
STATE = os.path.join(HERE, "uploaded.json")
OUT = os.path.join(HERE, "..", "..", "src", "shared", "SoundIds.luau")
API = "https://apis.roblox.com/assets/v1"


def curl(args):
    r = subprocess.run(["curl", "-s", "-H", "x-api-key: dummy"] + args, capture_output=True, text=True)
    return json.loads(r.stdout or "{}")


def upload(name, path):
    req = json.dumps({
        "assetType": "Audio",
        "displayName": "Hit95 sound " + name,
        "description": "Hit 95! sound: " + name,
        "creationContext": {"creator": {"userId": CREATOR}},
    })
    op = curl(["-X", "POST", API + "/assets", "--form-string", "request=" + req,
               "-F", "fileContent=@" + path + ";type=audio/ogg"])
    if "operationId" not in op:
        raise SystemExit("upload of %s failed: %s" % (name, op))
    for _ in range(60):
        done = curl([API + "/operations/" + op["operationId"]])
        if done.get("done"):
            return done["response"]["assetId"]
        time.sleep(2)
    raise SystemExit("upload of %s never finished" % name)


state = json.load(open(STATE)) if os.path.exists(STATE) else {}
for f in sorted(os.listdir(DIR)):
    if not f.endswith(".ogg"):
        continue
    name = f[:-4]
    path = os.path.join(DIR, f)
    digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
    if state.get(name, {}).get("sha") == digest:
        print("same as before:", name, state[name]["id"])
        continue
    asset = upload(name, path)
    state[name] = {"id": asset, "sha": digest}
    print("uploaded", name, asset)
    json.dump(state, open(STATE, "w"), indent=1, sort_keys=True)

lines = [
    "-- Our own sound ids (Audio on the owner's account), written by",
    "-- tools/audio/upload.py from tools/audio/*.py. New audio plays once",
    "-- Roblox's moderation review passes it.",
    "local SoundIds = {",
]
for name in sorted(state):
    lines.append("\t%s = %s," % (name, state[name]["id"]))
lines += ["}", "", "-- The rbxassetid for a sound, or nil if it isn't uploaded.",
          "function SoundIds.url(name: string): string?",
          "\tlocal id = (SoundIds :: any)[name]",
          "\treturn if type(id) == \"number\" and id > 0 then \"rbxassetid://\" .. id else nil",
          "end", "", "return SoundIds", ""]
open(OUT, "w").write("\n".join(lines))
print("wrote", os.path.relpath(OUT))
