# effects rubric

covers vfx, lighting and audio.

| metric | what it checks |
|---|---|
| readability | the effect tells the player what happened (hit, crit, heal, danger) |
| physical truth | light, smoke, fire and fog behave like the real thing or a deliberate style |
| exposure | nothing blown out to pure white or crushed to pure black unless intended |
| timing | effects and sounds line up with the animation and the action |
| mix | sounds balanced by SoundGroup, nothing too loud or missing |
| cost | particle counts, light counts and shadow casters within budget |

## common mistakes

- faking a physical effect (glowing cards as light rays) instead of building the real one
- light with no visible source
- vfx or tweens run on the server, so they stutter and cost network
- one sound stacking dozens of times
- the same sound with no variation on a frequent event
- effects tested once with :Emit() but never in a real playtest
