# Hit 95!

A word game for Roblox: two to six players stand at lecterns round the
Core, which scores how close each clue is to a secret word using word
vectors. Get a clue to 95% without giving your word away; guess the others'
words from their clues. The design is in `docs/BUILD_PROMPT.md`; the project
notes and every decision are in `CLAUDE.md`.

One place holds everything: the Atrium (the lobby) and a chamber built for
each game.

## Getting it running (Studio)

1. Open Roblox Studio, then **File → Open from File** and pick `Hit95.rbxl`
   (never the Asset Manager).
2. Press **Play**. You spawn in the Atrium. The first time, a WELCOME card
   offers the tutorial for 500 coins (once only).
3. **A game on your own:** walk onto a pad in front of a door, press
   **+ TEST BOT** (Studio only) once or twice, then **PLAY**. The bots give
   clues and guess like real players.
4. **With more people in Studio:** Test tab → Clients and Servers → 2-3
   players → Start. Each window is one player; stand on the same pad and
   press PLAY in one of them.
5. Around the fountain: **DAILY WORD**, **CORE LAB** (practice words; as an
   admin you can type any word), **WORD BOOK**, the crates, the **STORE**
   and **HOW TO PLAY**. **LIVE GAMES** lists every game on the server with
   WATCH.
6. **Admin:** the ADMIN button (left of "?") or **P**. In Studio everyone is
   an admin (no chat commands: nothing reads chat). Tabs: Give, Powers, Trolls (lobby only), Game (end game, skip,
   time scale, tokens, overlay), Words (score, ban, pull) and Reports.
7. **Test purchases:** the store's items are live (ids in
   `src/shared/Products.luau`), so BUY opens Roblox's test purchase window in
   Studio, which costs nothing.
8. Saving works in Studio only with **Game Settings → Security → Enable
   Studio Access to API Services** (after the game is published).

## Publishing

The experience is **Hit 95!**: universe 10786777048, start place
120015992370103 (`Config.UniverseId`, `Config.PlaceId`). Version 5 went live
on 13 Dec 2026.

1. Publishing goes through Open Cloud, on the owner's yes:

       POST https://apis.roblox.com/universes/v1/10786777048/places/120015992370103/versions?versionType=Published
       headers: x-api-key, Content-Type: application/octet-stream
       body: build/Hit95.rbxl

   It answers with the version number. Running servers keep the old version
   until restarted (Creator Dashboard → Servers → Restart).
2. **The game page:** the name, description (`docs/DESCRIPTION.md`) and
   server size (24) are the start place's fields (PATCH
   `cloud/v2/universes/{u}/places/{p}`); the icon and thumbnails come from
   `node tools/promo/shoot.js` then `python3 tools/promo/upload.py`.
3. **The store:** `python3 tools/store/pad_icons.py` then
   `python3 tools/store/create_items.py 10786777048` (skips items that have
   an id).
4. **Left for the owner on the dashboard:** the genre (Puzzle) and the
   maturity questionnaire. After the first publish, run `filteraudit start`
   from the admin panel on a live server (about 2.5 hours; it resumes where
   it stopped). Watch the server log (F9) on the first games.

## Tools

Rojo 7.7.1, Lune 0.11.1, selene 0.31.0 and StyLua 2.6.0 (pinned in
`rokit.toml`). Node 22 and Playwright for the previews and art.

    stylua --check src tests
    lune run tests/compile
    for t in run core spelling match daily tutorial server_smoke client_smoke \
             world_check styles auras store crates collect progress; do
      lune run tests/$t; done
    rojo build default.project.json -o Hit95.rbxl
    lune run tests/place_check Hit95.rbxl

## Art and previews

- Textures: `node tools/tex/draw.js [name]`, then
  `python3 tools/tex/upload.py` (writes `src/shared/TexIds.luau`).
- Meshes: `tools/mesh` (see `CLAUDE.md`).
- Icons: `node tools/icons3d/shoot.js build/icons3d [group]`.
- Auras, the Core, pads and sculpture:
  `lune run tools/aura_shot build/aurashots [id|core|pads] [seconds] [flare]`,
  copy `build/tex/*.png` into `<dir>/tex`, then
  `node tools/scene/shoot.js <dir>`.
- The world: `lune run tools/world_shot build/world`, then
  `node tools/scene/shoot.js build/world`.
- The UI: `lune run tools/ui_shots build/ui_shots`, then
  `node tools/render_html.js <page>.html out.png 1280 720` (pages ending
  `_phone` are 844 x 390).
- Scores for any clue: `lune run tools/probe_scores money cash salary`.

The previews are estimates, not Roblox.
