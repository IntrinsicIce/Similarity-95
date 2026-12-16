Follow-up on "Don't Blink". The graphics are a big step up: keep the sets, characters, lighting, captions and mix exactly as they are. Only the story needs fixing. Make the changes below and **keep token use low**: this is a patch, not a rebuild.

## The four fixes

1. **The rule contradicts the ending.** The video says eye contact swaps you "with animals", but the narrator swaps with the mayor, who's a human. New rule: eye contact swaps your body with whoever you look at.
2. **The twist isn't set up.** The mayor's robbery only appears in the second-to-last line. Show him sneaking gold early on.
3. **The swap is hard to read.** Show his shades flying off, then a bright burst of light between their eyes, then the cut.
4. **The first frame doesn't show the rule.** Open on a swap mid-flash, then show the result.

## The new script

Lines marked **NEW** or **CHANGED** need new voice and new shots. Lines marked **SAME** keep their existing voice clip; only their timing moves.

| # | Status | Narration | On screen |
|---|---|---|---|
| 1 | CHANGED | In this town, if you lock eyes with anyone, you swap bodies. | Frame 0: a man and a dog lock eyes, with a flash of light between them. Cut: the dog now walks on two legs looking smug, and the man sniffs a lamp post. |
| 2 | CHANGED | I'm Squints. I lost a staring contest with a pigeon. | Squints in the pigeon body on a bench; a smug pigeon-man walks off with his hat. |
| 3 | SAME | Mayor Blackout rules safely behind giant blackout shades. | (existing shot) |
| 4 | NEW | Every night, he sneaks the town's gold into his office. | Dusk: the mayor tiptoes up the town hall steps with two gold sacks; pigeon Squints watches from the window ledge. |
| 5 | CHANGED | Then he spotted me watching, and started caging every bird in town. | The mayor glares at the ledge, then the existing cage-cart shot. |
| 6 | SAME | He spotted me and charged with a net. | (existing shot) Cut this line if it repeats line 5 too closely. |
| 7 | SAME | He chased me into the alley behind Town Hall. | (existing shot) |
| 8 | CHANGED | His net swung wide and knocked his shades clean off. | The shades spin through the air in slow motion. |
| 9 | CHANGED | I landed on his nose and stared straight into his eyes. | Close-up: the pigeon on the mayor's nose, eye to eye. |
| 10 | CHANGED | Flash. I was the mayor. | A burst of light between their eyes, then the mayor's body stands straight and checks its hands. |
| 11 | SAME | Human again, I strutted back into the square. | (existing shot) |
| 12 | CHANGED | The whole town was waiting outside his office, staring at the stolen gold. | The town hall doors open: sacks of gold spill out and the crowd turns. |
| 13 | SAME | Every angry villager swarmed straight at me. | (existing shot) |
| 14 | SAME | Now I'm locked up for Blackout's crimes. | (existing stocks shot) |
| 15 | NEW | And somewhere up there, a pigeon is wearing sunglasses. | Last image: on the town hall roof, a pigeon in tiny black shades flies off with a gold coin. Hold 0.5 s, then the end card. |

Keep the "Squints" name and the crowd in sunglasses: both work.

Make the end card more than a text box: put the last frame behind it, darkened, and keep the same three lines.

## Keeping the cost down

- **Reuse everything:** sets, characters, materials, lighting, captions, mix settings and the existing code. Don't re-read or rewrite files you're not changing.
- **Voice:** call ElevenLabs only for the NEW and CHANGED lines (8 lines). Reuse the existing clips for the SAME lines and just re-time them.
- **New shots:** add only the shots the table asks for (the opening swap, the window ledge, the shades flying off, the nose stare, the flash, the gold spilling out, the rooftop pigeon) by copying the nearest existing shot and changing it.
- **Rendering:** test new shots at low resolution (360x640, one still each) before the full render. Do one full render at the end, not several.
- **No subagents to build anything.** Use exactly two fresh reviewers, one round each:
  1. **Before building:** a script reviewer gets only the new script table and checks that the rule never contradicts itself, the twist is set up, and every line has one idea. Fix what it flags, then build.
  2. **After the full render:** a final reviewer gets only a 12-frame contact sheet and the script. Fix only clearly broken shots.
- **Keep messages to me short:** the finished video, both reviewers' one-paragraph reports, and anything you couldn't check. No long logs.
