# Hit 95! (working title)

An AI word game for Roblox: two to six players stand at podiums round the
Core, which scores how close each clue is to a secret word. Get a clue to 95%
without giving your word away. The design is in `docs/BUILD_PROMPT.md`; the
project notes and every decision are in `CLAUDE.md`.

Status: Step 0 (the pitch). No game code yet.

## Tools

Rojo 7.7.1, Lune 0.11.1, selene 0.31.0 and StyLua 2.6.0 (pinned in
`rokit.toml`). Node 22 and Playwright for the preview renders.

    stylua --check src tests
    lune run tests/compile
    lune run tests/run
    rojo build default.project.json -o Hit95.rbxl
    lune run tests/place_check Hit95.rbxl

## Concept renders

    python3 tools/fetch_fonts.py
    (cd tools/concept && npm install)
    node tools/concept/render.js ABCD wide,guesser
    node tools/concept/render_lobby.js
    node tools/concept/render_ui.js

PNGs land in `build/concept/`.
