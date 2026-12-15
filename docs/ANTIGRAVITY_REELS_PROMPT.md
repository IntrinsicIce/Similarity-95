You're making a short vertical story video for my small Roblox game studio, Coral Corp (@coralcorpgames on TikTok, Instagram Reels, YouTube Shorts and Snapchat). You have no background on this, so everything you need is below. First you'll come up with a new story and send me the script. Build nothing until I approve it.

## 1. The format: "In this town..."

A viral short-video trend: an animated story told by a fast narrator, set in a town with one strange rule that applies to everyone. Stories we've already made (don't repeat these rules): every smile drops a coin from your pocket; your shadow does what you're really thinking; every lie changes your hair colour; every word costs a coin; everyone has a timer counting down to their soulmate; one wish a year; you turn to stone if you stop moving; the last one awake guards the town; you float when you're happy.

Story rules:

1. **The first line is "In this town, ..." and states the rule.** The very first frame (0.0 s) already shows the rule happening, so someone watching on mute gets it instantly.
2. **The rule applies to everyone** and is easy to show on screen.
3. **The narrator is the person worst at surviving the rule.**
4. **A new named cast each time:** for example a rich or corrupt mayor, a best friend, a mom, a reporter, townsfolk. Funny names.
5. **Clear stakes by about 10 seconds** (a ticking clock or a concrete consequence), so people don't swipe away mid-video.
6. **Escalation, then a showdown that uses the rule itself:** the hero wins through a loophole in the rule, not luck.
7. **A big plot twist at the end, set up earlier in the video,** ideally a double twist. Not just a joke.
8. **The video ends 0.4 seconds after the twist's last word,** on the strongest image. No spoken "follow for more" and no end card. Branding is a faint @coralcorpgames tag (about 40% opacity) in the top-left corner for the whole video.
9. **About 35 to 50 seconds,** one or more shots per narration line.
10. **Roblox-like look** (blocky characters, bright toy-like towns), but no Roblox logos, trademarks, avatars or assets, and nothing copied from another channel.

**Step 1: send me two or three story ideas,** each with the rule, the cast and the twist in two lines. Then, for the one I pick, send the full script as a table: line number, narration, what's on screen.

## 2. Voice

- ElevenLabs, voice "Adam" (voice id `pNInz6obpgDQGcFmaJgB`), model `eleven_multilingual_v2`, through the `/v1/text-to-speech/{voice_id}/with-timestamps` endpoint. Read the key from the `ELEVENLABS_API_KEY` environment variable and never write it into a file.
- One request per line. Pass `previous_text` and `next_text` (the lines around it) so the voice flows between lines.
- Settings: stability 0.55, similarity_boost 0.78, style 0.10, use_speaker_boost true. Use stability 0.40 for shouted, shocked or twist lines.
- Spell numbers out in the script ("ninety-five") so they're read naturally; captions show them as digits.
- Speed it up 1.35x with a slight pitch lift, the fast narrator sound of these videos. Probe the sample rate SR with ffprobe first, then:
  `asetrate=SR*1.07,aresample=48000,atempo=1.2617,highpass=f=85,acompressor=threshold=-16dB:ratio=3:attack=5:release=60`
- Divide every word timestamp by 1.35 so captions, cuts and mouth movements line up. Check the final voice length with ffprobe before rendering.
- Pauses between lines: 0.08 to 0.14 s normally, 0.04 to 0.08 s during the fast showdown, 0.35 to 0.55 s only right before the twist line.

## 3. Picture

Deterministic, frame by frame. No screen recording, no stock footage, no AI-generated images or video.

- **Renderer:** Three.js (WebGL) in headless Chrome via Puppeteer. Serve the page from a local http server so modules and textures load. Step a function `renderAt(t)` for every frame at 30 fps and pipe JPEG frames into FFmpeg. Render the 3D at 720x1280 (or 1080x1920 if the machine has a GPU).
- **Every frame must be a pure function of time.** Never add to last frame's value: one bug made heads tilt further every frame until characters tipped over. At the start of every shot, reset every character's full pose (position, rotation, arms, face, scale), or poses leak between shots.
- **Camera:** vertical FOV about 66 for 9:16. Keep the main characters and text between x 90 and 920 and y 260 and 1460 on the 1080x1920 frame; the apps' buttons cover the edges.
- **Look: shiny toy plastic, not flat WebGL.**
  - Rounded boxes (`RoundedBoxGeometry`, 2 segments) for characters, houses, cars and props.
  - `MeshStandardMaterial` with roughness about 0.36 and metalness about 0.02, and `scene.environment` from `PMREMGenerator` + `RoomEnvironment` for soft reflections.
  - Light rig: a warm sun (`DirectionalLight`, casts shadows); a `HemisphereLight` (sky #8ED6FF, ground #D4A97A, about 0.75); and a rim light behind the subject on every shot (no shadows; cool #D6F0FF by day, warm #FFB36B at sunset) so characters pop off the background.
  - A gradient sky dome with a few soft clouds, plus light fog.
  - ACES tone mapping, sRGB output.
- **Shadows:** every shadow is cast by the scene's light, never drawn by hand. Each shot, re-aim the sun's shadow camera at the shot's subject (half-size 6 for close-ups, 12 for two-shots, 28 for wide shots), with bias -0.0005 and normalBias 0.025, so shadows stay sharp and attached to feet. If the story needs a shadow to act differently from its owner, put an invisible copy of the character in the same spot that only casts the shadow. Surfaces that must show shadows need lit materials.
- **Lighting per act:** bright morning for the setup, cooler and more contrasty for the tension, golden sunset or a spotlight for the showdown and twist.
- **Busy, lived-in sets:** streets with houses, lawns, fences, trees, lamps, parked cars and lots of townsfolk; interiors with furniture and clutter. No empty backgrounds.
- **Characters:** blocky R6-style rigs (head, torso, two legs, arms pivoting at the shoulder) with sculpted hair from several extruded pieces and clothes drawn on canvas textures. They have to act:
  - **Faces:** a canvas texture redrawn each frame.
    - Blinks every few seconds (offset per character).
    - Pupils follow whoever they're looking at.
    - Moods: happy, smirk, worried, crying, shocked, determined.
    - Mouth shapes driven by the word timestamps while a character speaks: closed on m/b/p, round on o/u/w, wide open on a/i, wide on e/y, small otherwise.
  - **Squash and stretch:** a damped bounce on reactions (shock, jumps, a coin landing); overshoot easing (`easeOutBack`) on arm raises and head turns.
  - **Walks:** a small hip bounce and torso lean, so nobody slides.
- **Shots: vary the size, don't park in medium shots.**
  - Face close-up (about 3 units away, FOV about 38).
  - Low angle on the villain (camera low, tilted 6 to 8 degrees).
  - Prop close-up (a coin hitting the ground, clock hands).
  - Two-shot about 10 units away; closer than that, one character fills the frame and hides the background.
  - Wide shot for crowd reveals.
  - Quick zoom-ins on shocks and twists, and a short damped camera shake on impacts.
  - Cut on specific words when it lands harder.
  - Watch for lamp posts, flags or other heads blocking the subject. Add an automatic check: cast rays from the camera to each featured character's head on sampled frames and flag anything in the way.
- **Rule visuals in the world:** floating counters, timers or numbers over heads, coin bursts, sparkles, smoke puffs and sweat drops, so the rule is visible without sound.

## 4. Captions and finishing (at full 1080x1920)

Render captions and 2D overlays on a separate transparent 1080x1920 layer, not on the 720p 3D frame, so the text stays sharp.

- **Captions:** one word at a time, timed to the voice.
  - Bold font (Arial Black or Montserrat 900), about 90 px at 1080 width.
  - White with a thick black outline and a soft shadow; key words in accent colours (cyan #4DF8FF, coral #FF5472, gold #FFD866, pink #FF7AC0, green #6DEE7E).
  - A small pop as each word appears, centred around y 1490 at 1080x1920 (just above the apps' caption area).
- **Final FFmpeg pass:** upscale the 3D with Lanczos, grade it (`eq=contrast=1.06:saturation=1.16:brightness=0.01`, `vignette=PI/7`, `unsharp=3:3:0.35`), then overlay the caption layer.
- **Encoding:** libx264, CRF 18, yuv420p, 30 fps, `+faststart`; AAC 192k, 48 kHz stereo.

## 5. Sound

- **Real sound effects** (coin clinks, whooshes, pops, crowd gasps, footsteps, clock ticks, a sub drop, a record scratch), only from free-to-use sources whose licence allows commercial use (for example CC0 sounds). Note each source and licence in a credits file. Never use Roblox's audio library (it's only licensed for use inside Roblox games), and never download music or sounds from YouTube or streaming sites.
- Trigger each sound from the same timeline as the picture. Vary each by ±5% pitch so repeats don't sound robotic.
- **Music:** my track `assets/numbers_temporex.mp3` ("Numbers" by TEMPOREX). If it's missing, stop and ask me. Loop it, high-pass at 40 Hz, set its volume around 0.22, and duck it under the voice with a sidechain compressor.
- **Before the twist:** mute the music completely from 0.15 s before the twist line (30 ms fades to avoid clicks), and bring it back or hit a short sting on the first word of the payoff.
- **Loudness:** -14 LUFS, true peak no higher than -1.5 dB.
- **Two files every time:**
  - `<name>_with_music.mp4`;
  - `<name>_voice_only.mp4` (voice and sound effects, no music), so I can add a trending sound in the app instead.

## 6. Checks before you show me anything

1. Render a test sheet of 8 key frames covering every scene and look at it yourself: framing, lighting, faces readable, nothing blocking the subject, captions clear of the edges. Fix problems and check again before the full render.
2. Verify both final files with ffprobe: 1080x1920, 30 fps, yuv420p, AAC 48 kHz stereo, video and audio lengths within 0.05 s of each other.
3. Measure loudness with ffmpeg's ebur128 filter and confirm the voice is clearly above the music.
4. Pull 12 frames from the final file into a contact sheet and check them by eye.
5. Tell me plainly anything you couldn't check (for example, you can't listen to the audio).

## Don'ts

- Don't design a logo, profile picture or banner; I make those myself.
- Don't post anything anywhere.
- Don't use Roblox trademarks or anyone else's characters.
- Don't fake shadows.
- Don't build before I approve the script.

Start with step 1: send me two or three new "In this town" ideas.
