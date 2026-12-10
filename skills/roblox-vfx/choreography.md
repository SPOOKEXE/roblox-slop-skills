# ability choreography

syncing vfx with animation, sound, camera and gameplay. code: [artifacts/ability-timeline.luau](artifacts/ability-timeline.luau).

## beat order

1. anticipation: warning, charge, target mark, aim line.
2. travel or build: projectile, wave, beam, trail.
3. impact: flash, sparks, shake, sound, damage frame.
4. resolution: knockback, lingering field, smoke, fade, cleanup.

the gameplay read comes first. the player always knows when the hit lands and when the danger is over.

## the animation drives the timeline

- the animation owns the timing. vfx, sound and hit frames hang off its markers (`AnimationTrack:GetMarkerReachedSignal`), never off separate `task.wait` chains that drift from the animation.
- standard marker names across all abilities, agreed with `roblox-animation`: `Windup`, `Release`, `Hit`, `TrailOn`, `TrailOff`, `End`. one vocabulary means one timeline module plays every ability.
- every cue also has a fallback time. if the marker never fires (missing from the clip, animation not loaded, track not owned by the experience owner), the fallback fires it, so effects never stall. log the fallback, it means the clip is wrong.
- a cue fires once: whichever of marker or fallback comes first.
- the track stopping before `End` means cancelled: pending cues are dropped, streams are disabled, active layers fade out fast (0.1s), connections disconnected. the cancel variant is part of the ability, not an afterthought.
- the timeline speeds up with the track. read `track.Speed` for fallback times, so attack-speed buffs keep vfx in sync.

## sync on the impact frame

on `Hit`, in the same frame:
- core flash and spark burst at the contact point
- impact sound (see `roblox-audio`)
- hitstop: the attack track and the impact emitters freeze together (`AdjustSpeed(0)` on the track, `TimeScale = 0` on the emitters), then resume. numbers in `roblox-polish`.
- hit flash on the victim (a Highlight) and the camera kick
- damage numbers in the ui

a whoosh sound starts 1 to 2 frames before the swing peak. a trail turns on at `TrailOn` and off at `TrailOff`, never left on outside the swing.

## camera

- not every hit shakes. light hits get none or the discrete kick in `roblox-polish`, slams and explosions get trauma shake (`roblox-gameplay` camera.md and its camera-shake artifact).
- shake only for the caster and players near the impact, scaled down with distance. each client shakes itself from the event.
- fov punch and shake respect the reduced motion setting (`GuiService.ReducedMotionEnabled`) and the game's own shake option.
- an fov punch is one factor in the composed FOV, never a write that another system reads back. camera-attached effects (speed lines, screen-space particles) go in the render-step order table and bind after the last camera writer, or they lag a frame. both rules in `roblox-gameplay` camera.md.

## speed and movement

speed reads from several small cues together, none of them alone:
- lean the body into steering (about 22 deg at full turn) and ease back when straight.
- an aura or trail that grows with speed, plus speed lines ([beams-trails.md](beams-trails.md)).
- a FOV punch on boosts, as a factor of the composed FOV.
- animation play rate rises with speed but saturates toward a cap, so the gait never blurs into noise.

## multiplayer

- the caster plays the full sequence locally on input. the server validates and broadcasts, other clients play it from the broadcast. the caster ignores their own broadcast.
- other clients start late. they skip to the beat matching `workspace:GetServerTimeNow() - startTime` and never replay a telegraph that already ended.
- telegraphs that warn of damage play for everyone, at full length, from the reliable event. the server waits out the telegraph before applying damage, so a late client still gets its warning.
- seeded randomness (`Random.new(seed)`) makes the bolt, shard spread and debris the same for every viewer.
- check from three views: caster, victim, a third player. effects that only look right from the caster's camera fail.

## occurrence patterns

where an ability's effect starts:
- weapon or hand attachment: slashes, muzzle flashes, casts.
- around the player: auras, shields, ground stomps.
- mouse world hit: area attacks, targeted strikes. telegraph at the hit point first.
- from the sky or the ground: meteors, pillars, eruptions. a ground mark warns before anything falls.
- from the target: debuffs, hit reactions.
- along a direction: waves, dashes, beams.

## worked examples

- ice shards: frost motes converge on the hand (charge) -> 6 shards spawn in a ring, each faces its flight with `CFrame.lookAt`, trails on -> shatter on hit with a snow burst and a small flash -> mist fades over 1s.
- big wave: water ring at the caster's feet -> a translucent mesh moves forward with spray emitters riding on it -> bursts into mist at max range, which is the hitbox's end.
- lift and slam: vertical beam at the mouse hit with a ground ring telegraph -> enemies lift with orbiting rocks on a spiral -> slam down with a shockwave ring, dust and a camera kick.
- chain lightning: hand spark -> beams hop target to target through jittered points, 0.05 to 0.1s per hop, sparks at each node -> final burst and a 0.1s light flash.

## checks

- step through frames with emitter `TimeScale` at 0.1 and the track speed at 0.1. flash, sound and damage land on the same frame.
- interrupt the ability at every beat (stun, death, respawn): nothing stays on.
- ten players casting at once: still readable, still within budget.
- friendly and enemy versions of the same ability are told apart by shape as well as color.
