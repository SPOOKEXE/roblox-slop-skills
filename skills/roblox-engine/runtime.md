# runtime: frame phases, tweens, tag components, server authority

read this when writing per-frame code, tweens, tag-driven systems, or an fps/racing/sports game that needs cheat-proof movement.

## frame phases (RunService)

each frame runs in this order. current names first, superseded names in brackets.

| event | side | arg | use |
|---|---|---|---|
| PreRender (RenderStepped) | client only | dt | camera, view model, ui that follows the world. rendering waits for it, so keep it tiny |
| PreAnimation | both | dt | change AnimationTracks / Animator state before joints update |
| PreSimulation (Stepped) | both | dt | set velocities and forces before physics. Stepped passed (time, dt), PreSimulation passes only dt |
| PostSimulation | both | dt | read physics results, snap things to simulated parts |
| Heartbeat | both | dt | general game logic. task.wait resumes here |

- server game loops: Heartbeat or PostSimulation. client visuals: PreRender. physics forces: PreSimulation.
- `RunService:BindToRenderStep(name, priority, fn)` when order against the default scripts matters. lower runs first. default input is 100, camera 200. pass `Enum.RenderPriority.Camera.Value + 1` (the `.Value`, not the enum). `UnbindFromRenderStep(name)` on cleanup.
- `RunService:BindToSimulation(fn, frequency, priority)` runs at a fixed rate whatever the frame rate (defaults `Enum.StepFrequency.Hz30` and priority 2000, lower runs first). it only works with `workspace.UseFixedSimulation` on, and is the core loop of the server authority model below. general game logic stays on Heartbeat.
- use dt, never assume 60 fps. phones run 30, high refresh displays 120 to 240. test logic at both ends.
- per-frame work that does not need every frame runs on an accumulator at 5 to 20 hz (zone checks, ai sensing, lod).
- one owner per loop. store the connection and disconnect it when the owner dies. a loop with no stop is a leak.
- `debug.profilebegin("Name")` / `debug.profileend()` around hot work labels it in the MicroProfiler.

## signals and threads

- deferred signal behaviour (`workspace.SignalBehavior = Deferred`) is the standard and the setting in new places. the `Default` value still means Immediate, so set Deferred explicitly and write for it.
- deferred handlers run at the next resumption point (before each frame event, after input, when waiting threads resume), not inside the call that fired them. code that fires an event and reads the handler's result on the next line breaks: yield, or pass the result another way.
- several firings can queue before the first handler runs. `:Once` for a single run; `:Disconnect()` drops what is still pending. destroying the instance disconnects too, but handlers already pending still run, after the instance is destroyed (a `Destroying` handler sees an instance with no parent and no children).
- `task.spawn` runs now until the first yield. `task.defer` runs later this frame. `task.delay(s, fn)` and `task.cancel(thread)` for timers. a spawned loop dies with nothing: give it a cancel flag or cancel the thread in cleanup.
- after any yield (WaitForChild, task.wait, an Async call), re-check state: the player may have left, the character respawned, the round ended.
- Parallel Luau: scripts under an Actor, `task.desynchronize()` for read-heavy pure work, `task.synchronize()` before writing instances. good for many npc sensors, procedural generation, big math. instance writes in parallel phase error.

## tweens

- `TweenService:Create(instance, TweenInfo.new(time, style, direction, repeatCount, reverses, delay), goals)`.
- tweenable: number, boolean, CFrame, Rect, Color3, UDim, UDim2, Vector2, Vector2int16, Vector3, EnumItem. a Model has no tweenable pivot: tween a CFrameValue and `PivotTo` on its Changed, or drive `PivotTo` from a loop with `TweenService:GetValue(alpha, style, direction)`.
- two tweens on the same property: the older one is cancelled. never mix a tween and per-frame writes on the same property; the loser jitters.
- RepeatCount = -1 is infinite. only with an owner that cancels it.
- tween on the client, set the final value on the server (server tweens replicate at network rate and stutter). for anchored moving platforms players stand on, move them on the server with physics-friendly methods (a PrismaticConstraint or AlignPosition), not a CFrame tween, or players slide off.
- `TweenService:SmoothDamp(current, target, velocity, smoothTime, maxSpeed?, dt?)` returns (value, velocity): a critically damped follow for number, Vector2, Vector3, CFrame. use it for camera and follower smoothing instead of hand-rolled lerps. start velocity at the type's zero.
- `GetValue` errors for EasingStyle Bezier and Spring.

## tag components

the standard way to give behaviour to many instances: tag them (studio Tag editor or `CollectionService:AddTag`), and one system binds a component per tagged instance. see `artifacts/tag-components.luau`.

- bind existing instances from `GetTagged` and connect `GetInstanceAddedSignal` / `GetInstanceRemovedSignal`. connect the signals first, then loop GetTagged, guarding against double binding.
- one registry keyed by instance. binding twice is a no-op. unbinding disconnects everything the component made.
- the removed signal fires on untag, destroy and stream out. so the same unbind path handles all three, and the added signal re-binds on stream in.
- filter by ancestry when templates live in ReplicatedStorage or ServerStorage: only bind instances under workspace (or whatever root the system owns).
- tags replicate server -> client. tags a client adds stay local: presentation hints only, never authority.
- tag names live in a shared constants module.
- per-instance config lives in attributes on the tagged instance (Speed, Damage, OpenAngle). the component reads them and listens to `GetAttributeChangedSignal`.
- one script under every copy of a prefab is the old pattern. it duplicates code, runs in places it should not (templates) and breaks under streaming.

## server authority model

for competitive games (fps, racing, sports, fighting) where movement cheats matter. the server simulates everything; clients send only input and predict locally, then roll back and resimulate when the server disagrees. it replaces `SetNetworkOwner` tricks and server-side speed and teleport checks. casual games do not need it: classic client-owned characters with server checks (see `SKILL.md` client-server) are simpler.

setup:
- the user sets `Workspace.AuthorityMode = Server` in Properties. that turns on its five prerequisites: `NextGenerationReplication`, `PlayerScriptsUseInputActionSystem`, `UseFixedSimulation`, `StreamingEnabled`, and `SignalBehavior = Deferred`. scripts mostly cannot write these, so ask, then confirm.
- core logic lives in one ModuleScript in ReplicatedStorage that a server Script and a LocalScript both require, bound with `RunService:BindToSimulation`. the callbacks run on server and client, and again on the client for every resimulated step.

inside a bound function:
- read and write only members marked Simulation Access in the api reference (`BasePart.CFrame` has it). anything else errors.
- custom state lives in attributes on predicted instances, written only from inside bound functions: health, ammo, cooldowns, "sword equipped". a mismatch with the server triggers a rollback. only the first 64 attributes on an instance replicate, names and string values 50 characters max.
- time comes from `time()`, which is synchronized and rewinds during resimulation. `tick`, `os.clock` and `os.time` read the local clock and break prediction.
- input comes from InputActions (`InputAction:GetState()`), in InputContexts cloned under each Player by the server so the engine knows who owns them. UserInputService events never drive simulation. sanity check inputs before using them.
- creating instances works (`Instance.new`, `Clone`, `Instance.fromExisting`): the client's copy is merged with the server's when it arrives. `Destroy` and `Parent` changes error: write an intent attribute, and remove the instance in a PostSimulation handler on the server.
- gameplay animation is played here too (`LoadAnimation`, `Play`, `Stop`, `AdjustSpeed`, `TimePosition` have simulation access). a rollback can replace tracks, so look the track up each step with `Animator:GetTrackByAnimationId` and cache none.
- Tools, `Humanoid:EquipTool` and `UnequipTools` have no simulation access: clone and weld a Model to the character and track it with an attribute.

outside it:
- effects and sounds play from a PreRender handler that reads simulation state (a state attribute: Idle, Lit, Exploded) and can hide or undo what a misprediction showed. `RunService:IsResimulating()` skips side effects during replayed steps. `RunService.Rollback` fires after state is rolled back and before the replay: rewind there any custom state kept outside attributes. `RunService.Misprediction` reports which instances diverged, for debugging.
- clients never get network ownership of core objects. prediction is automatic for assemblies near the character (welded parts ride along); `RunService:SetPredictionMode(instance, mode)` on the client forces it on or off, and `GetPredictionStatus(instance)` reports it.
- remotes still work for discrete events (a score, a pickup broadcast), with no ordering against attribute and property updates.
- smooth a mispredicted object by rendering a massless, non-colliding visual clone that follows the invisible simulated one.
- design for latency: gentle acceleration and a short fuse before big effects hide corrections better than instant ones.
- `VRService.AvatarGestures` is unsupported: set it false.
- debug with the server authority visualizer (Ctrl+Shift+F6 in Studio): prediction success rate, input accept rate, server simulation fps (below 59 means the server cannot keep up).

## sources

- https://create.roblox.com/docs/reference/engine/classes/RunService.md
- https://create.roblox.com/docs/reference/engine/classes/TweenService.md
- https://create.roblox.com/docs/reference/engine/classes/CollectionService.md
- https://create.roblox.com/docs/projects/server-authority.md
- https://create.roblox.com/docs/projects/server-authority/techniques.md
- https://create.roblox.com/docs/scripting/events/deferred.md
