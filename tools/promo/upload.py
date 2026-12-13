"""Puts the promo art on the game page: uploads build/promo/icon.png as the
start place's icon and the thumbnails (hit, guess) as its detail-page
previews, through Open Cloud (the proxy adds the API key).
    python3 tools/promo/upload.py
Only on the owner's yes: it changes the live game page."""
import json, subprocess, sys, time

CREATOR = "7677100027"
PLACE = "120015992370103"  # Hit 95!, the start place (Config.PlaceId)
API = "https://apis.roblox.com/assets/v1"
THUMBS = [("hit", "A player's clue LEASH hits 95% for the secret word DOG"),
          ("guess", "Players guess the secret word from clues scored by the Core")]


def curl(args):
    r = subprocess.run(["curl", "-s", "-H", "x-api-key: dummy"] + args, capture_output=True, text=True)
    try:
        return json.loads(r.stdout or "{}")
    except ValueError:
        raise SystemExit("not JSON: " + r.stdout[:300])


def upload(name, path):
    req = json.dumps({"assetType": "Image", "displayName": "Hit 95! " + name,
                      "description": "Hit 95! game page image: " + name,
                      "creationContext": {"creator": {"userId": CREATOR}, "assetPrivacy": "OpenUse"}})
    op = curl(["-X", "POST", API + "/assets", "--form-string", "request=" + req, "-F", "fileContent=@" + path + ";type=image/png"])
    if "operationId" not in op:
        raise SystemExit("upload of %s failed: %s" % (name, op))
    for _ in range(60):
        done = curl([API + "/operations/" + op["operationId"]])
        if done.get("done"):
            res = done["response"]
            print("uploaded", name, res["assetId"], res.get("moderationResult", {}).get("moderationState"))
            return res["assetId"]
        time.sleep(1.5)
    raise SystemExit("upload of %s never finished" % name)


def patch(mask, body):
    body["assetId"] = PLACE
    r = curl(["-X", "PATCH", "%s/assets/%s?updateMask=%s" % (API, PLACE, mask), "--form-string", "request=" + json.dumps(body)])
    print(mask, "->", json.dumps(r)[:300])
    return r


icon = upload("icon", "build/promo/icon.png")
patch("icon", {"icon": "assets/" + icon})
current = curl(["%s/assets/%s?readMask=previews" % (API, PLACE)]).get("previews", [])
ours = [{"asset": "assets/" + upload(n, "build/promo/%s.png" % n), "altText": alt} for n, alt in THUMBS]
keep = [p for p in current if p not in ours]
patch("previews", {"previews": ours + keep})
print(json.dumps(curl(["%s/assets/%s?readMask=previews,icon" % (API, PLACE)])))
