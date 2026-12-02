# Roblox's player-text rules and what they mean for Hit 95!

Researched 2 December 2026 (build prompt 8.1). Sources:
- Creator docs, "Chat system guidelines" (`content/en-us/chat/guidelines.md` in Roblox/creator-docs).
- Creator docs, "Preset system guidelines" (`content/en-us/chat/preset-system-guidelines.md`).
- DevForum, "Important TextChatService Updates: How to Test and What's Next" (topic 4948433, 21 October 2026, with staff updates on 22 and 28 October and 3 November).
- DevForum, "Inquery of Temporary text limits and how roblox detects in-game text chat features" (topic 5002951, 24 November 2026).

## The rules in plain words

1. **Chat** is anything that lets players hold a back-and-forth conversation in under 60 seconds. It must go through TextChatService. Breaking this can get a game taken down.
2. **Player-written text that others can see** (signs, pet names, boards) is allowed if it is filtered with Roblox's text filter and limited to **one submission per player per minute**. Roblox is already sending in-game warnings: "Text that players write that isn't chat, like license plates or signs, needs a limit of 1 submission every 60 seconds."
3. **Presets** (players pick from a fixed list) are allowed for gameplay coordination, but: at most **12 presets in the whole game**, filtered, one send every 10 seconds, and they must not combine into messages ("If players can use the wheel to 'say anything, just slower,' the design is not permitted").
4. **Developer-set text** (menus, status, scores, one-way announcements) is free.
5. **From May 2027** scripts can no longer read chat message text, custom chat UIs go, and Quick Words is the only preset system in chat.
6. Nothing published so far mentions word games, typing games or quiz answers. Roblox said in October it would publish clearer guidance for non-chat text; none has appeared yet.

## How the planned design (build prompt 8.2) compares

The plan: players type freely; other players only ever see the game's own copy of a word from our list (a few hundred thousand real words, with chat words, numbers, contact words and unsafe words removed, and the whole list pre-checked with Roblox's filter); only the setter's clues show during a clue phase, up to 8 in 75 seconds; guesses stay hidden until everyone's are revealed together.

- **Not chat by Roblox's definition.** Guessers can't reply to the setter during a clue phase, and each guess is one word revealed with everyone else's. There's no back-and-forth in under 60 seconds.
- **But it isn't clearly in any "allowed" bucket.** The setter picks the word, so Roblox could treat clues as player-written text (one a minute, filtered each time). Our list is far bigger than a preset list (12 at most) and words can be strung together.
- **Risk:** a warning like the one quoted above, and in the worst case the game restricted until the clue system is changed.

## Options for the owner

**A. Keep the plan, made as safe as possible.** Everyone sees every clue word and its score.
Add: given names and surnames blocked (brands, places, games and characters still allowed: TESLA works), the practice board showing names and scores only, and a write-up ready for Roblox's Game Issues & Appeals page if they ask. It's the most fun, but its rule status is a grey area.

**B. Hidden misses (recommended).** The setter types and tests clues freely, and those clues are scored privately. Everyone sees each miss as a score bar (CLUE 3 · 72.4%) without the word. When a clue reaches 95% (or the Core picks one), that word is shown to everyone. At most one public clue per stage, and stages are at least 60 seconds apart (the game holds the reveal if needed). Each shown word also goes through Roblox's filter, within its one-a-minute limit. This fits the written rules completely. You keep the score drama and the 8-miss Core pick, but misses no longer leak their words.

**C. Ask Roblox first.** Build A, post on the DevForum or ask through the Creator Hub's issues page before launch, and keep B ready as a switch in Config.

Guesses work the same in every option: one per player, revealed together after each guess phase (at least 60 seconds apart), and they are filtered too in B.
