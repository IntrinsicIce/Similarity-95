# Hit 95! (working title): project notes for Claude

This file is the handoff (v4) with this game's "decisions so far" on top.
The design is `docs/BUILD_PROMPT.md`. Where the prompt and the handoff
differ, the prompt wins; where the decisions below differ from the prompt,
the decisions win.

## Decisions so far

- 2026-12-03, planning chat. Owner decisions: build the owner's word game in Roblox; remove all Korean elements ("remove all elements of korean"); a cylindrical room as the theme; clues typed freely in a text box, not chat ("they can type it in a text box instead of in chat"); "make every word possible in existence that can be accepted" (taken as every kind of word; the owner didn't object); proper nouns allowed ("you can use proper nouns like TESLA").
- 2026-12-03: the owner's room reference is a TV show's set. Build an original round chamber (build prompt section 10), never a copy.
- 2026-12-03: Roblox's text rules (enforced from 3 December 2026) shape the text design in build prompt section 8: only the game's own copies of list words are ever shown to others, the list holds gameplay words only, and `FilterStringAsync` is never run per clue or guess.
- 2026-12-03, later: "if a setter gives 8 clues below 95% a clue above 95% is automatically given randomly" (the Core's pick, build prompt section 7; the planner extended it to time-up and dropped the "no 95%, no defence points" idea), and "maybe you can put an autocorrect system like krillion in as well" (spelling help, build prompt 8.6).
- Waiting for the owner at Step 0: the assumptions in build prompt section 3.

- **3 Dec, owner (CRUCIAL, every graphic in the game): "The auras are looking mad sus and not up to my standard can you see how the cargo delivery auras are crafted", then "do this for the other graphics as well write it into claude md so you dont forget this is crucial for the game".** My first five versions of The 95 were flat UI stickers floating in the air (score chips, a dashboard gauge, letter tiles, "95%" plates), small and thinly layered. The bar is Delivery Chaos's auras (`/home/user/cargo/src/client/common/AuraDesigns.luau`, `Auras.luau`, `tools/fx/textures.js`; read Void Bloom, Seraph, Limitless before drawing any effect). The rules, for auras AND every other effect and graphic (Core effects, podium skins, clue styles, payoffs, flares, the chamber and lobby effects, icons' glow):
  - **Energy, not stickers.** Glowing effects are white line art and soft glow on alpha (wells, spirals, rings, seals, motes, shafts, strands, flames), tinted in the engine and blended with partial emission. Only real objects are solid colour images (an orb, a gem, wings, a comet), drawn like the Limitless orbs: shaded in colour, white tint, brightness about 1, in a soft glow billboard. No UI elements (chips, gauges, panels, labels, tiles) floating in the world as effects.
  - **Big.** Ground swirls 11-15 studs, shells 9-12, wings and rings up to 9-10, sky shafts about 28 tall; readable across the lobby.
  - **Dense and layered (8-15 layers).** A shimmer shell (sparks on a sphere's surface, ~60/s), a soft glow skin, light pulled inward (inward emitters, squash), orbiting objects with glowing cores and trails, gyroscope rings, a wave pulsing out every few seconds, body energy (at least 45% see-through), a light (~1, range 14-16).
  - **Contrast:** a dark ground layer under a bright counter-rotating one, so colours hold in daylight.
  - **Everything moves:** counter-rotating grounds, orbits, tumbling, pulses, flaps.
  - **Flares are staged events:** phases over ~2.4 s (rings close in, light is dragged in, a crushing burst, a flash, a shake for the wearer), matching what the aura is.
  - **No reused assets, ever (owner, 3 Dec: "Make sure not to reuse assets either").** Nothing from earlier games (Delivery Chaos, Hinge, Midnight Line, Word Frenzy: reuse their code and techniques only, never a texture, image, sound or mesh). Inside this game no two auras, aura versions, podium skins, clue styles, effects or icons share a texture, not even a glow or a spark: each draws its own (`t95a_glow`, `t95b_glow`, ...). Tests fail if two share one (tests/auras: every texture an aura uses belongs to it alone).
  - Previews (`tools/aura_shot`) and tests before the owner sees it; one sample first.

- **3 Dec, owner: the word-similarity requirements (CRUCIAL, every score in the game, at all times).** "The AI evaluates similarity ... across three dimensions":
  - **Semantic distance:** how close two words are in meaning. Antonyms often score relatively high (they share a conceptual space); completely unrelated words score low.
  - **Contextual symbiosis:** how often the two words appear together in everyday language.
  - **Relational structure:** structural links, such as a broad category and an item in it, or polysemy (a clue can score high through an unexpected second meaning).
  - The owner wrote "based on Word2Vec"; the game uses GloVe word vectors (the same family of method: vectors learned from which words share contexts). Say "word vectors" in game, never claim Word2Vec.
  - Shown in game on the HOW SCORES WORK card (`client/ScoreGuide`: the "?" beside SETTINGS, everywhere), in simple words for Roblox players (owner: "make it simple for roblox audiences"): SAME MEANING (HOT + COLD), GO TOGETHER (PEANUT + BUTTER), LINKED (FRUIT + APPLE).
  - **Owner, 3 Dec: "you dont need to have the closest 15 words linked to them you can have as many words as you like as long as it meets the similarity requirements".** 95% is no longer "one of the 15 closest": any number of words can score 95%+ if they meet the requirements. The rank-based scale (build prompt 5.3's anchors, K95 = 15) is replaced by a similarity-based one (see the session log: "The similarity scale").

- **13 Dec, owner (CRUCIAL, this game and every game from now on): "can you have a preview of the auras like in the previous delidvery game? from all my games from now on, i want a preview of the aura".** Every game with auras has a 3D preview stage: tapping any aura in the collection, owned or not, cuts the camera to a stage where a local copy of the player's own avatar wears it, big in the middle of the screen, with FLARE (plays its flare) and VIEW (hides the panels, the camera circles) and BACK. A ViewportFrame can't do it (it draws no particles). Here: `client/AuraStage` + `LobbyBuilder.previewStage` (Delivery Chaos: `AuraStage` + `DepotBuilder.previewStage`).

### Session log

- Step 0 (first build session): repo `IntrinsicIce/Similarity-95`, branch `claude/sleepy-thompson-78m9e2`. Attached Word Hinge (`IntrinsicIce/hinge`, cloned to `/home/user/hinge`) for its test harness, word pipeline, PartyService, ArenaBuilder and checks. Attaching Delivery Chaos (`IntrinsicIce/cargo`) was refused by the session's permission check; the owner needs to allow it (or attach it) before Phase 2 reuse of its Net, DataService, crates, UI kit, auras and tools.
- The Open Cloud key is present as a network secret for `apis.roblox.com` (a read of Delivery Chaos's universe returned 200 with `x-api-key: dummy`). No universe for this game yet (build prompt section 22).
- Tools installed with cargo (rojo 7.7.1, lune 0.11.1, selene 0.31.0, stylua 2.6.0). Suites: `tests/compile`, `tests/run` (Step 0 stub), `tests/place_check` (WordData only in ServerStorage, proven with a planted fault: WordData in ReplicatedStorage fails it). CI in `.github/workflows/ci.yml`.
- GloVe download host `downloads.cs.stanford.edu` answers (HEAD 200), so Phase 1 shouldn't need a network change.
- Fonts: Roblox ships Rubik, Bungee Inline, Kanit, Poppins, Audiowide, Barlow as Creator Store font families (creator Roblox; Rubik 12187365977, Bungee Inline 12187370000, Kanit 12187373592) and Nunito as a built-in family. Pitched pairings: 1) Rubik + Nunito (recommended), 2) Bungee Inline + Kanit. Neither overlaps Hinge (FredokaOne, LuckiestGuy) or Delivery Chaos (Bangers, Permanent Marker, Oswald).
- Title check (Roblox search + web, Step 0): no game or brand named "Hit 95", "So Close" or "Word Radar" found.
- Concept renders: `tools/concept` (three.js in headless Chromium, software WebGL; `render.js`, `render_lobby.js`, `render_ui.js`), JPEG copies in `docs/pitch/`. Lessons: with NoToneMapping, keep lit surfaces under 1.0 and bloom threshold at 1.0+ (bright themes blew out at 0.9); a PlaneGeometry's front is +Z, so planes placed with `faceCentre` need `rotateY(PI)`; a point light inside the Core's rings blows them out (it sits 7.5 below the Core now).
- 2026-12-02, owner during Step 0: sent the TV-show set still with "can the room bel ike this". Per build prompt section 0 it's mood only. Added concept D "The Vault" (a tall clean steel drum, white light seams, warm cage lamps, lit lounges on the gallery, two curved stairs, slim pillar lecterns) as our own take on that mood, kept clean (no concrete wear) with colour from the player strips and the Core. Waiting for the owner's pick of A-D.
- 2026-12-02, owner's Step 0 answers: "lets do C" (Showtime look), "lets try tubik nunito" (Rubik + Nunito), "no comid edge" (no comic edge lines), "hit 95 seems ok" (title "Hit 95!"), "you can allow any repo you want to attach" (attached Delivery Chaos `IntrinsicIce/cargo`, cloned to `/home/user/cargo`). Asked "shouldn't it be two places like they are teleported to a seperate gameshow? or you recommend one place": recommended one place with a "taken to the show" transition (door, spotlight, whoosh, branded fade, chamber built far away); waiting on their answer, one place is the default. Section 3 assumptions not objected to: treated as accepted. Phase 1 (the Core) started.
- 2026-12-02, owner: "ok sure lets keep it in one place but then people can see a list of ongoing games and choose to spectate". Decision: ONE place. Add a LIVE GAMES list (lobby HUD button + a board by the doors): every game in progress with host, players, Full/Quick, round and stage, time; WATCH moves you into that chamber's gallery (public info only, leave any time). Extends build prompt 11.4 (WATCH on door signs stays too). Build in Phase 5 with watching, or Phase 2 if cheap.
- 2026-12-02, text-rules research (build prompt 8.1) in `docs/TEXT_RULES.md`. Finding: Roblox's guidelines say nothing about word games; the planned clue display (8 list words in 75 s, seen by all) is not chat by their definition but fits no allowed bucket cleanly (player text needs filter + 1 per minute; presets max 12 per game). Brought the owner options A (keep, hardened), B (hidden misses: misses shown as score only, one public filtered word per stage, stages >= 60 s apart; recommended), C (ask Roblox, B as a Config switch). Waiting on the owner. Phase 1 continues (needed by every option). The nlp.stanford.edu page is unreachable (connection reset / 503); the downloads host works; the PDDL licence was confirmed on 3 Dec from the official GloVe repository's README ("Pre-trained word vectors are made available under the Public Domain Dedication and License"); see `docs/CREDITS.md`.
- 2026-12-02, owner: "lets keep it as planned" = option A. Every clue word and score is shown to everyone as in build prompt 8.2, hardened: given names and surnames blocked from the displayable list (brands, places, games, characters stay; TESLA works), the practice board shows player names and scores only (no words), the whole displayable list pre-checked with Roblox's filter, and a write-up ready for the Game Issues & Appeals page. Keep hidden misses (option B) designed as a Config switch in case Roblox objects.
- 2026-12-02, owner: "Keep going even after phase 1 until you run out of limit". Don't stop at phase ends: deliver each phase's place file and report, then carry straight on to the next phase. Publishing still waits for an explicit yes.
- Phase 1 findings so far: GloVe 2024 Dolma, centred. Anchors tuned to rank 1 = 99, 15 = 95, 100 = 85, 1000 = 60, 5000 = 30, 10000 = 15 (unrelated pairs ~10%). The scale ranks word families, so rank 15 = 15 distinct ideas. Reachability tuned to >= 8 of 15 among the 30,000 most frequent (web text ranks kid words low). Compression: PCA loses too much (128 dims = 2.1 points mean error); full 300-dim int8 = 0.09 points and 98.8% per-word agreement on 95% lists, so everyday words stay 300-dim int8 and the rare tail uses product quantisation.
- Phase 2 (first playable) built, 3 Dec: `Match` (the whole game as a state machine driven by `step(dt)` / `input`, everything sent through `opts.send` for the secrets audit), `TableService` (six pads, PLAY / countdown / host's Full or Quick, chambers built per game at `Config.Chamber.SlotSpacing`, play again, leavers, LIVE GAMES + WATCH), `ChamberBuilder` / `LobbyBuilder` (blockout), `Bots` (Studio test bots), `CoreLabService`, `DataService` (from Delivery Chaos), client `Hud` / `WorldArt` / `CameraRig` / `Kit`. Suites: match (14), server_smoke (9), client_smoke (12).
- HUD layout (3 Dec): `Hud.layout(w, h)` places every piece from the real screen size (handoff 8.1): k = clamp(min(w/1280, h/720), 0.5, 1.25) as a UIScale per piece, side columns end above the dock when they'd reach it, centred panels shrink to fit. client_smoke fails on any overlap or off-screen piece at desktop, wide phone, small phone, tablet and ultrawide (planted fault). UIScale is taken to scale about the AnchorPoint (the preview and the test assume it; check in Studio).
- Bugs caught before the owner saw them (3 Dec): `Kit.label` set `MaxText` as a TextLabel property (Roblox would error: "not a valid member"); the clue cards' LOCKED tag covered the score; the results panel stayed over the lobby and the Core Lab; scoreboard tags jammed after names. Previews: `lune run tools/ui_shots build/ui_shots` then render each page with `node tools/render_html.js <html> <png> <w> <h>` (desktop and _phone versions).
- Owner, 3 Dec: "Is there no 99% and 99.99%?", then "A": the closest word now shows 99.9% (`Config.Scale.Anchors` rank 1 and `scale.ANCHORS`), one decimal kept; above rank 1 is capped at 99.9.
- Word data fidelity fix (3 Dec): the rare tail's product quantisation (75 subspaces) was 3-7 points off near a secret (the earlier check measured everyday words only). Tried: int6/int5/int4 everyday (95% lists 97.1/94.5/88.7% the same: fail), clipped int8 (worse: GloVe carries meaning in a few big dimensions), PQ for every word (1.75 points), rotated PQ (no better), PQ150 (0.83 but 24 MB). Now each secret word carries a near list: every rare word scoring 70%+ with its exact shown score (`NEAR_MIN`, `meta.nearMin`), and any other rare word is held at 69.9% or under (`Engine.scoreClue`), so compression can never lift a far word toward 95%. Fidelity in the game vs full vectors: everyday words 0.08 mean (p99 0.4); rare words at 70%+ exact; rare words under 70% can read lower than their true score (mean 0.9 random, 3.9 for the next-nearest), never higher. Word data 41.0 MB (budget 30): everyday int8 needs 20 MB of base64 by itself, and it's server-only (loads in 0.7 s, 0.02 ms a clue).
- Owner, 3 Dec: "Continue with place 2" taken as "carry on" (Phase 2 was built and sent), so Phase 3 started.
- Phase 3 so far (3 Dec): mesh pipeline `tools/mesh` (from Delivery Chaos, code only; `node tools/mesh/export.js <model> build/mesh/<model>.glb`, `python3 tools/mesh/build_mesh.py <model> <Key>`, looks in `tools/mesh/looks.json` -> `python3 tools/mesh/write_looks.py`); `shared/Meshes` (place / piece / round / ring, plain stand-ins under Lune, preview hints MeshFile/MeshPiece/MeshCenter/MeshScale3). Models: Shapes (RoundBox, SoftBox, Torus, TorusFat, TorusThin), Core, Lectern, Chamber shell, DoorArch, Kiosk, Tree, Fountain, Hill. Textures `tools/tex` (`node tools/tex/draw.js`, `python3 tools/tex/upload.py` -> `shared/TexIds`): chamber_floor, atrium_plaza. The chamber and Atrium are rebuilt in the Showtime look; client `CoreFx` animates the Core (spin-up, segments fill, colour by band, floor ripple, 95% beam + shockwave); the ring display draws a setter card, clue rows with bars and a gold timer ring (ticks 4x a second). Previews: `lune run tools/world_shot build/world` then `node tools/scene/shoot.js build/world` (copy build/tex/*.png into build/world/tex first).
- Bugs caught by the new world checks before the owner saw them (3 Dec): the floor art's decal sat above the lift tops (it would have painted over the lifts): lifts now stand `Config.Chamber.LiftTop` (0.15) up; spectators could jump the 3.5-stud balustrade into the game (a jump is ~7): an invisible barrier now stands over the glass; the oculus sky disc floated; the dais top was 0.02 over the dais (flicker); the tunnel's end wall shared a plane with its sides; the Atrium had no edge (now a hedge ring with an invisible wall, `LobbyBuilder.HedgeRadius` 84); a kiosk stood between the spawn and the hall (kiosks moved off that sightline). `tests/world_check` (16 tests, 5 planted faults) with an oriented-box walk probe (`tests/probe.luau`; Hinge's used world boxes, which spill a rotated wall's corners over the floor). Lune note: tostring(-0) is "-0": normalise keys with `+ 0`.
- Phase 3 sound (3 Dec): 20 effects synthesized for this game (`python3 tools/audio/sfx.py build/audio`, uploaded by `tools/audio/upload.py` into `shared/SoundIds`; new audio waits in Roblox's moderation before it plays); client `Sfx` (preloaded pools, volumes evened by measured loudness), hooks `Kit.sound` and `Payoffs.sound`. Music: APM tracks picked by mood from `tools/audio/pool.py`'s pool (.cache/music_pool.json), in `shared/MusicTracks` with measured loudness: lobby "Game Show", practice "TV Quiz Countdown", clue "Cutting It Close" (swells as the clue timer runs low), guess "Puzzle Solver", results "Champion Fanfare". Settings (music, sound effects, camera shake FULL/REDUCED) from a SETTINGS button, saved through `settings.set`. tests/run fails if code plays a sound that was never uploaded or has no volume (planted), or a phase names a missing track.
- Phase 3 feel (3 Dec): lifts glide (`Config.Chamber.LiftSpeed`), results lift by placement (`PlaceRise`); cameras per build prompt 10.4; `Payoffs` (confetti, flash, clue word flying into the Core, reveal cards); the score lands after `Config.Feel.SpinUp` everywhere at once.
- Phase 4 started (3 Dec): coins. `shared/Economy.payout(row, results)` is the one source for what a game pays and why (finish, correct guesses, stages defended, 95% clues, first-clue 95%, unused tokens, place); nothing for games under 5 minutes, leavers, or players who acted in under half the stages they could (`Config.Economy`). `Match` now tracks hits95, defended, chances and acted per seat and puts them in the results rows. Server `Rewards.award` pays and saves at the results and pushes "rewards"; the results panel shows the total counting up with the reasons. `lune run tools/economy_sim [games]`: bot games measure 0.96 of an Aura Crate (250) per 4-player Full game per player (target 1 +-30%).
- Phase 4, collectibles (3 Dec): `shared/Collectibles` (20 auras, 12 podium skins, 10 clue styles), `shared/Crates` (Delivery Chaos's rules: a tier split equally, targets inside a tier, pity at 1.5x the average wait, 10 for 9, beginner's luck on the Gem Crate, PolicyService), server `Inventory` + `CrateService`, client `Collection` (tabs, odds with pity, TARGET before -> after, the reveal that climbs to the real tier and never past it). Suites crates (8), collect (8).
- Phase 4, gifts and quests (3 Dec): `shared/Quests` (9 daily quests, 3 a UTC day, the same for everyone; 6 weekly, 1 a week, paying a few gems; the welcome gift 300 coins once ever; the daily gift on a 7-day streak from `Config.Economy.Daily`, 5 gems on day 7, a missed day restarts it). Server `Services/Progress` (adapted from Delivery Chaos): `refresh`, `bump`, `addGame` (from `Rewards.award`, only for games that pay: a short or idle game counts for nothing), `claimQuest` / `claimGift` (saved at once), `waiting` (the badge), `DayOffset` for tests. Match tracks three more stats per seat for quests: `stage1` (words guessed in stage 1), `quick95` (95% within 3 of the setter's own clues in a stage), `fullDefence` (a turn nobody cracked). Client `QuestBoard` (GIFTS & QUESTS: the welcome gift, then the 7 days laid out, today's quests and the week's with bars and CLAIM), the lobby QUESTS button with a red "!", and the board opens itself once in the lobby while a gift waits; the results say "QUEST DONE: ...". Suite progress (8; across rejoins through the mock DataStore and day changes; planted faults: the welcome flag not saved, quests counted from short games).
- Phase 4, the Word Book and titles (3 Dec): `shared/Titles` (6 mastery titles from saved stats: Regular, Mind Reader, The Vault, Sharpshooter, Core Whisperer, Champion; one title per Word Book category, 17, e.g. FOOD CRITIC; presets only, no player text). Server `Services/WordBook`: `stampAll` (each envelope word a player guessed right, `Match` seat `found`, passed to `Rewards.award` as `foundOf`; +5 coins a first stamp, a page bonus of 100 + 2 x its size and its title for finishing it; only games that pay), `checkTitles`, `equip` (`title.equip`, "" takes it off), `titleOf`. `data.wordBook[word] = category`, `data.titles`, `data.title`. The client gets only its own stamps and each page's size (`bookTotals`), never the envelope list. The worn title shows over the head (`Inventory.dress`: a TitleTag BillboardGui, the character's Title attribute) and on the lectern's nameplate (chamber info `title`). Client `BookBoard` (WORD BOOK: 17 tiles with stamps/size, a page's words and reward; TITLES: every title with progress and WEAR / TAKE OFF), the lobby WORD BOOK button; the results add stamp and page lines (rows close up when there are many) and a NEW TITLE! banner. Stats in the save now count only games that pay. Previews caught: CLOSE over a row, wrapped tabs, the title text under its button, and an AutomaticSize word list the preview can't size (heights are worked out in code now).
- Phase 4, auras (3 Dec): client `Auras` (attributes Aura / AuraVariant on characters and stands; emitters locked, unlit, capped; body energy 45%+ clear; solid objects as white-tint sprites, glows marked `Glow`; turning faces on unlit SurfaceGuis; FarHide, first-person hide, `lastError`, a test clock; `Auras.flare`, staged flares with a shake for the wearer). The 95 in five versions for the owner's pick, on labelled stands in the Atrium (`LobbyBuilder.auraStands`, angles 284-340 at radius 54): A CORE CROWN, B HEAT RISING, C LOCK-IN WHEEL, D LIGHT PILLAR, E WORD COMETS. The first draft (stickers) was rejected by the owner and rebuilt the Delivery Chaos way (the graphics standard above): textures in `tools/tex/auras.js` (white line art, each version its own sheets `t95a_` ... `t95e_`, only the Core and the gem heart are solid), `node tools/tex/draw.js` then `python3 tools/tex/upload.py`. Preview: `lune run tools/aura_shot build/aurashots [id] [seconds] [flare]`, copy build/tex/*.png into build/aurashots/tex, `node tools/scene/shoot.js build/aurashots` (solid layers only: no particles, beams drawn straight, multi-image faces skipped). tests/auras (8; planted faults). Picked (see below).
- **Owner bug, 3 Dec (screenshot): "there is a weird transparent box blocking me from clicking the screen".** Cause: the GIFTS & QUESTS board opens by itself at start-up when a gift waits, and sized itself from `CurrentCamera.ViewportSize`, which Roblox can report as a few pixels during start-up, so its UIScale went to nothing (even negative) while its full-screen dim backdrop (a TextButton) caught every click. The Word Book and the collection screen sized themselves the same way. Now: `layout` ignores a screen under 320 x 240 and never scales below 0.45; boards re-fit on every ViewportSize change; the automatic opening waits for a real screen size; a click on the dark backdrop closes the board (the panel is `Active` so its own clicks stay on it). client_smoke reproduces it (a 1 x 1 layout, a backdrop click; planted fault: the old layout). Rule: never size anything from the viewport without a floor, and every full-screen backdrop must have a way out.
- **Owner's aura pick, 3 Dec: "i like light pillar and my 2nd favourite is probably core crown".** D LIGHT PILLAR is now The 95 (Sovereign; `Designs.the_95`, sheets `t95d_*`), A CORE CROWN became its own aura, Core Crown (Divine), replacing Choir of Light (another halo-of-light idea, too close to the pillar; `Designs.core_crown`, sheets `t95a_*`). B, C and E were dropped (their uploaded sheets are unused; they could become other auras if the owner wants). `Auras.TexturePrefix` maps each aura to its own sheets. The Atrium gallery (`LobbyBuilder.Gallery`) shows the built auras on stands with sign boards (the name printed on a small board at the plinth's front, `StandSign`; the floating labels were cut off and sank into the plinths in the owner's screenshot). The other 18 auras follow this standard, one by one.
- **Owner, 3 Dec (Studio screenshots): "the auras look fine but maybe you can add additional effects? it doesnt look the same as your preview", and "the buttons have a weird line below them".** Causes: (1) the grounds were thin white line art (lines ~0.1 stud wide on a 15-stud disc) that vanished at a normal camera distance in Roblox, and the "dark" layer was the same line art tinted dark, so there was no dark pool at all; the preview drew them close up and sharp. Now each aura's dark layer is a filled soft pool (`*_pool`, tested) and the bright art is bold (20-40 px lines at 1024); aura_shot also renders a 22-stud player's view (`*_far`) to judge with. More layers: The 95 has gold dust spiralling up the column, eight pulsing light spokes, sparkle flashes and light falling down the shaft; Core Crown has three satellite cores with trails, light streaming down onto you and sparkle flashes. (2) `Kit.button`'s shadow was a strip parented to the button, and Roblox draws a child over its parent, so it showed as a line under each button with squarer corners. The depth is now the button's own gradient (`Kit.depth`: a shade down the face and a darker lip along the bottom; flat when disabled); client_smoke fails on any kit button with a strip. Rule: art for the ground or anything seen from afar needs bold, filled shapes; judge it from where players stand.
- **Owner bug, 3 Dec (screenshot on a pad): "can't start game or add test bot".** Cause: `DataService.start()` was the autosave loop itself (`while true do task.wait(60) ...`) and init.server called it before `TableService.start()`, so the lobby loop (pad membership, countdowns, bots) never started and PLAY on a pad said "STAND ON A PAD". Now every `start()` hands its loop to its own thread and returns at once (`DataService.spawn`, swapped in tests), TableService starts first, and server_smoke's first test calls every `X.start()` in init.server's order and fails if one doesn't return (planted fault: the loop run inline). Rule: `start()` never blocks.
- **Owner, 3 Dec (screenshot): "it still seems like its missing something", with the auras' ground glow showing only on the stand's plinth.** Cause: the Atrium's paving art (and the chamber's floor art) was a Decal on a fully transparent 168-stud sheet. Roblox sorts see-through parts with the effects by distance, and that sheet was drawn last, over every glow, pool and ring on the floor; only the opaque plinth hid it. Now both are thin opaque cylinder slabs with the decal on the top end (`PlazaArt`, `FloorArt`; decal Face Right), drawn before any effect. Rule: never put floor art on an invisible part. Both auras also got more layers: The 95 a sky gate the shaft falls from, a rune band round the waist and four band-coloured light orbs with ribbon trails on a helix round the pillar; Core Crown a crown of light rays behind the Core, an orbit belt of light and a rune circle round the well (sheets `t95d_orb/ribbon/gate/runes`, `t95a_rays/runes/belt`).
- **The other 18 auras built (3 Dec, owner: "Carry on with the other auras").** `src/client/AuraDesigns.luau` holds them, built with Auras' toolkit (`T`, passed in by Auras.luau; it returns each aura's prefix for `Auras.TexturePrefix`). Every aura has the base (pool + bold ground, shimmer shell + glow skin, body energy, a light, a pulse) and its own signature layers, more the higher the tier, with a staged flare matching its Collectibles line: Spotlight (stage lamp cone, dust; flare sweeps), Confetti Drift (four-colour swirl, tumbling flakes; cannon blast), Neon Outline (tube beams tracing you in the camera's plane; pink double outline), Bubble Pop (rising bubbles, big bobbing bubbles; ring of bubbles pops), Marquee (two chasing bulb rings; race + gold flash), Ticker Tape (helix streamers with trails, paper falling; storm upward), Alphabet Orbit (letters orbiting; snap into W-O-R-D), Soundwave (beat rings, equalizer bars, notes; bass drop sucks in then shockwave), Crystal Facets (orbiting crystals, light pulled in; shatter and re-form), Firework Fountain (spark fountain, pops overhead; three rockets), Starburst (turning star, wheeling rays; rays stretch across the room), Storm Cell (cloud, rain, forked lightning; strike at your feet), Hologram (grid cylinder, scan ring, glitches; three copies), Jackpot (reels, coins, coin rain; reels line up, coins pour), Phoenix Script (fire-writing wings with flames, a pen of fire; wings beat, flame column), Nebula Crown (crown in nebula, stars, galaxy behind; galaxy spreads flat), Clockwork Halo (meshing gears, a ticking dial; time stops: every emitter's TimeScale 0), Supernova (white star, plasma gyroscope, corona; collapses then explodes). Sheets in `tools/tex/auras2.js` (prefixes snv_ nbc_ clk_ jkp_ phx_ stb_ stc_ hlg_ snd_ cry_ fwk_ mrq_ tkt_ abc_ spt_ cft_ neo_ bub_; `phx_wingl` is the mirrored wing, since a SurfaceGui can't flip). Flare pieces go through `flarePieces` so they leave the rig's steady lists and clear with the flare. tests/auras now runs every aura in Collectibles (20): rules, own sheets only (planted fault: Marquee using bub_mote fails twice), full cycle + flare, the flare clears. The Atrium gallery shows all 20 on stands in two arcs either side of the spawn's view of the hall (`LobbyBuilder.standAngle`, best beside the crates). Not seen in Roblox yet: the previews draw solid layers only.
- **Podium skins and clue styles built (3 Dec, owner: "Continue with the phases").** Podium skins: `shared/PodiumLooks` (the 11 non-starter skins: body / top / frame / lift colours, material, a surface sheet `pod_<id>` of its own; the colour band and wall strip keep the player's colour). The server dresses each seated player's podium when a game starts (`TableService`, `Inventory.equipped(p, "Podium")`; the folder's `Skin` attribute). The body's four sides take a Texture; the lift's round top takes a SurfaceGui image clipped round by a UICorner (a Texture on a cylinder's end face draws on the whole square, so its corners would hang off the lift: the preview showed square mats). Top tiers' signature effects are built on clients by `client/PodiumFx` with Auras' toolkit (`Auras.Toolkit`), from sheets of their own (`pfx_lava_` embers + molten glow, `pfx_galaxy_` stars up the colour strip, `pfx_gold_` glints + a coin spill when you score, `pfx_royal_` a hovering crown, `pfx_vip_` two sweeping spotlights). Clue styles: `client/ClueStyles` (9 styles: a carrier flying the clue word from the setter's lectern to the Core, then a burst at the Core when the score lands, each from its own sheets: `clp_ clb_ clr_ cll_ clf_ clc_ cln_ clg_ clw_`; Classic adds nothing). Auras now flare on big moments: a 95% clue (the setter), a correct guess and a defended stage. Studio: a TRY ON pill in the collection screen (`test.give`) wears anything. Sheets in `tools/tex/podiums.js` and `tools/tex/clues.js`. tests/styles (6): every skin dresses a real podium, effects keep the rules and follow the lift, Gold Rush spills coins, every clue style flies, bursts and clears, no prefix shared with another skin, style or aura (planted faults). Preview: `lune run tools/world_shot build/skins 11 skins` then `node tools/scene/shoot.js build/skins` (copy build/tex/*.png into build/skins/tex); `docs/pitch/podium_skins.jpg`. Not seen in Roblox yet: the particles and beams, and whether Textures project well on the lectern's mesh body.
- **The store, FLARE and the all-time wins board (3 Dec, Phase 4).** `shared/Products` (proposed prices, ids 0 until the owner says yes: VIP 299 = the VIP podium skin, only from the pass, a gold VIP tag over the head and +50% daily gift coins, `Products.VipGiftBonus`; Lucky Pass 499 = x2 Legendary+, `CrateService.lucky`; gem packs 100/550/1200/2600 for 99/449/899/1799; Starter Pack 199 once = 400 gems + Gold Rush or Neon Sign, picked first with `store.starterPick`). Coins are never sold and nothing changes scoring (tested). Server `Services/Monetization` (from Delivery Chaos: idempotent ProcessReceipt with the receipt saved first; passes on load; `shop.simulate` in Studio only, refusing random items where `CrateService.restricted`; `Progress.giftBonus` hook; `Inventory.vip` and its VipTag). Client `Store` (STORE button bottom right above CORE LAB; pass cards with OWNED, gem packs, the Starter Pack with its pick; where paid random items aren't allowed only VIP shows; a live game with id 0 says NOT ON SALE YET). FLARE: a button at the top of the left stack asks `aura.flare` (the server keeps the 8 s cooldown, CrateService.flare) and counts down; every client plays that player's `Auras.flare` on the broadcast. The wins board: `LobbyBuilder.board` (two posts, a frame, `BoardFace` with attributes Board / Title) at the hall's north-east corner (`BoardAngles.wins` 39, `daily` 141 kept for the Daily Word, radius 54); server `Services/Leaderboards` (Rewards writes the saved win total for a paying win to OrderedDataStore Hit95_Wins_v1 in the background, names in Hit95_BoardNames_v1; top ten read every minute, broadcast "board" { id, rows }, sent 3 s after joining); WorldArt draws the rows (display names only). tests/store (8, a planted receipt fault), client_smoke (store, FLARE, board), server_smoke's boot test covers Leaderboards.start. The UI preview now honours UITextSizeConstraint (it drew scaled text bigger than Roblox would, so lines wrapped in the preview only). **To put the store on sale:** the owner's yes on the prices, then create the items with Open Cloud and write the ids into Products.
- **Phase 5 started (3 Dec): Daily Word.** Server `Game/DailyWord`: today's word = the word data's schedule (`WordData.daily()`, a shuffle of the envelope words) at `(day - EpochDay) % #schedule` (`Config.DailyEpoch` 2027-01-01, day 20819, worked out without os.time(table), whose time zone differs between hosts; before the epoch the schedule just wraps). TableService passes `avoid = { [DailyWord.todayId()] = true }` so it's never dealt. `daily.get` / `daily.guess` / `daily.hint`: guesses score with `Engine.scoreClue` (the word itself or an accepted form = 100, found), repeats, non-words (with spelling choices) and SLOW DOWN refused, 95%+ = HIT 95! (was TOP 15!, renamed with the similarity scale: a 95% word isn't one of 15 any more; field `hit95`), at most 500 a day; a HINT after 25 guesses then one per 10 (`Config.DailyWord`), from a pool of words scoring 86-93 (nearest 90 first) worked out once per server per day in the background (`DailyWord.pool`, the 30,000 most frequent words); finding it pays 60 coins once a day, a streak (a missed day restarts it), saved at once. `data.dailyWord` holds only the player's own guesses (the word only once found); a test fails if the word reaches the view or the data push before that (planted leak). Today's board in `Leaderboards` (`recordDaily`: OrderedDataStore Hit95_Daily_v1_<day>, value guesses x 100000 + seconds, ascending, a player's best kept; finds counted once per player in Hit95_DailyFinds_v1; broadcast "board" { id = "daily", rows, finds }), shown on the second lobby board (DailyBoard, angle 141). Client `DailyPanel` (the box and GUESS, the last guess big with its band or HIT 95!, the 10 best guesses with bars, HINT IN n, the find with the streak, today's finds and the time to the next word). PLAY off a pad (or alone on one) now offers DAILY WORD or FIND A TABLE (`findTable`: the busiest open pad); every kiosk has a prompt that opens its screen (Daily Word, Store, Word Book, Crates, Core Lab, How to Play = three banners). tests/daily (8), client_smoke (the choice, the panel).
- **Phase 5: the tutorial (3 Dec).** A real game (`TableService.startTutorial`): the player and one bot named `Config.Tutorial.HostName` ("TUTORIAL HOST"), in chamber slots from `TableService.TutorialSlot` (50) up, not on any pad, not in LIVE GAMES; `Match` `tutorial = true`: one round (`Match:rounds()`), the player sets first (lots sort the bot last), `tutorial` in the state, `turnsDone` counted. The host plays on live servers too (Bots.think runs for tutorial tables always; for test bots only in Studio). Server `Services/Tutorial`: flags in `data.tutorial` { offered, done, forfeit }; `tutorial.offered` saved the moment the card shows; `tutorial.decline` (the second NO) gives the reward up; `tutorial.start`; the reward (`Config.Tutorial.Reward` 500, two Aura Crates) is paid once ever when the results come with both turns played and the player still there (leaving part-way pays nothing and keeps the offer); a replay pays nothing. Client `TutorialCard`: on first launch (never offered, no games) WELCOME TO HIT 95! with a +500 COINS sticker, "THIS OFFER ONLY SHOWS ONCE!", LET'S PLAY! / NO THANKS, then ARE YOU SURE? (what's lost) OK, PLAY IT! / SKIP IT; the gifts board waits for it; the HOW TO PLAY kiosk opens it in replay mode (with RULES = the three banners). The goal line shows STEP 1/4 to 4/4 in tutorial games (practice; pick and clue as setter; guess the host's word; the Extra Guess token). tests/tutorial (4), client_smoke (the offer, the steps).
- **The similarity scale (3 Dec, owner: "as many words as you like as long as it meets the similarity requirements", then "yes continue").** Root causes of the odd scores the owner sent (BUFF 97% for SHIELD, SALARY 72% and MOOLA 8% for MONEY, ABSORB 85% vs ABSORBENT 99%): web text's genres (gaming, shopping), double meanings, word forms with their own vectors, rare words with noisy vectors, and the rank-only scale (95% = the 15 closest, so broad words like MONEY had room for only 15). Now (`tools/words/scale.py`, `Engine.score`, `Config.Scale`): a clue's score is the higher of a curve every secret shares (`ABS_CURVE` / `Config.Scale.Absolute`, from the similarity itself: 0.62 = 95%) and the secret's own rank curve (rank 1 = 99.9, rank 15 = 95: every secret keeps at least 15 words at 95%+, `TOP_MIN`); the 95% list holds 15 to 60 words (`TOP_MAX`). **Hub words** (NOW, GET, THERE, THINK, REASON...) sit close to almost everything in web text, so with the shared curve they filled MONEY's 95% list: a word that is both dense (mean similarity to its 10 nearest families over 0.82) and in many words' top-50 lists (150 to 250+) loses 4x the excess density from every similarity (`hub_penalty`, a CSLS-style correction; 369 words, all filler; months and weekdays are dense but not hubs, so they're spared). The game reads it from the `Hub` module (`WordData.hub`, subtracted in `Engine.similarity`). **Relation floors** (`tools/words/relations.py`): WordNet synonyms of the secret's main sense 95%, links (category / member), opposites and other main-sense synonyms 90%, only where the related sense is one of the clue's own main senses (LETTUCE's slang sense doesn't count) and the vectors agree a little (cos 0.2+); field 9 of a secret line, `WordData.floors`, applied last in `Engine.scoreClue`. First try dropped 250 envelope words (a 10-word minimum: GIRAFFE, ZEBRA, KITE...); the 15-word minimum keeps 1,168 envelope and 197 practice words, as before. MOOLA (with no H) isn't in WordNet and stays low; MOOLAH is lifted.
- **Phase 5: admin panel, score reports, analytics (3 Dec).** Server: `AdminService` (from Delivery Chaos; no free-text announce; Trolls skip anyone in a game, `AdminService.inGame`), `GameAdmin` (Game: endgame, skip, timescale, tokens, overlay; Words: score (refused while seated), ban / unban / pull / restore), `ReportService` (FLAG on a clue at the turn's end, 5 a day, a saved queue; reviews FINE / BAN CLUE / PULL WORD / SET SCORE go live on every server through MessagingService and `Core/WordRules`). Client `AdminPanel`: an ADMIN button (admins only, left of "?") and P, tabs from `admin.commands`, ME / ALL / OTHERS / players (the pick stays lit), a box (empty = the default), the Reports tab, the overlay line, admin effects (blind, fly, noclip, spin, confetti). `Services/Analytics` + `Match:track`: PhaseSeconds, StageReached (cracked / defended), CluesTo95 (by stage), CorePick (misses / timeUp), SpellingHelp (clue / guess); logged for the game's first human player, nothing in the tutorial, never a word; sends only on a live server. `lune run tools/probe_scores money cash salary , sponge absorb` prints the game's score for any clue.
- **Phase 5: watching (3 Dec).** `TableService.liveList()` (pads only, never a tutorial): host, players, Full/Quick, round and stage, the phase in plain words (`PhaseLabels`), seconds played, watchers; the `liveGames` handler returns it. The LIVE GAMES board (`LobbyBuilder.liveBoard`): a 30 x 8.4 marquee on the drum over the doors, above the cornice (first placed on the hall front, where it would have covered doors 3 and 4's signs, which fill the band between the arch tops and the cornice: the preview caught it), on two brackets reaching the curved drum; six rows; `"board" { id = "live" }` broadcast when it changes (checked every `LiveBoardEvery` 5 s) and 3 s after joining; WorldArt draws it without rank numbers (`EmptyText` per board, `Rows` attribute fits short boards). The HUD list names the host, stage, phase and time and refreshes every 3 s while open (`Hud.LiveRefresh`). A flaky Core Lab test still expected exactly 15 words in the 95% list (one run in three): now 15 to 60, every one at 95%+.
- **Phase 6 started (3 Dec, owner: "Continue with the phase"): the Core to the graphics standard.** The 95% moment was two Neon parts (a beam cylinder, a flat wave disc): geometry, not energy. `CoreFx` now builds a rig with Auras' toolkit from sheets of its own (`tools/tex/corefx.js`, prefix `cfx_`, `CoreFx.Prefix`): steady layers (folder `CoreEnergy`: a dark pool 13.6 and a bold segment well 11.6 turning opposite ways on the 14-stud dais, a shimmer shell and glow skin round the gem, light pulled in at 16/s and up to 126/s during a spin-up, a column of light from the well into the Core, three orbiting orbs with trails; all tinted to the score's colour) and a staged 2.4 s 95% flare (`CoreFlare`: a ring closes in while light is dragged in hard, a crush flash and spark burst, a shaft up the oculus, a shockwave across the floor, sparks falling down the shaft; then cleared). client_smoke checks every layer, the pool stays on the dais, every texture is the Core's own (planted: a The 95 ribbon on an orb), the phases and the clear (planted: never cleared); tests/styles fails if any skin, style or aura shares the `cfx_` prefix. Preview: `lune run tools/aura_shot build/coreshots core <seconds after landing>` (-1 = spin-up, 0.4 / 1 / 1.7 = flare phases), copy build/tex/*.png into build/coreshots/tex, `node tools/scene/shoot.js build/coreshots` (the gem draws as a block there). Not seen in Roblox yet.
- **Phase 6: the lobby pads' energy (3 Dec).** The six pads were flat Neon discs. Client `PadFx` (sheets `tools/tex/pads.js`, prefix `lpd_`, `PadFx.Prefix`, each pad tinted in its own colour): a dark pool 12 under a bold chevron ring 10.4 turning opposite ways and a soft light, always; motes rising when someone stands on it; during the countdown a column of rising chevrons and a pulse every second, faster near zero; when its game starts a staged 2.4 s launch flare (a ring closes in, light dragged onto the pad, a flash and burst, the column shoots up and fades), seen by everyone still in the lobby; a dim slow ring while its game runs. Fed by the "lobby" push (`PadFx.update`), stepped in the lobby. A test caught a real bug first: `PadTop` is a Roblox cylinder turned onto its side, so layers built from its CFrame stood on edge: undo the 90 degree turn (any effect placed from a lobby `disc`). client_smoke (layers on the pad and flat, counter-rotation, motes, column, pulse, flare and its clear, own textures; planted: the cylinder turn); tests/styles claims `lpd_`. Preview: `lune run tools/aura_shot build/padshots pads 0.9` (pads 1-6 open, waiting, countdown, live, launching, open). Not seen in Roblox yet.
- **Phase 6: the Atrium sculpture's energy (3 Dec).** The landmark had turning rings and nothing else. Client `SculptureFx` (sheets `tools/tex/sculpture.js`, prefix `lsc_`): on the fountain's water (y 1.17, 26 across) a dark annulus pool under a bold wave-crest ring turning opposite ways and a ripple every 4 s; a shimmer shell, glow skin and light pulled into the gem; a 30-stud sky shaft falling onto it; four 3.6-stud wisps with trails climbing a helix from the water into the gem (kept clear of the plinth: 8.4 across up to 4.7); a warm light. client_smoke checks it all, including no wisp through the plinth (planted: the first radius) and own textures; tests/styles claims `lsc_`. The pads preview (`tools/aura_shot ... pads`) also writes `sculpture`. Not seen in Roblox yet.
- **Phase 6: icons, promo, launch prep (13 Dec, owner: "can you continue some things and get a build ready to publish soon").** Icons: `tools/icons3d` (renderer from Delivery Chaos, code only) with Hit 95's own Showtime finish in `render.html` (a thick deep-indigo outline #1d0d4f and a solid darker lip under the object, like the UI's buttons; no tone mapping; not Delivery Chaos's ink + white sticker border); three samples for the owner's yes in `models/samples.js` (coin, Aura Crate, WORD BOOK): `node tools/icons3d/shoot.js build/icons3d samples`. Promo: `tools/promo` (`node tools/promo/shoot.js` -> build/promo icon / hit / guess): the real Core mesh in gold on a purple stage with a gold sunburst and marquee bulbs, blocky avatars with faces drawn new, clue cards in the game's card style; every score on a card is the game's real score (`probe_scores dog paw leash , bee honey hive sting`: PAW 92.7, LEASH 95.8, HONEY 99.6, HIVE 96.9, STING 87.0); the icon has no avatars (they crowded it at icon size). `docs/DESCRIPTION.md` (926 characters). README rewritten (Studio, publishing, the store, tools). **Filter pre-check** (the text-rules promise, option A hardened): `Services/FilterAudit` + owner-only admin command `filteraudit start|stop|status` (Words tab): on a live server only (Studio doesn't filter), the word list most common first, packed under 190 characters a call, one call a second (about 2.5 h for 210,000 words), words the filter hides rechecked alone and banned live on every server (ReportService.change), progress saved in DataStore Hit95_FilterAudit_v1 and resumed; it stops when that admin leaves. Word ids start at 0 (`WordData.word(id)` is `words[id + 1]`). server_smoke tests it (planted: banning without the recheck bans context-only hits). **Text-rule scan** (build prompt 20, was missing): tests/run fails on FilterStringAsync / GetNonChatString / GetChatForUser anywhere but FilterAudit, and on Chatted / MessageReceived / OnIncomingMessage anywhere (planted). It caught AdminService's ";" chat commands (from Delivery Chaos): removed, the panel and P cover every command.
- **Live (13 Dec, owner: "you can publish everything on the experience (make sure its the latest version)", "yes the strore prices are fine", "the icon style is fine").** The owner made the experience (universe 10786777048, start place 120015992370103; `Config.UniverseId` / `Config.PlaceId`). Done with Open Cloud: version 5 published (the build with every icon); the place renamed "Hit 95!" (the owner had called it "Similarity"; the title they picked at Step 0), its description (`docs/DESCRIPTION.md`) and server size 24; the icon and two thumbnails (`tools/promo/upload.py`; in Roblox's review at upload); the store's 7 items created for sale with their icons (`tools/store/pad_icons.py`, `tools/store/create_items.py`; VIP 2120813794, Lucky Pass 2120795879, Starter Pack 3744948585, gem packs 3744948604 / 621 / 641 / 659). The icon set: 70 icons in `tools/icons3d/models` (hud, store, auras, podiums, clues, samples), `python3 tools/icons3d/upload.py` -> `shared/IconIds`; `Kit.icon`, `Kit.button{ Icon, IconOnly }` (pops over the left edge, the label moves right; SETTINGS is now an icon-only gear), `Collection.iconFor` (list, emblem; grey while locked), roll buttons show their crate, store cards their item, the wallet a coin. client_smoke checks every button's, item's, crate's and store item's icon is uploaded and none share one (planted: a missing aura icon). The store tests now check the real ids and set ids to 0 themselves for the Studio test path. Left for the owner: the genre and the maturity questionnaire on the dashboard, `filteraudit start` on a live server, Studio's API access setting for saving in Studio.
- **13 Dec, owner (screenshots of the collection and the lobby): "i need the collection in seperate tabs in the lobby", "are the aura previews supposed to be there?", "maybe you can have a list of the 3 coolest auras displayed and link it to the purchases?", the aura preview rule above, and "use your discretion to see if there's anything that can be improved" (a spawn screenshot).**
  - Three lobby buttons instead of COLLECTION: AURAS, PODIUMS, CLUE STYLES (`Hud` AurasBtn / PodiumsBtn / CluesBtn, icons `hud_auras` / `hud_podiums` / `hud_clues`), each opening its own tab.
  - The aura preview: `client/AuraStage` (a copy of your avatar, stripped of its own aura, wears the picked one at the stage; Scriptable camera, orbit for VIEW, restored on close or another tab); the stage is built far below the map's way (`Config.AuraStage`, (0, 300, -3000)): a starfield drum of 32 panels (`stg_stars`) round a marquee floor (`stg_floor`, `tools/tex/stage.js`). On the Aura tab the panel goes see-through, the emblem goes, the item's lines sit up top with a LOCKED chip, FLARE and VIEW pills; the HUD hides while any collection screen is open (`Hud.setCovered`).
  - The 20-aura gallery was the "aura previews" (the owner found it crowded the kiosks): now a showcase of the top three by tier (`LobbyBuilder.Gallery`: The 95, Supernova, Core Crown; angles 330 / 345 / 315), a gold plinth for the best, a TOP AURAS · PREVIEW & ROLL sign, and a PREVIEW & ROLL prompt on each stand (`WorldArt.onShowcase` -> `Collection.openAura`: that aura on the stage with the Gem Crate, or the Aura Crate where paid random items aren't allowed). Short of gems, a GET GEMS button under the rolls opens the store.
  - Lobby fixes: kiosk labels sized in studs (they overlapped at a distance); no trees between the spawn and the hall (angles 230-355); the spawn is a teal pad with a gold ring (the SpawnLocation itself invisible under it); the sculpture's sky shaft softer (it read as a blotchy column).
  - Tests: client_smoke (the preview: stage, camera, VIEW, BACK, other tabs, HUD restored, planted fault: a hide that leaves the camera Scriptable; the showcase prompt and GET GEMS), world_check (the stage far from the plaza and chambers, 32 starred panels, opaque floor art).
- **13 Dec, owner (screenshot of GIFTS & QUESTS): "improve this menu", then "then you have my permission to publish".** The board was text on flat cards: grey CLAIM buttons that couldn't be pressed, a grey OPENED button, a yellow strip under CLOSE, no icons. Now: the board's icon by the title; the welcome gift as a big gift with its reward as a coin icon and number; the 7 days as gift boxes (day 7 a gold one with gems, wider, gold edge), TODAY in gold with a white edge, opened days green and greyed; OPEN! in green when a gift waits, otherwise a NEXT GIFT IN countdown plate (no dead button); a STREAK line; each quest row has its own icon by the stat it counts (`QuestBoard.iconFor`: `q_<stat>`, 11 icons in `tools/icons3d/models/quests.js`, plus `gift_daily` / `gift_big`), a thicker bar with the count inside, the reward as coin / gem icons with numbers, and on the right CLAIM! (green, the row lit green) when done, "N TO GO" while not, CLAIMED (row green, icon greyed) after; section headers with the timer in a pill. Cause of the yellow strip: `Kit.button` gave every button the gold button's lip unless told otherwise, so grey buttons (CLOSE everywhere) had a gold lip; the lip is now the button's own colour darkened, and client_smoke fails on a grey button with a gold lip.
- **Live (13 Dec, owner: "then you have my permission to publish"):** version 6 published (the aura preview stage, AURAS / PODIUMS / CLUE STYLES, the top-3 showcase, the lobby fixes, the reworked GIFTS & QUESTS board).
- **Live (13 Dec, Antigravity pass, owner: "i want you to install everythiong and do it yourself"):** version 7 published — radical overhaul of all 20 existing auras, the Core (`CoreFx`), and game/lobby textures (`chamber_floor`, `atrium_plaza`, `cfx_*`, `lpd_ring`, `lsc_ring`, `stg_floor`); fixed 4 `Auras.luau` engine bugs (body-energy `Envelope` leak, `FarHide` hiding `SurfaceGui`s & `Trail`s, `FixedSize` `512x512` SurfaceGuis, bloom brightness & camera-depth billboard ordering); added 2 new showpiece auras (**Limitless** Sovereign `lmt_*` and **Eternal Eye** Celestial `ete_*`, 28 bespoke textures + 2 3D icons; 22 auras total; Atrium showcase now features Limitless, The 95, Eternal Eye); all 103 new/upgraded textures and 2 icons uploaded via Open Cloud; full Lune test suite green (`auras` 8/8, `client_smoke` 35/35, `styles` 6/6, `crates` 8/8, `collect` 8/8, `world_check` 17/17, `place_check` 4/4). See `ANTIGRAVITY_TO_CLAUDE.md`.
- **Promo shorts (14 Dec, owner: "lets stop making hit 95 reels and do some in this town reels not related to the game"):** "In this town, every lie changes your hair colour" (owner picked idea 1 of 6, "make it slightly longer", "i want more details", "the background should be populated"). `tools/promo/hair/` (vo.py ElevenLabs Adam at 1.35x, scene.html Three.js: a suburb street of 18 houses with lawns, fences, trees, lamps, cars, a town hall and 24 townsfolk; a daytime kitchen; a school playground; a town fair with a stage, tent, Ferris wheel and stalls; render.js `test` / `test 2` / `stills` / `full`; audio.py; mix.sh) -> `output/hair/town_hair_with_music.mp4` / `_voice_only.mp4`, 42.5 s. End card: FOLLOW @coralcorpgames (the logo circle shows only if `assets/profile_picture.png` exists; owner: never make our own profile picture or banner). Lesson: in 9:16 a two-shot needs the camera about 10 units away (a 6-unit shot fills the frame with one character and hides the populated background).
- **Promo reels, owner (15 Dec): "MASS PRODUCE ME REELS DO NOT STOP UNTIL YOU HIT YOUR LIMIT DO NOT ASK ME FOR APPROVAL FOLLOW THE SAME WORKFLOW", then "can you add bigger plot twists to the end".** "In this town..." reels are made with `tools/promo/town` (lib.js + one folder per story: lines.txt, story.js; `vo.py`, `render.js <slug> test|test 2|stills|full`, `audio.py`, `mix.sh`, `make.sh`). Every reel ends on a big plot twist (a reversal the viewer didn't see coming, set up earlier in the reel), not just a gag. Mix: loudnorm then a limiter at 0.72 (AAC encoding raised music-mix peaks by ~1.7 dB, to -0.2 dBFS).
- **Owner bug (15 Dec, McGrin reel screenshots): "WHY ARE THEIR HEADS SWAYING TO THE SIDE RANDOMLY", "THE SHADOWS ARE COMPLETELY NOT ACCURATE".** Causes: (1) `idle()` in the reel engines added its head sway to the head's current tilt every frame; only `pose()` reset it, so a character that walked without being re-posed tipped further every frame (up to ~0.75 rad). Now idle replaces the previous frame's sway (`_sway`, `_posed`), in `tools/promo/town/lib.js` and `tools/promo/hair/scene.html`; `node render.js <slug> audit` runs every frame without drawing and lists characters whose head would have drifted under the old code (it hit mcgrin, wish, coin, float, guard, soul, stone, smile and hair; all re-rendered). (2) The McGrin reel switched sun shadows off at sunset and drew flat black cut-outs instead, placed by hand, and left real shadows on at noon (when the story says nobody sees his shadow). Now every shadow is cast by the sun: a character whose shadow "thinks" differently has an invisible double at the same spot (colorWrite off, castShadow on) and doesn't cast itself; noon sun overhead; surfaces that must show shadows are lit materials (a cream canvas over the fair's navy backdrop; basic-material signs never show shadows); tree crowns don't cast on that street. Rule: never fake a shadow by hand; if a story needs a shadow, cast it from the scene's light.
- **Shorts (16 Dec):** the shorts playbook now lives in `IntrinsicIce/Shorts-creation` (README.md; scripts in `scripts/`). Owner: subagents allowed but sparingly, and "make sure to do that from now on": give a subagent everything inline (script, rules, checklist pasted into its prompt), never make it open files; one text review that read two files cost ~250k tokens because every subagent loads the long CLAUDE.md files. Do script checks myself; at most one subagent per video (final frame review).
- **Handoff v5 and the shorts kit (16 Dec, owner: "make a handoff file for my next roblox game, including my strict requirements of the graphics ... making it in blender this time"; "save EVERYTHING" for shorts):** `docs/HANDOFF_v5.md` (v4 + section 0: the graphics standard word for word, the aura preview rule, Hit 95!'s lessons; 5.0: the Blender pipeline, bpy 5.3.1 headless checked in the container: modelling, bevels, Cycles and software Eevee renders, FBX/glTF/OBJ export). The reel engine, every story, the music and fonts moved to `IntrinsicIce/Shorts-creation` (`tools/town`, with a no-context guide); that copy is the one to use from now on.
- Lune notes: Lune keeps Position and CFrame apart (read `CFrame.Position`); `task.defer` doesn't run inside a synchronous test loop; the mock's InvokeServer yields, so client tests wait after clicks.

---

# Handoff: building the owner's next Roblox game (v4)

Put this file in the new game's repo as `CLAUDE.md` so it loads
automatically. It's written for any genre: a word game, a horror game, a
racing game, an RNG game, an obby or something new.

The owner builds Roblox games with Claude: Rojo projects, tested with Lune
in a cloud container, published to Roblox with Open Cloud. This replaces v3
(written after Word Hinge). It keeps everything from v3 that still holds and
adds everything learned on **Delivery Chaos**, the fourth game: a co-op game
for 1-8 players with two places, procedural levels, three enemy factions and
six bosses, 21 auras, classes, vehicle cosmetics, quests, a daily
leaderboard, a tutorial, an admin panel and a store, built in seven phases
and live on Roblox.

How to read it:
- **The short version** (below): the rules that matter most.
- **Sections 1-3:** how to start, how the owner works, what exists already.
- **Section 4:** what the owner wants in any game. Treat every line as a
  rule.
- **Sections 5-9:** how to meet their bar for graphics, icons, the game
  page, UI and sound. The pipelines there are proven now.
- **Section 10:** patterns for kinds of game (a lobby and a game place,
  vehicles, co-op roles, combat, procedural levels, upgrades, gacha,
  tutorials, dailies, admin, phones). Use the ones your game needs.
- **Section 11:** every mistake made so far, what caused it, and what now
  prevents it.
- **Sections 12-13:** what to reuse, and the workflow.

Where a build prompt from the owner differs from this file, the prompt
wins. Where the owner's later decisions (kept at the top of the repo's
`CLAUDE.md`) differ from the prompt, the decisions win.

## The short version

1. **Pitch first, and show the look.** Offer two to five radically
   different, labelled options (renders, not words) and let the owner pick.
   No game code before their yes.
2. **Never reuse a look.** Not from earlier games, and not between items in
   the same game: every button, panel, texture, effect and icon is drawn
   new. Reuse code and tools only.
3. **Clean, vibrant and real.** Clean structures with no dirt or rust (the
   owner called this critical), saturated colour, sculpted rounded meshes,
   and textures drawn to the aura standard (4.1).
4. **Never ambiguous.** The player always knows what to do right now, in
   plain words, with the right key for their device.
5. **Feedback you can feel.** Every action shows what it hit, what it paid
   and what it did, with a sound in sync. Everything that acts, moves. The
   end of a round is a celebration.
6. **Uncluttered.** One layout system places every HUD piece, and a test
   fails on any overlap at every screen size. The middle of the screen
   belongs to the game.
7. **You can't see the game.** Build preview tools and automatic checks
   (each proven with a planted fault), and say plainly what you couldn't
   verify.
8. **Fix the cause, everywhere.** Answer every message, give the cause in
   one line, fix it wherever else it appears, and record it in `CLAUDE.md`.
9. **Publish only on a yes,** through Open Cloud, and report the version
   numbers.
10. **Long autonomous runs.** Keep going through the plan, commit and push
    often, keep promises, and keep the remaining plan ready for "what's
    next?".

## 1. Start here

1. Read all of this file, then the build prompt if there is one.
2. Ask which earlier repos to attach with `add_repo` (section 12), and say
   which you attach and why. The owner said "you have my express permission
   to access any repository you want". Reuse code and tools, never looks.
3. Pitch first (1.1). Write no game code until the owner says yes.
4. In the first session: install the tools, set up the test suites and
   build the preview tools, because you can't see the game (11.1).
5. **API access.** The environment may already hold the owner's Open Cloud
   key as a network secret for `apis.roblox.com` with the header
   `x-api-key` (Delivery Chaos had one; the proxy adds it). Check with one
   small request sent with `-H "x-api-key: dummy"` (the proxy replaces the
   dummy). If there's none, ask with `request_credential` (header
   `x-api-key`, no prefix; the default `Authorization: Bearer` fails with
   "Missing API Key Header"). Never ask for a key in chat. In a very long
   session `request_credential` may fail to save; the owner can add the key
   in the environment's network secrets themselves.
6. **Keep a "decisions so far" section** at the top of the repo's
   `CLAUDE.md` and add to it after every batch: each owner bug (what
   happened, why, what prevents it now), each preference, each brief saved
   for later, each publish with its version numbers, each lesson. Sessions
   run past the context limit and get summarized; that section is the
   memory that survives.
7. **Work in phases.** Each ends with a stop: send the rebuilt place
   file(s), say what changed and what you couldn't check, and ask for
   screenshots or a test. Publish only on the owner's yes (11.7).

### 1.1 Step 0: the pitch

Send a short pitch in plain words with a recommendation on each point, then
wait for a yes:
- **Title.** Check it isn't another brand's name and fits Roblox rules
  ("Hinge" is a dating app, so the game became "Word Hinge").
- **One place or two.**
  - One place (lobby and rounds in one server) when rounds are short: no
    loading screens, instant play again, and Studio can test the whole
    flow (it can't teleport).
  - Two places with reserved servers when a round is long or needs its own
    server (Midnight Line; Delivery Chaos: a lobby place, the "Depot", and
    a game place, the "Shift"). See 10.1.
- **Modes** to launch with; add more after the owner has played them.
- **The look: show it, don't describe it.** Render a style board: the
  palette, a sample panel and button, a sample prop, the main object (a
  character, a vehicle), the fonts. Make it clearly different from every
  earlier game. The owner likes to choose: on Delivery Chaos they picked
  from three radically different concept renders ("lets go with C") and
  later from five versions of one aura ("i'll go with d").
- **Collectibles and money:** the tabs, the currencies, what's in crates.
- **An honest estimate:** sessions to a first playable and to a full build,
  and what the owner must do in Studio and on the Creator Dashboard.

The owner usually says yes with one change, or adds one right after. Hinge:
"can you add another gamemode where people are solving for different
words?", which became Rush. Delivery Chaos: "yes ok", then on-foot fights,
which became Hop Out stops.

### 1.2 The shape of a build prompt

The owner plans a game in a separate planning session that writes
`docs/BUILD_PROMPT.md` and hands it over with this file (save this file as
`CLAUDE.md` and the prompt as `docs/BUILD_PROMPT.md`). Delivery Chaos's
prompt (21 sections) worked well. If there's no prompt, follow its shape:
- **read this first:** which file wins, keep every number in one Config
  module (and let simulations tune them), research before guessing,
  original names only;
- **the game in one paragraph,** and why it holds players (loops from
  seconds, to minutes, to a round, to days);
- **what the owner decided** (firm) and **what the planner assumed**
  (confirm at Step 0);
- **the pitch points;**
- **the make-or-break system,** built and measured first, then a stop
  (Hinge: the word data; Delivery Chaos: a moving van with a seated crew);
- then: a round from start to finish; roles or modes in detail; pacing;
  enemies; rewards in a round; collectibles and money between rounds; the
  world and graphics; clarity; audio; security; admin; reuse; tests and
  preview tools; the order of work with stops; what the owner must do.

## 2. The owner

- **Who they are.** They build Roblox games with Claude and test them in
  Studio, on the live game with friends, and on a phone. They play Roblox
  RNG/aura games a lot (13 rebirths and 27,000 rolls in one), so they know
  what the genre's best games look and feel like, and they judge against
  them.
- **Bug reports** come one at a time, often mid-task, sometimes in capitals
  ("bro wtf now everything is purple..", "wtf is going on", "wtf cant see
  the aura"). Every message is a real bug or request. Acknowledge each one,
  fix the cause rather than the symptom, and say in one line what caused
  it.
- **Fix it everywhere.** When they point at one problem, fix every place it
  appears and look for its relatives: "make these changes for anything else
  you think needs", "are there any other buggy things you can find based on
  my report?".
- **Screenshots and questions.** They send cropped screenshots with "is
  this ok?", "is the screen cluttered", "is this intended?", "is this a
  bug?". Look closely, answer honestly ("yes, and here's why"), check the
  code before saying something exists, and fix what's wrong. A cut-off edge
  is usually their crop, not a bug.
- **Bursts of messages** while you work (nine in twenty minutes on Hinge;
  several per batch on Delivery Chaos). Fold each into the current task and
  answer every one in your report.
- **Opinions and maths.** "is this a good idea?", "isnt 4000 rolls too much
  when its 0.10%??", "what if its lower than the average?". Work out the
  numbers, answer directly, recommend, then adjust.
- **They like to choose.** "what if you design a few variations for me to
  test out and ill pick the best out of them? make them radically
  different". Build three to five labelled versions (A-E), put them side
  by side where they can see them (Delivery Chaos: a row of labelled
  mannequins in the lobby), and wait for the pick (they answer with a
  letter).
- **Their ideas, built well.** They suggest ideas mid-stream ("what if the
  wings keep partially flickering between the wind state and this solid
  state? ... dont just flicker"). Build the intent (a smooth sweep, not a
  flicker).
- **Think for yourself.** "no i dont need big real objects moving around
  you thats not a requirement just make it suit the aura theme ... think
  for yourself if it will be appropriate". A feature in a reference isn't a
  requirement; suit the theme.
- **Long autonomous runs.** "continue with the phases", "do not stop until
  you run out of limit", "ok continue on finishing the game". Keep going
  through the plan in order without asking, commit and push each coherent
  chunk, and report at the end. They hit usage limits and come back with
  "continue" or "Try again", so nothing may be left uncommitted.
- **They keep testing while you build.** "u can continue phase 3 while i
  inspect phase 2". Carry on, and fold their feedback in as it arrives.
- **They reorder.** "wait do the rest of phase 5 first". Follow the new
  order.
- **Placeholders early, polish at the end.** "looks ok.. textures
  incomplete but thats normal since we [are] only in phase 3". By the end
  they expect every graphic reworked: "you need to polish every single
  graphic in the game and making it 10x better".
- **The bar.** "Put yourself in the shoes of a game designer with 20 years
  of experience. Do not make any mistakes." "MAke sure to polish
  everything wrong." "Make everything 10x better": not only graphics, but
  feel, sound, clarity and flow too.
- **They track promises.** "werent you gonna polish the wraps too and
  classes". Keep a list of what you said you'd do; do it, or say why not.
- **They mean exactly what they say.**
  - "Save this for when I ask, don't do anything yet": write it in
    `CLAUDE.md` and wait.
  - "I just want you to make the handover file. Do not make anything else":
    do only that.
  - "you can record it later when i ask you to when the game is finished":
    don't write it into the handoff until they ask.
- **They can't open files in the repo.** Paste any text they need into
  chat, and send images, previews and place files with the file-sending
  tool ("i cant access the description md just paste it for me please").
- **Step-by-step help** for Studio and the Creator Dashboard, click by
  click. They didn't know what "build it with Rojo" meant, and once tried to
  import a `.rbxl` through the Asset Manager.
- **Publishing.** "yes publish", "publish then continue with the phase",
  "ok finish phase 7 first then publish" each allow one publish of that
  build. Report the version numbers and remind them to restart servers.
- **References.** They send screenshots of other games for a mood or a
  quality bar ("you shouldn't copy, you should follow the theme"). Take the
  ideas, never the look, names or screens.
- **"What's next?", "what else are we left with?"** Keep the remaining plan
  current and answer with a short list: what you'll do now, what only they
  can do, what comes after launch.
- **Notes.** They want what's learned kept in the repo's `CLAUDE.md` and in
  handoffs like this one.

## 3. The projects so far

Each repo's `CLAUDE.md` lists every bug the owner found in it.

- **Word Frenzy** (`IntrinsicIce/roblox-wordle`, branch
  `claude/eloquent-wright-f8914z`): a Wordle-style game with 17 modes,
  multiplayer tables, gacha crates, admin and a café lobby. Finished.
- **Midnight Line** (`IntrinsicIce/roblox-horror`, branch
  `claude/inspiring-carson-6jpaqw`): a co-op horror game, live. A Station
  lobby (universe 10774812753, start place 104585500912172) and a Train
  place (121369495042298). Players walk into a carriage together and are
  teleported to a reserved server of dark procedural carriages, monsters
  and themed ghost stations, ending in a chase.
- **Word Hinge** (`IntrinsicIce/hinge`, branch
  `claude/quirky-darwin-powrn1`): a word puzzle game (RAIN ____ TIE = BOW),
  live. One place holding the lobby and the arenas; Classic, Race, Rush,
  Chain and Daily; 22 auras, 11 classes, 19 door designs; a store; admin
  with a queue of reported answers. Universe 10776307953, start place
  100335190442943.
- **Delivery Chaos** (`IntrinsicIce/cargo`, branch
  `claude/compassionate-cray-cebhvi`): live.
  - 1-8 players crew one giant delivery van through a city taken over by
    Robots, Critters or Pirates. Eight stations (Driver, Navigator, Gunner,
    Tail Gunner, Thrower, Cargo Master, Mechanic, Dispatcher) merge when
    the crew is smaller, and AUTO runs the unmanned ones at a basic level.
  - A round (a "shift") crosses procedural districts (five themes, three
    neighbourhoods each) with deliveries, drop shops (upgrade cards to Lv5,
    then evolutions), Hop Out on-foot fights, Garages between districts and
    a boss at the end.
  - Between rounds: the Depot lobby (garage bays to join friends; crates
    for 21 auras, 10 classes with 80 perks and 15 van wraps; a Logbook of
    64 finds; quests and gifts; the Daily Route leaderboard; mastery
    titles; the store), a Test Drive tutorial, and an admin panel.
  - Universe 10779959104: the Depot (start place 73717129925159, version 11)
    and the Shift (121496541610645, version 7).
  - `docs/BUILD_PROMPT.md` is its design, `docs/STYLE_STREETPOP.md` its art
    style, and the "decisions so far" at the top of its `CLAUDE.md` is the
    full history of every decision and bug.
  - Left: the owner sets the genre and fills in the maturity questionnaire
    on the dashboard, and tests with friends and on a phone. Later, if they
    ask: an Aliens faction and a snowy Frostpeak Pass district.
- **Parked ideas** (each its own repo later):
  - **Ghost hunt:** a small team works out which ghost haunts a dark house
    from clues (cold spots, writing, footprints, radio voices) before it
    starts hunting them. Replay from houses, ghost types and difficulty.
  - **Campfire survival:** keep a fire alive in a dark forest for several
    nights while something circles the camp. Gather wood and food in the
    dark and build up the camp; every night is harder.

## 4. What the owner wants (any genre)

### 4.1 Look

- **As good as the genre's hits.** Use the principles of viral, addictive
  games, but build an original one. Never recreate a specific game (its
  name, characters, art, levels or look). "You can innovate anything."
- **Epic, never "mid".** "the star tracers look pretty mid", "the design
  can be more epic", "remember to make it good the previous game graphics
  were a disappointment".
- **A new look for every game.** Never reuse an earlier game's graphics:
  buttons, panels, crate rolls, auras, textures, icons. "For the graphics
  like buttons crate roll and auras, make sure to not reuse the same
  graphics." Reuse only invisible plumbing. On Delivery Chaos they asked for
  "a radically different look to everything by the time im done (except
  maybe the auras)" and "Avoid reusing textures when designing the
  graphics".
- **No reused assets inside a game either.** "pls don't reuse assets in the
  auras its obvious", "stop reusing this weird effect for everything", "a
  lot of the auras have star bases". Every item gets textures of its own,
  and a test fails if two share one.
- **One style, many identities.** Everything follows the chosen style, but
  each place and each enemy faction keeps its own identity inside it ("i
  thought theres different enemies with different cities? are they all
  following the artstyle?").
- **Bright, saturated and appealing to Roblox players** wherever the genre
  allows: "make it more visually appealing for roblox audiences", "make it
  VERY VIBRANT and COLOURFUL". Hinge's dim brass hall was turned down for a
  sunny plaza ("i like the new art").
- **Clean, always (the owner called this critical).** "why are there like
  dirty stains on the structures? i want them to be clean for all
  structures", and before that "the structures look very run down".
  - Every building, wall, prop, road and vehicle looks clean and well kept:
    fresh paint, crisp white trim, glossy glass, flowers, saturated colour,
    toy-like.
  - Never stains, grime, rust runs, drips, scratches, chips, oil, cracks,
    peeling paint, blotchy noise or dark specks, and never Roblox's
    `CorrodedMetal` material, in any theme (on Delivery Chaos even the
    stormy harbour district had to be clean). Detail and shading, not dirt.
  - Back it with a test that reads the texture code and fails on grime
    (drips, scratches, chips, specks, heavy noise washes) and on rusty
    materials (5.3).
  - If a future theme seems to call for decay (a haunted house), ask the
    owner before adding any wear. The default is clean.
- **Textures as good as the auras.** "I want the textures to be as good as
  the auras", "Use the aura as the baseline for every texture from here on".
  Every texture has a palette (deep, mid, light, hot, rim, dark edge), form
  (light from the upper left, a gradient body, shading to the lower right, a
  rim light, gloss on raised parts, a dark edge so it holds in daylight) and
  layers (base material, mid detail, fine strokes, highlights); 512-1024 px;
  one design per use. Never flat clip art. No black ink grid lines on skins
  ("i dont really like the black lines it makes it look unfinished"): use
  soft bevels.
- **Real shapes.** Rounded, chunky, sculpted meshes for characters,
  enemies, vehicles and every prop the eye lands on; no grey-box blocks
  ("you should build a sculpted mesh for the enemies"). See 5.4.
- **Get the scale right.** "isnt it quite small?" was about a render that
  wasn't to scale. Show true scale, and give sizes.
- **Places radically different from each other.** "The environment in
  midnight line was very lame, do not do it like midnight line. Make the
  places radically different from each other." Each place has its own
  layout and rules, ground, buildings, props, colours, light, sky, weather,
  hazards and sounds; re-skins of one layout don't count. And "maybe you can
  have different environments after each checkpoint": the scenery changes
  at every stop.
- **A world, not a void.** "can you make it look like there's a world out
  there, the blue sky makes it feel like we're in a void". Far ground to the
  horizon, a skyline, hills, cranes, masts.
- **Light that flatters effects.** A low golden-hour sun read far better
  than a harsh noon ("maybe the depot is just too bright"); thick haze washes
  colour out; night places stay readable. Bloom, colour correction and an
  atmosphere tuned for each place.
- **Comic edge lines.** Loved on Hinge ("it makes it look like it's out of
  a comic!!"); Delivery Chaos's style went without. Ask at Step 0.
- **Fonts.** Chunky display fonts with thick dark outlines, picked per style
  (Hinge: FredokaOne, LuckiestGuy; Delivery Chaos: Bangers, Permanent
  Marker, Oswald).
- **Commit to the mood.** A cosy café (Word Frenzy); a warm, slightly
  magical locksmith's square (Hinge); a loud, playful street-art city
  (Delivery Chaos). Horror must be genuinely scary and eerie, never comical:
  darkness, eerie music throughout, a lobby that's more cheerful but still
  slightly off, dread that builds and then pays off (they loved a bright,
  cheerful station that turned out to be the scariest).
- **Lots of assets.** "Yes you can upload as many images and music as you
  want, even textures." Still ask before publishing or creating paid items.
- **Nothing that looks wrong:** nothing floating, nothing to clip through or
  walk out of, no falling into a void, no flicker (two faces in one plane),
  no prop that "looks off", nothing big and bright right in front of a
  camera.
- **Dark, but you can always see where you're going.** Light what matters.

### 4.2 Clarity

- **Never ambiguous, from start to end.** The player always knows what to
  do next: a goal line on the HUD, arrows, signs, markers on objectives.
  (On Midnight Line they didn't realise you change trains at stations.)
- **What to do right now, always.** "i feel like its not really clear what
  im supposed to do at each station". Every role, station or mode has an
  always-on line that says what needs you now, with the key for the input
  in use (keyboard, touch or gamepad), or what it's waiting for.
- **First-time explanations,** short and plain, at the moment they matter: a
  few HOW TO steps the first time a player takes a role, each enemy kind's
  first sighting, each task's own prompt.
- **Explain new moments as they start.** Delivery Chaos's on-foot fight was
  "very confusing" until it had an opening card (what to do in three
  steps), a GET READY count before any enemy, a controls line, a marker on
  the objective and a crosshair.
- **Choices shown simply.** "the decision panel can be more simple like
  money + difficulty -": each option as a name, pips for reward and danger,
  and its length.
- **Say what went wrong and how to fix it** ("its not really clear what to
  do when i die": the restart button now says "Click your button 3 times to
  restart it").
- **A short tutorial on first join,** skippable (10.8).
- **Plain words,** no AI-sounding phrasing.

### 4.3 Feel and feedback

- **Payoffs you can feel.** "there must be a euphoric feeling when players
  complete tasks and an even bigger payoff at the end"; "no impact when you
  complete the tasks" was a bug; "theres no idea what thrower parcels are
  actually hitting and how much money they give or what they add ... do
  this for all the roles". Every action shows, where it happened, what it
  hit, what it paid and what it did; successes stamp in with a sound that
  climbs with a streak; big moments flash; the end of a round is a
  celebration. See 8.5.
- **Indicators for skill moments** ("maybe driving can have indicators for
  like dodging obstacles").
- **Upgrades obvious and satisfying:** "Make them obvious", "Make it very
  satisfying and different when getting this evolution". An upgrade changes
  the model for good and plays a reveal.
- **Buttons dip slightly when pressed** ("very slight").
- **A gacha roll that builds up** before the result ("something the user
  can feel when you roll for a gacha instead of just popping up the
  results").
- **Everything that does something, moves.** "the thrower gun has no
  animations, what else has no animations?": wheels turn and steer, guns
  turn and kick, launchers recoil, conveyors run.
- **Transitions sweep, never flicker.**
- **Speed and impact:** a field-of-view kick on boost, speed lines, camera
  shake on hits (only for whoever was hit), all with a "reduce camera shake"
  setting.
- **Smooth motion.** A simulation stepped 30 times a second must be drawn
  blended between steps ("the van moves abit stuttery").
- **Short waits.** "it takes abit long for it to load from the depot into
  the shift": a branded loading screen carried across the teleport, and no
  long empty waits.

### 4.4 Sound

- Every role and action has its own sound, **in sync with the action**
  ("need sound effects for each role", "make sure the sound is synced with
  the action", "the gunner wasnt synced").
- Music for each place and moment. Licensed library tracks are fine, and
  "you can create your own music if the tracks dont work out".
- Ambience for each place, enemy voices, weapon sounds that grow with
  their level, spoken lines where they fit (callers, announcers).
- Horror: eerie music through the whole experience.
- A settings screen to switch music, sound effects and camera shake.

### 4.5 Gameplay

- **Variety and replayability:** several modes or procedural variety,
  places that each look different, and reasons to come back (a daily
  challenge, streaks, quests, a collection book, mastery titles). Kill
  repetitiveness: no task type twice in a row.
- **No content locked behind levels.**
- **Every player always has something to do** in a co-op game, and a real
  job that matters to the others.
- **Enemies must be cool.** "maybe they should do some unique things? Don't
  make them mindless zombies that just melee you (but of course some of them
  can be, the easy ones)". Each enemy type gets a signature move, a readable
  warning before it, and a way for players to turn it against the enemy.
- **Fair danger.** A visual and audio warning before anything lands;
  nothing kills you before you could know it was coming; always say what
  killed you and how to survive it; if players die too easily, weaken the
  threat; subtle first-time hints.
- **Real handling.** "i dont think the truck should automatically move
  forward, it should have realistic car physics, move when you accelerate,
  slows down when youre not pressing the accelerator and can stop
  completely". Vehicles accelerate with the throttle, coast down, brake to a
  stop and reverse slowly; steering turns the nose and tight bends need
  braking.
- **Breathing room for new moments.** On-foot fights (the owner's own idea)
  got 39 s on foot and a 4 s GET READY, and the round's other parts were
  trimmed so total length stayed the same.
- **They cut what isn't fun** (Midnight Line's Tunnel Thing: "the train
  timer is enough"). Don't argue; replace what the cut thing was doing.

### 4.6 Multiplayer

- Parties of 1-8 that compete, cooperate or play in teams; fun with 3-4.
- One set of modes everywhere and one play flow, with the **PLAY button at
  the bottom middle**. No separate solo and multiplayer menus.
- Players start in a lobby with things to do and join friends by standing
  on the same pad, in the same bay or carriage. PLAY there starts a
  countdown for everyone in it (the presser is the host, whose settings
  everyone sees); PLAY anywhere else starts a solo game.
- **Never leave anyone behind:** wait for everyone before moving on. "Play
  again" and "back to the lobby" must both work. A rejoin button brings a
  dropped player back to their crew.
- Players don't collide with each other.
- **Never fake players.** Solo uses the same modes (against your own best,
  or with roles merged: 10.3).

### 4.7 Collectibles and money

- **Gacha that drives spending:** crates with published odds and the
  coolest, most unique items at the top tiers (above Legendary: Mythical,
  Divine, Celestial, Sovereign). Just enough currency to roll, so players
  want more ("SUPER addictive").
- **Pick a target.** A player taps one aura to target it. "Make it obvious
  which aura is being picked and what percentage increase": a TARGET ring
  on its badge, "TARGETING:" on the preview, and its chance before and after
  ("0.50% -> 1.00% (x2, +100%)") beside the odds and the roll buttons. The
  boost comes out of the same tier, so the tier's published odds never move,
  and the roll uses exactly the odds shown.
- **Pity that makes sense, by one rule for every crate.** Every top tier
  gets pity at 1.5 x the average wait for that tier or better ("isnt 4000
  rolls too much when its 0.10%??", "the other paints and classes should be
  like this too"). Below the average wait most players would get the tier
  from pity rather than luck; far above it, pity never matters.
- **Auras are their favourite** (the reference game sets the bar, 5.1):
  - big enough to read from across the lobby in daylight, glowing,
    animated, multicolour; every design its own theme and its own textures;
    distinct designs, never two alike in different colours ("why is seraph
    and drake smoke like the same thing but different colours?");
  - "Make the auras so crazy that i cant believe my eyes", with anime-style
    showpieces they name (Gojo's Limitless; an eternal pinwheel eye whose
    flare raises a giant spectral warrior), built under names of our own;
  - every tier reworked, commons too ("i thought you would rework the
    common ones slightly also"); nothing that looks artificial ("the prism
    rainbow seems kinda artificial");
  - a flare (power-up burst) unique to each aura that matches its power
    ("make each aura's flare have its own unique effect ... make it make
    sense with its ability"), with impact (sound, light, camera shake for
    the wearer): "need more impact not just like raining down with no
    feeling";
  - you can always see your own avatar ("cant see myself"), and nothing
    blinds ("isnt the crown too bright", "some auras are too bright");
  - in a game with combat or abilities, each aura gets a real power and a
    small themed passive ("like how limitless doesnt allow enemies in"),
    never a plain +%;
  - a FLARE button in the lobby to show off, with a short cooldown;
  - a preview of your own avatar wearing any aura, owned or not;
  - held items (lanterns, weapons) clearly visible too.
- **Classes:** each does something unique (one perk per role in a co-op
  game); never raw stat or earnings buffs ("a pickpocket and +25% sprint"
  felt boring). Show perks as graphics, not a wall of text.
- **One tab per collectible type,** equip inside that tab, names that say
  what an item is and does.
- **A collection screen like the reference game's:** items grouped under
  rarity headings with a padlock (not owned) or a tick (worn); your avatar
  huge in the middle wearing the selected item, with its name and power;
  the odds beside it (Regular / Lucky) with each tier's pity; the roll
  buttons at the bottom. Keep the side panels and buttons small ("the
  buttons are too big", "isnt the odds and selection too big as well?") so
  the item has the middle ("there should be more space for the aura to be
  seen").
- **Mutations** are extra looks on top of the item's design, never a
  repaint; players keep every look and pick which one shows.
- **Cosmetics as good as the auras.** "Make sure the wraps are as sick as
  the auras apply the principles of design", "maybe the higher tiers can
  have some special effects?". Each top-tier cosmetic gets its own
  signature effect.
- **A unique icon for everything:** every item, crate, card, upgrade, find,
  store item and button (section 6).
- **Store items** created, iconned, for sale, with their ids in the game.
- **No free rewards on every rejoin.** Word Frenzy gave unlimited free keys
  to anyone who rejoined. A welcome gift is once ever and a daily gift once
  a day with a streak, tested across rejoins and day changes.

**The guardrail (not the owner's request; keep it).** Show the odds for
paid random items, and hide them (and the packs that buy them) where
`PolicyService` says paid random items aren't allowed. No rigged near-misses
and no fake timers: a reveal climbs the rarities up to the real result and
never past it. Never sell the soft currency for Robux if it buys random
items (coins are earned; gems are bought, so gem crates count as paid random
items). Make it compelling within those rules.

### 4.8 Owner tools and delivery

- **Admin powers.**
  - Give themselves anything; powerful trolls and abilities that last as
    long as labelled ("blind" defaults to 4 s; it once lasted far too long).
  - Grant admin to anyone in-game (owner only), saved and pushed to every
    server.
  - The panel opens and closes, every button works, it lists the players
    and keeps the chosen target (me / all / others / a name) highlighted;
    an empty amount means a sensible default.
  - Reachable mid-game, even in first person, by a visible ADMIN button and
    the P key.
  - Game commands. Delivery Chaos: start a round, give cash, spawn enemies,
    trigger finds and evolutions, heal, block damage, fill the power meter,
    toggle the autopilot, pretend there are N players, skip ahead, set the
    time scale, show the pacing overlay. Hinge: skip, reveal, theme, mode,
    end the match, and a queue of player reports.
- **A test panel in Studio** for everything the owner might want to see: a
  short test round, each enemy, evolve everything, cycle auras, classes and
  cosmetics. A button pressed before the round starts is saved and sent at
  the start, never refused with a vague error.
- **A game icon and thumbnails** in the rage-bait ad style, the
  description (pasted in chat), the genre, and store icons (section 7).
- **Every button has a working, visible icon. Every key works** for typing
  or controls.
- **Direct answers to direct questions** ("is this a bug?"; "what's my API
  key?": you can't see it, so say so).
- **Step-by-step instructions** in plain words for setup, testing and
  publishing.

### 4.9 What landed well

Repeat what worked:
- Hinge: the restyle ("i like the new art"), the lobby doors ("I like the
  starting lobby doors"; leave what they like alone), the modes ("the
  gamemodes work fine"), the comic edge lines, the word samples ("these
  puzzles seem fine"), and promo art once it had a 3D Roblox-style avatar.
- Midnight Line: the bright, cheerful station that turned out the
  scariest.
- Delivery Chaos: the first playable ("Looks good!"); the reworked Star
  Gatling evolution ("looks pretty cool, whats next?"); the Gravity Shell
  aura, picked from five versions; the second aura pass ("wow it looks
  pretty good"); storm wings that sweep between wind and solid ("lowkey
  cooking"); the third aura pass ("i like it"); the Depot ("looks good");
  the Street Pop art direction; the three sample sticker icons ("ok this
  looks good please continue").

## 5. Graphics: how to meet the owner's bar

### 5.1 The reference

At the end of Hinge the owner sent screenshots of an aura RNG game they play
("i want nicer graphics. Check the screenshot for auras, where it looks
quite realistic"): a tall column of glowing purple flame and smoke rising
from a dark swirl on the ground, white-hot near the body, with sparkles and
a lens flare; huge dark, smoky shard wings with red glints; big white
feathered wings with red and blue light rays; auras so big they fill the
screen and glow on the ground. The world was cartoony; the richness was in
soft, glowing, layered, animated textures rather than shapes. Take the bar
and the techniques, never that game's designs, names or screens.

What fell short before: Midnight Line's auras were tiny particles ("a few
red specks"), then shapes ("quite lame"); Hinge's were neon blocks, hoops
and Roblox's default sparkle texture (read as geometry, not energy).

### 5.2 Effects and auras (learned over seven passes)

Build each aura (or big effect) from several layers, all on the client:
- a ground decal of its own form (never a shared "star base"), turning
  slowly;
- body energy coming off the whole silhouette, not one spot at the feet (an
  emitter on each body part, emitting from its surface), at least 45%
  see-through and dimmer than the rest, so the avatar always shows;
- the theme's structure (wings, crowns, halos, orbs, capes, comets), drawn
  as solid images or meshes; real shapes only where the theme is a shape;
- detail (sparks, glints, small lightning), a light in the aura's colour
  (brightness about 1, range 12-20; brighter dyes the scenery), and motion
  each frame (orbits, flaps, sweeps).

Rules that came from the owner's screenshots:
- **Lock every emitter to its holder** (`LockedToPart`), or walking leaves a
  trail of flames behind ("the aura is not following me").
- **Additive layers wash out in sunlight** (white-hot purple turned to a
  lavender haze). Give the main layers partial emission (0.45-0.5),
  saturated colours from the start, and a darker layer behind for contrast.
- **Big additive particles read as clouds in daylight** ("wtf the comets
  are just clouds"). Anything that must read as an object (orbs, comets,
  wings, a warrior) is an image drawn in colour on a billboard, decal or
  SurfaceGui, with a white tint and brightness near 1, and near-solid
  ("is susanoo too transparent?").
- **Decals are lit by the sun.** Wings or capes that turn or ripple flip
  between black and white, or go see-through, when they face away from a
  low sun ("why do i only have 1 wing", "the light behind the cape keeps
  flashing between black and white"). Draw anything that turns or ripples
  on an unlit SurfaceGui (`LightInfluence = 0`, brightness 1).
- **Lightning** is straight segments of a smooth strand texture
  (`TextureMode = Stretch`), thinning, with a forked branch, re-forked
  every moment. A zig-zag texture tiled along one straight beam reads as
  white scribbles ("the white things is not lightning").
- **Not too bright.** Keep tone constants in one place (Delivery Chaos: glow
  multiplier 1, max brightness 2.5, beams and billboards at 0.55) and cap
  the rate boosts during a flare: 90 big additive particles a second,
  tripled by a power-up, piled up into white ("why is the flare for this so
  glowing").
- **Each flare is its own event that matches the power** (a wave rearing
  and crashing; comets climbing, then diving into craters; a domain
  flooding the area), with an opening blast, impact sounds, a light flash
  and a camera shake for the wearer only.
- **Every aura uses only its own textures,** checked by a test (with a
  planted fault).
- **Particles don't inherit motion** from a holder moved by CFrame
  (VelocityInheritance needs physics). On a fast vehicle, emit forward at
  its speed minus how fast each layer should fall behind, set every frame
  (fire thrown backward at 140 studs/s smeared over 80 studs).
- **ViewportFrames don't render particles,** so an aura preview is a real
  3D stage the camera cuts to: a local copy of the player's avatar wears the
  aura there (only they see it), with a VIEW mode that hides the panels and
  circles the avatar.
- **Bloom in the place file** (BloomEffect, ColorCorrection, Atmosphere),
  tuned per place; without it nothing glows ("i feel like the effects are
  quite underwhelming can you make it cooler?").
- **Homage auras** use names of our own: character and technique names
  belong to their series and could get the game moderated.
- **Try every new effect on one object first.** Hinge's "now everything is
  purple" came from a trick applied everywhere at once. On Delivery Chaos
  the first evolution went to the owner on a test dummy, then one aura
  alone, then five versions of it, before the rest.
- **Studio may not hand over your images** in a session (for example, when
  not signed in). Preload a sample at start, count only Failure / TimedOut
  (images still Loading aren't failures), retry once, warn in F9 and show a
  Studio-only notice.
- Phones low on memory may switch flipbooks off; every aura must still read
  without them (not verified on a real phone yet).

Particle settings that matter (from the creator docs):
- `FlipbookLayout` Grid4x4 or Grid8x8 (the sheet an exact multiple of the
  grid, transparent space round every frame); `FlipbookMode` Loop, OneShot,
  PingPong or Random; `FlipbookFramerate` up to 30; `FlipbookStartRandom`;
  `FlipbookBlendFrames`.
- `LightEmission = 1` blends additively (light, fire, energy); 0 is normal
  blending, which dark smoke needs (additive can't darken).
- `LightInfluence = 0` keeps an effect glowing in the dark (`Instance.new`
  gives 0; Studio's insert gives 1). `Brightness` above 1 blooms.
- Big particles (3-12 studs) that grow over their life; `Squash` for tall
  flames; `Transparency` and `Color` over life (white-hot core, full colour,
  dark edge).
- `Shape` (Cylinder, Disc, Sphere) with `ShapeStyle` and `ShapeInOut`;
  `Acceleration`, `Drag`, `SpreadAngle`; `Orientation` VelocityParallel for
  streaks, VelocityPerpendicular for flat discs; `ZOffset`; `TimeScale`.
- Beams with scrolling textures (`TextureSpeed`, `TextureMode`, curved with
  `CurveSize0` / `CurveSize1`) for rays and rings; Trails on moving things
  (they draw a streak when an object jumps: switch them off and clear them
  first).
- Rates: at most 400 a second per emitter, 100 on phones. Overdraw (many
  see-through layers on top of each other) costs the most: few, big
  particles.

### 5.3 Textures

Draw textures yourself in headless Chromium on a canvas, to the standard in
4.1, with a shared painting toolkit (Delivery Chaos's `tools/street/paint.js`:
palettes; a `form` helper for any raised shape with drop shadow, ink edge,
gradient body, inner shadow, rim light, gloss and halftone; tileable noise;
rivets, seams, stickers, tape, fur, planks) and one file per family (enemy
skins, roads, facades, murals, the lobby).
- Look at every sheet at full size, tiled 2 x 2 over its base colour, and on
  the model before uploading.
- Upload only changed sheets (hash each file), write the ids into a module
  (`StreetIds`, `FxIds`, `IconIds`), and give the UI a drawn fallback until
  an image is uploaded.
- Clean, always (4.1): structure textures start from an even soft light,
  never a blotchy wash; a test reads the texture code and fails on drips,
  scratches, chips, specks or a noise wash over 0.08, and on
  `CorrodedMetal` anywhere but an enemy.
- Skins go on a model's biggest solid parts (cap how many per model); tiny
  parts are too small for a skin; glows stay clean.
- Big walls get murals; long walls need a long, varied strip (a 16-stud
  sticker tile along a 182-stud building read as wallpaper).
- Drawing-code bugs: `String.replace` with a `$'` in the injected code is a
  replacement pattern (pass a function); seeding `rng(base + i)` per item
  lined shapes up (draw from one stream); a 0-size canvas throws; erase wear
  on its own canvas, never with `destination-out` on the sheet (it punched
  holes through the road below).
- Other sources, if ever needed: Creator Store images or a VFX pack the
  owner buys and uploads (check the asset can be used in the experience);
  never paid assets you don't own.

### 5.4 Meshes (proven pipeline)

Scripts can't set `MeshPart.MeshId`, but uploaded models work:
1. **Model** each object in three.js code (`tools/mesh/models/<snake_key>.js`
   exporting `build(THREE)` that returns named meshes; a kit of helpers:
   rounded boxes, lathes, variable-radius tubes, limbs, wheels, eyes,
   barrels, simple figures). 1 glTF unit = 1 stud.
2. **Export** to `.glb` (`node tools/mesh/export.js`) and look at it in the
   headless viewer from the front, side and back (it prints each piece's
   triangle count). Name the file after the key in snake case; the preview
   tools find it that way.
3. **Upload** as a `Model` (assets API, type `model/gltf-binary`), poll the
   operation, then download it via `asset-delivery-api/v1/assetId/<id>`
   (follow `location`; the file comes gzipped) into an `.rbxm` (a Model of
   MeshParts with their MeshContent). Rojo builds the `.rbxm` into the place
   with the mesh intact.
4. **Colour in code** from one table (`tools/mesh/looks.json` → a Luau
   module): material colours don't survive the import (parts arrive grey
   Plastic).

Facts:
- The import turns the model 180° about Y; rotate the scene by pi before
  export.
- Keep each piece under about 20,000 triangles (small rounded boxes with one
  bevel segment; a roller door once came out at 1.6 MB).
- Merge geometry without recomputing normals, or every triangle shades
  flat. A negative scale turns a mesh inside out; an open cylinder slice can
  vanish.
- Name pieces after what code needs (paint jobs repaint `WallL`; animation
  turns `Launcher`). Keep old blocks as invisible solid bodies where
  collision or hits measure from them. A Texture or Decal on a fully
  transparent part still draws, so remove it.
- Lune can't read MeshContent, so every mesh needs a plain-part fallback of
  the same size for the tests, and a place check verifies every MeshPart is
  in the built file at its size.
- Scale props per use and colour them per place; if another system renames
  parts, keep each piece's name in an attribute.
- Blocks that stay blocks can still look soft: two shared meshes (a rounded
  box, a soft box) replace any solid block that isn't neon, glass or a thin
  strip.
- Not tried yet: `EditableMesh` (up to 60,000 vertices; needs the
  dashboard's Mesh / Image APIs switch), `AssetService:CreateMeshPartAsync`.
  Scripts can't set SurfaceAppearance or MaterialVariant maps. Terrain looks
  better than parts for natural ground, but Lune can't build terrain (keep
  its height in code and test walking on that).

### 5.5 World and lighting

- **Fill the space.** Delivery Chaos's first lobby was an empty grey yard
  (the "lame" look); paths, a landmark, planters, props, signs and a skyline
  beyond the fence fixed it.
- **Face players.** Booths, doors and shops face where players walk up
  (build them in a frame with a yaw).
- **Per place:** a thin Atmosphere, Bloom, ColorCorrection (saturation
  about 0.2-0.3), a sky; night places a readable blue rather than black.
  `Lighting.Technology` (Future) is set in the project file.
- **Lamps** are warm where people gather; light the floors people walk, the
  doors and the arrows; only the nearest lights stay on when there are many
  (10.11).
- **Signs** use fewer pixels per stud on big boards (Roblox caps scaled text
  at 100 px), and sit where posts don't cover them.
- **Decorations must read from where players are.** The first faction
  decorations along Delivery Chaos's road were too small and sparse to
  notice; scale them up and space them so they're seen at speed.

### 5.6 Cosmetic art (vehicle wraps, skins)

- One tall picture per design (the whole side, 2048 x 512) with a hero
  graphic, fitted once at full height and centred, never tiled up a short
  panel; the whole object carries the design (frame, trim, glass tint).
- Window film on glass only where nobody looks out through it.
- Display vehicles (lobby showpieces) get tinted, mostly solid glass:
  clear glass showed an empty inside.
- Higher tiers add a signature effect each, from textures of their own.
- Underglow points down at the ground (a PointLight in the skirt lit the
  van's inside and washed every station pink).

## 6. Icons

### 6.1 The bar

The reference game's HUD: a flaming phoenix, a red cart with a "!" badge, a
navy book with gold corners, a glowing blue orb, golden sparkles, a golden
ticket, a leather backpack, a big blue die between golden sceptres, golden
scales; currencies as a faceted ruby, a crystal, a gold coin and a clover.
Why they work: one object each with its own silhouette and no tile behind
it; rendered 3D with soft gradients, gloss, a rim light and a three-quarter
turn; a thick dark outline and a soft shadow; details that read at 80 px;
labels, counts and red badges as UI on top, never baked in; the main action
bigger than the rest, bottom middle.

The owner rejected Hinge's SVG icons on raised square tiles ("very ai
generated and cubular": "3D" meant a rendered object, not a raised tile),
one icon shared by every aura ("Can the aura icons and stuff not be all the
same??"), and Midnight Line's icons ("lame").

### 6.2 The proven pipeline (approved on Delivery Chaos)

- `tools/icons3d`: one three.js model per icon (files of models grouped by
  family; shared helpers for gloss, metal, glow, rounded boxes, extruded
  shapes, stars, flames, bolts, sparkles), rendered in headless Chromium
  with MeshPhysicalMaterial (clearcoat) and an environment map, then given
  a sticker finish: an ink outline, a white sticker border and a soft
  shadow, cropped to the object (render large, about 1024 px, and scale
  down).
- Show **three samples** next to the reference first, and make the set
  after a yes ("ok this looks good please continue").
- Contact sheets (`tools/icons3d/sheet.py`) show each family on dark and
  light backgrounds. Look at every one and fix what misreads: a plough that
  read as an open book, a dish that read as a hat, a see-through glow
  sphere that rendered as a dark bubble, a cyan flame that bloomed to a
  white blob.
- Upload as `Image` (the Image id comes straight back), write the ids into
  `IconIds`, keep a drawn fallback, and test that every item, card, find,
  button and crate has an uploaded icon and that none share one.
- Icons pop out over a button's left edge (give the row room) or a card's
  corner; locked items show grey.
- Store items on the Roblox website take a 512 x 512 padded PNG.

## 7. Promo art and the game page

- **Style:** rage-bait game ads. The game's hook, painfully obvious at
  thumbnail size, with a hook title ("CAN YOUR CREW DELIVER THIS?!", "ONLY
  1% CAN SOLVE THIS!", "99% GET THIS WRONG"); no comparison layout. Show the
  idea plainly (Hinge: just the two words with the gap, using puzzles with
  one obvious answer; "i dont think fire and shop is obvious").
- **"can't you generate your own screenshot? make sure its super high
  quality"** and **"make it VERY VIBRANT and COLOURFUL"**: render the scene
  in three.js with the game's real meshes and art (Delivery Chaos: the real
  van in a wrap, real enemy shapes, parcels, coins), a sunburst sky and big
  outlined display text. No tone mapping (ACES washed the colours out); a
  room environment map for gloss; bloom only above 1. A blurred screenshot
  of the game's own lobby also works as a background (Hinge).
- **Real Roblox-style avatars** ("make it look more roblox like, the avatar
  should be a roblox model"): blocky avatars built from parts with drawn
  faces (screaming with hands on cheeks, panicking, grinning); never someone
  else's thumbnail.
- **Upload with Open Cloud:**
  - each image as an `Image` with `"assetPrivacy": "OpenUse"` in
    `creationContext`;
  - the icon: PATCH
    `assets/v1/assets/<startPlaceId>?updateMask=icon`
    with the body
    `{"assetId": "<startPlaceId>", "icon": "assets/<imageId>"}`;
  - the thumbnails: the same call with `updateMask=previews` and the whole
    ordered list (it replaces the list, so read the current one with
    `readMask=previews` first);
  - players see them once moderation passes. Delivery Chaos's
    `tools/promo/upload.py` does it all.
- **The description:** under 1,000 characters, plain words: the hook, each
  mode in a line, how to play with friends, the collectibles. Paste it into
  chat. Set it on the start place, since the game page shows the start
  place's description: PATCH
  `cloud/v2/universes/<universeId>/places/<placeId>`
  with an update mask.
- **The genre** and the maturity questionnaire are set by the owner on the
  Creator Dashboard; tell them, click by click.
- Briefs given early ("Save this in your memory for when i ask you to
  create the icon, dont do anything yet") go into `CLAUDE.md` and wait.

## 8. UI and HUD

### 8.1 One layout for the whole HUD

Delivery Chaos's HUD kept overlapping while each piece picked its own spot,
until the owner said "maybe you can just rebuild the whole ui so it doesnt
keep ahving these problems". What fixed it for good:
- One layout module places every HUD piece each frame, from zones computed
  off the real screen size (top, top right, right column, left column top
  and bottom, a bottom dock in rows, touch-control blocks), with priorities
  for who gets the space and groups where only one piece shows at a time.
- A piece that doesn't fit is moved off screen and listed, never drawn over
  another; panels may shrink, down to a floor (0.6 scale).
- A test forces every optional piece on, for every role or state, at
  desktop, wide phone, small phone, tablet and ultrawide sizes, and fails on
  any overlap, anything off screen or in the bottom bar's strip, or a
  must-show piece dropped (with a planted fault).

### 8.2 Rules the owner's screenshots taught

- Roblox's own buttons sit along the top (respect
  `GuiService.TopbarInset`); the top-left corner is the chat: keep it
  clear. Roblox's player list can cover your HUD: turn it off where it
  isn't needed.
- The middle of the screen belongs to the game (the road, the aura, the
  avatar); panels go to the sides and stay small.
- A full-screen panel hides the HUD under it and dims the world.
- Disabled buttons look disabled (flat grey, no shadow): IN PROGRESS looked
  clickable.
- `UIListLayout` sorts by Name unless `SortOrder = LayoutOrder` (station
  tabs came out alphabetical). Rows that don't fit shrink (eight 170 px
  tabs ran off a 1240 px bar).
- A UIStroke on a text button strokes its text unless its
  `ApplyStrokeMode` is `Border`; dark text inside a dark outline reads as a
  blob.
- Roblox caps scaled text at 100 px.
- A mouse locked to a crosshair must be freed whenever a click is needed
  (dialogs, pickers, restart buttons, the admin and test panels).
- Hints sit on a backing card; timed messages clear themselves when their
  updates stop; a big panel shows only to the player who can act (others
  get a one-line strip); keep labels short ("HEAT", not a sentence).
- Never show developer readouts to players (a measurement overlay showed to
  everyone).
- The UI preview can't draw RichText: build mixed text from separate
  labels.
- Dialog buttons the same width, centred, inside their panel (Hinge's Leave
  dialog was off centre).

### 8.3 Camera

- Every role's camera sees its job. Delivery Chaos: the driver sees the road
  ahead (a chase camera 30 studs up and 42 back, looking 70 ahead; at 13.5
  up behind a 12-stud van the road was hidden for 70 studs); the thrower's
  view turns to both sides; the gunner sits over the turret with their own
  gun faded.
- Fade, on that screen only, whatever sits between the camera and the
  subject (`LocalTransparencyModifier`), but never the ground or low road
  decks (fading them showed the void) and never enemies.
- Hide the player's own avatar on their screen when a camera sits near
  their head.
- Keep cameras at least 4 studs from big neon parts: with bloom, a near neon
  slab becomes a white box (tested).

### 8.4 Settings

Music, sound effects and camera shake (Full / Reduced), saved in the
player's data and applied at once; reduced shake scales every shake in the
game.

### 8.5 Payoffs

- A world pop where it happened (the money, the reason, what it did) for
  everyone; for the player who did it, a stamp: the word slams in over
  turning rays, the money counts up, a STREAK chip grows with each success
  within a few seconds, the chime climbs with the streak; big moments flash
  gold. Failures say what to do better ("MISSED: Land it inside a door's
  rings").
- One source of truth for every pay reason and its line; a test fails if a
  reason has none.
- The end of a round: a title slams in with a shake, totals count up with
  ticks, coins burst, confetti, NEW BEST!, then the results deal in row by
  row (your own row marked YOU!); a tap skips.

## 9. Sound and music

- **Sound effects: synthesize your own** (Python and numpy: tones, filtered
  noise, envelopes; one script per family: core sounds, each role's sounds,
  weapons by level, impacts, an evolve fanfare), check loudness with
  ffmpeg, upload as `Audio`, write the ids into `SoundIds`. New audio waits
  in Roblox's moderation review before it plays.
- **Play them in sync.** Roblox starts a Sound only once its audio has
  loaded, so a new Sound per play came late ("the gunner wasnt synced").
  Preload a small pool of Sounds per id at start (ContentProvider) and play
  them round robin; play the player's own action on the press, not when the
  server answers.
- **Music:** licensed library tracks (Roblox's APM library is free in any
  experience), picked by mood from a searched pool, each stored with its
  measured loudness so they all play at one level; one track at a time,
  crossfaded; a results sting over a dip.
- **Music that reacts.** A danger level (enemies near) fades in a
  same-length stem of the same recording where one exists (a no-percussion
  mix under the full mix, kept in sync), or opens a filter and swells the
  track. A drum loop laid on top clashes with tracks at other tempos.
- **Ambience per place** from ProSoundEffects (licensed), quiet under the
  music; enemy voices on spawn and defeat, with a minimum gap.
- **Weapon sounds grow with the level,** with a heavy layer at high levels
  and a big blast once evolved.
- **Spoken lines** with `AudioTextToSpeech` wired (`Wire`) to an
  `AudioDeviceOutput` for 2D sound to one player: pre-written text only (up
  to 300 characters), one voice per character, the line also shown as a
  caption. It's throttled (per experience 1 + 6 x players a minute; 4 a
  second per client) and may fail in Studio ("InvalidUser") while working
  live.
- Code that tests run can't read `Sound.IsPlaying` (Lune has no default for
  it): keep your own played flags.
- Files from asset delivery can come gzipped: gunzip before ffprobe.

## 10. Patterns by kind of game

Use the ones your game needs. Each was built and tested on Delivery Chaos
unless it says otherwise; the module names point at its code.

### 10.1 A lobby place and a game place

- Two Rojo project files build two places from one repo: `src/shared` for
  data and rules, `src/server/common` and `src/client/common` beside
  place-specific folders, `src/first` for ReplicatedFirst. Both places in
  one experience, their ids in Config. Open Cloud has no "create place"
  call: the owner adds the second place in Studio, then you publish to it.
- **Joining friends:** stand in a bay (or on a pad, or in a carriage). The
  first PLAY makes that player the host and starts a 15 s countdown for
  everyone in the bay; the bay's sign shows the host's settings and the
  headcount ("MEDIUM · HARD · CRITTERS · 3/8"); leaving or CANCEL stops it;
  the ninth player is turned away; PLAY outside a bay goes solo.
- **Settings travel in MemoryStore** under a round id; the teleport data
  carries only the id. The game place reads it, waits for the crew (about
  15 s), then starts.
- **A loading screen carried across the teleport:** built in the lobby,
  handed to `TeleportService:SetTeleportGui`, picked up in the game place
  by a ReplicatedFirst script (`GetArrivingTeleportGui`), held until the
  client says it's ready ("Waiting for your crew"), and gone after 45 s
  whatever happens. Frames and text only (images can't load during a
  teleport).
- **Rejoin:** save the last round's id and time; a REJOIN CREW button works
  inside a window; clear it when the results show.
- **Play again and back to the lobby** both wait for everyone.
- **Studio can't teleport:** anything client-side that moves a player needs
  a way back, and the lobby's "setting off" cover gives up by itself.
- **Saves:** session-locked, with a hand-off when a player moves between
  places (Delivery Chaos `DataService.handOff` / `reclaim`).

### 10.2 Vehicles and moving platforms with players aboard

- **Don't use Roblox physics** for a vehicle full of seated players
  (flipping, passenger jitter). Simulate it in road space (distance along
  the route, sideways offset, heading) at a fixed 30 ticks a second on the
  server, with the vehicle drawn from the result.
- **The driver's client predicts** with the same simulation from its own
  inputs (tick-stamped, queued) and reconciles from server snapshots.
  Everything that can block the vehicle (obstacles, spikes, hazards) goes
  through one function, so the server, the prediction and the autopilot
  all see it, or they disagree.
- **Draw it blended** between the last two simulation steps (drawn at the
  last step it sat still every other frame at 60 fps).
- **Seats while it moves** (walking on a moving platform jitters); walking
  aboard is fine when it's stopped.
- **Real handling** (4.5): throttle, coasting drag, brake to a stop, slow
  reverse (about a fifth of top speed), steering by a kinematic bicycle
  model that steers less at speed; drifting fills a boost meter.
- **An autopilot** drives when nobody is at the wheel: it plans by running
  the real simulation a couple of seconds ahead in each lane, with slow and
  stop options behind traffic.
- **Draw everything else relative to the vehicle you draw** (a drone at the
  hatch stays at the hatch on the predicted van).
- **Snapshots carry every timer the client shows** (an attack's real lock
  time), or the warnings drift from what the server does.
- **Seeded random numbers of your own** (not Roblox's `Random`), so the
  server, every client and the tests build the identical road.
- **Animate welded parts** with anchored local copies placed from the root
  every frame (hide the welded original on that screen): wheels spin and
  steer, guns turn and kick, brake lights flare.
- **Feel:** FOV kick on boost, speed lines, hit shake, engine pitch with
  speed, tyre squeal, a boost whoosh, a horn.

### 10.3 Co-op with roles

- Every player has a real job that matters to the others (one player's
  marks make another's shots count).
- **Roles merge with fewer players** into posts: a table for each crew size
  covers every role exactly once; when someone leaves, keep as many roles in
  place as possible and say "You now also run ...". AUTO does unmanned
  roles at a basic level.
- **A pacing Director,** shared by the server and a simulation tool: each
  post gets its next task just before it runs dry; inside a post the role
  furthest behind its share goes first; shuffle bags with no type twice in
  a row (unseen types first each stage); calm / build / spike / release
  shapes; enemy tasks fit an enemy cap; quick variants when one player holds
  many roles. The simulation checks every crew size and length: busy at
  least 85% of the time, waits of 6 s at most, at least four task types per
  role per stage, and balance between players.
- A task that can't be staged is cancelled, not counted (it once showed the
  same task twice in a row).
- **Lifecycle events reach every system:** the Director never reset its
  once-a-district limits until it was wired to the district change.
- **Each role:** an always-on brief, HOW TO steps on the first visit, a
  camera that sees its tool, a key per station (number keys), a badge on its
  tab when something needs it.

### 10.4 Combat and enemies

- **Factions x archetypes:** each faction names its kind for each archetype
  (snatcher, rammer, trapper, disruptor, shooter, tank, swarm), so behaviour
  runs by archetype and faction traits add twists (a weakness; scattering at
  the horn). Code checks the archetype, never a specific kind.
- **Every enemy:** a signature move; a telegraph the difficulty keeps above
  a minimum time; a counter (brake and a rammer overshoots and crashes,
  "Outsmarted!"; whack a claw and the drone spins into an easy shot).
- **Attack windows scale with the situation:** a lock 0.8 s ahead couldn't
  be braked out of at crawling speed, so the lead grows as the vehicle
  slows. Attackers don't line up on something that can't dodge (a parked
  vehicle).
- **Elites** with modifiers and a bounty; **bosses** with phases, a task for
  every role in each phase, an arena of their own and a big finish.
- **Outlines** (the owner's idea): enemies in red-pink that shows through
  walls, objectives in yellow that doesn't; only the nearest few (Roblox
  draws about 31 Highlights).
- **Clarity:** each kind's first sighting gets a hint; kills say what the
  enemy can't do now; faction voices; a defeat effect per faction.
- **On foot:** health bars, a crosshair, a GET READY before the first
  attack, arenas built on the server with real collisions.
- **From Midnight Line (monsters):**
  - never invisible: character models keep their meshes in Accessory
    objects, so never strip them; a model with nothing visible counts as not
    loaded; give each monster a faint light;
  - never through walls: catch only with line of sight and 3D distance (a
    flat distance let one kill players on the roof); no straight-line moves
    through walls; bodies don't poke through walls;
  - feet on the floor: stand models on their foot parts, not the bounding
    box;
  - danger builds up with a warning (looking away drains it), with meters,
    sounds and a darkening screen;
  - events happen where most players are, not wherever the leader is;
  - non-monster deaths (fell, left behind) get their own text.

### 10.5 Procedural levels and routes

- **Build chunks ahead and recycle them behind** (shorter distances on
  phones); everything seeded.
- **Places differ by their generator's rules,** not only their skins (twisty
  narrow streets, wide straights, a coast road, container canyons), within
  what the game's systems need (Delivery Chaos's road stayed flat and three
  lanes wide).
- **Leave room to manoeuvre:** a 34-stud van needs about 48 studs to change
  lanes, so obstacle gaps never shrink below that.
- **Keep turns within limits** (Delivery Chaos kept every road within 1.4
  radians of its district's direction, so square corners never doubled
  back).
- **Checks:** chunks join with no gaps; nothing in a lane or path below
  head height; nothing solid that shouldn't be; night streets lit; no two
  places sharing more than a third of their looks; enough rounded or
  sculpted props in each place.
- **The scenery changes at every checkpoint;** bosses get arenas of their
  own.

### 10.6 Upgrades during a round

- **Upgrade cards** with an icon, a name that says what it does, one plain
  sentence, a rarity colour and a visible change on the model.
- **Lines to Lv5, then an evolution** that changes the model for good and
  plays a reveal (a flash, a banner in the line's colours, a sound, parts
  popping on, a camera shake); several at once play one after another.
- **Effects and sounds step up** with the level.
- **Offer rules:** one card always continues a line; every role comes up
  regularly; an economy simulation checks a focused player reaches an
  evolution in a short round on free picks alone.
- **Send the whole state every time** (a partial update wiped the client's
  evolutions).

### 10.7 Gacha and collectibles

- **Crates:** published odds equal the rolled odds; a tier split equally
  between its items; pity per tier (1.5 x the average wait for that tier or
  better, rounded); beginner's luck on a first paid crate; 10 for the price
  of 9; duplicates refunded; a luck pass; the target system (4.7).
- **A reveal you can feel** that climbs to the real result and never past
  it; SKIP; ROLL AGAIN.
- **The collection screen and the 3D preview stage** (4.7, 5.2).
- **Auras with powers in the game** (a meter filled by play, a button, a
  power built from the game's own systems, a bonus when two players fire
  theirs together) and small themed passives that other systems read
  through hooks.
- **Mutations** as extra layers; looks you keep and pick.
- **A collection book** (Delivery Chaos's Logbook of finds) with stamps
  that pay once.

### 10.8 A tutorial

- On a player's first launch (saved flags, nothing played yet), offer the
  tutorial for a large one-time reward: "you should offer players to play
  the tutorial for a large reward upon first launching the game, once per
  player (never when they rejoin)" and "make it obvious they are missing out
  a large reward if they skip it". A big reward sticker, "This offer only
  shows once!", and a second ask on NO THANKS that says what's lost. Save
  that it was offered the moment it shows. Skipping part-way asks first. It
  can be replayed later without the reward.
- Build it on the real game code (the same vehicle, aiming and throwing),
  one step at a time, each with a time limit; an error part-way ends it
  without taking the reward away.

### 10.9 Coming back every day

- **A daily challenge** from a seed of the day (the same for everyone),
  scored on Solo and Crew leaderboards (an OrderedDataStore per day; top
  tens read once a minute; a crew's key hashes its sorted user ids).
- **Daily and weekly quests** counted from game events; **a welcome gift**
  once ever; **a daily gift** with a 7-day streak; **mastery titles** from
  minutes played in each role, shown on a nameplate.

### 10.10 Admin, test panel and simulations

- **Admin** (4.8) in every place; game commands run the test panel's own
  server handlers, so both always do the same thing.
- **A time scale** is easy when every timer counts ticks: scale the
  server's tick accumulator and tell clients so their prediction ticks the
  same.
- **A pacing overlay** for the owner (busy share per player, the next tasks,
  the enemy budget).
- **Simulations** for pacing, the economy and drop rates, run as tools.

### 10.11 Phones

- Most Roblox players are on phones: every role plays with touch, with touch
  controls as blocks the layout keeps clear.
- On phones and low graphics settings: particle rates halved and capped at
  100 a second, effects switch off sooner with distance, less of the level
  built ahead, fewer outlines, and only the nearest lights switched on.
- Test the touch path itself (phones once had no GAS button after driving
  stopped being automatic).
- Ask the owner for the F9 memory and frame numbers from a real phone.

## 11. Mistakes to avoid

### 11.1 You can't see the game

The container has no Roblox Studio. Nearly every bug the owner found was
something only a person in the game could see. So:
- **Turn everything you can into an automatic check,** and prove each check
  works by planting a fault and watching it fail.
- **Build preview tools early** and look at the PNGs (with the Read tool)
  before the owner does:
  - the real UI driven into its states as HTML pages, rendered with the real
    fonts (`ui_shots` + `render_html.js`; fonts from Google Fonts into
    `.cache/fonts`);
  - three.js scenes of the real parts: levels (`scene_shot`), a vehicle and
    each role's view (`van_shot`), enemies (`enemy_shot`), every aura's solid
    layers at any moment of its cycle or flare (`aura_shot`), the lobby
    (`depot_shot`), the tutorial (`testdrive_shot`);
  - a mesh viewer, icon contact sheets, 2D effect previews;
  - Hinge's `map_svg` (top-down map) and `front_svg` (one model).

  They're estimates, not Roblox, but they caught an empty yard, a cape sunk
  into the floor, smeared fire, invisible rats, a turret blocking a view,
  and wallpaper-like textures.
- **Say plainly what you couldn't verify,** every time, and ask for
  screenshots or Output (F9) errors.
- **Prefer UI that can't silently break;** every timed warning clears
  itself when its updates stop.
- **Ask one short question** when a request is ambiguous, before
  rebuilding.
- **Try any new rendering trick on one object first.**

### 11.2 Bugs the owner found on Delivery Chaos

Each: what they saw, the cause, what prevents it now.

**Boot and flow**
- "wtf is going on" (a round started by itself at boot; an on-foot arena
  and its bots appeared while driving; F9 errors; then "i died then it
  teleported me here"): the server's boot calls `start()` on every service,
  and several services had a `start()` meaning "begin one now". Only
  background loops have `start()`; actions are named `beginShift`,
  `beginFight` and so on; a test fails on any other `start()`. Moving on
  never leaves players standing in a deleted room.
- "the star gatling and line buttons dont work in the studio": they needed
  a running round, and the server refused them with "That didn't work".
  Presses before the start are saved and sent at the start; refusals say
  why ("Start a shift first").
- "whats happening? i didn't get any hop out and fight enemies part, and
  its very confusing": the on-foot fight ran, but it was short, its clock
  started during the teleport out, enemies arrived after 1.5 s, the
  objective was small and unmarked, and nothing said that clicking shoots
  or E grabs (and a test round has one district, so the results came
  straight after). Longer, a GET READY count, a marked and outlined
  objective, an opening card, a controls line; the time was taken from
  elsewhere so rounds kept their length.
- "it takes abit long for it to load from the depot into the shift": a
  loading screen carried across the teleport (10.1) and a shorter crew wait.

**Seeing and clarity**
- "isnt it abit hard to see the road as the driver": the chase camera sat
  13.5 studs up behind a 12-stud van. Raised and pulled back (a test
  computes the sight line); props between the camera and the van fade.
  Fading then turned the road behind the van black (it faded the road decks
  and showed the void): low parts never fade.
- "the thrower is locked to the right side in a small range": its camera
  only looked out of its door, and a third of targets were on the far side.
  The view turns.
- "the tail gunner has no gun model is that intended? the thrower too",
  "the other roles have a weird view in the car": the inside was still
  grey-box, effects glowed on the walls next to the cameras, and one camera
  sat 2 studs from the player's own head. Real station models; a frustum
  test that each camera sees its tool; the player's own avatar hidden near
  the camera.
- A white glowing box at one station: the camera sat a couple of studs from
  a neon screen, which bloom turns into a white box. Over-the-shoulder
  cameras; a test keeps cameras 4 studs from big neon parts.
- "my screen is locked to follow my crosshair": the mouse lock blocked
  every button. Freed whenever a click is needed.
- "its not really clear what to do when i die": the restart button didn't
  say how. It does now.
- "i feel like its not really clear what im supposed to do at each
  station": an always-on brief and first-visit HOW TO steps (4.2).
- "which ones? i only see the gatling gun": most evolutions were moments
  you could miss. Every evolution changes the vehicle for good, with a
  reveal.

**Clutter and layout**
- Station tabs ran off the screen; they sorted alphabetically; Roblox's
  player list covered the health bar; Roblox's buttons covered the money and
  the first tab; the chat covered the side buttons; panels covered PLAY;
  ADMIN sat over TEST; a hint card hid a panel's title and another sat
  under a panel; the fork panel covered another role's panel; the VENT
  button sat under the station bar; a money popup floated into the goal
  box; "+10K TEST COINS" covered YOU OWN; the lobby HUD showed through the
  aura preview. And the owner's questions: "is the screen cluttered", "seems
  ok but is it abit cluttered?", "i still feel like its abit overwhelming",
  "the buttons are too big", "isnt the odds and selection too big as well?".
  Fixed by the one layout (8.1) and the rules in 8.2; a big panel shows only
  to the player who can act; tags and labels trimmed; your own turret fades
  on your screen; busy neon decoration thinned.
- A lone "v" over each address read as a mystery "V": markers are icons with
  a word (DELIVER, GUARDED).
- IN PROGRESS looked clickable: disabled buttons look disabled.

**Effects and auras**
- "the star tracers look pretty mid": neon shapes. Textured flipbooks of our
  own, in layers.
- "is the bullet supposed to be like this white thing?": an Attachment's
  WorldPosition was set before parenting, so the beam swept from the origin
  across the screen. Parent first or set Position; the beam is thinner and
  dimmer.
- "i pressed evolve all but why isnt it evolving": a partial state push
  wiped the client's evolutions. Push the whole state; the client replaces
  only what a push carries.
- Every aura rule in 5.2 came from a screenshot: not following, a campfire
  look, washed out, underwhelming, "just a black ball with circles", two
  auras with the same wings in different colours, flickering crystals,
  reused textures and star bases, too bright, "cant see myself", comets as
  clouds, scribbled lightning, one wing, a flashing cape, a blob-like
  warrior, orbs that weren't "tangible".
- "wtf cant see the aura": Studio hadn't loaded the images that session. An
  image check with a Studio notice; it once called images still loading
  failures (count only Failure / TimedOut, retry once).
- Underglow lit the van's inside and washed every station pink: underglow
  points down, outside.

**Textures and models**
- "I want the textures to be as good as the auras": the flat stencil sheets
  were redrawn with the painting toolkit (5.3).
- "the depot signs boxes ground and others are still the same": only some
  surfaces had been redrawn, and the ground texture was too faint for the
  light. Every prop printed; a bolder ground.
- "the structures look very run down", then "why are there like dirty
  stains on the structures? i want them to be clean for all structures":
  textures started from blotchy washes and dark specks, some had rust and
  drips, and the rusty material was used. Clean everywhere, with a test
  (4.1).
- "i dont really like the black lines it makes it look unfinished": skins
  drew an ink seam on every tile edge. Soft bevels.
- "the blue sky makes it feel like we're in a void": a skyline and far
  ground.
- Wrap art tiled twice up tall panels: art fits once, centred.
- "the van moves abit stuttery in the test drive": drawn unblended (10.2).
- "the thrower gun has no animations, what else has no animations?":
  nothing moved but the turret. Everything that acts animates.

**Sound**
- "the gunner wasnt synced": a new Sound per shot waited to load. Pools
  preloaded at start.

**Money**
- "the pity doesn't make sense, what about sovereign and celestial?", then
  "isnt 4000 rolls too much when its 0.10%??": pity existed for only two
  tiers, then sat far past the average wait. One rule for every tier and
  crate (1.5 x the average wait), tested to sit between 1x and 2x.

**Not bugs** (say so plainly): a cut-off edge was the screenshot's crop; a
label under a button was an enemy's world billboard; a VIP tag showed for
the owner because Roblox counts a pass's creator as owning it.

### 11.3 Bugs the owner found on earlier games (still relevant)

- **Flicker (z-fighting), twice on Hinge:** door fronts in the same plane as
  a base strip; ground layers 0.01 apart; a plinth top level with its trim.
  Never put two faces in one plane: ground layers are slabs from y = 0 with
  tops at least 0.06 apart; a world check fails on overlapping faces in one
  plane.
- **"Now everything is purple":** inverted-shell outlines (a negative
  SpecialMesh scale) render as solid boxes, and `Lighting.Outlines` is gone.
  Edge lines are real thin parts; a check fails on a negative scale.
- **A prop that "looks off"** (Hinge's fountain key): draw props and look.
- **Glare:** Neon with strong Bloom glares white.
- **An off-centre dialog** (buttons of different widths, a wrong anchor): a
  test checks dialog buttons sit inside the panel, centred, the same size.
- **Overlap:** a gem counter ran under the goal line.
- **Plain walls** needed frames, panelling, rails, lamps and painted art.
- **Icons "very ai generated and cubular"** (section 6).
- **Midnight Line:** blocked aisles and doorways (a walk check from every
  entrance to every exit); a carriage open onto the void; spawning on the
  roof (a lamp above the spawn); floating lamps and signs; dark areas;
  invisible monsters (stripped Accessories); a monster that killed through
  the roof; a stuck warning; death text naming the wrong cause; pop-ups that
  stopped taking clicks (a growing ZIndex on a full-screen button); admin
  defaults (an empty box became 1000); auras too small to see; a top bunk
  you got stuck in (seat cooldown).
- **Word Frenzy:** emoji icons that didn't render; keyboard letters that
  didn't type (E near a ProximityPrompt; I and O eaten by the camera);
  unlimited free keys on every rejoin; two parallel mode systems.

### 11.4 World-building checks to automate

Build the real world in Lune and test it:
- **You can walk it:** a body-sized flood fill from every entrance to every
  exit; walking off an edge doesn't count; flag spots next to a drop with
  nothing below head height.
- **Nothing floats:** group touching parts; every visible group reaches the
  ground.
- **It's lit** where people walk, at doors and at arrows (light estimated by
  luminance; a SurfaceLight measured from the nearest point on its face);
  outdoors in daytime, open sky within 6 studs counts; night streets have
  lamps.
- **No wedge spots:** nothing climbable with something solid 2-5.5 studs
  above it; decorative bits above head height aren't solid; no seats where
  players shouldn't sit.
- **The map is closed;** the spawn is clear above; doorways stay clear.
- **No flicker; no inverted shells;** edge lines (if used) on every
  suitable block, never solid.
- **Lanes and paths clear:** nothing in a lane or path below head height,
  nothing solid that players or vehicles must pass.
- **Cameras:** each role's camera sees its tool and stays away from neon;
  the driver's sight line reaches the road.
- **Distinct places:** no two share too much of their looks; enough rounded
  or sculpted props in each.
- **Clean:** no grime in the texture code and no rusty materials (4.1).
- **Effects readable:** every aura has its layers, its own textures and a
  light, runs a full cycle and every flare without errors, stays under the
  rate caps and is big enough to see from across a room.

### 11.5 Roblox behaviour (researched; don't guess)

Check the creator docs and the DevForum before guessing (sources in 11.8);
Word Frenzy's keyboard bug took three guesses. Learned so far:
- **Seats:** `Seat:Sit()` into a seat the character left in the last ~3 s
  is ignored without an error. Never move a player into a seat before the
  sit is confirmed; retry with a counter that resets for each seating.
- **Spawning:** a character spawns on top of anything solid too close above
  a SpawnLocation.
- **ZIndex** under Sibling behaviour only orders siblings.
- **Signal order** isn't promised.
- **Server authority:** the server checks every answer, runs every timer,
  rolls every crate and awards every point; secrets live in ServerStorage or
  server scripts, never in a replicated container.
- **Typed text** that others can see goes through TextService filtering.
- **Store models:** `LoadAssetAsync` loads only models the owner owns (or
  Roblox's) unless third-party loading is on (never in a place opened from a
  file); paid models never load ("User is not authorized": the owner must
  click Get); they load with collisions off. Better: build from parts or
  upload your own meshes (5.4).
- **Parts and materials:** Ball parts are forced to equal sizes; Ice and
  Glacier are slippery; only about 31 Highlights render at once; a negative
  SpecialMesh scale draws a solid box; a Texture or Decal on a fully
  transparent part still draws; `CorrodedMetal` looks dirty.
- **Decals and Textures are lit by the sun;** SurfaceGuis can be unlit
  (`LightInfluence = 0`).
- **Particles:** 400 a second per emitter, 100 on phones; flipbooks may
  switch off on low memory; `Instance.new` gives `LightInfluence = 0`;
  particles don't inherit motion from CFrame moves; ViewportFrames don't
  render particles.
- **Meshes:** scripts can't set `MeshId`; upload models instead (5.4).
- **Text:** scaled text caps at 100 px; emoji may not render (use images).
- **UI:** `UIListLayout` sorts by Name by default; Roblox's top bar
  (`GuiService.TopbarInset`) and the chat (top left) need room; the player
  list can be turned off per place (`StarterGui:SetCoreGuiEnabled`).
- **Lighting technology** can't be set from scripts (project file).
- **Teleporting:** Studio can't teleport; both places must be in one
  experience; `SetTeleportGui` + `GetArrivingTeleportGui` carry a loading
  screen (no images during the teleport); MemoryStore carries data between
  places.
- **Sounds** start only once loaded (preload and pool them); new audio waits
  in moderation; `AudioTextToSpeech` needs a `Wire` to an
  `AudioDeviceOutput`, is throttled, and may fail in Studio.
- **Avatars:** `Players:CreateHumanoidModelFromDescription` builds a real
  rig (lobby mannequins); fall back to blocks where it isn't available.
- **Per-client looks:** `LocalTransparencyModifier` fades a part on one
  screen only.
- **Keyboard:** ContextActionService never gets E while a ProximityPrompt
  is near; the camera swallows I and O; typed letters come from a hidden
  TextBox held with `CaptureFocus()` (UserInputService for Backspace and
  Enter); never yield inside a ContextActionService callback; turn
  ProximityPromptService off while typing; never steal focus from chat;
  phones and tablets use on-screen keys. Pick keys that don't clash between
  systems.
- **Image ids:** an ImageLabel needs an Image id. An `Image` upload returns
  one directly; a `Decal` upload doesn't.
- **Purchases:** real ids in Studio open the test purchase window for free;
  grant each receipt once (save it first, since one can arrive twice); a
  pass's creator counts as owning it.
- **PolicyService** says where paid random items aren't allowed.
- **Cross-server changes:** MessagingService (admin grants, approved
  fixes); apply the saved ones again at start-up.
- **Leaderboards:** an OrderedDataStore per day, read once a minute.
- **Announcements:** `AudioTextToSpeech` can speak them.

### 11.6 Code mistakes that caused real bugs

- **Multiple returns:** `{ f(), f() }` keeps only the first value of the
  first call; `local a, b = if x then f() else g()` keeps only the first
  value (b is nil). selene's unbalanced-assignments warning caught one.
- **`{ nil, "x" }` as a list** skips the nil (a test silently tested only
  one case).
- **Shadowing and names:** a local named like a function the code used
  (`at`) broke a model; a variable shadowed inside a loop; a module function
  sharing a name with a network handler; a local function used before it
  was defined; `task.*` called inside a function whose parameter was named
  `task`.
- **Argument order:** a gap measured with `delta(a, b)` the wrong way round
  (`delta(a, b)` is b - a).
- **Attachments:** parent before setting WorldPosition (or set Position).
- **Partial state pushes** that a client treats as the whole state.
- **Timers and counters that never reset:** a seat retry counter; a module
  clock that didn't restart with a new round; once-a-district limits.
- **A delayed action that assumes its task still exists** (the task closed
  first).
- **Global features change other tests' outcomes** (luck drops, random
  twists, starter-class perks, aura passives): give each a switch, and turn
  it off except in its own tests.
- **Spawns placed after their marker** (a pack spawned at the tail 3.5 s
  later was already past it): spawn behind.
- **A reference point moved first** (a gravity orb moved its own target,
  then pulled the others the wrong way): keep the centre before moving
  anything.
- **"Every X" in a check must mean every X** (a test assumed no unowned
  lines).
- **Scripted file edits:** never write a file before reading it in the same
  Python line (`open(p, 'w').write(open(p).read())` empties it; a whole
  service was wiped and restored from git). Formatters change files between
  turns, so re-read before matching text.
- **Empty inputs mean defaults** (an empty admin amount became 1000, an empty
  look box was refused).
- **Bulk admin tools default to the normal state** (Midnight Line's "max"
  gave every item a mutation that repainted everything red).
- **A warning updated for only some players** stuck for the rest.
- **Two parallel systems for one thing** (solo and multiplayer modes): keep
  one source of truth.
- **Circular requires:** when many systems need each other, put hooks and
  shared flags on one state module that everyone reads (Delivery Chaos's
  `RunState`), so a new feature never has to require half the game.
- **Fades:** a loop that only moved while "wanted > level" faded back down
  once it reached full volume (it would have pulsed); test fades at their
  limits.
- **Correlated random numbers:** a plain LCG called twice per roll; seeds
  `base + i` per item.
- **Test characters** need `PrimaryPart = HumanoidRootPart`, like real
  ones, or `PivotTo` goes wrong after `MoveTo`.
- **HTML previews:** CSS `opacity` fades the children too (use rgba);
  Lune encodes an empty table as a JSON object (check `Array.isArray`).
- **Uploaders skip previews:** an upload script once uploaded a contact
  sheet; skip files named like previews and sheets.

### 11.7 Publishing and the Roblox website (proven)

- **Approval:** publishing live, and creating or changing paid items, wait
  for the owner's yes in chat, every time.
- **Studio publishing is unreliable** (it hung on "Upload in progress";
  "Publish As" had a greyed-out Create button). Use Open Cloud.
- **Publish a place:** POST
  `https://apis.roblox.com/universes/v1/{universeId}/places/{placeId}/versions?versionType=Published`
  with `x-api-key`, `Content-Type: application/octet-stream` and the
  `.rbxl` as the body; it answers with the version number. Report it;
  running servers keep the old version until restarted (Creator Dashboard →
  Servers → Restart / Migrate to latest).
- **Upload images:** POST `https://apis.roblox.com/assets/v1/assets`
  (multipart: a `request` JSON with `assetType` "Image", `displayName`,
  `description` and `creationContext.creator.userId` = 7677100027, plus
  `fileContent`), then poll `assets/v1/operations/<id>`; the Image id comes
  back directly. Images for the game page add `"assetPrivacy": "OpenUse"`.
- **Upload audio** the same way (`Audio`); it waits in moderation.
- **Upload meshes** as `Model` (5.4).
- **Icon and thumbnails:** PATCH the start place's asset (section 7).
- **Store items:** create game passes and developer products
  (`game-passes/v1/universes/{id}/game-passes`,
  `developer-products/v2/universes/{id}/developer-products`; multipart with
  name, description, price, isForSale and imageFile), make them for sale and
  write the ids into the game. PATCH with `imageFile` to change an image.
- **Place name, description and server size:** PATCH
  `cloud/v2/universes/{universeId}/places/{placeId}` with an update mask
  (needs the place-write permission; the first key on Delivery Chaos got
  "Scope not authorized").
- **Visibility:** PATCH `cloud/v2/universes/{id}?updateMask=visibility`
  with `{"visibility": "PUBLIC"}` (needs universe write); otherwise the
  owner does it on the dashboard after the maturity questionnaire.
- **No "create place" call:** the owner adds places in Studio.
- **The key's permissions:** universe-places write (publish); game passes
  and developer products; assets read and write; universe write; universe
  place write; legacy-asset manage (downloads). IP restriction off.
- On Windows the owner runs `curl.exe` (not `curl`) in PowerShell, opened by
  typing `powershell` in the folder's address bar.

### 11.8 Environment (cloud container)

- **Tools:** `cargo install rojo lune selene stylua --locked` (stylua with
  `--features luau`). Versions that worked: rojo 7.7.1, lune 0.11.1, selene
  0.31.0, stylua 2.6.0; pin them in `rokit.toml`. Run stylua until `--check`
  is clean (one pass doesn't always settle). Read selene's full summary, not
  its last line ("0 parse errors" printed last while there were real
  errors).
- **Installed:** Ubuntu 24.04, Python 3.13 (numpy, Pillow), Node 22,
  Chromium with Playwright (renders HTML, SVG and WebGL; three.js from npm
  works with software WebGL), ffmpeg and ffprobe.
- **Other repos:** attach with `add_repo`; raw files and release downloads
  from unattached repos are refused (a failed download may save a JSON
  error under the file name: check with `file`).
- **Roblox hosts:** use curl (WebFetch can't resolve them):
  - API docs as YAML:
    `raw.githubusercontent.com/Roblox/creator-docs/main/content/en-us/reference/engine/classes/<Class>.yaml`;
    guides under `content/en-us/<path>.md`; the Open Cloud spec at
    `content/en-us/reference/cloud/cloud.docs.json`;
  - the DevForum: `devforum.roblox.com/search.json?q=...` and
    `devforum.roblox.com/t/<id>.json`;
  - the Creator Store's audio:
    `apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&query=...`
    (APMOfficial for music; ProSoundEffects for effects and ambience;
    DistrokidOfficial also licensed);
  - asset details: `economy.roblox.com/v2/assets/<id>/details`;
  - asset files: `assetdelivery.roblox.com/v1/asset/?id=<id>` (may be
    gzipped).
- **Other downloads that work:** Google Fonts (CSS → gstatic woff2), npm,
  PyPI.
- **Linting:** selene can't download the Roblox API dump; lint with a small
  custom std (`roblox_lite.yml`, `base: luau`); make the CI lint step
  `continue-on-error`.
- **Long sessions:** keep a task list, commit in coherent chunks, and keep
  the decisions section current. Run long suites in the background and wait
  with an until-loop instead of sleeping.
- **The owner's Roblox user id** is 7677100027 (IntrinsicIce), the creator
  for uploads.
- **Network or key settings:** use the `read_documentation` tool for the
  current steps.

### 11.9 Testing

- **Suites from day one:** unit rules; a server smoke test against a mocked
  Roblox (every system played through); a client smoke test for each place
  that builds the real UI and world on real Lune instances (a wrong property
  name fails); a check of the built place files (every module, mesh and
  asset there); simulations for pacing, the economy and drop rates.
- **Copy Roblox's quirks** in the mocks: swallowed keys, TextBox focus, the
  seat cooldown, `PrimaryPart`, `GetMouseLocation`, `ViewportPointToRay`;
  teleports that "succeed" while players stay (reclaim their saves after); a
  sorted OrderedDataStore; a switch between Studio and a live server for
  admin checks.
- **Lune is stricter than Roblox:** reading a destroyed instance errors;
  `Position` and `CFrame` are stored separately (read `CFrame.Position`);
  some properties can't be read (`Sound.IsPlaying`, `MeshId`);
  `Trail:Clear` doesn't exist (call it in a pcall); Lune has no `Random`;
  in the mock, `Texture:IsA("Decal")` is false (check both classes).
- **Expected values** come from the game's own functions, never by hand.
- **Controllable time:** rate limits off, clocks and time scales for
  animations and reveals, a frame function tests can drive.
- **Errors in fields tests can read** (`lastError`), not only warnings.
- **A secrets audit:** record every push to clients and fail on any secret,
  with a planted leak to prove it.
- **Free rewards** across rejoins and day changes (let tests set "today").
- **Collectibles:** every item has an icon and its own design; every effect
  runs a full cycle.
- **UI geometry:** buttons inside their panels, centred, nothing covering
  them; the layout check (8.1).
- **Flaky bugs:** run the big suites 15-20 times (on a copy, in the
  background) before a delivery; several bugs showed 1 run in 20.
- **Broadcasts reach every player:** count pushes to one player, or each
  counts several times.
- **Set things up right before the action a test checks** (an enemy placed
  early had moved away).
- **Filters:** a `TEST_ONLY` filter runs a subset, but later client tests
  may need earlier ones to have run; run the full suite before delivering.
- **Assets referenced by code:** a test fails if code plays a sound or
  shows an icon whose id was never uploaded.
- **Ids that change at launch:** tests written while place or product ids
  were 0 must set them to 0 themselves once real ids exist, and also check
  the real ones.
- **Compile-check after every edit,** and run every suite plus formatting
  before each delivery.

## 12. Worth reusing

Reuse code and tools; draw every look new (4.1). Delivery Chaos holds the
newest copies of most shared parts. Check each repo's suites still pass
before taking code from it (Delivery Chaos's `docs/REUSE.md` shows how it
recorded that).

**From Delivery Chaos** (`IntrinsicIce/cargo`):
- **Networking:** `Net` (one RemoteFunction and one RemoteEvent with
  action names and rate limits, plus buffer-packed snapshots and 30 Hz
  inputs on an unreliable remote).
- **Layout:** `depot.project.json` and `shift.project.json` (two places
  from one repo), `src/shared`, `src/server/common`, `src/client/common`,
  `src/first` (ReplicatedFirst: the loading screen).
- **Places and parties:** `PlaceService` (reserved servers, place ids),
  `Bays` (join by standing in a bay), `ShiftSettings` (MemoryStore),
  `ShiftLaunch` (waiting for the crew), `LoadingScreen` + `Arrive`, rejoin.
- **Saves and money:** `DataService` (session locking, hand-off between
  places), `Inventory`, `Crates` (pity rule, targets) + `CrateService`,
  `Monetization` + `Products`, `Progress` + `Quests` (gifts, quests),
  `DailyRoute` + `DailyBoards`, `Mastery`, `TestDriveService` (the tutorial
  reward offer).
- **Admin:** `AdminService` + `AdminPanel` (both places), `ShiftAdmin` (game
  commands), `TestPanel`.
- **UI:** `Router`, `Theme`, `Kit` (buttons, panels, meters; restyle them),
  `Layout` (HUD zones), `StationBrief` (what to do now), `Payoff`,
  `ResultsView` (the end celebration), `Collection` (the reference-style
  collection screen), `SortingReveal` (the roll), `AuraStage` (the 3D
  preview stage), `Settings` + `SettingsView`, `DirectorOverlay`,
  `AssetCheck`, `Perf`, `Outlines`, `CameraClear`, `SpeedLines`.
- **Effects plumbing:** `Auras` + `AuraDesigns` (the toolkit: emitters,
  holders, body envelope, billboards, decals, beams, unlit wings, lightning,
  flares) and `FxKit`, `AuraTextures` + `tools/aura_audit`. The designs and
  textures themselves belong to Delivery Chaos.
- **Sound:** `Music` (crossfades, the danger layer), `Sfx` (preloaded
  pools), `Ambience`, `VanAudio`, `WeaponSounds`, `CallerVoice` (speech),
  `RoleSounds`.
- **Vehicles:** `VanSim`, `Track`, `Autopilot`, `Predictor`, `Snapshot`,
  `VanView` (prediction and blending), `VanAnim` (animating welded parts).
- **Pacing and balance:** `shared/Director` + `tools/director_sim`,
  `tools/economy_sim`, `tools/find_sim`.
- **Tools:** `tools/mesh` (the three.js modelling kit, export, upload and
  download scripts, viewer, `looks.json`), `tools/icons3d` (sticker icons),
  `tools/street` (the painting toolkit `paint.js`, texture families,
  upload), `tools/fx` (effect textures and previews), `tools/audio`
  (synthesizers, the music pool and picker, upload), `tools/promo`
  (thumbnails, icon, upload), `tools/store/create_items.py`, `tools/scene`
  (the three.js preview renderer) with `scene_shot`, `van_shot`,
  `enemy_shot`, `aura_shot`, `depot_shot`, `testdrive_shot`, `ui_shots` +
  `render_html.js`, `route_svg`, `tools/concept` (concept renders),
  `tools/fetch_fonts.sh`.
- **Tests:** `tests/mock_roblox`, `mock_client`, `harness`, `run`,
  `place_check`, `route`, `sim`, `director`, and the smoke and client suites
  for each place.

**From Word Hinge** (`IntrinsicIce/hinge`): `Edges.luau` (comic edge lines
as real thin parts), `LobbyBuilder` / `ArenaBuilder` / `ArenaThemes` (arenas
built per match in their own slots, wall art painted with GUI frames),
`DoorSkins`, `MatchService` (scripted movement, five modes, play again,
leavers), `PartyService` (pads with countdowns), `RarityService` (batched
DataStore counts; play never waits on a save), `ReportService` (player
reports → owner review → live on every server), `Keyboard` typing,
`world_check` (walk, float, flicker, light, wedge spots, edge lines),
`map_svg`, `front_svg`, `art_preview`, `tools/promo3d`, `tools/data` (the
word data pipeline, for word games), and the README's "Getting it running"
section as a template.

**From Midnight Line** (`IntrinsicIce/roblox-horror`): monster logic with
warnings (a look-away build-up, a meter with darkening and whispers), the
HUD's threat edges and warning watchdog, `StationThemes` + `StationFx`,
`World/Lights.luau` (held lamps that re-attach to a new hand), `Collisions`
(players don't collide), `rejoin_check`, `tools/light_map`,
`tools/check_assets.py`. The owner wasn't sure about its monster code ("im
not sure if midnight lines monster code is good or not"), so Delivery Chaos
wrote its enemies new.

**From Word Frenzy** (`IntrinsicIce/roblox-wordle`): the CI workflow
(format check, compile, every test, lint, a built place file). Its `Net`,
`Router` and `Components` live on in Hinge and Delivery Chaos in newer form.

## 13. Workflow

- **Git:** develop on the branch the environment names, end commits with the
  attribution lines it provides, push after each coherent chunk, and don't
  open a PR unless asked.
- **Delivery:** after meaningful changes, send the rebuilt `.rbxl` files
  (and previews worth seeing) with the file-sending tool. Publish when the
  owner says so, and report the version numbers.
- **After each batch,** report: what changed; what caused each bug (one line
  each); what you couldn't verify; and a request for screenshots or a test
  (with friends, on a phone).
- **Keep the repo's `CLAUDE.md` current** (section 1, step 6).
- **Keep a plan** with phases and stops, mark what's done, keep promises,
  and answer "what's next?" from it.
- **README:** a "Getting it running" section: opening the place in Studio
  (File → Open from File, never the Asset Manager); API access for saving;
  test purchases with the store ids; the admin panel and the test panel;
  publishing, with the Open Cloud fallback; the icon, thumbnails and
  description; and a checklist before going live (server size, the genre,
  the maturity questionnaire, Public, watch F9).
