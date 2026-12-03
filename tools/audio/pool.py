"""Builds a local pool of licensed APM music (Creator Store search, a few
pages per word) into .cache/music_pool.json, so tracks can be picked by the
words in their own descriptions. From Delivery Chaos's pool.py (code only).
    python3 tools/audio/pool.py"""
import json, os, subprocess, urllib.parse

WORDS = ["game show", "quiz", "quiz show", "tension", "suspense", "countdown", "thinking", "puzzle", "ticking",
         "fanfare", "victory", "celebration", "happy", "upbeat", "quirky", "funky", "bouncy", "playful", "jazzy", "shiny"]
pool = {}
os.makedirs(".cache", exist_ok=True)
for w in WORDS:
    token = ""
    for _ in range(3):
        url = ("https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&maxPageSize=100&query="
               + urllib.parse.quote(w) + ("&pageToken=" + urllib.parse.quote(token) if token else ""))
        out = subprocess.run(["curl", "-s", "-H", "x-api-key: dummy", url], capture_output=True, text=True).stdout
        try:
            d = json.loads(out)
        except Exception:
            break
        for a in d.get("creatorStoreAssets", []):
            asset, c = a.get("asset", {}), a.get("creator", {})
            if c.get("name") == "APMOfficial" and asset.get("audioType") == "Music":
                pool[str(asset["id"])] = {"title": asset.get("title"), "dur": asset.get("durationSeconds") or 0,
                                          "genre": asset.get("genre"), "desc": (asset.get("description") or "").split("\\n")[0][:240],
                                          "words": sorted(set(pool.get(str(asset["id"]), {}).get("words", []) + [w]))}
        token = d.get("nextPageToken") or ""
        if not token:
            break
json.dump(pool, open(".cache/music_pool.json", "w"))
print(len(pool), "tracks")
