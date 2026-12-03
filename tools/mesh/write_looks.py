"""Writes src/shared/MeshLooks.luau from tools/mesh/looks.json: each
sculpted piece's colour, material, see-through and animation.
A name ending in * matches by prefix, one starting with * by suffix.
    python3 tools/mesh/write_looks.py"""
import json, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
looks = json.load(open(os.path.join(ROOT, "tools", "mesh", "looks.json")))
out = ["-- Each sculpted piece's look (written by tools/mesh/write_looks.py from",
       "-- tools/mesh/looks.json): { colour, material?, transparency?, anim? }. A name",
       "-- ending in * matches by prefix, one starting with * by suffix.",
       "return {"]
for key, pieces in looks.items():
    out.append("\t%s = {" % key)
    for name, v in pieces.items():
        r, g, b = v[0], v[1], v[2]
        mat = "Enum.Material.%s" % v[3] if len(v) > 3 and v[3] else "nil"
        tr = v[4] if len(v) > 4 and v[4] else 0
        anim = '"%s"' % v[5] if len(v) > 5 and v[5] else "nil"
        out.append('\t\t["%s"] = { Color3.fromRGB(%d, %d, %d), %s, %s, %s },' % (name, r, g, b, mat, tr, anim))
    out.append("\t},")
out += ["}", ""]
open(os.path.join(ROOT, "src", "shared", "MeshLooks.luau"), "w").write("\n".join(out))
print("wrote src/shared/MeshLooks.luau")
