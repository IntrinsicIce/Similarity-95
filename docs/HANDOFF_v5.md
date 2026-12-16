# Handoff: building the owner's next Roblox game (v5)

Put this file in the new game's repo as `CLAUDE.md` so it loads
automatically. It's written for any genre. With it goes the owner's build
prompt (`docs/BUILD_PROMPT.md`) if they have one.

The owner builds Roblox games with Claude: Rojo projects, tested with Lune
in a cloud container, published to Roblox with Open Cloud. This replaces v4.
v4 was written after **Delivery Chaos** (the fourth game); v5 adds
everything learned on **Hit 95!** (the fifth: a word-vector party game, live
since 13 Dec 2026) and a new art pipeline: **the next game's 3D art is made
in Blender** (section 5.0).

How to read it:
- **Section 0 (new in v5):** the owner's strict graphics standard, word for
  word, and what Hit 95! taught. Read it first.
- **The short version:** the rules that matter most.
- **Sections 1-3:** how to start, how the owner works, what exists already.
- **Section 4:** what the owner wants in any game. Treat every line as a
  rule.
- **Sections 5-9:** how to meet their bar for graphics (5.0 is the Blender
  pipeline), icons, the game page, UI and sound.
- **Section 10:** patterns for kinds of game. Use the ones your game needs.
- **Section 11:** every mistake made so far, what caused it, and what now
  prevents it.
- **Sections 12-13:** what to reuse, and the workflow.

Where a build prompt from the owner differs from this file, the prompt
wins. Where the owner's later decisions (kept at the top of the repo's
`CLAUDE.md`) differ from the prompt, the decisions win.

## 0. New in v5: the graphics standard and Hit 95!'s lessons

### 0.1 The graphics standard (the owner called it crucial for every game)

On Hit 95! the owner rejected the first effects ("The auras are looking mad
sus and not up to my standard can you see how the cargo delivery auras are
crafted") and then said "do this for the other graphics as well write it
into claude md so you dont forget this is crucial for the game". The rule as
recorded then, unchanged:

- **3 Dec, owner (CRUCIAL, every graphic in the game): "The auras are looking mad sus and not up to my standard can you see how the cargo delivery auras are crafted", then "do this for the other graphics as well write it into claude md so you dont forget this is crucial for the game".** My first five versions of The 95 were flat UI stickers floating in the air (score chips, a dashboard gauge, letter tiles, "95%" plates), small and thinly layered. The bar is Delivery Chaos's auras (`/home/user/cargo/src/client/common/AuraDesigns.luau`, `Auras.luau`, `tools/fx/textures.js`; read Void Bloom, Seraph, Limitless before drawing any effect). The rules, for auras AND every other effect and graphic (Core effects, podium skins, clue styles, payoffs, flares, the chamber and lobby effects, icons' glow):
  - **Energy, not stickers.** Glowing effects are white line art and soft glow on alpha (wells, spirals, rings, seals, motes, shafts, strands, flames), tinted in the engine and blended with partial emission. Only real objects are solid colour images (an orb, a gem, wings, a comet), drawn like the Limitless orbs: shaded in colour, white tint, brightness about 1, in a soft glow billboard. No UI elements (chips, gauges, panels, labels, tiles) floating in the world as effects.
  - **Big.** Ground swirls 11-15 studs, shells 9-12, wings and rings up to 9-10, sky shafts about 28 tall; readable across the lobby.
  - **Dense and layered (8-15 layers).** A shimmer shell (sparks on a sphere's surface, ~60/s), a soft glow skin, light pulled inward (inward emitters, squash), orbiting objects with glowing cores and trails, gyroscope rings, a wave pulsing out every few seconds, body energy (at least 45% see-through), a light (~1, range 14-16).
  - **Contrast:** a dark ground layer under a bright counter-rotating one, so colours hold in daylight.
  - **Everything moves:** counter-rotating grounds, orbits, tumbling, pulses, flaps.
  - **Flares are staged events:** phases over ~2.4 s (rings close in, light is dragged in, a crushing burst, a flash, a shake for the wearer), matching what the aura is.
  - **No reused assets, ever (owner, 3 Dec: "Make sure not to reuse assets either").** Nothing from earlier games (Delivery Chaos, Hinge, Midnight Line, Word Frenzy: reuse their code and techniques only, never a texture, image, sound or mesh). Inside this game no two auras, aura versions, podium skins, clue styles, effects or icons share a texture, not even a glow or a spark: each draws its own (`t95a_glow`, `t95b_glow`, ...). Tests fail if two share one (tests/auras: every texture an aura uses belongs to it alone).
  - Previews (`tools/aura_shot`) and tests before the owner sees it; one sample first.

What this means in practice (all learned the hard way on Hit 95!):
- **Judge from where players stand, in Roblox.** Thin line art (0.1-stud
  lines on a 15-stud ground disc) looked fine in a close preview and vanished
  in Studio. Ground art and anything seen from afar needs bold, filled shapes
  (20-40 px lines on a 1024 sheet), and a *filled* dark pool under it, not
  the same line art tinted dark. Preview tools must also render a 20-25 stud
  "player's view".
- **Never put floor art on an invisible part.** A Decal on a fully
  transparent floor sheet is drawn after every see-through effect and paints
  over all the glows on the floor. Floor art goes on a thin opaque slab.
- **Previews are not Roblox.** Say plainly what was only seen in a preview
  (particles, beams and bloom never are), and ask for a Studio screenshot.
- **The owner wants more, not less.** "it still seems like its missing
  something", "maybe you can add additional effects?": every pass added
  layers (sky gates, orbiting orbs with ribbon trails, rune bands, light
  falling down shafts).
- **Every glowing thing in the world follows the standard,** not just auras:
  the game's central object (Hit 95!'s Core: segment well, shimmer shell,
  light pulled in, a staged 2.4 s flare on a 95% score), lobby pads (chevron
  rings, rising motes, a countdown column, a launch flare), the landmark
  sculpture, podium skins, clue effects.

### 0.2 The aura preview (owner: "from all my games from now on, i want a preview of the aura")

- **13 Dec, owner (CRUCIAL, this game and every game from now on): "can you have a preview of the auras like in the previous delidvery game? from all my games from now on, i want a preview of the aura".** Every game with auras has a 3D preview stage: tapping any aura in the collection, owned or not, cuts the camera to a stage where a local copy of the player's own avatar wears it, big in the middle of the screen, with FLARE (plays its flare) and VIEW (hides the panels, the camera circles) and BACK. A ViewportFrame can't do it (it draws no particles). Hit 95!: `client/AuraStage` + `LobbyBuilder.previewStage` (Delivery Chaos: `AuraStage` + `DepotBuilder.previewStage`).

### 0.3 Hit 95!'s other lessons (each was a real owner report)

- **"there is a weird transparent box blocking me from clicking the
  screen":** a board sized itself from `CurrentCamera.ViewportSize`, which
  Roblox reports as a few pixels during start-up, so its scale went to zero
  while its full-screen dim backdrop caught every click. Rule: never size
  anything from the viewport without a floor (ignore screens under 320 x
  240, never scale below 0.45, re-fit on every size change), and every
  full-screen backdrop closes its board when clicked.
- **"can't start game or add test bot":** a service's `start()` was its own
  endless autosave loop, so the services after it never started. Rule:
  `start()` never blocks (hand loops to their own thread); a test calls
  every `start()` in boot order and fails if one doesn't return.
- **"the buttons have a weird line below them":** a button's shadow was a
  child strip, and Roblox draws children over their parent. Depth is the
  button's own gradient; a grey button gets a grey lip, never the gold one.
- **"i need the collection in seperate tabs in the lobby":** one button per
  collectible type (AURAS, PODIUMS, CLUE STYLES).
- **"are the aura previews supposed to be there?":** 20 aura mannequins
  crowded the lobby; a showcase of the top three (best on a gold plinth,
  each with PREVIEW & ROLL linking to the stage and the crate) works better.
- **"improve this menu" (the gifts and quests board):** text on flat cards
  with dead grey buttons. Now each gift is a box with its reward as icons,
  TODAY in gold, OPEN!/CLAIM! in green only when something can be claimed,
  countdowns instead of dead buttons, an icon per quest and bars with the
  count inside.
- **Word games:** Roblox's text rules (from 3 Dec 2026) shaped everything:
  only the game's own copies of list words are ever shown to others, never
  raw player text; see Hit 95!'s `docs/TEXT_RULES.md`.
- **Publishing is fully automated now** (Open Cloud, all proven on Hit 95!):
  place versions, the place name, description and server size, the icon and
  thumbnails, and store items with their icons.
- **Promo videos** live in their own repo, `IntrinsicIce/Shorts-creation`
  (a self-contained guide and engine). Don't make them in the game's repo.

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
11. **The art is made in Blender** this time (5.0): scripted, previewed at
    true scale from a player's view, one sample asset to the owner first.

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
- **Hit 95!** (`IntrinsicIce/Similarity-95`, branch
  `claude/sleepy-thompson-78m9e2`): live (universe 10786777048, start place
  120015992370103, version 7).
  - 2-6 players at lecterns round a glowing Core in a round chamber; each
    gives clues to their secret word, scored by word vectors (GloVe), and
    tries to hit 95% without giving the word away while the others guess.
  - One place (lobby "Atrium" and chambers built per game), Full/Quick
    games, LIVE GAMES list and watching, a Daily Word with a board, a
    tutorial with a one-time reward, 22 auras with the 3D preview stage, 12
    podium skins, 10 clue styles, quests and gifts, a Word Book with titles,
    an admin panel with player score reports, a store.
  - The "decisions so far" at the top of its `CLAUDE.md` is the full history.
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

### 5.0 The art pipeline: Blender (new in v5)

The owner wants this game's 3D art made in Blender. Until now every mesh was
modelled in three.js code (5.4). Blender is a better modelling tool: real
bevels and subdivision, booleans, sculpting, proper PBR materials, texture
baking, and photo-quality renders for previews, icons and promo art. Every
look rule stays the same (section 0.1 and 4.1). Only the tool changes.

**Two ways to drive Blender. Use the first; the second is optional.**

1. **Claude runs Blender headless in the cloud container (default).** No
   window, no clicking: every asset is a Python script, so it's repeatable,
   reviewable and testable, the same as the code meshes before.
   - Install: `python3 -m venv .blender && .blender/bin/pip install
     bpy==5.3.1` (Blender 5.3 as a Python module; it needs Python 3.13,
     which the container has; about 400 MB). For Eevee renders also
     `apt-get install -y libegl1 libegl-mesa0 libgl1-mesa-dri libgl1`.
   - Checked on 16 Dec 2026 in this container: scripted modelling, the Bevel
     modifier, Principled materials, a Cycles CPU render (256 px, 32
     samples, under 1 s), an Eevee render through software graphics (works,
     but about 45 s to start each time and it prints EGL warnings), and
     export to FBX, glTF/GLB and OBJ. Use Cycles for previews and icons;
     Eevee only if a GPU is ever available.
   - The container is wiped between sessions: once Blender works, save the
     install as the environment's setup script so it's there every time.
2. **The owner's own Blender (optional).** Blender is free (blender.org).
   The owner can open the `.blend` files Claude saves in `art/` to look
   around or adjust something by hand, or sculpt something themselves and
   drop the `.blend`/`.fbx` in `art/` for Claude to import headlessly.
   Live control of Blender on the owner's PC is possible through Claude
   Code's desktop app with that folder attached (Remote Control) or a
   community Blender MCP add-on, but neither has been tried; it's only
   worth it if the owner wants to sculpt with Claude in real time.

**The asset loop** (one asset first, then the rest, like every new look):
1. `tools/blender/models/<snake_key>.py` builds one asset from named objects
   (the names are what game code reads, e.g. `Lid`, `Wheel_FL`, `Glow`) at
   true size: **1 Blender unit = 1 stud**; an R15 avatar is about 5 studs
   tall, so put a 5-unit reference figure in every preview. Shared helpers
   in `tools/blender/kit.py` (rounded boxes with bevel + weighted normals,
   lathes, tubes, eyes, wheels, material presets for toy plastic, glossy
   paint, gold, glass, glow).
2. `tools/blender/preview.py <key>` renders front, side, back and a
   three-quarter player's-eye view (from about 20 studs away at head
   height) to PNGs, and prints each object's triangle count. Look at every
   PNG before anyone else sees it.
3. `tools/blender/export.py <key>` exports `build/mesh/<key>.glb` (or FBX).
4. Upload as a `Model` with Open Cloud, poll the operation, download the
   result through asset delivery into `src/shared/<Key>.rbxm` (the proven
   steps in 5.4; Delivery Chaos's `tools/mesh/build_*.py` and Hit 95!'s
   `tools/mesh` do this, copy them).
5. Rojo builds the `.rbxm` into the place; a plain-part stand-in of the same
   size exists for the Lune tests, and `place_check` verifies every MeshPart
   is in the built place at its size.

**Check these on the first asset, before making more** (not yet verified
with Blender's exports):
- **Orientation:** Blender is Z-up; the glTF exporter converts to Y-up. The
  three.js pipeline came out turned 180 degrees about Y in Roblox. Export an
  asymmetric test object (an arrow pointing +X with a bump on top) and see
  where it ends up.
- **Scale:** confirm 1 unit arrives as 1 stud.
- **Triangles:** keep each mesh part well under Roblox's per-mesh triangle
  limit (it was 20,000 when we last checked; read the current creator docs).
  Bevel with 2-3 segments on visible edges only; split big props into named
  parts.
- **Smooth shading:** use auto smooth / weighted normals so bevels catch
  the light without faceting.
- **Colour and textures:** the import doesn't keep material colours (parts
  arrived grey before), so colour comes from code (a `looks.json` table, as
  before) unless textures work. Blender can bake real textures (colour,
  ambient occlusion, normal maps from a high-detail copy onto the game
  mesh). Roblox shows those through a `SurfaceAppearance` (ColorMap,
  NormalMap, RoughnessMap, MetalnessMap, up to 1024 x 1024). Scripts can't
  set those maps at runtime. Untested ways in: (a) a `SurfaceAppearance`
  written into the place file by Rojo with the uploaded image ids, (b) a
  model upload that carries its textures, (c) the owner adding it once in
  Studio. Try (a) on the first asset. If none works, keep colouring in
  code, as on Delivery Chaos and Hit 95!.
- Lune can't read mesh data, so the stand-in parts must match each piece's
  size and name exactly.

**What Blender is also good for here:**
- **Effect textures:** render flame, smoke, energy and spark flipbooks with
  Cycles (real volumetrics and glow) and pack the frames into 4x4 or 8x8
  sheets for ParticleEmitters (white on alpha, tinted in the engine, as the
  standard says). Every aura still gets sheets of its own.
- **Icons:** model the icon object, render it with Cycles (soft key light,
  rim light, glossy clearcoat), then add the game's own outline and sticker
  finish in post (6.2).
- **Promo art and thumbnails:** the real game meshes posed in a lit scene,
  with Roblox-style avatars built from parts (section 7).
- **Concept renders at Step 0:** the style board and the main object, in
  Blender, so the owner picks from real renders.

**What stays the same:** clean (no grime, no rust, ever), saturated colour,
chunky toy-like rounded shapes, readable from across the lobby, one look
per item and no reused assets (section 0.1). Effects in the game are still
Roblox particles, beams and lights built in Luau; Blender makes their
textures, not the effects themselves.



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

**From Hit 95!** (`IntrinsicIce/Similarity-95`): the newest copies of the
aura toolkit and designs' plumbing (`client/Auras`, `AuraDesigns`,
`AuraStage` for the preview stage, `PadFx`, `CoreFx`, `SculptureFx`),
`Hud.layout` (sizes every piece from the real screen with a floor),
`Kit` (buttons with their own depth, icons popping over the edge),
`QuestBoard` (the reworked gifts and quests board), `Collection` (one tab
per type, the showcase link), `Services/Progress`, `WordBook` + `Titles`,
`DailyWord` + `Leaderboards`, `Tutorial`, `Monetization`, `AdminService` +
`GameAdmin` + `ReportService`, `FilterAudit`, `tools/icons3d` (with its
Showtime finish: draw a new finish for each game), `tools/promo` (icon,
thumbnails, upload), `tools/store`, `tools/tex` + `tools/aura_shot` (the
texture and preview pipeline), and the tests (`auras`, `styles`,
`client_smoke` with the screen-size layout check, `world_check`).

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
