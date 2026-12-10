# effects rubric

covers vfx, lighting and audio. how effects are built is in `roblox-vfx`.

| metric | what it checks |
|---|---|
| readability | the effect says what happened (hit, crit, heal, danger), where it started, when it lands and when it is over |
| fair warning | enemy telegraphs come before damage, last long enough, and show exactly the hitbox |
| timing and sync | anticipation short, impact on one frame with its flash, sound and damage, dissipation long and quiet |
| shape and color | one main shape that reads in grayscale and at a distance, the game's color language, shape backs up color |
| layering | each layer earns its place (layer-toggle strip), no noise hiding the hit frame |
| physical truth | light, smoke, fire and fog behave like the real thing or a deliberate style |
| exposure | nothing blown out to pure white or crushed to pure black unless intended, reads on bright and dark backgrounds |
| mix | sounds balanced by SoundGroup, nothing too loud or missing |
| cleanup | spam and interrupt tests leave nothing behind |
| cost | live particles, lights, beams and shadow casters within budget, still reads at the lowest graphics level |

## common mistakes

- particles added before the beat sheet, so the effect is pretty but says nothing
- enemy attacks with no telegraph, or a telegraph bigger or smaller than the hitbox
- the hit frame buried under smoke, glow and shake
- glow-only (additive) effects that vanish over bright sky, snow or sand
- every hit shakes the camera
- vfx timed with `task.wait` chains instead of animation markers, drifting from the swing
- burst emitters left Enabled, or Transparency sequences that do not end at 1, so particles pop out
- effects destroyed before their particles finish, cutting them off mid-life
- trails reused without `:Clear()`, drawing a line across the map
- temporary Terrain attachments, connections or sounds left behind after the effect
- vfx or tweens run on the server, so they stutter and cost network
- the caster's effect drawn twice (local plus server broadcast)
- huge transparent sprites near the camera eating the frame rate
- a dozen high-rate emitters where one better texture would do
- color as the only difference between friendly and enemy effects
- reviewed only from the caster's camera, never from the victim or a third player
- faking a physical effect (glowing cards as light rays) instead of building the real one
- light with no visible source
- one sound stacking dozens of times
- the same sound with no variation on a frequent event
- effects tested once with :Emit() but never in a real playtest
- a hand-rolled emission pump calling `:Emit` every Heartbeat instead of Enabled and Rate
- every action x family combination hand-written as its own timeline with hard-coded asset ids
- camera writers at uncoordinated render priorities, or camera-attached effects bound before the camera so they lag a frame
- one system switching off speed lines or FOV another system still wants
- an effect stopped early that pops out because nothing fades its Transparency sequences
- a chance-based drop that plays an effect on a miss
- one shared button Sound cut off by rapid clicks
- volume fades run in a RenderStepped loop, or mute done by setting a sound's Volume to 0
