"""Creates Hit 95!'s game passes and developer products on Roblox
(Open Cloud), for sale, and writes the new ids into src/shared/Products.luau.
Needs the owner's yes (given 13 Dec 2026 for the prices in Products.luau) and
the experience's universe id.

    python3 tools/store/create_items.py <universeId>

Items whose id isn't 0 are skipped, so it's safe to run again. The proxy
adds the API key (header x-api-key); it needs the game pass and developer
product write permissions. Images come from build/storeicons/<key>.png
(tools/store/pad_icons.py: the 3D icons on the game's purple, 512x512).
"""

import json
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
PRODUCTS = os.path.join(ROOT, "src", "shared", "Products.luau")
ICONS = os.path.join(ROOT, "build", "storeicons")


def items():
    text = open(PRODUCTS).read()
    out = []
    for section, kind in (("GamePasses", "pass"), ("DevProducts", "product")):
        body = text[text.index(f"Products.{section} = {{") :]
        body = body[: body.index("\n}\n")]
        for m in re.finditer(r"\n\t(\w+) = \{\n(.*?)\n\t\},", body, re.S):
            key, block = m.group(1), m.group(2)
            fields = dict(re.findall(r"\b(\w+) = (\d+)", block))
            names = dict(re.findall(r'\b(\w+) = "([^"]*)"', block))
            if "price" not in fields:
                continue
            out.append(
                {
                    "kind": kind,
                    "key": key,
                    "id": int(fields.get("id", 0)),
                    "price": int(fields["price"]),
                    "name": names["name"],
                    "description": names.get("description")
                    or (f"{fields['gems']} gems for Hit 95!'s Gem Crate." if "gems" in fields else names["name"]),
                }
            )
        # one-line entries (the gem packs)
        for m in re.finditer(r"\n\t(\w+) = \{ (id = \d+.*?) \},", body):
            key, block = m.group(1), m.group(2)
            fields = dict(re.findall(r"\b(\w+) = (\d+)", block))
            names = dict(re.findall(r'\b(\w+) = "([^"]*)"', block))
            out.append(
                {
                    "kind": kind,
                    "key": key,
                    "id": int(fields.get("id", 0)),
                    "price": int(fields["price"]),
                    "name": names["name"],
                    "description": f"{fields['gems']} gems for Hit 95!'s Gem Crate.",
                }
            )
    return out


def set_id(key, new_id):
    text = open(PRODUCTS).read()
    # (the first `id = 0` after "<key> = {" belongs to that item)
    i = text.index(f"\t{key} = {{")
    j = text.index("id = 0", i)
    text = text[:j] + f"id = {new_id}" + text[j + len("id = 0") :]
    open(PRODUCTS, "w").write(text)


def create(universe, item):
    if item["kind"] == "pass":
        url = f"https://apis.roblox.com/game-passes/v1/universes/{universe}/game-passes"
    else:
        url = f"https://apis.roblox.com/developer-products/v2/universes/{universe}/developer-products"
    args = [
        "curl", "-sS", "-X", "POST", url, "-H", "x-api-key: dummy",
        "--form-string", f"name={item['name']}",
        "--form-string", f"description={item['description']}",
        "--form-string", f"price={item['price']}",
        "--form-string", "isForSale=true",
    ]
    icon = os.path.join(ICONS, f"{item['key']}.png")
    if os.path.exists(icon):
        args += ["-F", f"imageFile=@{icon};type=image/png"]
    out = subprocess.run(args, capture_output=True, text=True).stdout
    try:
        res = json.loads(out)
    except json.JSONDecodeError:
        return None, out
    for k in ("gamePassId", "productId", "id", "developerProductId"):
        if isinstance(res, dict) and res.get(k):
            return int(res[k]), res
    return None, res


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    if sys.argv[1] == "--list":
        for item in items():
            print(item)
        return
    universe = sys.argv[1]
    for item in items():
        if item["id"] != 0:
            print(f"{item['key']}: already {item['id']}")
            continue
        new_id, res = create(universe, item)
        if new_id:
            set_id(item["key"], new_id)
            print(f"{item['key']}: {new_id} (R$ {item['price']})")
        else:
            print(f"{item['key']}: FAILED {json.dumps(res)[:400]}")
            break


if __name__ == "__main__":
    main()
