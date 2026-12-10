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
- `RunService:BindToSimulation(fn, Enum.StepFrequency.Hz60, priority)` runs at a fixed rate. it only works with `workspace.UseFixedSimulation` on, and is the core loop of the server authority model below. not a general Heartbeat replacement.
- use dt, never assume 60 fps. phones run 30, high refresh displays 120 to 240. test logic at both ends.
- per-frame work that does not need every frame runs on an accumulator at 5 to 20 hz (zone checks, ai sensing, lod).
- one owner per loop. store the connection and disconnect it when the owner dies. a loop with no stop is a leak.
- `debug.profilebegin("Name")` / `debug.profileend()` around hot work labels it in the MicroProfiler.

## signals and threads

- deferred signal behaviour (`workspace.SignalBehavior = Deferred`) is the standard. handlers run at the next resumption point, not inside the call that fired them. code that fires an event and reads the handler's result on the next line breaks. handlers for an instance destroyed in the same frame still run, after it is already destroyed.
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

for competitive games (fps, racing, sports, fighting) where movement cheats matter. the server simulates everything; clients send only input and predict locally, then roll back and resimulate when the server disagrees.

- enable: `workspace.AuthorityMode = Server`, with `UseFixedSimulation`, `NextGenerationReplication`, `PlayerScriptsUseInputActionSystem` and `StreamingEnabled` on, and `SignalBehavior = Deferred`.
- input goes through the Input Action System (InputContext parented to the Player, InputActions). UserInputService events must not drive simulation.
- core logic runs in `RunService:BindToSimulation` callbacks, which run on server and client and again during resimulation. inside them: only members marked Simulation Access, no `Destroy` or `Parent` changes (write an intent attribute, apply it in PostSimulation), no `tick` / `os.clock` / `os.time`.
- clients never get network ownership of core objects. `RunService:SetPredictionMode(instance, mode)` forces prediction on or off.
- effects and sounds play from RenderStepped / PreRender and must undo cleanly when `RunService.Misprediction` / `Rollback` show the prediction was wrong.
- only the first 64 attributes on an instance replicate, names and string values 50 characters max.
- Tools and `Humanoid:EquipTool` are not fully supported: build equipping by hand.
- casual games do not need it. classic client-owned characters with server checks (see `SKILL.md` client-server) are simpler.

## sources

- https://create.roblox.com/docs/reference/engine/classes/RunService.md
- https://create.roblox.com/docs/reference/engine/classes/TweenService.md
- https://create.roblox.com/docs/reference/engine/classes/CollectionService.md
- https://create.roblox.com/docs/projects/server-authority.md
- https://create.roblox.com/docs/projects/server-authority/techniques.md
