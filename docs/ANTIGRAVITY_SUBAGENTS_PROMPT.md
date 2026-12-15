This follows the "In this town" brief I gave you earlier. Where the two differ, this one wins.

I watched "promise chains" and it isn't good enough yet. The story is hard to follow, the picture looks worse than our older reels, and the sound effects sound scuffed. Below is what went wrong, the rule changes, and a new way of working with subagents so one agent isn't writing, building and grading its own work. Then remake it: either fix this story or start from a better idea.

## What went wrong

**Story**
- **The rule is too complicated.** A chain for every promise, 50 chains sends you to the vault, a counter over your head, chains that can be moved to someone else. That's four things to track in a 50-second video. A rule must be understood from one picture.
- **Too many names:** Toby, Mom, Mayor Brasslock, Reporter Biff and Pippa. Viewers can't keep five names straight. Use the narrator, one villain, and at most one helper.
- **Crammed, rushed lines.** "I tape my mouth shut until mom's pie fell." "Pippa whispers our gold vanished 20 years ago, and he hides that bulky left sleeve." Each line carries two or three ideas, and with tiny pauses nothing lands.
- **The setup is told, not shown.** The bulky sleeve and the stolen gold are explained in one rushed line and on signs ("TOWN GOLD STOLEN 20 YRS AGO", "50 = VAULT"). If a sign has to explain the story, the story isn't working.
- **The twist doesn't land:** "49 isn't 50", then a hidden chain, then the narrator explains why it's there. And the narrator gets nothing at the end: no reversal, no emotion, no final image for him. It just stops.

**Picture**
- **Too many extreme close-ups.** Whole stretches are a face or a torso filling the screen, sometimes with no head in frame. The town disappears.
- **Thin sets.** One clock tower, a few trees, an empty paved plaza, two or three townsfolk standing stiffly. Our older reels had full streets: houses, lawns, cars, lamps and two dozen people doing things.
- **The rule isn't visible.** The narrator has "48 chains" but you see one chain and three balls. The vault is a mat with red dots.
- **Flat lighting and a muddy sunset.** The studio reflection map (RoomEnvironment) lights everything evenly from every side, so nothing has shape, and the sunset sky is a flat brown-red.
- **The characters don't act:** arms stuck straight out, tiny eyes on big blank heads in close-ups, no gestures.

**Sound** (measured, not listened to)
- The mix sits on the limiter about 11% of the time (peaks pinned near -3.9 dB), so sound effects are squashed and the voice pumps around them.
- There are hard drops to total silence at 43.9 s and 47.8 s, which sound like dropouts.
- Sound effects are too loud against the voice and land on almost every line, so nothing feels special.

## Rule changes (these override the earlier brief)

1. **Pauses:** 0.25 to 0.35 s between lines, 0.6 s before the twist line. The 0.08 s pauses made it rushed.
2. **One idea per line,** short enough to say in 2 to 3 seconds at 1.35x.
3. **Shots:** mostly medium and two-shots (camera 8 to 12 units away) with the town busy behind. Use a close-up at most once every 4 or 5 shots, only on a reaction, and always with the whole head in frame. Each set needs a wide shot first.
4. **Lighting:** a real outdoor sky as the reflection map (a gradient sky with the sun's colour, or a small outdoor HDR), not RoomEnvironment. A strong warm sun with clear shadows, a dimmer fill from the sky, and a rim light. The sunset sky goes from deep orange at the horizon through pink to deep blue, with lit clouds.
5. **Sets:** at least 15 townsfolk on screen in outdoor wide shots, doing things (walking, chatting, carrying stuff, reacting), plus houses, shops, cars, lamps, trees, bins and benches. Nothing empty.
6. **Faces:** eyes big enough to read in a medium shot (about a quarter of the face's width). Keep blinking, eye direction and mouth shapes.
7. **The ending:** the twist must change things for the narrator too (a reversal, a reward, or a cost), and the last image must be a strong, clear picture that makes sense with the sound off. Then a 1.5-second card: "FOLLOW @coralcorpgames for more town stories", with no voiceover.
8. **Sound:**
   - Voice always on top.
   - Sound effects 6 to 10 dB under the voice, and only on real moments: about 8 to 12 per video, not one per line.
   - Limiter ceiling -1.5 dB. It should barely work: peaks pinned at the limiter more than 2% of the time is a failure.
   - Never drop to total silence. When the music cuts before the twist, keep a quiet room tone or wind under it and fade the music over 0.2 s.
   - CC0 or commercial-use sounds only, with a credits file.

## How to work: use subagents

If you can start subagents (separate agents with their own fresh context), use them as below. If you can't, do each role as a separate pass and pretend you've never seen the work before. The point: **the agent that made something never grades it.** A fresh reviewer, given only the output and a checklist, catches what the maker is blind to.

### Stage 1: Story (writer + two reviewers)

1. **Writer subagent:** writes 6 different "In this town" loglines (rule, narrator, villain, twist, one line each), following the story rules. Don't reuse these rules: smile = coin, shadow shows thoughts, lies change hair colour, words cost coins, soulmate timer, one wish a year, turn to stone if you stop, last one awake guards the town, float when happy, promise chains.
2. **Cold viewer subagent:** gets only the 6 loglines, nothing else. It scores each from 1 to 10 on:
   - Can I picture the rule from one image?
   - Would I keep watching after the first line?
   - Is the twist a surprise that still makes sense?
   - Is it funny or emotional?
   It explains each score and picks the best two.
3. **Writer:** turns the best two into full scripts (a table: line, narration, what's on screen, which earlier line sets up the twist).
4. **Script doctor subagent:** reads each script cold and marks:
   - every line with more than one idea;
   - every place where a sign or the narrator explains something instead of showing it;
   - the second where it would swipe away;
   - whether the narrator's ending pays off.
   The writer fixes it. Repeat up to 3 times.
5. **Send me both finished scripts and the cold viewer's scores.** Wait for my pick. Build nothing before that.

### Stage 2: Build (in parallel, after I approve)

- **Voice subagent:** ElevenLabs, timings, pauses, as in the earlier brief plus the new pause rule.
- **Set builder subagent:** builds each set with the population, lighting and sky rules above. For every set it renders one wide still and one medium still.
- **Character subagent:** the cast, outfits, faces, mouth shapes, gestures and walks. It renders a still of every character at medium distance.
- **Sound subagent:** finds and licenses the sound effects (CC0 or commercial use, credits file) and builds the effects track from the shot list's cues.

### Stage 3: Reviews (fresh subagents, before and after the full render)

- **Art director subagent:** gets the 8-frame test sheet, the set stills and the checklist below, never the code. It fails any frame that:
  - is an extreme close-up showing no town;
  - has a head or face cut off;
  - has an empty background;
  - has flat or muddy lighting;
  - doesn't show the rule clearly;
  - has text inside the edge zones;
  - has a blocked subject.
  It must name the frame and the fix. The builder fixes and re-renders the sheet. Repeat up to 3 times.
- **Sound QA subagent:** gets only the final audio and the measurements:
  - loudness (ebur128);
  - the share of time spent at the limiter ceiling;
  - any stretch of digital silence over 30 ms;
  - the voice-to-music and voice-to-effects levels.
  It fails anything outside the rules above.
- **Final viewer subagent:** gets only the 12-frame contact sheet of the final file and the script, with no code and no history. It answers:
  - Does every shot match its line?
  - Is the rule obvious in the first frame?
  - Does the last image land?
  - What's the weakest shot?
  Fix the weakest shot if it's clearly broken.

Only show me the video once every reviewer passes it. Send their short reports with it, and tell me plainly what nobody could check (for example, nobody could listen to the audio).

**Start with Stage 1.**
