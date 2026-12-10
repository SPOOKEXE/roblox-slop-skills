# authoring: making, previewing, capturing and publishing a clip

read when a clip has to be made, changed, previewed in studio, captured as evidence, or published so a live game can play it. what makes the motion good is in SKILL.md; this file is how the clip gets from an idea to an asset id.

## pick the route

| route | use it for | limits |
|---|---|---|
| build the KeyframeSequence by script ([artifacts/keyframe-builder.luau](artifacts/keyframe-builder.luau)) | anything the agent authors itself: attacks, reloads, gestures, object animations, partial-body layers. exact control of every key pose, time and marker | the agent poses by numbers, so every key pose is checked in a shot |
| the studio mcp `generate_animation` (on builds that have it) | a first pass of full-body R15 motion from a text prompt, up to 10 seconds, or converting an R6 clip to R15 | generic timing and no markers. treat the result as blocking: retime it, cut joints that should stay free, add markers |
| blender, exported as fbx | rigs with bones and skinned meshes, long or organic motion, motion with a reference video traced frame by frame | one animation per fbx, Bake Animation on, bone names matching the rig's joints (`roblox-environment` modeling.md, export and import) |
| the user in the Animation Editor | hand-polish, curve editing, face animation | needs the user's time. hand them the built KeyframeSequence to start from |

an existing published clip is loaded for study or retiming with `AnimationClipProvider:GetAnimationClipAsync(id)`, which returns a KeyframeSequence or a CurveAnimation.

## what a clip is

- a KeyframeSequence holds Keyframes (each a `Time` in seconds), and each Keyframe holds a tree of Poses. `Loop` and `Priority` on the sequence are the clip's defaults; `AnimationTrack.Looped` and `Priority` override them at play time. the last keyframe's time is the clip's length.
- a Pose is named after a part and nested by the joint hierarchy: HumanoidRootPart, then LowerTorso, then UpperTorso, and outward. its `CFrame` is the offset the engine writes to that part's joint `Transform` on top of the rest pose. the joint's own rest offsets (C0, C1, attachment CFrames) never change.
- joints are Motor6Ds on custom and older rigs. R15 player characters in new experiences spawn with AnimationConstraints (`StarterPlayer.AvatarJointUpgrade`). `Transform` works the same on both, so code that finds joints accepts both classes.
- part names in a rig are unique. two parts with one name and the clip drives the wrong one.
- a joint the clip should leave free has no weighted Pose. a Pose that only exists to hold the tree together has `Weight = 0`. the builder does this for every part a key does not name.
- easing lives on the Pose and shapes the move from that keyframe to the next: `PoseEasingStyle` Linear (the default), Constant (hold, then snap), CubicV2, Elastic, Bounce. `Cubic` is deprecated for a direction bug, so use CubicV2. `PoseEasingDirection` In and Out are named backwards from TweenService, so pick by looking at a held in-between, never by the name.
- a marker is a KeyframeMarker parented to a Keyframe, read at play time with `AnimationTrack:GetMarkerReachedSignal(name)`. use the shared names `Windup`, `Release`, `Hit`, `TrailOn`, `TrailOff`, `End`.
- a looping clip does not blend from its last keyframe back to its first. the last keyframe repeats the first pose exactly.
- a CurveAnimation is the other clip type: one curve per channel per joint (a Vector3Curve named `Position`, a rotation curve named `Rotation`, under a Folder per joint). the Animation Editor's curve mode makes these. preview one with `AnimationClipProvider:RegisterAnimationClip`. for script-built clips a KeyframeSequence is simpler.

## preview in studio

- `KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)` returns a temporary id that plays through an Animation and `Animator:LoadAnimation` like a published one. it exists only inside studio.
- the Animator is under a Humanoid or an AnimationController, and the rig is in Workspace before `LoadAnimation` is called.
- in edit mode, `Animator:StepAnimations(seconds)` advances every playing track, so a rig can be held on any frame with no playtest. it needs command bar or plugin level. `KeyframeBuilder.Hold(rig, sequence, time)` wraps this; `Reset` puts the joints back.
- in a playtest the same temporary id plays at real speed, layered with the real locomotion, which is where layering and blends are judged.

## capture

- key poses: hold the rig at each key time and at one time between each pair, and capture each from the two **shot list** cameras (front three-quarter and side). that is the frame strip.
- motion and timing: a still strip cannot show stutter, a pop on loop, or a late hit. the studio mcp `screen_capture` can record video during a playtest; record when timing is the claim, and step through it.
- layering: capture the clip alone, then over each track it plays with (walk + aim, idle + reload), in a playtest.
- say what the evidence is: "held frames in edit mode with a temporary id" is not "played", and neither is "published" (`roblox-verify` status words).

## publish

a live game plays only published clips, owned by the experience owner.
- the clip is published under the user for a user-owned game, or under the group for a group-owned game. a clip owned by anyone else fails to load without an error at the call site: the track never moves, and the only sign is a failed-load line in the output.
- publishing is the user's step: Publish to Roblox in the Animation Editor, with the group picked in the Creator field for a group game. ask for it with the list of KeyframeSequences to publish and where they are saved (ServerStorage).
- automated route: the Open Cloud assets api accepts assetType Animation as an `.rbxm` file saved from studio, with the creator set to the user or the group.
- after publishing, the asset ids go into the one animations table ([artifacts/animation-player.luau](artifacts/animation-player.luau)), and the check is a playtest with the published id, not the temporary one.
- the Animation Editor leaves an `AnimSaves` folder on each rig it touched. remove it from rigs that ship, or every clone replicates it (`roblox-engine` performance.md).

done when each clip has: its source KeyframeSequence saved in the place, its frame strip, its published asset id in the animations table, and one playtest where the published id plays on a spawned character.
