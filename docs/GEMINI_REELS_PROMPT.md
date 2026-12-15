I run a small Roblox game studio called Coral Corp (@coralcorpgames on TikTok, Instagram, YouTube Shorts and Snapchat). To grow the accounts I post short vertical story videos in the viral "In this town..." format. I'll explain the format, how we make them now and what I've learned, then I want your honest advice on how to make them better, especially the graphics.

## The format

Each video is a short animated story told by a narrator, set in a town with one strange rule that applies to everyone. Examples we've made:

- "In this town, every time you smile, a coin falls out of your pocket." Nobody smiles; the grumpy mayor hasn't smiled in 30 years, so he's the richest man in town.
- "In this town, your shadow does what you're actually thinking." The mayor only ever appears at noon, when shadows are smallest. Two kids turn every clock back six hours so his speech happens at sunset, and his huge shadow shows the crowd he's been stealing.
- "In this town, every lie changes your hair colour", "every word you say costs one coin", "everyone has a timer counting down to meeting their soulmate".

What makes a story work (from studying the trend and from feedback):

1. **The rule applies to everyone** and is easy to picture on screen within the first 2 seconds. The first line is always "In this town, ..." and is the hook.
2. **The narrator is the person worst at surviving the rule** (the one who smiles at everything, the shortest kid, the kid whose number is always 0).
3. **A named cast, new for every video:** a rich or corrupt mayor, a best friend, a mom, a reporter, townsfolk. Funny names (Mayor Goldbag, Mayor McGrin).
4. **Escalation, then a showdown that uses the rule itself** (the hero beats the mayor through a loophole in the rule, not by luck).
5. **A big plot twist at the end, set up earlier in the video**, ideally a double twist (he wins, then loses it all to his mom, then we learn she was saving it for him all along). Not just a gag.
6. One shot per narration line, fast cuts, 35 to 55 seconds long.
7. Ends with "Follow for more" over an end card: "FOLLOW @coralcorpgames · MORE 'IN THIS TOWN' STORIES". I make my own logo, profile picture and banner, so never design those.
8. The style is Roblox-like (blocky characters, bright toy-like towns) but must never use Roblox logos, trademarks or real avatars.

## How we make them now

Everything is made in code, with no stock footage or AI-generated video:

- **Script:** one line per beat, each with the pause after it. I approve every script before anything is built.
- **Voice:** ElevenLabs, the "Adam" voice (eleven_multilingual_v2; stability 0.55, similarity 0.78, style 0.10, speaker boost on), one request per line with word timestamps. Then sped up to 1.35x with a slight pitch lift (+1.17 semitones), which is the fast, punchy narrator sound these videos use. Word timings are divided by 1.35 so captions and cuts line up.
- **Picture:** Three.js (WebGL) rendered frame by frame in headless Chrome (software rendering, no GPU), at 720x1280 and 30 fps, upscaled to 1080x1920 and encoded as H.264 (CRF 18). ACES tone mapping, soft shadow maps, fog, a hemisphere light plus a sun. Every set is built from code: a suburban street with 18 houses, lawns, fences, trees, lamps, parked cars, a town hall and about 24 townsfolk; a kitchen; a school playground; a town fair with a stage, tent and Ferris wheel. Characters are blocky R6-style rigs (torso, two legs, arms that pivot at the shoulder, a head group) with sculpted extruded hair, clothing drawn on canvas textures (plaid, overalls, hoodies, suits), and faces drawn as 2D decals with moods (happy, smirk, worried, crying, shocked, determined). Animation is hand-keyed in code: walk cycles, arm poses, a small idle sway, camera moves between two points with easing.
- **Captions:** one word at a time, burned in, bold (Arial Black / Montserrat 900, 62 px on the 720x1280 frame) in white with a thick black outline, with key words in accent colours (cyan, coral, gold, pink, green), a small pop on each word, positioned in the lower middle above the apps' own buttons and caption text.
- **Sound:** sound effects synthesized in Python (thumps, chimes, whooshes, crowd gasps, coin rains) placed on the same timeline as the picture. Background music is a licensed track, ducked under the voice with a sidechain compressor. Two exports every time: one with music, and one voice and effects only (so I can add a trending sound in the app instead).
- **Loudness:** -14 LUFS, true peak about -2 dB.
- **Checks before I see it:** a test sheet of 8 key frames, stills of tricky shots, then a contact sheet of 12 frames from the final file, all looked at by eye.

## Mistakes we already made (avoid these)

- **Heads drifting sideways:** the idle head sway was added on top of the previous frame's tilt, so characters slowly tipped over. Any per-frame wobble must replace last frame's value, not add to it.
- **Fake shadows:** at one point shadows were flat black shapes drawn by hand, and they didn't match the light. The owner noticed straight away. Every shadow must be cast by the scene's light. When the story needs a shadow to do something different from its owner, an invisible copy of the character stands in the same spot and casts it.
- **Poses leaking between shots:** a character laid flat in one shot stayed flat in the next. Reset every character's full pose at the start of each shot.
- **Framing:** in a tall 9:16 frame, a two-person shot needs the camera about 10 units away; closer than that, one character fills the frame and hides the populated background. Watch for foreground objects (lamp posts, bunting, other characters' heads) blocking the subject.
- **Surfaces that must show shadows** need lit materials; unlit (basic) materials never show them.

## What I want from you

1. **Graphics.** How can these look much better while staying original and Roblox-like? Be concrete. For example:
   - Better lighting in Three.js (post-processing such as bloom, ambient occlusion, colour grading, depth of field, motion blur), and whether it's worth it with software rendering.
   - Better characters and animation: proper skinned rigs, motion-capture style animation, squash and stretch, facial animation, lip sync.
   - A different tool entirely: Blender (Eevee or Cycles, scripted with Python), Unreal or Unity, or recording real footage in Roblox Studio with our own characters and builds. What are the trade-offs in look, speed and effort, given that everything should be automated and repeatable?
   - What the most successful "In this town" channels do visually that we don't.
2. **Story and editing.** Anything that would improve the hook, the retention through the middle, or the twist: pacing, cut length, zooms, captions, sound design, music choice, video length.
3. **Growth.** How to turn these videos into followers and players for our Roblox games without spoiling the stories.

Please give a ranked list (biggest improvement for the least effort first), with a rough effort estimate for each and the reasoning. If something we do is already fine, say so. Then pick the top three changes and explain exactly how you'd make each one.
