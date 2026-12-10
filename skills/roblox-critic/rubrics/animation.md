# animation rubric

| metric | what it checks |
|---|---|
| key poses | each key pose reads clearly on its own |
| timing and spacing | weight, anticipation, follow-through, easing |
| secondary motion | overlap, head, cloth, breathing, weight shift |
| layering | priorities and weights right, free joints left free, blends with other tracks |
| looping and transitions | seamless loops, clean blends in and out |
| gameplay fit | readable at gameplay distance, timing matches the mechanic (hit frames, reload time) |
| motion check | first and last frames differ wherever things should move |

## common mistakes

- polishing in-betweens before the key poses are right
- keyframe rows on joints that should stay free, locking those limbs
- wrong priority, so the animation is overridden or overrides too much
- animations not owned by the experience owner, so they never play
- reloading the animation every time instead of reusing the track
- run playback rate scaled with speed without a cap, so the gait blurs at high speed
- an animation state machine that reads speed before the movement driver steps, one frame behind
- a companion that cheers on a client guess instead of a server-confirmed event, or keeps cheering after its window
