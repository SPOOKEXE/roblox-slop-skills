---
name: roblox-engine
description: Roblox engine reference, how the engine behaves and where to look it up. Use when writing or reviewing anything that touches Roblox APIs or the studio mcp - client-server and remotes, attributes and tags, characters and respawn, streaming and lod, raycasts and spatial queries, collision groups, pathfinding, RunService and tweens, the server authority model, engine performance (draw calls, shadows, npc and humanoid cost, replication volume) - or when unsure whether an api exists, is deprecated, or how it behaves.
---

# roblox-engine

how the roblox engine behaves, for every kind of roblox work: where to look things up, how the engine expects things done, and the quirks that bite.
backend services (data, purchases, teleports, cross-server, http, compliance, chat) live in `roblox-platform`. luau language, tooling and tests live in `roblox-scripting`.

## read when

- [streaming.md](streaming.md): the place uses StreamingEnabled, the map is bigger than a few hundred studs, client code reads anything in workspace, or distant scenery needs lod (SLIM, impostor cards, a client cull).
- [spatial.md](spatial.md): code asks "what is here", "is something in the way" or "how do i get there". raycasts, shapecasts, overlap queries, query params, collision groups, network ownership, movers, pathfinding.
- [networking.md](networking.md): designing a system's remotes, checking client-claimed hits or progress, replicating timers and secrets, shaping data that replicates.
- [runtime.md](runtime.md): per-frame code, deferred signals and threads, tweens, tag components, or a competitive game on the server authority model.
- [performance.md](performance.md): a scene, npc crowd or network path is slow, before a content pass that adds many parts, npcs or effects, or when load time and memory matter.

## references

look it up first. training memory of roblox is stale: apis get renamed, replaced and added every month. a guessed api name or doc path is the top source of broken code, so check before writing.

### official docs

1. fetch https://create.roblox.com/docs/best-practices.json at the start of roblox work. it lists current features with their status (stable, beta, deprecated), the apis to prefer, what they replace, and guidance written for code agents. follow the `guidance` of every feature the work touches. a `beta` feature may need the user to turn it on and may not run in published games yet.
2. find the page: https://create.roblox.com/docs/api/search?q=<question> (percent-encode it, ask a whole question). a guessed path is a 404 that teaches nothing; search instead of trying another variation.
3. read it as markdown: add `.md` to any docs url (https://create.roblox.com/docs/en-us/studio/mcp.md).

indexes:
- https://create.roblox.com/docs/llms.txt: the entry point and an index of every page.
- engine api (luau inside an experience): https://create.roblox.com/docs/reference/engine/llms.txt
  - classes: /docs/reference/engine/classes/<Class>.md
  - datatypes: /docs/reference/engine/datatypes/<Type>.md
  - enums: /docs/reference/engine/enums/<Enum>.md
- open cloud (external http with an api key): https://create.roblox.com/docs/cloud/llms.txt. a separate system from the engine api.
- deprecated api list: https://create.roblox.com/docs/reference/engine/deprecated.md. check it before using an api remembered from older code.
- https://create.roblox.com/docs/llms-full.txt is every page in one file, tens of mb. only stream it.

### community

- devforum (https://devforum.roblox.com): announcements for new features and behaviour changes, bug reports, quirks the docs skip. tutorials there are opinions, so check them against the docs.
- luau language: https://luau.org (types, syntax, performance notes).

### what memory gets wrong

the replacements that bite most. best-practices.json is the source and has the rest; details sit in the sections named.

| remembered | current |
|---|---|
| Motor6D joints on R15 avatars, posed by writing C0 / C1 | AnimationConstraint joints, posed through `Transform` (animation, below). R6 and saved Motor6D rigs keep Motor6Ds |
| blending clips with `AdjustWeight`, script state machines picking tracks | an animation graph driven by `AnimationTrack:SetParameter` (animation) |
| ContextActionService, `UserInputService.InputBegan` for gameplay actions | Input Action System (input) |
| TouchEnabled, KeyboardEnabled or LastInputType to pick ui and prompts | `UserInputService.PreferredInput` (input) |
| WalkSpeed and JumpPower tweaks, `Humanoid:ChangeState` hacks | the Character Controller Library, where the user has turned it on (`roblox-gameplay` movement.md) |
| Sound, SoundGroup and RollOff distances for new audio | the Audio API (lighting, vfx and sound) |
| `Lighting.Technology` (Future, ShadowMap) | `Lighting.LightingStyle` and `PrioritizeLightingQuality` |
| `Model.LevelOfDetail = StreamingMesh` | `SLIM` ([streaming.md](streaming.md)) |
| `player:LoadCharacter()` | `player:LoadCharacterAsync()` |
| RenderStepped, Stepped | PreRender, PreSimulation ([runtime.md](runtime.md)) |
| `wait`, `spawn`, `delay` | `task.wait`, `task.spawn`, `task.delay` |
| BodyVelocity, BodyPosition, BodyGyro | constraint movers ([spatial.md](spatial.md)) |
| `SetPrimaryPartCFrame` | `Model:PivotTo` / `GetPivot` |
| `Humanoid:LoadAnimation` | `Animator:LoadAnimation` |
| hover tweens and theme loops over ui in scripts | StyleSheet, StyleRule and StyleLink (`roblox-ui` layout.md) |
| one-off part loops for stairs, fences, shelves | a ProceduralModel (building, models and assets) |

### studio mcp

the studio mcp server is built into Studio. it lets the agent read and edit the place, run luau, playtest, take screenshots and drive input. the user enables it under Assistant > ... > Manage MCP Servers > "Enable Studio as MCP server" (setup per client: https://create.roblox.com/docs/en-us/studio/mcp.md).

- list the server's tools at the start of a session and use the names it reports. names change between builds (`get_console_output` was `console_output`, `user_keyboard_input` was `keyboard_input`).
- what the tools cover: scripts (`script_read`, `multi_edit`, `script_search`, `script_grep`), running code (`execute_luau`), the instance tree (`search_game_tree`, `inspect_instance`), playtests (`get_studio_state`, `start_stop_play`, `get_console_output`, `screen_capture`), input (`character_navigation`, `user_keyboard_input`, `user_mouse_input`), assets (`search_asset`, `insert_asset`, `upload_image`, `store_image`), generation (`generate_mesh`, `generate_material`, `generate_procedural_model` with `wait_job_finished`, `generate_animation`, `generate_avatar`), places (`list_place`, `open_place`, `save_place`, `close_place`), docs (`http_get` for roblox doc urls, `skill`), and `subagent` (type `explore` for place and code questions, `playtest` for running scenarios).
- every call takes a `studio_id`. get it from `list_roblox_studios`, and again after closing a place, since closing can give the Studio a new id.
- `execute_luau` takes a `datamodel_type`: Edit changes the saved place, Server and Client exist only during a playtest and their changes vanish when it stops. check `get_studio_state` before choosing. `multi_edit` works on Edit and creates the script when the path is new.
- the client can read and change any place the user can open, not only the open one. `save_place` saves a version and never publishes.
- `screen_capture` takes a camera position and look-at target, so the fixed shot list is repeatable (`roblox-verify`). during a playtest it can record video: use stills by default, video only for motion that stills cannot show (stutter, flicker, timing).
- some settings game scripts cannot write, and `execute_luau` often cannot either: `StreamingEnabled`, `Workspace.AuthorityMode` and its prerequisites, `PlayerScriptsUseInputActionSystem`, `EnableSLIMAvatars`. beta features, Team Create and publishing are the user's alone. try the write in Edit once; when it errors, ask the user, naming the exact property and value, then confirm with `inspect_instance`.
- the old Roblox/studio-rust-mcp-server repo is archived. its tool names (`run_code`, `insert_model`) are gone.

### tooling outside studio

rojo, rokit, luau-lsp, selene, stylua, wally or pesde, lune, and which tests run where: `roblox-scripting` tooling.md and testing.md.

### common libraries

pick one per job and stick with it.
- data: ProfileStore (session locking built in, see `roblox-platform`)
- cleanup: Trove, Janitor or Maid
- async: Promise
- signals: a Signal / GoodSignal module
- ui: Fusion, React-luau or Vide
- networking: plain remotes, or a buffer-based library (ByteNet, Packet) when traffic is heavy

## client-server

### server authoritative

- the server owns all truth: currency, inventory, health, damage, positions that matter, cooldowns, purchases.
- the client asks, the server decides. the client shows visuals, plays sounds, plays its own animations and predicts for feel.
- an exploiter fully controls their own client and its network traffic. a check that only runs on the client is no check.
- the client owns its character's physics, and any unanchored parts it has network ownership of. the server checks character movement it cares about (speed, teleport, noclip into restricted areas). a competitive game that must stop movement cheats uses the server authority model instead ([runtime.md](runtime.md)).
- the thing the player watches move is, or is driven by, a replicated server-known entity. a client-only stand-in for it forces hacks in streaming, spectating and server checks ([streaming.md](streaming.md)).

### where scripts go

- ServerScriptService: server Scripts and server-only modules. clients never see it.
- ServerStorage: server-only assets and modules, and anything the client does not need at join.
- ReplicatedStorage: shared modules, remotes, assets both sides need. every client downloads all of it before play, so keep it lean.
- ReplicatedFirst: loading screen code that runs before anything else. only what the loading screen needs.
- StarterPlayerScripts: LocalScripts that run once per player session (systems, controllers).
- StarterCharacterScripts: scripts copied into every new character, re-run on every respawn.
- StarterGui: ScreenGuis copied into PlayerGui. ResetOnSpawn = true (default) recreates them on every respawn, so set it false for ui that keeps state. a ScreenGui inside a Folder still resets with its parent.
- a ModuleScript required on the client and on the server is two separate copies with separate state.
- Script.RunContext (Server / Client / Legacy) can run a script from any location. prefer the standard folders above for readability.
- client start order: ReplicatedFirst scripts run first and can index ReplicatedFirst directly. the rest loads, then `game.Loaded` fires (`game:IsLoaded()`). scripts from StarterPlayerScripts run after that and can index ReplicatedStorage without WaitForChild. the character spawns later still. workspace content is never safe to index directly from the client.

### remotes

- RemoteEvent: one-way, ordered, reliable. RemoteFunction: request and response. UnreliableRemoteEvent: for high-rate data that can drop (look direction, cosmetic effects): unordered, never resent, payloads over 1000 bytes are dropped.
- RemoteFunction goes client -> server only. a server -> client invoke hangs the server thread on a client that never answers.
- assume every remote is called with the worst possible arguments, as often as possible. the server validates every argument: type, range, nan/inf (`math.isfinite`), instance belongs to the right place, and returns a reason on rejection.
- the server then checks the action against its own state: ownership, distance (is the player near the thing), cooldown, currency, item existence, state (is the door locked). a client-sent price, damage number, hit position or "i own this" is never used.
- rate limit each remote per player (`artifacts/remote-guard.luau`). the engine's own cap is about 500 client -> server requests per second per client, shared across all remotes of a kind, which is far above any honest need.
- datastore keys come from `player.UserId` on the server, never from a client argument.
- argument limits:
  - non-string table keys become strings (a {Instance: value} map breaks)
  - mixed array/dictionary tables lose data
  - metatables are dropped
  - functions cannot be sent
  - instances not replicated to the receiver arrive as nil
- send small data. ids and enums over full tables, deltas over full state.
- a remote is a moment, not state: a client that joins or streams in later never sees it. state that every client needs, especially on instances, goes in attributes or replicated values, with a remote only for the transient effect.
- a remote and a property or attribute change are not ordered against each other. a client can receive the event before or after the change it describes, so the handler reads what it needs from the event's own arguments or waits on the changed signal.
- systems with many actions, combat hit claims, replicated timers and data shapes: [networking.md](networking.md).

### attributes

- Instance:SetAttribute / GetAttribute / GetAttributeChangedSignal. attributes replicate server -> client and stream in with their instance.
- supported types are primitives and roblox datatypes (string, number, boolean, Vector3, CFrame, Color3, etc). instances and tables are not supported, and setting one errors.
- names: letters, digits, underscores, periods, hyphens and slashes, 100 characters at most, never starting with `RBX`.
- client-set attributes do not replicate to the server.
- good for: door state, item config, per-instance settings, tags of state. avoid for high-frequency values that change every frame.

### CollectionService tags

- tag instances (Door, Interactable, KillPart) and let one system bind a component per tagged instance (`artifacts/tag-components.luau`), instead of a script inside every copy.
- the removed signal fires on untag, destroy and stream out, and the added signal on stream in, so tags are the standard way to handle streamed instances.
- tags replicate server -> client. tags a client adds stay local: hints, never authority. per-instance config goes in attributes on the tagged instance.
- binding rules and the component pattern: [runtime.md](runtime.md).

### streaming

- with StreamingEnabled (on by default in new places), the client only has workspace content near the player. ReplicatedStorage is never streamed. the server always has everything.
- a streamed-out instance is parented to nil, not destroyed, and local changes to it are lost.
- client code expects missing instances: tag signals, WaitForChild with a timeout, Atomic models for anything client code walks into.
- Player:RequestStreamAroundAsync on the server before moving a player far away.
- settings, model modes, client patterns and lod: [streaming.md](streaming.md).

## players and characters

- Players.PlayerAdded can miss players already in game when the script starts (common in studio). also loop Players:GetPlayers() at startup (`artifacts/players-bootstrap.server.luau`).
- player.CharacterAdded fires on every spawn. the character is a brand new model each time, so anything holding the old character, Humanoid or Animator goes stale.
- LocalScripts in StarterPlayerScripts must handle respawning: listen to CharacterAdded (and handle player.Character already existing), rebind to the new Humanoid/Animator, and clean up connections on CharacterRemoving or Humanoid.Died (`artifacts/character-lifecycle.client.luau`).
- the same applies on the server for per-character setup.
- wait for parts with character:WaitForChild("Humanoid") / ("HumanoidRootPart"). they may not exist the instant CharacterAdded fires.
- accessories and clothing arrive after CharacterAdded. code that needs the full look waits for `player.CharacterAppearanceLoaded` (server only) or checks `player:HasAppearanceLoaded()`.
- R15 is the standard rig. R6 only when the game's style needs it.
- HumanoidDescription is the clean way to apply outfits and scale.
- Players.CharacterAutoLoads = false with `player:LoadCharacterAsync()` gives full control of spawning (menus before spawn, custom respawn timers).
- set `Workspace.PlayerCharacterDestroyBehavior` to Enabled, so the engine destroys the old character on respawn and the Player on leave. otherwise every reference a script still holds keeps them in memory ([performance.md](performance.md)).

## data and backend services

everything that saves, sells, teleports or talks across servers is in `roblox-platform`: ProfileStore sessions, migrations, budgets, ProcessReceipt, passes, MemoryStore, MessagingService, TeleportService, badges, analytics, HttpService, Open Cloud, PolicyService, TextChatService. the rules that touch engine code:
- only plain data is saved (no instances, Vector3, CFrame, nan, mixed tables). convert first.
- teleport data the client sends or reads is not trusted. the server checks `GetJoinData()`.
- player text other players see is filtered on the server first.

## scripting quirks and tricks

- the task library (task.wait, task.spawn, task.defer, task.delay) replaces wait(), spawn() and delay(). code rules are in `roblox-scripting`.
- typeof() for roblox types, type() for plain lua types.
- every :Connect returns a connection. disconnect it (or use a Trove/Janitor) when its owner goes away, or it leaks. `:Once` for a handler that should run a single time.
- Destroy() on instances removes them and their connections. setting Parent = nil keeps them in memory if referenced.
- deferred signals are the standard (`workspace.SignalBehavior = Deferred`): a handler runs at the next resumption point, not inside the call that fired the event. see [runtime.md](runtime.md).
- Touched is unreliable for anything important (fast parts skip it, it fires many times). use raycasts, shapecasts and overlap queries for hit detection that matters ([spatial.md](spatial.md)).
- RunService: Heartbeat for game logic, PreSimulation for forces, PreRender on the client for camera and visuals ([runtime.md](runtime.md)).
- tween on the client and set the final state on the server. a server tween replicates every step and looks choppy. two tweens on one property: the newer cancels the older.
- Parallel Luau: Actors + task.desynchronize for heavy independent work (pathfinding many npcs, procedural generation).
- string requires (`require("./Module")`) do not wait for streaming or replication. on the client, WaitForChild the module first when it may not exist yet.
- Debris holds at most 1000 items and destroys the oldest early when full, so its lifetime is a maximum. clean up long-lived effects yourself.

## physics

- set an npc's root network owner to the server (`SetNetworkOwner(nil)`) before applying impulses. otherwise a nearby client owns it and overwrites them.
- collision groups keep npc and player bodies from colliding when they should pass through each other. define the matrix once, set BasePart.CollisionGroup on every character part each spawn (`artifacts/collision-groups.server.luau`).
- constraint movers only (LinearVelocity, AngularVelocity, AlignPosition, AlignOrientation, VectorForce).
- knockups, dashes, ownership and pathfinding details: [spatial.md](spatial.md).

## animation

- play animations through the Animator inside the Humanoid (or an AnimationController for non-humanoids), with `Animator:LoadAnimation`.
- the local player's character animations play on the client and replicate. npc animations play on the server by default; in crowds, create the npc's Animator on the client and animate there, only for npcs near the player ([performance.md](performance.md)).
- priorities, low to high: Core, Idle, Movement, Action, Action2, Action3, Action4. a higher priority overrides lower ones on the joints it animates. roblox's default character animations play at Core.
- tracks at the same priority blend by weight. new blending (aim, lean, run mixes, locomotion state) belongs in an animation graph: one asset that blends, layers and switches clips, loaded like a clip and driven with `AnimationTrack:SetParameter(name, value)`, number and boolean parameters, 16 at most. the user builds the graph in the Graph Editor; give them the parameter names. `AdjustWeight` on separate clips stays in existing clip code.
- a keyframe row only drives the joints it has keys for. joints with no keys stay free for other animations to drive (legs-only run + upper-body aim).
- R15 avatars spawn with AnimationConstraint joints. find joints by class (AnimationConstraint first, Motor6D as the fallback for R6 and saved rigs). C0, C1, Part0 and Part1 are read-only there, and RigAttachments stay where they are. procedural poses multiply into `joint.Transform` in a client PreSimulation handler, skipped while `Animator.EvaluationThrottled` is true; IKControl for look-at. aim and look state replicate as attributes, not as joint writes on the server.
- animations must be owned by the experience owner (the user or the group) or they will not play.
- load each animation once per Animator and reuse the track. exception: under the server authority model, look tracks up with `Animator:GetTrackByAnimationId` instead of caching them ([runtime.md](runtime.md)).
- markers (AnimationTrack:GetMarkerReachedSignal) time sounds, vfx and hit frames to the animation.
- animation design: `roblox-animation`.

## building, models and assets

- 1 stud is roughly 0.28 m. a standard character is about 5 studs tall. check scale against a character.
- simulate in one unit (studs) and scale only at display. two unit scales converted in many places drift apart (`roblox-scripting`).
- MeshParts for detailed models, parts for blockouts and simple kit pieces. a mesh holds 20,000 triangles at most.
- repeatable builds (stairs, fences, shelves) are ProceduralModels: a Generator ModuleScript rebuilds the parts when Size or attributes change. hand edits to generated parts are lost.
- CollisionFidelity: Box or Hull for most props, PreciseConvexDecomposition only where precise collision is needed, Default loses doorways and holes. non-collide pieces (plants, grass, wave meshes, gun trinkets, particle carriers) use Box with collision off, since the geometry stays in memory either way. RenderFidelity Automatic for lod (lower detail past 250 and 500 studs). Model.LevelOfDetail SLIM keeps far static models visible as composite meshes. full rules: `roblox-environment` modeling.md (collision, triangle size) and [streaming.md](streaming.md).
- draw calls cost more than triangles. the same MeshId plus the same SurfaceAppearance, texture or material batches into one draw call, so one mesh reused many times is cheaper than many unique meshes. the importer does not de-duplicate, so import once and duplicate in studio.
- Anchored on everything static.
- CanCollide, CanTouch and CanQuery off on decorative parts that do not need them. CanTouch off on any part, colliding or not, unless touch events involve it: its own `.Touched` or `.TouchEnded`, or another part's touch that must register hitting it (both sides need CanTouch on). details: [spatial.md](spatial.md).
- CastShadow off on small parts, foliage, background props and every invisible part.
- materials: built-in materials plus MaterialVariants for custom looks, and they cost far less memory than custom textures. SurfaceAppearance for pbr textures on meshes.
- packages keep shared kit pieces in sync across places.

## lighting, vfx and sound

- `Lighting.LightingStyle`: Realistic for naturalistic local lights and shadows, Soft for the stylized look. `Lighting.PrioritizeLightingQuality` true keeps shadows and shading as quality scales down, false keeps view distance. they supersede `Lighting.Technology` (Future, ShadowMap, Voxel), which scripts cannot set.
- Atmosphere, Sky, Bloom, ColorCorrection, SunRays, DepthOfField set the mood. lighting changed by a LocalScript only changes for that player.
- client-side vfx for everything visual. the server tells clients what happened, each client draws it. effect design, particles, beams and cleanup: `roblox-vfx`.
- ParticleEmitter.LightInfluence defaults to 0 from Instance.new but 1 when inserted in Studio. set it explicitly in code.
- sounds played on the client stay on that client. sounds played on the server are heard by everyone. SoundGroups for volume categories (music, sfx, ui). new audio uses the Audio API (AudioPlayer, Wire, AudioEmitter, AudioListener, AudioDeviceOutput); existing Sound code stays. sound design: `roblox-audio`.

## input

- Input Action System (InputContext, InputAction, InputBinding) for gameplay actions: one binding per device (keyboard, gamepad, touch), so one handler works everywhere. contexts live in ReplicatedStorage and switch with `Enabled`; a higher-Priority context with `Sink` blocks keys while a menu is open. ContextActionService is being sunset: leave it in existing code, write nothing new on it. input design lives in `roblox-gameplay` input.md.
- UserInputService for raw input. `UserInputService.PreferredInput` (KeyboardAndMouse, Gamepad, Touch) switches prompts and layouts, re-read on its changed signal; `GetStringForKeyCode` and `GetImageForKeyCode` give the labels. see `roblox-ui` accessibility.md.
- GuiButton.Activated for ui clicks on every device.
- ProximityPrompt for world interaction. it handles keyboard, gamepad and touch. exploits can fire Triggered from any distance with no hold, so the server rechecks distance, hold time and state (`roblox-gameplay` interaction.md).

## performance and debugging

- developer console (F9): logs from client and server, memory, network.
- MicroProfiler (Ctrl+F6): per-frame cost, find what eats the frame.
- Script Profiler: cpu time per script/function.
- Stats and the network tab: replication traffic per remote.
- profile before optimising. frame rate is checked on a low-end phone in the Device Emulator, memory only on a real device: Studio runs server and client together, so its memory numbers run high.
- common lag sources: too many unanchored parts, server tweens, per-frame remotes, Touched spam, per-frame spatial queries over the whole map, huge unions, unique meshes everywhere (a scene imported at once), too many shadow-casting lights, big lights that move, layered transparency, Humanoids on npcs that do not need them, server-side npc animation in crowds, connections and per-player tables never cleaned up.
- what to change for each, and why: [performance.md](performance.md). the settings audit: `roblox-verify` render-audit.luau.

## done

engine work is checked against this list before it goes to `roblox-verify`:
- every api used was confirmed in the docs or best-practices.json this session, and none is on the deprecated list.
- every remote validates its arguments, checks the action against server state, is rate limited, and was fired with bad, huge and repeated payloads in a test.
- no value the client sent is used as truth (price, damage, position of a hit, ownership, a datastore key).
- client code that touches a character was run through a respawn, and client code that reads workspace through a stream out and in.
- every connection, loop and per-player table has an owner that ends it.
- settings only the user can change were named to the user and confirmed set.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/remote-guard.luau](artifacts/remote-guard.luau): per-player rate limit and argument checks on a RemoteEvent
- [artifacts/character-lifecycle.client.luau](artifacts/character-lifecycle.client.luau): LocalScript that rebinds on every respawn and cleans up
- [artifacts/players-bootstrap.server.luau](artifacts/players-bootstrap.server.luau): PlayerAdded plus already-joined players, leave and shutdown hooks
- [artifacts/hit-claim.luau](artifacts/hit-claim.luau): pure server check of a client-claimed hit: window, reach, height, facing
- [artifacts/command-intake.luau](artifacts/command-intake.luau): one remote per system: action routes, replay ids, rate limits, correlated replies, malformed budget
- [artifacts/tag-components.luau](artifacts/tag-components.luau): one component per tagged instance, bound and unbound on tag, destroy and stream in/out
- [artifacts/collision-groups.server.luau](artifacts/collision-groups.server.luau): collision matrix in one table, registered once, applied to every character part
- [artifacts/path-follower.luau](artifacts/path-follower.luau): server npc pathing: blocked-ahead recompute, stuck detection, jump waypoints, cancel, reasons
- [artifacts/projectile-step.luau](artifacts/projectile-step.luau): partless ballistic projectiles stepped by raycasts, no tunnelling, pass-through hook
