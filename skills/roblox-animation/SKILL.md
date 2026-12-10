---
name: roblox-animation
description: Create and judge Roblox character and object animations. Use when keyframing, layering, blending or reviewing animations for Roblox rigs, including weapon, movement, companion and npc animations.
---

# roblox-animation

engine rules (Animator, priorities, weights, ownership, markers) are in `roblox-engine`. vfx and sound hang off animation markers, see `roblox-vfx` choreography.md.

## order of work

a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md): key poses, timing, weight, arcs. study a reference video frame by frame for the key poses.

1. key poses that read clearly on their own. get the movement right here first.
2. in-betweens and easing between the key poses.
3. secondary and tertiary motion, then layering with the animations that play at the same time.

polishing in-betweens before the key poses are right wastes the work.

## principles

- depth layers: primary motion (body and limbs doing the action), secondary motion (head, spine follow-through, weight shift), tertiary motion (cloth, hair, accessories, straps). build in that order.
- one focal point: every action has one clear key pose that sells it (the top of the swing, the recoil peak), held long enough to read at gameplay distance.
- leading lines: anticipation leads into every big action (wind-up before a swing, crouch before a jump). follow-through leads out of it.
- rhythm: animations in one set share cadence (all reloads feel related, all walk cycles share timing).
- every light has a source: every motion has a cause (impact, weight, intent).
- warm against cool: a fast strike after a slow wind-up reads stronger than even speed.
- landmark ring: a main action brings its transitions in and out, its idle variant, its cancel, and marker events for sounds and vfx. use the shared marker names `Windup`, `Release`, `Hit`, `TrailOn`, `TrailOff`, `End`, so one timeline module plays every ability.
- edges hold detail: blends between clips, interruptions mid-animation, playing while walking, jumping or falling, respawn mid-animation.
- clusters of mixed size: big body motion paired with small motions (finger curl, head tilt, a breath). all big or all small looks robotic.
- nature rules: procedural layers follow rules (look at the target, lean from velocity, ik feet on slopes, weapon sway from movement).

## layering and reuse

- a keyframe row only drives the joints it has keys for. joints without keys stay free for other animations. so a run can animate only the legs, leaving the upper body free for aiming or reloading.
- rows that key joints which should stay free lock those limbs. remove them.
- blend tracks with weights to make new procedural motion: aim + lean left + run becomes an upright slight lean while aiming. game design can add rules on top (more scope shake while running, or slowing the character to a jog to steady the aim).
- reuse where the motion is truly shared. most animations are specific to their rig and action.

## combat animation

- hitstop: freeze the attack track with `AdjustSpeed(0)` for the hitstop time, then resume only if the same track is still playing. procedural poses freeze the same way.
- every action slot always plays something: a procedural pose per slot until an authored clip replaces it through a config map.
- other clients draw a player's swing from a broadcast "started" event, and enemy windups from the telegraph event, so everyone sees the same timing.

## companions and procedural motion

- a companion that escorts the player runs Idle, Follow and Cheer states. it holds one side of the player and sidesteps obstacles. it reads a published position feed (the player or the tracked entity), so gameplay code knows nothing about it.
- cheer only on a server-confirmed event, and only inside that event's window. idle companions play an occasional fidget (every 6 to 12 s, randomised) over the base idle.
- traversal (vaults, jumps across gaps, launches) is data: ease and hold phases between named points, each a fraction of the total duration. the clip changes per outcome tier, and effects are keyed to phase events, not to times.
- run playback rate follows speed but saturates (about 0.8 to 1.6), so the gait never blurs at high speed. lean into steering (about 22 degrees at full turn).
- movement drivers step before the animation state machines that read their speed, in one ordered step. the other order lags a frame.
- one small motion driver per mode behind a common step interface, never one giant driver with dozens of options (`roblox-scripting`).

## done

done = a frame strip of every keyframe plus mid-tweens, from at least two angles, played alone and layered with what else runs at the same time (walk + aim, idle + reload), with priority and weights checked. freeze the camera and compare first and last frames to confirm what should move does move.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/animation-player.luau](artifacts/animation-player.luau): load once per Animator, play by name, weights and markers
