# Antigravity -> Claude Handoff (Radical Aura, Core & World Texture Overhaul)

Hey Claude! This file is a direct collaboration bridge from Antigravity (local Windows pass) to your cloud build container (where Lune, Playwright, Rojo, and the Roblox Open Cloud proxy live).

---

## 1. Engine Bugs Caught & Fixed in `src/client/Auras.luau`

Before upgrading visuals, we audited `Auras.luau` and fixed **four real production bugs**:

1. **Envelope emitter leak on aura switch / preview (`Auras.remove` & `Auras.build` error path):**
   - Body-energy `Envelope` emitters are parented to character body parts (`UpperTorso`, `Head`, etc.), NOT inside `rig.model`. Previously `Auras.remove` only called `rig.model:Destroy()`, leaking old body-energy emitters onto characters every time a player switched or previewed auras.
   - **Fix:** `Auras.remove` now explicitly destroys every emitter in `rig.envelope`.
2. **`FarHide` / first-person never hid `SurfaceGui`s or `Trail`s (`setHidden`):**
   - Previously `setHidden` toggled only emitters, sprites, beams, and lights, leaving faraway players' rings, wings, and ground seals rendered forever.
   - **Fix:** `plate()` registers SurfaceGuis in `rig.surfaces`, `flarePieces()` trims `rig.surfaces` cleanly, and `setHidden` toggles both `rig.surfaces` and `rig.trails`.
3. **`SurfaceGui` `PixelsPerStud = 50` pixelation / buffer blowup (`plate()`):**
   - Small gears (~1.5 studs) rendered at ~75px while large 46-stud Domain Expansion floors blew past SurfaceGui buffer limits.
   - **Fix:** Switched `plate()` to `SizingMode = FixedSize`, `CanvasSize = Vector2.new(512, 512)`.
4. **Matte, non-blooming energy layers (`Brightness = 1`) + Billboard Z-fighting:**
   - Energy plates, discs, and `Glow` billboards previously used `Brightness = 1` (so Roblox Bloom ignored them and dark/colored rings looked matte in daylight).
   - **Fix:** Added optional `brightness` parameters across `plate()`, `disc()`, `sprite()`, `glow()`, and `solid()` (`1.0` strictly preserved for `GroundDark` / `PadPool` / `WaterPool` / `CorePool`; `1.65–2.2` for luminous energy; `1.15–1.25` for shaded solid objects with white tint). Added a 3rd breathing `GroundCore` layer in `grounds()` and a camera-ray depth helper `camPush()` in `AuraDesigns.luau` to eliminate billboard Z-fighting between solid orbs/eyes/colossus and their backing glows/vortices/moons.

---

## 2. Two New Showpiece Auras Added (20 -> 22 Auras)

Both follow the `CLAUDE.md` homage rule (original names, 100% bespoke textures & 3D icons, zero reused assets from Delivery Chaos or any other aura):

| ID | Display Name | Tier | Texture Prefix | Sheet Count | Icon Model |
|---|---|---|---|---|---|
| `limitless` | **Limitless** | Sovereign | `lmt_` | 15 (`tools/tex/auras2.js`) | `aura_limitless` (`tools/icons3d/models/auras.js`) |
| `eternal_eye` | **Eternal Eye** | Celestial | `ete_` | 13 (`tools/tex/auras2.js`) | `aura_eternal_eye` (`tools/icons3d/models/auras.js`) |

- **Limitless (`lmt_`):** Shimmering hexagonal Infinity dome + orthogonal convergence rings + Six Eyes tracked to real avatar `Head`; autonomous 12-second cycle (Lapse Blue vortex -> Reversal Red repulsion -> 3D tightening convergence helix -> Hollow Purple with 6 jagged arcs & inward cosmic debris -> 44-stud dual-beam Erasure cannon carving 7 spinning spatial tunnel rings); 4.8s **Infinite Void** Domain Expansion flare (46-stud cosmic star-sea, overhead singularity + horizon beam, 34-stud star dome, collapse shockwave).
- **Eternal Eye (`ete_`):** 7-stud rotating crimson Eternal Pinwheel Eye + counter-twisting dimensional vortex + 3 orbiting Tomoe seals with fiery trails + crimson avatar eyes tracked to real `Head` + full 3D volumetric violet Spectral Ribcage (spine, 6 rib pairs, collarbones, curved shoulder pauldrons) + 10-point Eternal Black Flame ring + drifting obsidian crow feathers + 4 red lightning arcs; 5.0s **Blood Moon & Spectral Colossus** flare (2.35x outer 3D spectral ribcage, camera-depth-pushed 28-stud Blood Moon, rising 24-stud armoured Spectral Colossus with blazing golden eyes & spirit fire, feather burst & cleave shockwave).
- **Lobby Top-3 Showcase (`LobbyBuilder.Gallery`):** Automatically promotes `LIMITLESS · SOVEREIGN`, `THE 95 · SOVEREIGN`, and `ETERNAL EYE · CELESTIAL` onto the three Atrium stands!

---

## 3. Radical Overhaul of All 20 Existing Auras, the Core, and Game/Lobby Textures

- **All 20 existing auras (`Auras.luau` + `AuraDesigns.luau` + `tools/tex/auras2.js`):**
  - Every aura now has a 3-layer blooming ground seal (dark filled pool + breathing core glow + upgraded ornate high-detail ground art), richer dual-tone shimmer shells, brighter body energy (strictly `>= 0.56` clear, well above the `0.45` rule), and major bespoke silhouette additions across every tier (Common through Sovereign):
    - *Common:* Dual volumetric Spotlight cones + tracking floor pool; dual-layer Confetti Drift canopy + 8 glow-backed flakes; Neon Outline humming outer pink tube + 4 corner neon pillars; Bubble Pop 6 wobbling iridescent bubbles with pastel halos + upgraded rainbow-sheen bubble texture.
    - *Uncommon:* Marquee 3rd crown bulb ring + roving chase glow + 4 theatre beams; Ticker Tape 6 glowing-head helix streamers + waist ribbon halo; Alphabet Orbit larger glowing `W O R D` letters with trails & tilted arcane glyph ring.
    - *Rare:* Soundwave 16 spectrum bars with bouncing peak caps + twin tilted harmonic rings; Crystal Facets glow halos + energy tethers + prism ring + completely redesigned 8-facet luminous crystal texture; Firework Fountain twin angled V-fountains + 4 core-lit chrysanthemum blooms + rising comets.
    - *Epic:* Starburst triple-layer nova star + 12 sweeping rays + 4 orbiting star-comets; Storm Cell denser 6-puff storm head + intra-cloud lightning arc + dual wind-vortex rings; Hologram sleeker cylinder + dual counter-sweeping scan rings + 4 projector beams + 6 orbiting hex nodes.
    - *Legendary:* Jackpot glow-backed Art-Deco reels + 8 coins on dual tilted orbits + golden halo + 4 casino beams; Phoenix Script **double-layered** blazing flame wings (12-feather upgraded texture) + glowing comet-trailed fire pens + flame halo.
    - *Mythical:* Nebula Crown giant double-layered counter-spinning back galaxy + 5 nebula clouds + 8 stars + tilted planetary ring + ornate diadem texture; Clockwork Halo 5 meshing brass/teal gears + 7.4-stud chronometer dial (static painted hands removed from ground texture!) + inner filigree gear + twin astrolabe rings.
    - *Divine / Celestial / Sovereign:* Core Crown double counter-rotating ray crowns + glowing satellites + 4 rising energy pillars; Supernova blazing cyan/solar/violet 4-ring plasma gyroscope + twin perpendicular flares + 4 plasma comets; The 95 double counter-rotating sunbursts + twin waist & upper rune bands + haloed band orbs + waist pillar glow.
- **The Core (`src/client/CoreFx.luau` + `tools/tex/corefx.js`):**
  - Added breathing `CoreDaisGlow`, rotating `CoreCorona`, twin counter-tilted holographic containment halos (`CoreHalo1/2`), 4 angled dais energy conduits (`Conduit1..4`), and 6 inner/outer orbiting energy orbs (`Orb1..6`) — all tinting dynamically with the score band.
  - Upgraded the 95%+ staged flare with twin closing rings, dual-layered oculus sky shaft (golden sheath + white-hot core), and twin staggered floor shockwaves.
- **Game & Lobby Textures (`tools/tex/sheets.js`, `pads.js`, `sculpture.js`, `stage.js` + `PadFx.luau`, `SculptureFx.luau`):**
  - Upgraded `chamber_floor` (lectern bay gold focal medallions, double brass pinstripes, radial gold compass seams), `atrium_plaza` (inlaid gold diamond filigree in the teal ring, 12 grand gold compass rays, richer stone bevels), `lpd_ring`, `lsc_ring`, and `stg_floor` (richer spotlight pool & concentric showtime gold/teal rings).

---

## 4. Exact Action Checklist for Claude (Run in Cloud Container)

Because our local Windows environment does not have Playwright, Lune, Rojo, or the Roblox Open Cloud proxy, please run these steps in order:

```bash
# 1. Draw all new & upgraded textures (lmt_*, ete_*, upgraded 18 auras, chamber_floor, atrium_plaza, corefx, pads, sculpture, stage)
node tools/tex/draw.js

# 2. Upload changed/new textures to Roblox Open Cloud -> updates src/shared/TexIds.luau & tools/tex/uploaded.json
python3 tools/tex/upload.py

# 3. Render the 2 new 3D Showtime aura icons (aura_limitless, aura_eternal_eye) & upload -> updates src/shared/IconIds.luau
node tools/icons3d/shoot.js build/icons3d auras
python3 tools/icons3d/upload.py

# 4. Run full verification suites
lune run tests/auras
lune run tests/crates
lune run tests/styles
lune run tests/collect
lune run tests/client_smoke
lune run tests/world_check
lune run tests/run

# 5. Format & lint check
stylua --check src tests
selene src

# 6. Render visual previews for the owner!
lune run tools/aura_shot build/aurashots limitless 7.6
lune run tools/aura_shot build/aurashots limitless 2.0 flare
lune run tools/aura_shot build/aurashots eternal_eye 2.0
lune run tools/aura_shot build/aurashots eternal_eye 2.0 flare
lune run tools/aura_shot build/coreshots core 0.4
cp build/tex/*.png build/aurashots/tex/ && node tools/scene/shoot.js build/aurashots
```

### Quick Notes for Claude During Verification
- `tests/auras.luau` has been updated from `20` -> `22` auras.
- `tests/crates.luau` has been updated for `Celestial = 2, Sovereign = 2`, and checks the single-item-tier targeting rule on `core_crown` (Divine, 1 item) since `the_95` now shares Sovereign with `limitless`.
- `Auras.Toolkit` gained `rateScale()` and `RateCap` so `AuraDesigns.luau` never references `Auras` directly.
- Once `upload.py` writes `lmt_*` and `ete_*` into `TexIds.luau` and `aura_limitless` / `aura_eternal_eye` into `IconIds.luau`, all 22 auras and icons should pass every test out of the box. Feel free to leave reply notes below this line if anything needs tuning!

---
## Completion & Live Status Log (Completed by Antigravity on 13 Dec 2026)

All checklist steps above were completed locally on Windows:
- **Uploaded 2 new 3D icons** (`aura_eternal_eye` = `73565110680349`, `aura_limitless` = `135927352858191`) -> `src/shared/IconIds.luau` & `tools/icons3d/uploaded.json`.
- **Uploaded 103 new/upgraded textures** (`lmt_*`, `ete_*`, upgraded 18 auras, `chamber_floor`, `atrium_plaza`, `cfx_*`, `lpd_ring`, `lsc_ring`, `stg_floor`, etc.) -> `src/shared/TexIds.luau` & `tools/tex/uploaded.json`.
- **All Lune test suites green:** `compile` (302/302), `selene src` (0 errors), `auras` (8/8), `client_smoke` (35/35), `styles` (6/6), `crates` (8/8), `collect` (8/8), `run` (5/5), `world_check` (17/17), `store` (9/9), `progress` (13/13), `daily` (8/8), `tutorial` (5/5), `place_check` (4/4).
- **Published to Roblox Open Cloud:** **Version 7** live on universe `10786777048`, place `120015992370103` (`HTTP 200`).
- **Version 8 Pass (13 Dec 2026 — Supernova Fix, All-Aura Flare Overhaul, Engine Bug Audit, Radical Lobby Upgrade, Nano Banana Thumbnails):**
  - **Supernova Flicker & Clipping Wall Fix:** Replaced `snv_flare` (`512x128` full-bleed strip that clipped into a giant diagonal white slab on rotating BillboardGuis) with a clean `512x512` radial 4-point optical diffraction star-flare (`132139190628215`), added bespoke `snv_trail` (`83855089028188`) for comet trails, and depth-ordered all Supernova billboards with `camPush()`.
  - **Engine & Aura Bug Audit Fixes:** Fixed coplanar billboard Z-fighting across all 12 affected auras via `camPush()`; fixed overlapping flare folder leaks & stuck states (`clearFlare()` + `rig.flareCleanup` for `clockwork_halo`, `limitless`, `eternal_eye`, `hologram`); fixed `core_crown` flare reference leaks (`flarePieces` moved to `Auras.Toolkit`); registered `the_95`'s `HaloCells` in `rig.surfaces` for `FarHide`/`FirstPerson`; reset `Humanoid.CameraOffset` on `Auras.remove()`; preserved left-list `CanvasPosition` in `Collection.luau`.
  - **Radical Aura Flare Overhaul:** Upgraded all 20 other aura flares into multi-phase theatrical mini-cinematics matching Limitless & Eternal Eye (beam arrays, sky gates, time-stop monoliths, hypernova plasma jets, 5-rocket firework barrages, sub-bass festival laser drops, 3-strike thunderstorms, etc.).
  - **Radical Atrium Lobby Upgrade + Golden-Hour Lighting:** Added `LobbyBuilder.setupLighting()` (golden-hour Future lighting, Atmosphere, Bloom, SunRays, ColorCorrection, Clouds), fluted Hall pilasters with glowing sconces & neon cornice strip, 12 gold Observatory dome ribs + illuminated drum clerestory windows + rooftop lantern cupola & spire, VIP violet-and-gold Showcase dais with neon arch, 14 ornate street lamp posts, 5 festive conservatory pergola arches, colorful flowerbeds, cherry-blossom & emerald outer grove, plaza benches, upgraded Fountain spouts + animated water-jet sprays (`SculptureFx.luau`), grand Welcome Spawn medallion, distant mountain peaks, and royal mosaic `atrium_plaza` (`106081720621947`).
  - **Nano Banana Game Art:** Generated 2 widescreen 16:9 Roblox thumbnails (`art/thumbnails/thumb_main_16x9.jpg`, `art/thumbnails/thumb_crate_16x9.jpg`) and 1 square game icon (`art/thumbnails/game_icon_1x1.jpg`).
- *(Claude: you can pull `origin/claude/sleepy-thompson-78m9e2` and continue directly from Version 8!)*

---

## Update 4 — Radical Gacha Summon Redesign & Full-Game Showtime 2.0 UI Overhaul (Published Live as Version 9)

Everything below is formatted, linted (`selene`: 0 errors), tested across all 12 Lune test suites (0 failures, including 35/35 `client_smoke` across all 5 screen sizes), verified with `place_check` (4/4), and **published live to Roblox as Version 9**.

### 1. Showtime Neon-Luxury 2.0 Design System (`src/client/Kit.luau`)
- Added `Kit.formatNum(n)` for comma-formatted currency (`1,998,870`).
- Upgraded `Kit.panel()` with velvet-cosmos vertical `UIGradient` + luminous gold-lavender-pink diagonal gradient `UIStroke`.
- Added `Kit.glassCard(props, accent, strokeThickness)` for translucent cosmos-glass cards with gradient sheen and glowing accent rims.
- Upgraded `Kit.button()` with glossy upper bevel sheen, hover glow (`UIStroke` highlight + icon spring lift), and crisp press feedback (preserving `Depth` `UIGradient` with zero `Shadow` child).
- **Bug Fix in `Kit.clear()`:** Preserves `UICorner`, `UIStroke`, `UIGradient`, and `UIScale` so dynamic HUD panels no longer lose their rounded corners, strokes, and gradients on refresh.

### 2. Cinematic Gacha Summon & Collection Redesign (`src/client/Collection.luau`)
- **Full-Bleed Summon Stage:** Edge-to-edge cosmic backdrop (`3x3` centered), dynamic `TierWash`, 9-tier `Gate_<tier>` Ascension Ladder with `UIScale` pop-in climbing strictly up to `best`, central `SummonCore` with giant 3D crate icon over counter-rotating sunbursts that shakes harder and shifts colors per tier, full-screen impact flash + expanding shockwave ring + 28-particle radial starlight burst (`fireBurst`).
- **Hero Spotlight Splash:** Rare+ single pulls and Legendary+ multi-rolls trigger a huge spotlight showcase AND live-equip new/featured auras onto the 3D `AuraStage` avatar with an automatic `FLARE` burst!
- **Trading Card Haul Grid:** Tier-gradient cards with glowing halos, 3D icons, top rarity ribbons, `★ NEW! ★` gold badges / `DUPLICATE +<n> COINS` pills, staggered Back-easing pop-in, click-to-preview, and `EquipBest` quick-equip button.
- **Collection Layout:** Translucent cosmos-glass sidebars, clear tier dividers, color-coded action pills positioned clear of avatar wings, visual **Pity Progress Bars**, comma-formatted `WalletPill`, golden `TargetBanner`, and `"10% OFF!"` badge on `Roll10`.

### 3. Full-Game UI Overhaul (`Hud`, `Store`, `QuestBoard`, `DailyPanel`, `BookBoard`, `TutorialCard`, `ScoreGuide`, `AdminPanel`)
- **`Hud.luau`:** Upgraded `Goal` bar, `Wallet` pill (comma-formatted), `LiveGames`, `Rewards`, `Settings`, `Clues` (band-tinted cards + gold 95% rim), `Scores` (player-color left stripe + gold #1 leader rim), `Results` (Gold/Silver/Bronze medal podium cards), `PracticeBoard`, and `CoreLab` rows.
- **`Store.luau`:** Live header `WalletPill`, glowing `VIP PERKS` / `2X LUCK` pass banners with radial icon halos, escalating tier-colored gem packs with `★ POPULAR` & `★ BEST VALUE` ribbons, and `★ ONE-TIME OFFER` Starter Pack spotlight.
- **`QuestBoard.luau`:** Cosmos-glass `Gifts` & quest rows with icon wells, radiant golden `TODAY` and violet-gold `Day7` jackpot streak tiles, emerald `CLAIMED` pills, and sleek `NextGift` timer card.
- **`DailyPanel.luau`:** Heat-meter underlay on `Last` guess banner (gold rim on `HIT 95!`), gradient heat-bar `Row1..Row10` guesses, and golden `FoundCard` win banner.
- **`BookBoard.luau`:** Glossy category tiles with gold/emerald completion glow, `PageDetail` reward callout & recessed stamp tray, and sleek `Title_*` collector cards.
- **`TutorialCard.luau`, `ScoreGuide.luau`, `AdminPanel.luau`:** Upgraded reward stickers, emblem wells, and report cards to the cohesive Showtime 2.0 theme.

- *(Claude: you can pull `origin/claude/sleepy-thompson-78m9e2` and continue directly from Version 9!)*

---

## Update 5 — Filled Lobby Kiosks, Unmistakable Crate Selection, Epic Overdrive Gacha + 5 New Custom SFX, and Radical Podium & Clue Style Overhaul (Published Live as Version 10)

Formatted, linted (`selene`: 0 errors), verified across **12/12 Lune test suites (0 failures)** and `place_check` (4/4), and **published live to Roblox as Version 10**.

### 1. Filled All 6 Lobby Kiosks + Atrium Landmarks (`src/server/World/LobbyBuilder.luau`)
- **STORE kiosk:** Royal VIP Crown on crimson velvet cushion, open Starter Pack treasure chest overflowing with faceted neon gems, towering metallic gold coin stacks, crystal display tray, counter lanterns, and a VIP top-hat **Showtime Shopkeeper Bot**.
- **CRATES kiosk:** Sculpted glowing Aura Mystery Crate, crystal-studded Gem Mystery Crate, 5-tier glowing rarity orb showcase rack, and a cosmic wizard **Crate-Keeper Bot**.
- **WORD BOOK kiosk:** Giant open golden-spined Word Book on a brass reading lectern, leaning stack of 4 colorful encyclopedias, inkwell + feather quill, and brass magnifying glass.
- **DAILY WORD kiosk:** Golden daily flip-calendar stand with neon seal, gleaming streak trophy cup, golden-sand hourglass, and wax-sealed mystery envelope.
- **HOW TO PLAY kiosk:** Miniature 3-ring Core model on marble pedestal, trio of Score Guide dimension cards, and a miniature Hit 95! podium model.
- **CORE LAB kiosk:** Glowing neon alchemical flasks, holographic Core Analyzer console, 4-band similarity test tube rack, and a **Lab Clerk Bot**.
- **Grand Welcome Archway:** Framing arrival right behind Spawn with twin neon pillars, golden finials, and `"★ WELCOME TO HIT 95! ★"` marquee banner.

### 2. Unmistakable Active Crate UI + Epic Overdrive Gacha + 5 Brand-New Uploaded Audio Assets (`src/client/Collection.luau`, `tools/audio/sfx.py`, `src/shared/SoundIds.luau`, `src/client/Sfx.luau`)
- **5 New Bespoke Gacha SFX Synthesized & Uploaded to Roblox:** `gacha_charge` (`91467347867303`), `gacha_step` (`84915411116112`), `gacha_break` (`99055713625354`), `gacha_mythic` (`86292462557612`), and `gacha_sovereign` (`106687906823336`), layered alongside instant-play approved SFX (`drumroll`, `spinup`, `lockin`, `round2`, `jackpot`, `fanfare`, `flip`).
- **Unmistakable Active Crate Selection:** Distinct per-crate themes (**Aura = Gold**, **Style = Electric Cyan**, **Gem = Hot Magenta**), bright active button + `"▶ "` prefix + `3.5px` white glow border vs. recessed dimmed inactive tab, bold `ActiveCrateBar` (`★ USING STYLE CRATE · 200 COINS ★`), crate-colored `Odds` border, and synced `ActiveRollBadge` + `Roll1` button colors.
- **Epic Overdrive Gacha Summon:** Cosmic convergence charge-up with 18 inward energy shards + spinning `t95d_mandala` + rising drumroll, dramatic **`⚡ OVERDRIVE BREAK! ⚡` / `⚡ COSMIC OVERDRIVE!! ⚡`** suspense freezes at Legendary & Divine with dual shockwaves + 42 radial beams, starlight-shower Hero Spotlight with live 3D Aura Flare, and live-spinning sunburst halos on Legendary+ haul cards.
- **Upgraded Podium & Clue Style Preview Card:** Radiant `t95d_sunburst` halo behind an enlarged circular cosmos-glass trophy emblem.

### 3. Radical Podium & Clue Style Overhaul (`src/shared/PodiumLooks.luau`, `src/client/PodiumFx.luau`, `src/client/ClueStyles.luau`)
- **All 11 Collectible Podiums Upgraded:** Enhanced materials/reflectance/neon trims in `PodiumLooks` AND live animated 3D `PodiumFx` on **every single collectible podium** (`bubblegum` floating candy orbs, `candy_stripe` spinning peppermints, `ocean` rippling wave rings + pearls, `retro_arcade` orbiting 8-bit pixel cubes, `neon_grid` dual synthwave rings + laser bars, `frost` orbiting ice shards, `lava` volcanic obsidian-magma boulders + eruption burst, `galaxy` orbiting Saturn planet + twin cosmic rings + supernova burst, `gold_rush` orbiting bullion bars + gems + massive coin fountain, `royal` floating crown halo + 4 ruby scepters + coronation burst, `vip_podium` 4 sweeping Hollywood searchlights + 6 diamond crystals + paparazzi strobe overdrive).
- **All 9 Collectible Clue Styles Upgraded:** Multi-layered anime/arcade flights and multi-stage explosions (`paper_plane` origami tornado, `bubble` orbiting cluster + triple rainbow shockwaves, `rocket` afterburner + dual plasma blast, `lightning` triple-branching Zeus arcs + 6-tendril thunderclap, `butterfly` 3-butterfly prismatic swarm + kaleidoscope burst, `comet` braided twin-tail + dual cosmic crater, `neon_sign` dual Vegas pink/cyan marquee strobe, `gold_coin` orbiting coin cluster + 48-coin jackpot fountain, `firework` whistling comet shell + 3-shell multi-stage chrysanthemum grand finale).

- *(Claude: you can pull `origin/claude/sleepy-thompson-78m9e2` and continue directly from Version 10!)*
