"""The store items' images for the Roblox website: each 3D icon
(build/icons3d, the names in client/Store.luau's Store.Icons) centred on the
game's purple in a 512x512 PNG -> build/storeicons/<key>.png.
    python3 tools/store/pad_icons.py"""
import os, re
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
store = open(os.path.join(ROOT, "src", "client", "Store.luau")).read()
block = store[store.index("Store.Icons = {"):]
block = block[: block.index("}")]
icons = dict(re.findall(r"(\w+) = \"(\w+)\"", block))
out = os.path.join(ROOT, "build", "storeicons")
os.makedirs(out, exist_ok=True)
S = 512
for key, name in icons.items():
    bg = Image.new("RGBA", (S, S))
    d = ImageDraw.Draw(bg)
    for r in range(S // 2, 0, -2):  # a soft radial: violet in the middle, deep indigo out
        t = r / (S / 2)
        c = (int(124 - 70 * t), int(58 - 34 * t), int(230 - 110 * t), 255)
        d.ellipse([S / 2 - r * 1.42, S / 2 - r * 1.42, S / 2 + r * 1.42, S / 2 + r * 1.42], fill=c)
    icon = Image.open(os.path.join(ROOT, "build", "icons3d", name + ".png")).convert("RGBA").resize((int(S * 0.78),) * 2, Image.LANCZOS)
    glow = Image.new("RGBA", (S, S))
    glow.paste((255, 230, 150, 110), (0, 0, S, S), icon.resize((S, S)).split()[3].point(lambda a: 255 if a > 8 else 0))
    glow = glow.filter(ImageFilter.GaussianBlur(28))
    bg.alpha_composite(glow)
    bg.alpha_composite(icon, ((S - icon.width) // 2, (S - icon.height) // 2))
    bg.save(os.path.join(out, key + ".png"))
    print(key, "->", name)
