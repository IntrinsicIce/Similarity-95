"""Builds one sculpted mesh into the game:
    node tools/mesh/export.js <model> build/mesh/<model>.glb   (writes <model>.json too)
    python3 tools/mesh/build_mesh.py <model> <Key>
Uploads the .glb as a Model (Open Cloud; the proxy adds the key), downloads
the imported model (an .rbxm of MeshParts, one per named piece) into
src/shared/MeshPieces/<Key>.rbxm and writes src/shared/MeshData/<Key>.luau:
each piece's centre and size in the model's own space. shared/Meshes places
and colours the pieces (looks from tools/mesh/looks.json); where the
MeshParts aren't there (Lune tests), plain parts of the same size stand in.
From Delivery Chaos's build_enemy.py (code only)."""
import gzip, json, os, subprocess, sys, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
model, key = sys.argv[1], sys.argv[2]
GLB = os.path.join(ROOT, "build", "mesh", model + ".glb")
BOXES = os.path.join(ROOT, "build", "mesh", model + ".json")
RBXM = os.path.join(ROOT, "src", "shared", "MeshPieces", key + ".rbxm")
OUT = os.path.join(ROOT, "src", "shared", "MeshData", key + ".luau")
API = "https://apis.roblox.com"


def curl(args, raw=False):
    r = subprocess.run(["curl", "-s", "-H", "x-api-key: dummy"] + args, capture_output=True)
    return r.stdout if raw else json.loads(r.stdout or b"{}")


req = json.dumps({"assetType": "Model", "displayName": "Hit95 " + key, "description": "Hit 95! mesh: " + key,
                  "creationContext": {"creator": {"userId": "7677100027"}}})
op = curl(["-X", "POST", API + "/assets/v1/assets", "--form-string", "request=" + req,
           "-F", "fileContent=@" + GLB + ";type=model/gltf-binary"])
if "operationId" not in op:
    sys.exit("upload failed: %s" % op)
done = {}
for _ in range(120):
    done = curl([API + "/assets/v1/operations/" + op["operationId"]])
    if done.get("done"):
        break
    time.sleep(2)
asset = done["response"]["assetId"]
print("model", asset)
data = b""
for _ in range(30):
    loc = curl([API + "/asset-delivery-api/v1/assetId/" + asset]).get("location")
    if loc:
        data = subprocess.run(["curl", "-s", loc], capture_output=True).stdout
        if data[:2] == b"\x1f\x8b":
            data = gzip.decompress(data)
        if data.startswith(b"<roblox!"):
            break
    time.sleep(3)
if not data.startswith(b"<roblox!"):
    sys.exit("not a model file")
os.makedirs(os.path.dirname(RBXM), exist_ok=True)
open(RBXM, "wb").write(data)
print("wrote", os.path.relpath(RBXM, ROOT), len(data), "bytes")

boxes = json.load(open(BOXES))
v3 = lambda a: "Vector3.new(%.3f, %.3f, %.3f)" % tuple(a)
lines = ["-- %s's sculpted mesh pieces (written by tools/mesh/build_mesh.py from" % key,
         "-- tools/mesh/models/%s.js): each piece's centre and size in the model's" % model,
         "-- own space. The MeshParts are in Shared/MeshPieces/%s." % key,
         "return {", "\tAssetId = %s," % asset, "\tPieces = {"]
for name in boxes:
    b = boxes[name]
    lines.append("\t\t%s = { center = %s, size = %s }," % (name, v3(b["center"]), v3(b["size"])))
lines += ["\t},", "}", ""]
os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, "w").write("\n".join(lines))
print("wrote", os.path.relpath(OUT, ROOT))
