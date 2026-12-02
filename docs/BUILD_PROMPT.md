# Build prompt: "Hit 95!" (working title), an AI word game in a round chamber

Save this file in the new game's repo as `docs/BUILD_PROMPT.md`, and the
handoff (`HANDOFF_v4.md`) as `CLAUDE.md`. Written by the planning session on
3 December 2026.

## 0. Read this first

- Read all of `CLAUDE.md` (the handoff), then this file. Where they differ, this file wins. Where the owner's later decisions (the "decisions so far" at the top of `CLAUDE.md`) differ from this file, the decisions win.
- Work the way the handoff says: attach earlier repos with `add_repo` and say which and why (section 19 lists what to reuse); pitch first with renders (section 4) and write no game code before the owner's yes; work in phases that end in a stop (section 21); publish only on a yes, through Open Cloud.
- Put every number in this file into one `Config` module. They are starting values for simulations and playtests to tune, not promises.
- Research before guessing. Roblox changed its rules for player text between October and December 2026, and they are still moving (section 8). Read the current creator docs and DevForum before building anything that shows one player's word to another.
- Original names and looks only. The owner's reference picture for the room was a still of a TV show's set. Take only the idea (a tall round hall on two levels, with players standing in a ring facing the middle) and build our own design (section 10). Never copy that set. If the owner shares the picture, treat it as mood only.
- English only. The original format used Korean words; nothing Korean stays.
- Plain words in everything players read.

## 1. The game in one paragraph

Two to six players stand at podiums in a ring around the Core, a floating AI that judges words. Each player gets an envelope of five secret words. On your turn you pick one and type clue words. The Core scores how close each clue is to your secret word as a percentage, and everyone sees every clue and its score. You must get a clue to 95% to lock it in, without making your word obvious, because then everyone else has 30 seconds to guess it. Miss with eight clues and the Core gives away a random 95% clue for you. If nobody gets it, you score and give a fresh set of clues, up to three stages. There are two rounds, and Round 2 is worth double. Most points wins.

Why it holds players:
- **Seconds:** every clue is a small gamble. You type, the Core spins up, the score slams in. 94.9% hurts; 95% explodes.
- **Minutes:** each turn is a duel between the setter's cunning and the table's deduction. Every failed clue leaks information.
- **A game (about 20 minutes):** two rounds, a double-points comeback, a podium finish.
- **Days:** Daily Word (solo, the same word for everyone, a leaderboard), daily gifts and quests, the Word Book collection, auras and cosmetics from crates, mastery titles.

## 2. What the owner decided (firm)

1. Build this game in Roblox from the owner's rules (section 7).
2. Remove every Korean element: English words and an English word model ("remove all elements of korean").
3. The room is cylindrical (the owner's theme), designed as our own (section 10).
4. Clues are typed freely into a text box, not picked from a list and not typed in Roblox chat ("they can type it in a text box instead of in chat"). Guesses are typed the same way.
5. "Make every word possible in existence that can be accepted": any real word the AI knows works as a clue or a guess, of any kind (not only nouns), within Roblox's rules (section 8).
6. Proper nouns work as clues and guesses ("you can use proper nouns like TESLA").
7. **The Core's pick:** "if a setter gives 8 clues below 95% a clue above 95% is automatically given randomly" (section 7).
8. **Spelling help** like Krillion's ("maybe you can put an autocorrect system like krillion in as well"): see 8.6.

## 3. What the planner assumed (confirm at Step 0)

1. **The Core's pick at time-up, and defence after it.** The owner's rule (2.7) gives a random 95% clue after 8 misses. The planner extends it to the clue timer running out, so nobody can dodge it by giving fewer clues and waiting. If nobody guesses after a Core pick, the setter still scores that stage's defence points; the random clue is the price of missing 95%. (The owner's rule replaces the planner's earlier "no 95%, no defence points" idea: it stops setters typing junk to protect their word, because junk now ends in a random strong clue.)
2. **Shorter clocks** than the original's 15 minutes of clues and 5 minutes of guessing: 75 seconds for up to 8 clues, and 30 seconds to guess (section 9).
3. **Tables of 2 to 6** (8 is one Config change). The host picks Full (two rounds) or Quick (one round).
4. **Extra Guess tokens** replace the original's "Pieces": one per round in the game (Full 2, Quick 1), at most one per secret word, never sold. Unused tokens pay a few coins at the end.
5. **Envelope words** are common, concrete English nouns that most 9-year-olds know. No proper nouns in envelopes (as in the original); proper nouns are for clues and guesses.
6. **One place:** the lobby and the chambers in one server (10.5 and 11.1).
7. **Modes at launch:** Table (2 to 6 players) and Daily Word (solo).
8. **Collectibles:** auras, podium skins, clue styles and titles; Coins earned and Gems bought. No classes (perks would make a word game unfair) and no aura powers (auras are cosmetic, with flares on your big moments).
9. **Quiet guessing:** table chat pauses during the guess phase, using channel permissions and never reading message text (8.2). The owner may prefer to leave chat alone.
10. **Names:** working title "Hit 95!" and the AI called "the Core". Both are pitched at Step 0.

## 4. Step 0: the pitch

Send a short pitch in plain words with a recommendation on each point, then wait for a yes:
- **Title:** three options, each checked against brands and existing Roblox games: "Hit 95!" (recommended), "So Close!", "Word Radar".
- **One place,** and why: a game runs about 20 minutes but needs no server of its own, play again is instant, and Studio can test the whole flow.
- **Modes:** Table and Daily Word.
- **The look, shown as renders, not words.** Three radically different takes on the round chamber, labelled A to C. All share the layout in 10.1, at true scale with an avatar for size, and each is rendered from two angles: wide from the gallery, and a guesser's view of the raised setter and the Core.
  - **A, "Midnight":** final-night tension. Deep midnight-blue lacquered panels with gold light seams, warm spotlights, a black glass floor with gold rings, a white-gold Core. Saturated and clean, never grey.
  - **B, "Neon Core":** inside the AI. Glossy white ceramic panels, cyan and magenta light lines, a holographic crystal Core.
  - **C, "Showtime":** a toy-bright game show. Candy-coloured panels, chunky rounded shapes, marquee bulbs round the ring display, confetti cannons.
  - Also show the lobby concept (11.1), a UI style board (a panel, a button, a clue card with its score bar, the score burst at 50%, 85% and 95%, an envelope card, a podium nameplate, the Extra Guess token), two font pairings unlike Hinge's and Delivery Chaos's, and ask whether to use comic edge lines.
- **Collectibles and money:** the tabs, currencies, crates, tiers and counts (section 15).
- **The assumptions** in section 3, for a yes or changes.
- **An honest estimate:** sessions to a first playable and to a full build, and what the owner must do (section 22).

## 5. The make-or-break system: the Core

Build and measure this first (Phase 1), then stop.

### 5.1 The model

- Use word vectors from GloVe, the same family as the Word2Vec in the owner's rules. GloVe learns from how often words appear together, which covers the "contextual" part of the rules, and opposites land close together, as the rules expect. Stanford releases its pre-trained vectors under the Public Domain Dedication and License; confirm that on the download page for the set you pick.
- Compare two sets: GloVe 2024 Wikipedia + Gigaword (300d, 1.2M words, uncased) and GloVe 2024 Dolma (300d, 1.2M words, uncased). Pick by the feel test (5.5) and by coverage of the words kids type (games, brands, stars, slang). The 50d set is fine for quick prototypes.
- If the container can't download them, ask the owner to allow the site in the environment's network settings (use `read_documentation` for the current steps). Never use vectors whose licence you can't confirm.
- Optional, and each kept only if the feel test improves: centre the vectors and remove the top one to three principal components (a known fix for word similarity); add a small boost for WordNet category links (dog and animal) to strengthen the "relational" part of the owner's rules. Check WordNet's licence notice and credit it if used.

### 5.2 The word lists

A reproducible pipeline in `tools/words/` (Python and numpy), with a manifest of source file hashes and settings:
- Start from the model's vocabulary, most frequent first. Keep alphabetic tokens of 2 to 24 letters (an inner hyphen or apostrophe is fine).
- Apply the display rules (8.3). Everything else is rejected with a reason (8.4).
- Tidy input before lookup: trim, lowercase, straighten curly quotes, strip surrounding punctuation and a trailing 's, and treat UK and US spellings as the same word (check the spelling list's licence).
- Aim for every real word and well-known name the model knows that passes the display rules; expect a few hundred thousand. Measure coverage (5.5).
- Build three hand-checked lists:
  - about 1,200 **envelope words**: common, concrete nouns, grouped by WordNet category (animals, food, things, places...) for the Word Book;
  - about 200 **practice words**, none of them in the envelope list;
  - the **Daily Word** schedule, drawn from the envelope list, with no repeats within a year.

### 5.3 The score players see (the 95% scale)

Two different words rarely get anywhere near 0.95 in raw similarity, so the percentage is our own scale, set separately for each secret word:
- The **everyday set** is the 50,000 most frequent displayable words.
- For a secret word, rank the everyday set by similarity, skipping words banned for that word (8.4). Anchor the scale (all in Config): rank 1 → 99.0%, rank 15 (`K95`) → 95.0%, rank 100 → 85.0%, rank 1,000 → 65.0%, rank 10,000 → 35.0%, similarity 0 → 0.0%. Interpolate in similarity between anchors. Above rank 1 the scale runs on towards 100% at similarity 1.0, capped at 99.9%; below similarity 0 it stays at 0.0%. Only the secret word itself would score 100%, and it can't be a clue.
- Every clue, everyday or rare, goes through the same curve, so a rare word above the rank-15 line scores 95% or more too. A big vocabulary is a skill.
- Show one decimal place. The 95% check uses the shown number: a clue showing 95.0% always passes and one showing 94.9% never does.
- Precompute the anchors for every envelope, practice and daily word offline. At run time a clue costs one dot product and a lookup. An admin debug command can score any pair by working out the anchors on the spot.

### 5.4 Keeping it in the game

- The word data lives in ServerStorage only. Big scripts sent to clients can freeze them, and the model must never reach a player's device.
- Reduce dimensions (PCA) and quantise (int8, or product quantisation for the rare tail). Choose by measured fidelity against the full vectors: every secret word's 95% set the same in at least 98% of cases, and the mean difference in shown score at most 1.0 point.
- Store base64 strings in ModuleScripts marked `--!nocheck`, each under 190,000 characters (Roblox caps a script's Source at 200,000 characters when it's set through the API), and decode them into buffers at start-up or chunk by chunk when needed.
- Budgets: at most 30 MB of word data in the place (Roblox allows 100 MB per place); the server ready within 5 s of starting; a clue scored within 2 ms; at most 150 MB of server memory for word data.
- The Lune tests load the same data.

### 5.5 Measure it (the report for the stop)

- **Feel test:** about 150 pairs in groups: synonyms; opposites (day/night, which the owner's rules say score relatively high); words that go together (salt/pepper); category and item (fruit/apple); double meanings (bat/cricket); names (tesla/car); unrelated pairs (spoon/galaxy, which should score low). Report each group's spread and tune the anchors until the groups land where the rules say.
- **Reachability:** every envelope word has its 15 legal everyday words at 95% or more, and at least 10 of them are among the 20,000 most frequent words. Drop envelope words that fail.
- **Read every envelope word's 95% list.** Drop words whose list is mostly a different meaning or junk (a fruit whose list is all tech companies).
- **Coverage:** at least 99% of 3,000 everyday words and 95% of 500 names kids know (brands, games, places, stars) are accepted. List the misses.
- **Fidelity, sizes, load time and speed** against the budgets in 5.4.
- **Safety:** nothing in a blocked category can be shown (8.3), proven with planted faults.

### 5.6 The stop

Send a Studio place with a plain "Core Lab" room: pick a secret word (from the practice and envelope lists, or any word in admin mode), type clues, see each score and its colour band, toggle the 95% list, try misspellings to see the spelling help, and trigger every rejection message. Paste the report and the rules research (8.1) into chat. Ask the owner to try five words, tune what they say, then go on.

## 6. A game from start to finish

1. **Lobby:** players stand on the pad in front of a chamber door. The first PLAY makes that player the host, who picks Full or Quick. A 15 s countdown lets others hop on (the seventh is turned away). Then the door opens and everyone fades into their own chamber. Alone on a pad, PLAY says NEED 1 MORE PLAYER and offers Daily Word.
2. **Intro (8 s):** a camera sweep, the title and a three-line rules card.
3. **Lots (6 s):** each player draws a lot from a drum on the dais. Numbers pop over the podiums and the setter order appears on the ring display. The order holds for both rounds.
4. **Envelopes (6 s):** each envelope opens to five words that only its owner sees. Words are unique within a game and avoid words a player was dealt recently.
5. **Practice (45 s, ends early when everyone presses READY):** one practice word for everyone. Type anything and see your own scores; a board shows the five closest words so far (player, word, score). No points.
6. **Round 1,** each setter in order:
   - **turn intro (3 s):** their lift rises into a spotlight; "MIA IS THE WORD SETTER";
   - **pick (up to 15 s):** one word from the envelope (or one chosen earlier while waiting); a random one if none;
   - **Stage 1:** clue phase (up to 8 clues, then the Core's pick if none reached 95%), guess phase, reveal; then Stages 2 and 3 if nobody got it;
   - **turn end (6 s):** the word on the ring display, who got it, the setter's points, and the three best clues they could have used ("PUPPY 99.1% · CAT 98.4% · KENNEL 97.0%").
7. **Round summary (6 s):** the scores, then "ROUND 2: DOUBLE POINTS".
8. **Round 2:** the same, with Round 1's words greyed out in each envelope.
9. **Results** (section 13) and rewards. PLAY AGAIN keeps everyone who presses it within 15 s for a new game; the rest go to the lobby.

Quick games skip steps 7 and 8.

## 7. The rules in detail

Kept from the owner's rules, in English:
- **Turn order** by lots. Each round, every player sets once and everyone else guesses.
- **Envelopes** of five common nouns; one secret word per turn.
- **Up to three stages** per turn, all on the same word.
- **Clue phase:** the setter types clues. The Core scores each one in front of everyone. A clue at 95.0% or more ends the phase at once and is locked in.
- **The Core's pick** (the owner's later rule): if the setter gives 8 clues and none reaches 95%, the Core at once gives a random clue that does: one of the secret word's legal everyday words at 95% or more (the top `K95`, 15 to start; see 5.3), never one already used this turn. It's locked in, marked CORE'S PICK, and the phase ends. The same happens if the clue time runs out first (assumption 3.1). This replaces the original's 10 clues and "highest clue locks in": every stage now ends with a clue of 95% or more.
- **Clues stay public:** every accepted clue stays on screen with its exact score for the rest of the turn, through every stage.
- **Guess phase:** every guesser has 30 s to type the secret word, and all answers are revealed together. Spending an Extra Guess token opens a second answer box. At most one token per secret word, across all its stages.
- **Resolution:** if anyone is right, each correct guesser scores and the turn ends. If nobody is, the setter scores that stage's defence points and the next stage starts with a fresh set of up to 8 clues (the old clues stay up). After Stage 3 the turn ends.
- **Scoring:** in Round 1, a correct guess scores 1, and the setter scores +1, +2 and +3 for defending Stages 1, 2 and 3 (6 at most). Round 2 doubles everything: 2 for a correct guess, and +2, +4 and +6 (12 at most). Defence points add up across the stages survived. Quick games use Round 1 values.
- **Defence after a Core pick** scores as normal (assumption 3.1).

Edge cases:
- **No clue at all** before the time runs out: the Core picks, as above.
- **What counts as right:** the word or an accepted form (plural, irregular plural, UK or US spelling). No answer is wrong. With two answers, either being right is one correct guess.
- **Tokens** are spent only if the second answer is sent.
- **Repeats:** a clue already used in this turn, or another form of it, is rejected without using an attempt. Guessers can't send a word already shown to be wrong in this turn.
- **Typing early:** guessers can type during the clue phase, but nothing is sent until the guess phase (LOCK IN, or the timer). When every guesser has locked in, the guess phase ends early.
- **Leavers** leave the order. If the setter leaves, the turn ends (the word is shown, no points). With fewer than two players left, go to the results. A dropped player who is back in the same server within 60 s gets their seat back.
- **Away players:** a setter with no input for a whole clue phase sees ARE YOU THERE?; after two such stages they're skipped for the rest of the game but keep their points.
- **Host:** if the host leaves before the start, the next player becomes host.
- **Ties** share the placement.
- **Late joiners** can't join a game in progress; they can watch from the gallery (11.4) and join the next one.

## 8. Typing, the word list and Roblox's text rules

### 8.1 Research first

In 2026 Roblox tightened what games may do with player text:
- chat between players must go through TextChatService;
- its chat guidelines forbid any feature outside TextChatService that lets a player get text to other players faster than once every 60 seconds;
- games that send player text outside TextChatService without their own limit are capped at one message per player every 60 seconds, enforced from 3 December 2026;
- under a temporary limit, any feature that filters player text and shows it to others is held to one submission per player per minute;
- chat message text stops being readable from game code during 2027.

Before writing the text code in Phase 1, read the current Chat system guidelines, Temporary text limits, the DevForum announcement "Important TextChatService Updates: How to Test and What's Next" (October 2026) with its updates, and recent Creator Updates. Summarise them for the owner in plain words. Roblox's announcements so far don't say how word-game answers are treated; if anything you find rules out the design below, stop and bring the owner options.

### 8.2 The design that fits

A box that sends ten player-typed clues a minute would break the 60-second rule. So:
- **Players type freely, but nobody else ever sees what they typed.** Other players see the game's own copy of a word from the game's word list, in capitals.
- **The list holds gameplay words only** (8.3), so it can't carry a conversation.
- **One word per entry.** Only the setter's entries appear during a clue phase; guesses stay hidden until the reveal; the practice board shows only the five closest words.
- **No other free-text surface anywhere:** no signs, pet names, custom titles, bios, free-text admin announcements or renames. Audit the reused admin code; any text feature that stays must be filtered and limited to one submission per player per minute, or replaced with presets.
- **No `FilterStringAsync` on clues or guesses as they're played.** The per-player limit would block a clue phase. Check the list ahead of time instead (8.3).
- **Never read TextChatService message text in code.** Quiet guessing (3.9) uses channel permissions only.
- **This replaces the handoff's rule** that typed text others can see goes through TextService filtering (handoff 11.5), for clues and guesses only: other players never see typed text, only list words checked ahead of time.

### 8.3 Which words can be shown

Shown: real words and well-known names that can work as a clue. That means nouns, verbs, adjectives and adverbs, and the names of brands, places, people, characters and games.

Never shown (the entry is rejected):
- **chat words:** pronouns, articles, prepositions, conjunctions, greetings, question words, yes and no, interjections and chat slang (lol, brb);
- **numbers:** digits, number words and ordinals, so nobody can spell out a phone number;
- **contact words:** messaging and social apps and sites, "username", "password" and the like;
- **unsafe words:** rude, sexual, hateful, drug and extreme-violence terms, and hate figures and groups. Use several open lists (check each licence) plus a hand review of anything borderline.

Check the list ahead of time: run the most frequent 100,000 or so displayable words through Roblox's own filter once, slowly, on a live server (about 20 words per call, at most one call every 3 s per server, resumable from a DataStore checkpoint), and remove anything it hashes. First read the docs on the API's requirements (such as which user id it needs), how filtering behaves in Studio, and current limits; if it's unclear that this is allowed, skip it and tell the owner.

A live ban list: an admin can ban a word in-game. It's saved, pushed to every server (MessagingService) and applied again at start-up.

### 8.4 Rejections

Shown only to the person typing, in plain words, and never using up an attempt:
- NOT A WORD I KNOW: CHECK THE SPELLING (only when spelling help finds nothing close; otherwise DID YOU MEAN, 8.6)
- ONE WORD ONLY
- LETTERS ONLY
- TOO LONG
- CAN'T USE THAT WORD (a display rule or a ban)
- THAT GIVES YOUR WORD AWAY (setter only: the secret word, any form of it, a word built from it like SUNLIGHT or SUNFLOWER for SUN, or a part of it if the secret word is a compound)
- ALREADY USED, or ALREADY GUESSED
- SLOW DOWN (more than one entry every 0.7 s)

The banned forms and accepted answers for each secret word are worked out in the pipeline with an inflection tool (check its licence) and checked by hand for the envelope list.

### 8.5 The text box

- **Place:** bottom middle. The setter's box says TYPE A CLUE; a guesser's says YOUR ANSWER, with a second box when a token is spent.
- **Behaviour:** Enter sends, and the box keeps focus between clues. The client trims to 24 characters and the server checks everything again.
- **Keys:** while typing, game keys and ProximityPrompts are off. Never take focus from Roblox chat.
- **Phones:** test the native keyboard. The clue list and the box must stay usable with the keyboard up; ask the owner for a phone screenshot.
- **Gamepads:** a button focuses the box and opens the on-screen keyboard.

### 8.6 Spelling help (like Krillion's)

The owner asked for autocorrect like Krillion's, which shows what it thinks you meant and asks you to confirm:
- **When an entry isn't in the list,** nothing is sent and no attempt is used. Above the box: DID YOU MEAN: ELEPHANT? as a big chip, with up to two more choices beside it.
- **Confirming:** Enter or a tap on the top chip sends it; a tap on another chip sends that one; typing carries on editing. The chosen word then goes through every normal check (8.4). If nothing is close, show NOT A WORD I KNOW: CHECK THE SPELLING.
- **At the buzzer:** a guesser's unconfirmed answer counts as its top choice only if that choice is one slip away; otherwise it counts as no answer. The reveal shows only the accepted word, with a small FIXED tag, never the typed spelling.
- **Real words are never changed.** If what you typed is in the list, it's what you meant.
- **Choices come from spelling alone:** edit distance with a swap of two letters counted as one slip, cheaper slips for neighbouring keys on keyboard and phone layouts, common sound-alike spellings (fone → phone), and more common words first. At most one slip for words of up to four letters, two for longer words.
- **No hints:** choices never depend on the secret word; only displayable words are offered; a setter is never offered forms of their own word.
- **Fast and light:** worked out on the server within 10 ms, using at most 40 MB extra memory. Single slips are checked against the whole list by generating the edits; double slips use a deletion index (SymSpell-style) over the everyday set only.
- **Measure it** on a typo test set (generated keyboard and phone slips plus common misspellings): the intended word should be the top choice at least 80% of the time and among the three choices at least 92%. Tune with the owner.

## 9. Pacing and table size

Starting values (all in Config):

| Setting | Value |
|---|---|
| Players per table | 2 to 6 |
| Server size | 24 |
| Rounds | Full 2, Quick 1 |
| Stages per turn | up to 3 |
| Clues per stage | up to 8 from the setter, then the Core's pick |
| Clue time | 75 s (tune between 60 and 90) |
| Guess time | 30 s (tune between 25 and 35); ends early once everyone has locked in |
| Pick time | 15 s |
| Practice | 45 s |
| Intro, lots, envelopes | 8 s, 6 s, 6 s |
| Reveal | 3 s plus 1 s per answer, at most 10 s |
| Turn end, round summary | 6 s each |
| Play again window | 15 s |
| Lobby countdown | 15 s |
| Extra Guess tokens | 1 per round (Full 2, Quick 1) |
| Envelope | 5 words |
| Setter's lift | rises 5 studs |

Targets: a 4-player Full game in 25 minutes or less, a 6-player Full game in 35 minutes or less, and Quick games about half that. Pad signs show the estimate ("FULL · 4/6 · ~22 MIN").

A pacing simulation (`tools/pacing_sim`) models phase lengths and how often each stage is reached (with more guessers at a table, someone guesses right sooner), and tunes the timers within their ranges. The planner's rough sums give about 24 minutes for 4 players and 31 for 6 in a Full game, so the targets are tight: if the simulation can't meet them inside the ranges, tell the owner and suggest Quick as the default for 5 and 6 players. After launch, log phase lengths, stages reached, clues needed for 95%, how often the Core has to pick and how often spelling help is used with AnalyticsService custom events (these only send from the server in a published game), then tune again with the owner.

## 10. The chamber

### 10.1 Layout (shared by all three concepts)

All sizes are in studs; check them against an avatar in the renders. The chamber is built for each game with exactly as many podiums as players.
- **Floor:** radius 40 (80 across), at height 0.
- **Dais** in the centre: radius 7, 0.8 high. The lots drum rises from it only during the lots.
- **The Core** floats over the dais, its centre 16 up, about 10 across with its rings.
- **Floor rings:** four concentric light rings set into the floor at radius 9, 12, 15 and 18, all inside the podium lifts (which start at radius 21.5).
- **Podiums:** one per player at radius 25, spaced evenly (360° divided by the number of players), all facing the centre. Each is a round lift (radius 3.5) flush with the floor, with a lectern 3.5 high on its inner edge. The player stands behind the lectern, anchored. The setter's lift rises 5 during their turn.
- **Colour strips:** a tall light strip in the lower wall directly behind each podium, in that player's colour. Each player gets a colour at the table, used on their strip, lectern, nameplate and their row in the clue list.
- **Lower wall:** from 0 to 18, in 24 tall panels with light seams, and one grand entrance (10 wide, 16 high) centred in a gap between two podiums.
- **Gallery:** a balcony ring with its floor at 18, 8 deep (inner edge at radius 32), behind a glass balustrade 3.5 high. Spectators stand here.
- **Ring display:** a screen band all the way round the outer wall, from 29 to 37 high, built from 24 flat segments. It shows the setter and stage, the clue history with scores, and the timer, repeated six times (every 60°). The Core hides the copy straight across from a podium; the copies either side of it stay readable. It sits above the spectators' heads as seen from the floor.
- **Latest clue:** the newest clue and its score appear on a billboard just above the Core that faces every camera, so every player reads it face-on, and on the HUD.
- **Ceiling:** a shallow dome from 44 up to 56 with an oculus (radius 9) ringed with light. The 95% beam fires up through it.

Check in the renders: from a podium, the Core and the nearest readable copies of the ring display sit about 20 to 25° above eye level, so players see both without looking up.

### 10.2 The Core

- An original sculpted mesh: a faceted gem inside three gimbal rings that spin at different speeds.
- Light segments on the rings fill with each score, and the gem shifts from cold blue through amber to white-gold.
- On each clue it spins up for about 0.6 s, then reveals the score. At 95% or more it bursts gold, fires a beam up through the oculus and sends a shockwave across the floor rings. Idle, it pulses slowly.
- Follow the handoff's effect rules (5.2): anything that must read as an object is a solid image or mesh, anything that turns is drawn unlit, and nothing blinds.

### 10.3 Look

The concept the owner picks at Step 0, built to the handoff's bar (4.1): clean (no grime and no `CorrodedMetal`), saturated, sculpted rounded meshes for the Core, lecterns, lifts, doors and balustrade, textures to the aura standard, and Bloom, ColorCorrection and Atmosphere tuned for this room. Light every podium, leave no dark spot where players stand, and keep cameras at least 4 studs from big neon parts.

### 10.4 Cameras

Scripted cameras with a gentle sway and a little look-around:
- **Intro:** a crane shot round the gallery that ends on the Core.
- **Clue phase:** the setter looks over their own shoulder at the Core; guessers see the raised setter and the Core from their podium. Each score gets a 0.8 s push toward the Core, then back.
- **Guess phase:** a calm wide shot; the HUD clue list is the focus.
- **Reveal:** a sweep round the ring as each answer flips on its lectern.
- **Turn end:** the word on the ring display, with the Core.
- **Results:** lifts rise by placement, first place highest.
- Never block the middle of the screen, and hide a player's own avatar on their screen whenever the camera sits near their head.

### 10.5 Performance

- Chambers are built for each game in slots far apart in the one place (Hinge's ArenaBuilder pattern) and removed afterwards. Use StreamingEnabled if measurements say it helps.
- On phones: halve particle rates, use fewer lights and simpler Core effects.
- Auras inside a chamber run in a reduced table mode except during their flares; spectators' auras are off inside chambers.
- Target 60 fps on a mid-range phone in a full chamber, and ask the owner for F9 memory and frame numbers.

## 11. The lobby, Daily Word, the Core Lab and watching

### 11.1 The Atrium (the lobby)

- A bright, open-air round plaza in golden-hour light. It uses the same round shapes as the chamber, with daylight, sky and a world beyond (a skyline and hills), so its light is the opposite of the chamber's.
- The chamber hall's front curves round one side with six big doors, and a pad in front of each one is a table. Above each door, a sign shows the host's choice, the headcount and the estimate ("FULL · 3/6 · ~20 MIN · STARTING 9"), plus a WATCH button for live games (11.4).
- In the middle: a giant Core sculpture as the landmark. Around it: the Daily Word kiosk, the Core Lab kiosk, the crate shrine, the Word Book stand, the store kiosk, the leaderboards, aura mannequins and the FLARE button.
- PLAY (bottom middle) on a pad is the table flow in section 6. PLAY anywhere else offers Daily Word or FIND A TABLE (moves you to the busiest open pad).

### 11.2 Daily Word (solo)

- One secret word a day for everyone (UTC), from the Daily Word schedule; that word is kept out of envelopes on its day.
- Type guesses; each shows its score on the same scale. Find the word in as few guesses as possible. A guess at 95% or more gets a TOP 15! stamp.
- After 25 guesses, a HINT button reveals a word scoring about 90%, once per 10 guesses.
- Progress is saved, so a rejoin carries on. Add streaks, a once-a-day coin reward, leaderboards (fewest guesses, ties broken by time) and a count of players who found it today.
- Nothing typed here is shown to anyone else.

### 11.3 The Core Lab

A lobby kiosk: pick a practice word and type clues privately to learn how the Core thinks, with a personal best for clues needed to reach 95%. It uses the practice list only, never envelope words, so nobody can test a live word for a friend at a table.

### 11.4 Watching a game

WATCH on a door's sign moves you into that chamber's gallery. You see public information only, and can leave any time.

## 12. Clarity

- **An always-on goal line,** top middle, for each role and phase:
  - setter: "YOUR TURN: GET A CLUE TO 95% WITHOUT GIVING YOUR WORD AWAY";
  - guesser, waiting: "MIA IS GIVING CLUES. YOU CAN START TYPING YOUR ANSWER";
  - guess phase: "GUESS MIA'S WORD · 30s";
  - after locking in: "LOCKED IN. WAITING FOR THE OTHERS".
- **First-time HOW TO cards:** three steps for the setter, three for the guesser, one line for the Extra Guess token.
- **New moments explained as they start:** Stage 2 ("NOBODY GOT IT! MIA +1 · NEW CLUES, THE OLD ONES STAY UP") and Round 2 ("DOUBLE POINTS").
- **Rejections say why** (8.4), and spelling slips get a DID YOU MEAN (8.6).
- **Clues left:** the setter's goal line counts down ("CLUES LEFT: 5 · MISS ALL 8 AND THE CORE PICKS ONE"). A Core pick is announced to everyone ("THE CORE STEPS IN: A RANDOM 95% CLUE").
- **The clue list,** on the right: every clue for this word with its score bar and stage, the locked clue stamped LOCKED, a Core pick marked CORE'S PICK, the best one highlighted.
- **A rules board** in the lobby and a "?" button in the chamber.
- **Scores use colour, number and bar together,** so they read for colour-blind players.

## 13. Feedback and payoffs

Follow the handoff (4.3 and 8.5). For this game:
- **Every clue:** the word flies from the setter's lectern to the Core, the Core spins up, a tone rises with the score, and the score slams in big over the Core and on the HUD. A ripple crosses the floor rings and reaches further the higher the score. Bands: under 50% cold blue; 50 to 84.9% warm; 85 to 94.9% hot orange, with a SO CLOSE shake from 90%; 95% or more a gold jackpot (flash, beam, confetti, and the setter's aura flares).
- **Locking in:** a guesser's lectern light turns green for everyone.
- **Reveal:** a drumroll, then answers flip one by one. A correct answer bursts with a points stamp, the player's aura flare and a cheer; a wrong one gets a soft buzz and a cross. If nobody got it: "NOBODY GOT IT" and the setter's points stamp.
- **The Core's pick:** after the eighth miss or at time-up, the lights dip, the Core spins up hard and drops its own clue with a CORE'S PICK stamp and its own sound, so everyone knows the setter didn't choose it.
- **Turn end:** the word slams in with the three best clues.
- **Results:** the handoff's celebration (a title slam, totals counting up, a coin burst, confetti, NEW BEST!, rows dealt in with YOU! marked), plus fun stats: best clue, fastest correct guess, best defence.
- **Everything that acts, moves:** lifts, rings, envelopes, the lots drum, the Core.

## 14. Sound

- **Effects, synthesized** (handoff 9): typing clicks, the clue whoosh, the Core spin-up, a score tone whose pitch follows the score, the 95% jackpot, the so-close sting, the Core's pick, lock-in, the drumroll, answer flips, the correct burst, the wrong buzz, the stage change, the Round 2 banner, the results fanfare, the envelope opening, the lots rattle, the lift hum. Preloaded pools, played in sync.
- **Music,** licensed APM tracks at a measured loudness: the lobby; a tension bed for clue phases that swells as the timer runs low; a thinking bed for guess phases; a reveal sting; results. Crossfades between them.
- **An announcer** (AudioTextToSpeech) for fixed lines only, such as "Ninety-five! Locked in!" and the round banners, within its throttle and always captioned. It never speaks a player's word.
- **Settings:** music, sound effects and camera shake.

## 15. Rewards, collectibles and money

- **Coins** come from correct guesses, defences, 95% hits, placement and finishing a game. Unused Extra Guess tokens pay a little. Targets for the economy simulation: a 4-player Full game pays an average player about one crate roll; a first roll is possible in the first session; games under 5 minutes, and players away for most of a game, earn nothing.
- **Gems** are bought with Robux.
- **Crates:** an Aura Crate (coins), a Style Crate (coins: podium skins and clue styles) and a Gem Crate (gems: everything, plus gem-only items). Tiers: Common, Uncommon, Rare, Epic, Legendary, Mythical, Divine, Celestial, Sovereign. Published odds equal the rolled odds; pity, targeting, 10 for the price of 9, duplicate refunds and a Lucky pass all follow the handoff (4.7 and 10.7).
- **Auras:** 20 at launch (4 Common, 3 Uncommon, 3 Rare, 3 Epic, 2 Legendary, 2 Mythical, 1 Divine, 1 Celestial, 1 Sovereign), built to the handoff's bar (4.7 and 5.2), each with its own theme, textures and a flare that plays on your big moments (a 95% hit, a correct guess, a defence) and on the lobby FLARE button. They have no game powers. For the first aura, build five labelled versions for the owner to pick, as the handoff says.
- **Podium skins (12)** restyle your lectern, lift and colour strip; the top tiers each get a signature effect.
- **Clue styles (10)** change how your clue word flies to the Core and how its score bursts.
- **Titles** come from mastery, such as Mind Reader (correct guesses), Vault (defences) and Sharpshooter (95% on the first clue), and show on your nameplate and lectern.
- **The Word Book:** every envelope word you guess correctly is stamped, grouped by category. A first stamp pays coins; finishing a category pays a bonus and a title.
- **Quests:** three daily and three weekly, such as "Hit 95% in 3 clues or fewer", "Guess a word in Stage 1" and "Defend all 3 stages".
- **Gifts:** a welcome gift once ever, and a daily gift with a 7-day streak, tested across rejoins and day changes.
- **Leaderboards:** Daily Word (today) and all-time wins.
- **Store:** Gem packs, a Lucky pass, a VIP pass (a VIP nameplate, a daily gift bonus and an exclusive podium skin) and a one-time Starter pack. Nothing that changes scoring: no buying Extra Guess tokens, hints or time. Create store items only on the owner's yes.
- **The guardrail** in the handoff (4.7) stays: odds shown for paid random items and hidden where `PolicyService` forbids them, no rigged near-misses, and Coins never sold for Robux.

## 16. Tutorial

On a player's first launch, offer the tutorial for a large one-time reward, as the handoff says (10.8). It runs on the real game code, with a clearly labelled TUTORIAL HOST (never a fake player), in four short steps:
1. Type words at a practice word and watch the scores (opposites score high!).
2. Be the setter: pick from an envelope and get a clue to 95% (miss eight and the Core picks one for you).
3. Guess a word from a ready-made clue list.
4. Use an Extra Guess token.

It can be replayed later without the reward.

## 17. Security and saves

- **Server authority:** the server deals envelopes, holds secret words, checks every clue and guess, runs every timer, scores everything and rolls every crate.
- **Secrets:** a player's envelope goes to that player only. A secret word reaches nobody else before its reveal. Guesses aren't sent to other players before the reveal, only each player's LOCKED status. The Daily Word stays on the server until it's found.
- **The model** and all word data stay in ServerStorage.
- **Rate limits** on every remote, and size limits on every input.
- **A secrets audit test** (handoff 11.9) records every push to clients and fails if a secret word, another player's envelope or a guess leaks early, with a planted leak to prove it.
- **Saves:** the handoff's DataService (session locking): coins, gems, items, the Word Book, quests, mastery, settings, flags (tutorial offered, welcome gift), the daily streak, Daily Word progress and recently dealt words.

## 18. Admin and the test panel

- **Admin,** as the handoff says (4.8), plus game commands: start or end a game, skip a phase, set the time scale, give tokens, coins, gems and items, show the pacing overlay, score any pair (debug), ban a word live (8.3), and review the score reports.
- **Score reports:** after a turn, every clue gets a small FLAG button ("score seem wrong?"). A report saves the secret word, clue and score to a queue, limited to 5 reports per player per day. The owner can mark it fine, ban the clue word, take the secret word out of envelopes, or set a score override for that pair. Changes are pushed to every server.
- **No peeking:** an admin seated at a table can't see secret words.
- **Trolls** work in the lobby only and last as long as labelled. There are no free-text trolls (renames, announcements) unless they meet 8.2.
- **The test panel in Studio:** add TEST BOT players (Studio only, clearly labelled; they give clues from the 95% list and guess with the engine), run a fast test game, force a score, trigger every reveal, and cycle through auras, skins and clue styles.

## 19. Reuse

Reuse code and tools, never looks (handoff section 12):
- **From Word Hinge:** `PartyService` (pads with countdowns), `ArenaBuilder` (chambers in their own slots), `MatchService` (adapt), `ReportService` (the review queue), `RarityService`, `world_check`, `map_svg`, `front_svg`, `tools/data` (the word data pipeline) and the README's "Getting it running" section.
- **From Delivery Chaos:** `Net`, `DataService`, `Inventory`, `Crates` and `CrateService`, `Monetization` and `Products`, `Progress` and `Quests`, `DailyRoute` and `DailyBoards` (for the Daily Word boards), `Mastery` (titles), `TestDriveService` (the tutorial offer), `AdminService`, `AdminPanel` and `TestPanel` (audit their text features against 8.2), the UI kit restyled (`Router`, `Theme`, `Kit`, `Layout`, `Payoff`, `ResultsView`, `Collection`, `SortingReveal`, `AuraStage`, `Settings`), the `Auras` and `AuraDesigns` toolkit with `FxKit` and `tools/aura_audit` (all designs new), `Music`, `Sfx`, `Ambience` and `CallerVoice`, the tools (`tools/mesh`, `tools/icons3d`, the `tools/street` painting toolkit, `tools/fx`, `tools/audio`, `tools/promo`, `tools/store`, `tools/scene` previews, `tools/concept`, `tools/fetch_fonts.sh`), and the test harness (`mock_roblox`, `mock_client`, `harness`, `run`, `place_check`, `sim`).

## 20. Tests and preview tools

Everything in the handoff (11.9), plus:
- **Rules:** every row of the scoring table; defence points adding up, including after a Core pick; Round 2 doubling; Quick values; the shown-number threshold (a score that rounds to 95.0 passes, one that rounds to 94.9 fails); the Core's pick after 8 clues below 95% and at time-up (with no clues and with some): always one of the 15, never a used or banned word, locked in and ending the phase; the early end of a guess phase; token limits (one per word, the per-game count, spent only when used); leavers, away players, host changes and ties; lots and envelope uniqueness.
- **Words:** input tidying; every rejection reason; proper nouns accepted (TESLA); every blocked category rejected; banned forms and accepted answers for each secret word; spelling help (choices never depend on the secret word, only displayable words offered, a buzzer answer fixed only when one slip away, the typed spelling never shown to others, accuracy on the typo set, speed and memory); the data loading within budget; every data module under 190,000 characters; fidelity; scoring speed.
- **Text rules:** a player's raw typing never reaches another client (with a planted fault); no `FilterStringAsync` on the clue and guess paths; no code reads chat message text; no other free-text surface exists (a scan finds no TextBox whose text reaches other players).
- **Simulations:** pacing targets (section 9) and economy targets (section 15).
- **UI:** the handoff's layout check (8.1) at every screen size, with the clue list, text box, scoreboard and goal line all on.
- **Client smoke tests, the place check, and 15 to 20 runs** of the big suites before each delivery.
- **Previews:** chamber renders (wide, the setter's view, a guesser's view, results) for each concept and for the final build; the lobby; UI shots of every phase (lots, envelopes, practice, the clue phase, the 95% burst, the guess phase, the reveal, turn end, results); the Core's states (idle, spin, 50%, 85%, 95%); `aura_shot` for auras; icon contact sheets.

## 21. Order of work, with stops

0. **Step 0:** set up the tools and suites, attach the repos and pitch (section 4). Stop for a yes.
1. **The Core:** the word pipeline and lists, the scale, the data, the engine, the spelling help (8.6), the Core Lab place, the rules research and the report (section 5). Stop.
2. **First playable:** the rules engine and the full game flow, a blockout chamber in the chosen layout, lobby pads, the text boxes and rejections, the HUD layout, scoring and results, saves, and the admin and test panels with test bots. Stop: the owner tests in Studio (test bots, or Studio's multi-client test), then with friends after a publish on their yes.
3. **The chamber and lobby for real:** meshes, textures, light, the Core, the ring display, lifts and cameras; feedback and payoffs; sound and music. Stop.
4. **Collectibles and money:** coins, crates, auras (five versions of the first), podium skins, clue styles, titles, the Word Book, quests, gifts, the store (items created on a yes) and `PolicyService`. Stop.
5. **Daily Word** and its leaderboard, the Core Lab kiosk, the tutorial, watching, the score reports and live bans, and analytics events. Stop.
6. **Polish everything** ("make everything 10x better"), give everything a unique icon, make the promo art (icon, thumbnails, the description pasted in chat), write the README and run the final checks. Publish on a yes.

## 22. What the owner must do

- **Create the experience:** in Studio, File → Publish to Roblox → a new experience (an empty Baseplate is fine). Send Claude Code the universe id and the start place id.
- **API key:** add this universe to the Open Cloud API key, or make a key for it with the permissions in the handoff (11.7).
- **Studio data:** in Game Settings → Security, turn on Studio access to API services, so DataStores work in Studio.
- **Network:** if the word data download is blocked, allow the site in the environment's network settings (Claude Code gives the steps).
- **Later:** set the server size to 24 if Claude Code can't by API; set the genre; fill in the maturity questionnaire; make the game Public; test with friends and on a phone and send F9 numbers.

## 23. Seed for "decisions so far" (copy into the top of CLAUDE.md)

- 2026-12-03, planning chat. Owner decisions: build the owner's word game in Roblox; remove all Korean elements ("remove all elements of korean"); a cylindrical room as the theme; clues typed freely in a text box, not chat ("they can type it in a text box instead of in chat"); "make every word possible in existence that can be accepted" (taken as every kind of word; the owner didn't object); proper nouns allowed ("you can use proper nouns like TESLA").
- 2026-12-03: the owner's room reference is a TV show's set. Build an original round chamber (section 10), never a copy.
- 2026-12-03: Roblox's text rules (enforced from 3 December 2026) shape the text design in section 8: only the game's own copies of list words are ever shown to others, the list holds gameplay words only, and `FilterStringAsync` is never run per clue or guess.
- 2026-12-03, later: "if a setter gives 8 clues below 95% a clue above 95% is automatically given randomly" (the Core's pick, section 7; the planner extended it to time-up and dropped the "no 95%, no defence points" idea), and "maybe you can put an autocorrect system like krillion in as well" (spelling help, 8.6).
- Waiting for the owner at Step 0: the assumptions in section 3.
