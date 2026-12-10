---
name: roblox-animation
description: Roblox character and object animation that reads at gameplay distance and layers cleanly. Use when posing, timing, keyframing, generating, scripting, layering, blending, looping or reviewing animations for Roblox rigs (weapon, combat, movement, companion, npc, procedural), when a clip has to be previewed or published, or when motion looks stiff, floaty or robotic, slides its feet, pops on loop, or never plays.
---

# roblox-animation

an animation is a few strong poses and the timing between them. it is judged at gameplay distance, layered with everything else that plays. engine rules (Animator, priorities, weights, ownership, markers) are in `roblox-engine`. vfx and sound hang off animation markers, see `roblox-vfx` choreography.md.

- [authoring.md](authoring.md): read when a clip has to be made, changed, previewed, captured or published. the routes (script-built KeyframeSequence, `generate_animation`, blender, the Animation Editor), clip structure, the edit-mode preview, the frame strip, publishing and ownership.

## order of work

a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md): key poses, timing, weight, arcs. study a reference video frame by frame for the key poses.

1. key poses, blocked with Constant easing so each is held and nothing blends. done when every key pose reads as the action in a still shot from the gameplay camera, and its silhouette reads in flat black.
2. timing: the seconds between the poses, still blocked. done when the clip, played at speed, has the beats in the table below and the hit or release lands on the frame the mechanic needs.
3. in-betweens and easing between the key poses. done when the moving parts travel on arcs and nothing pops between two keys.
4. secondary and tertiary motion, then layering with the animations that play at the same time. done per the done section.

the order is the point: in-betweens polished before the key poses and timing are right are thrown away.

## poses

- line of action: one curve runs through the whole body in a key pose (a C or an S from the foot through the spine to the head or hand). a pose with a straight vertical spine reads as standing still, whatever the arms do.
- silhouette: the acting limb is clear of the body in outline. a sword arm in front of the torso vanishes at gameplay distance, so swing it out to the side of the outline.
- weight: the hips are over the supporting foot, or the character is falling on purpose. a wind-up shifts the hips back, the strike drives them forward.
- asymmetry: the two arms, the two legs and the two shoulders do different things. mirrored halves read as a mannequin.
- push the pose past what feels right. at gameplay distance and camera height a subtle pose is no pose: rotate the torso 25 to 40 degrees on a wind-up, not 10.
- contact poses are exact: the foot flat on the ground on the contact frame, the hand on the grip, the weapon tip on the hitbox arc (`roblox-gameplay` telegraphs and hit tests share one geometry).

## timing

starting numbers at 60 fps. tune in a playtest, and keep them in the action's config so the mechanic and the clip read one value.

| beat | player action | enemy action |
|---|---|---|
| anticipation | 2 to 8 frames (0.03 to 0.13 s). longer feels laggy | 0.4 to 0.8 s, 1 to 1.5 s for big attacks. it is the telegraph |
| action | 2 to 4 frames. the fewest frames in the clip | 3 to 6 frames |
| contact | the key pose, held for the hitstop (`roblox-polish` feel.md) | the same |
| recovery | 10 to 25 frames, easing out, cancellable into movement after the first third | longer than the player's: it is the punish window |
| blend in and out | 0.05 to 0.1 s for attacks, 0.15 to 0.25 s for locomotion and idles (`Play` and `Stop` fade times) | the same |

- slow in, fast through, slow out: frames bunch up at the wind-up and the settle, and the strike itself has almost none.
- offset the parts. hips lead, then chest, then shoulder, then hand, then the weapon tip, each 1 to 3 frames after the last. every joint keyed on the same frames is the robotic look.
- follow-through overshoots, then settles: the arm passes its end pose by a few degrees and comes back over 4 to 8 frames. the same for cloth, hair, tails and straps, later and looser.
- moving parts travel on arcs. check the hand or weapon tip across the frame strip: a straight line between two keys needs a third key that bows it out.
- heavy things start late and stop late. a hammer needs more anticipation and more recovery than a dagger, with the same fast middle.
- a hold is never frozen. a held pose drifts a degree or two (a moving hold), or it reads as a paused game.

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
- level of development locks facts: key poses and timing are locked before in-betweens, and marker times are locked before vfx and sound are hung on them.

## loops

- the last keyframe repeats the first pose exactly. the engine does not blend the end of a loop back to its start.
- no pause at the seam: the easing into the last keyframe matches the easing out of the first, so speed carries across.
- feet stay planted. a walk or run cycle covers `speed x clip length` studs per loop, and during each contact the planted foot holds its place on the ground. check from the side in a playtest: a foot that slides means the clip's stride and the move speed disagree, so change the playback rate or the stride.
- an idle loops over 2 to 4 seconds with breathing in the chest and shoulders. shorter reads as a twitch.
- loops in one set share a length or a simple ratio, so blending walk into run keeps the feet in step.

## layering and reuse

- a keyframe row only drives the joints it has keys for. joints without keys stay free for other animations. so a run can animate only the legs, leaving the upper body free for aiming or reloading.
- rows that key joints which should stay free lock those limbs. remove them, and prove it: play the clip over a full-body idle and the free joints still move.
- priority decides who wins a joint: Core, Idle, Movement, Action, Action2, Action3, Action4, low to high. default roblox character animations play at Core. locomotion goes on Movement, upper-body layers on Action, one-shot actions above the layer they interrupt.
- blend tracks with weights to make new procedural motion: aim + lean left + run becomes an upright slight lean while aiming. game design can add rules on top (more scope shake while running, or slowing the character to a jog to steady the aim).
- reuse where the motion is truly shared. most animations are specific to their rig and action.

## combat animation

- hitstop: freeze the attack track with `AdjustSpeed(0)` for the hitstop time, then resume only if the same track is still playing. procedural poses freeze the same way.
- every action slot always plays something: a procedural pose per slot until an authored clip replaces it through a config map.
- other clients draw a player's swing from a broadcast "started" event, and enemy windups from the telegraph event, so everyone sees the same timing.

## companions and procedural motion

- procedural offsets (aim, lean, recoil, look-at) are multiplied onto the joint's `Transform` after the Animator writes it: `joint.Transform = offset * joint.Transform`, in a `RunService:BindToSimulation` callback when `Workspace.UseFixedSimulation` is on, otherwise on `PreSimulation`. skip the frame when `Animator.EvaluationThrottled` is true, or the offset stacks and the pose drifts. keep the offset in a variable; C0, C1 and attachment CFrames stay untouched.
- `Transform` does not replicate. replicate the intent (an aim angle, a look target) and let each client build the pose.
- a limb that must reach a point in the world (a hand on a grip or a wheel, feet on a slope, a head tracking a target) is an IKControl under the Humanoid or AnimationController: `ChainRoot`, `EndEffector`, `Target`, `Type` (Transform, Position, Rotation, LookAt), blended with `Weight` and eased with `SmoothTime`.
- a companion that escorts the player runs Idle, Follow and Cheer states. it holds one side of the player and sidesteps obstacles. it reads a published position feed (the player or the tracked entity), so gameplay code knows nothing about it.
- cheer only on a server-confirmed event, and only inside that event's window. idle companions play an occasional fidget (every 6 to 12 s, randomised) over the base idle.
- traversal (vaults, jumps across gaps, launches) is data: ease and hold phases between named points, each a fraction of the total duration. the clip changes per outcome tier, and effects are keyed to phase events, not to times.
- run playback rate follows speed but saturates (about 0.8 to 1.6), so the gait never blurs at high speed. lean into steering (about 22 degrees at full turn).
- movement drivers step before the animation state machines that read their speed, in one ordered step. the other order lags a frame.
- one small motion driver per mode behind a common step interface, never one giant driver with dozens of options (`roblox-scripting`).

## done

done = every item below, each with its evidence:
- a frame strip of every key pose plus one in-between per pair, from two angles (front three-quarter and side), at the gameplay camera distance.
- the clip played alone and layered with what else runs at the same time (walk + aim, idle + reload), with priority and weights checked and the free joints seen moving.
- timing against the mechanic: the `Hit` or `Release` marker time equals the hit frame or release time in the action's config.
- loops: first and last frame identical, no pause at the seam, the planted foot still during contact from the side.
- the motion check: with the camera frozen, first and mid frames differ wherever things should move.
- interrupted mid-clip (cancel, respawn, a higher-priority action): no limb left stuck, no track left playing.
- the clip's source saved, and its status said plainly: previewed with a temporary id, or published under the experience owner and played with that id ([authoring.md](authoring.md)).

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/animation-player.luau](artifacts/animation-player.luau): load once per Animator, play by name, weights and markers
- [artifacts/keyframe-builder.luau](artifacts/keyframe-builder.luau): edit-mode builder: a KeyframeSequence from a table of key poses, free joints left free, markers, and a hold-at-time preview for frame strips
