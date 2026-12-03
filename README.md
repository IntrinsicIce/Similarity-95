# Hit 95! (working title)

An AI word game for Roblox: two to six players stand at podiums round the
Core, which scores how close each clue is to a secret word. Get a clue to 95%
without giving your word away. The design is in `docs/BUILD_PROMPT.md`; the
project notes and every decision are in `CLAUDE.md`.

Status: Phase 2, first playable (built 3 December 2026). Phase 1 (the Core)
is done; see the report in `CLAUDE.md`.

## Getting it running (Studio)

1. Open Roblox Studio, then **File → Open from File** and pick `Hit95.rbxl`
   (never the Asset Manager).
2. Press **Play**. You spawn in the Atrium. Walk onto a pad in front of a door.
3. **On your own:** press **+ TEST BOT** (Studio only) once or twice, then
   **PLAY**. The bots give clues and guess like real players.
4. **With more people in Studio:** Test tab → Clients and Servers → 2-3
   players → Start. Each window is one player; stand on the same pad and
   press PLAY in one of them.
5. **CORE LAB** (bottom right): pick or get a practice word and type clues to
   see their scores, the 95% list and the spelling help. In Studio you're an
   admin: type `/word` to test any word.
6. Saving works in Studio only with **Game Settings → Security → Enable
   Studio Access to API Services** (after the game is published).

## Tools

Rojo 7.7.1, Lune 0.11.1, selene 0.31.0 and StyLua 2.6.0 (pinned in
`rokit.toml`). Node 22 and Playwright for the preview renders.

    stylua --check src tests
    lune run tests/compile
    lune run tests/run
    lune run tests/core
    lune run tests/spelling
    lune run tests/match
    lune run tests/server_smoke
    lune run tests/client_smoke
    rojo build default.project.json -o Hit95.rbxl
    lune run tests/place_check Hit95.rbxl

## Concept renders

    python3 tools/fetch_fonts.py
    (cd tools/concept && npm install)
    node tools/concept/render.js ABCD wide,guesser
    node tools/concept/render_lobby.js
    node tools/concept/render_ui.js

PNGs land in `build/concept/`.

## UI previews

    lune run tools/ui_shots build/ui_shots
    node tools/render_html.js build/ui_shots/04_setter_clue.html out.png 1280 720

Pages ending `_phone` are 844 x 390. They're previews of the real HUD, not
Roblox.
