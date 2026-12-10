# ability choreography

syncing vfx with animation, sound, camera and gameplay. code: [artifacts/ability-timeline.luau](artifacts/ability-timeline.luau).

the beats (anticipation, travel or build, impact, dissipation) and the beat sheet are in SKILL.md. this file hangs them on the animation, so the player always knows when the hit lands and when the danger is over.

## the animation drives the timeline

- the animation owns the timing. vfx, sound and hit frames hang off its markers (`AnimationTrack:GetMarkerReachedSignal`). a separate `task.wait` chain drifts from the animation the first time the frame rate dips.
- the beat sheet times become the marker positions in the clip. when a time changes, move the marker, and the effect follows.
- standard marker names across all abilities, agreed with `roblox-animation`: `Windup`, `Release`, `Hit`, `TrailOn`, `TrailOff`, `End`. one vocabulary means one timeline module plays every ability.
- every cue also has a fallback time. if the marker never fires (missing from the clip, animation not loaded, track not owned by the experience owner), the fallback fires it, so effects never stall. log the fallback, it means the clip is wrong.
- a cue fires once: whichever of marker or fallback comes first.
- the track stopping before `End` means cancelled: pending cues are dropped, streams are disabled, active layers fade out fast (0.1s), connections disconnected. the cancel variant is part of the ability and has its own line on the beat sheet.
- an effect with no animation (a trap, a pickup, a world event) runs the same timeline with no track, every cue on its fallback time.
- the timeline speeds up with the track. read `track.Speed` for fallback times, so attack-speed buffs keep vfx in sync.

## sync on the impact frame

on `Hit`, in the same frame:
- core flash and spark burst at the contact point
- impact sound (see `roblox-audio`)
- hitstop: the attack track and the impact emitters freeze together (`AdjustSpeed(0)` on the track, `TimeScale = 0` on the emitters), then resume. numbers in `roblox-polish` feel.md.
- hit flash on the victim (a Highlight) and the camera kick
- damage numbers in the ui

the contact point comes from the hit test (the raycast or overlap result), so sparks sit on the surface that was struck and fly along its normal. the victim's root position is a fallback only.

a whoosh sound starts 1 to 2 frames before the swing peak. a trail turns on at `TrailOn` and off at `TrailOff`, so it draws only inside the swing.

## camera

- camera feedback is sized to the hit. light hits get none or the discrete kick in `roblox-polish` feel.md, slams and explosions get trauma shake (`roblox-gameplay` camera.md and its camera-shake artifact).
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

who draws what, the event payload, late joiners and seeds are in SKILL.md (where effects run). for abilities, on top of those:
- telegraphs that warn of damage play for everyone, at full length, from the reliable event. the server waits out the telegraph before applying damage, so a late client still gets its warning.
- the server's damage time is the telegraph's start time plus its length, sent in the event. clients grow the fill toward that server time, so every viewer's fill touches the rim on the damage frame.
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
- the output shows no fallback warnings: every cue fired from its marker.
- play the ability at 0.5x and 2x track speed: every cue still lands on its pose.
- interrupt the ability at every beat (stun, death, respawn): nothing stays on.
- ten players casting at once: still readable, still within budget.
- friendly and enemy versions of the same ability are told apart by shape as well as color.
