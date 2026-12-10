---
name: roblox-engine
description: Roblox engine reference for agents. Use when writing or reviewing anything that touches Roblox APIs, client-server, remotes, attributes, characters, streaming, raycasts and spatial queries, collision groups, pathfinding, RunService, tweens, CollectionService tags, engine performance (draw calls, shadows, npc and humanoid cost, replication volume), the studio mcp, or when unsure how Roblox behaves.
---

# roblox-engine

roblox engine knowledge for every kind of roblox work. where to look things up, how the engine expects things done, and the quirks that bite.
backend services (data, purchases, teleports, cross-server, http, compliance, chat) live in `roblox-platform`. luau language, tooling and tests live in `roblox-scripting`.

side files, read when the task touches them:
- [streaming.md](streaming.md): StreamingEnabled settings, model streaming modes, client patterns for missing instances, long procedural levels, lod and render culling.
- [spatial.md](spatial.md): raycasts, shapecasts, overlap queries, query params, collision groups, network ownership, movers, pathfinding.
- [networking.md](networking.md): command protocols, client-claimed hits and progress, replicated timers and secrets, data shapes and getters.
- [runtime.md](runtime.md): RunService frame phases, deferred signals and threads, tweens, tag components, the server authority model.
- [performance.md](performance.md): scenery settings (anchoring, shadows, transparency, lights), draw calls and instancing, clusters, moving many parts, humanoid and npc cost, replication volume, frame events and memory cleanup, workspace organisation.

## references

look things up before guessing. guessed api names and doc paths are a top source of broken code.

### official docs (agent friendly)

- https://create.roblox.com/docs/llms.txt is the entry point, with a "for code agents: start here" table and an index of every page.
- add `.md` to any docs url for a markdown version (e.g. https://create.roblox.com/docs/en-us/studio/mcp.md).
- engine api (luau inside an experience): https://create.roblox.com/docs/reference/engine/llms.txt
  - classes: /docs/reference/engine/classes/<Class>.md
  - datatypes: /docs/reference/engine/datatypes/<Type>.md
  - enums: /docs/reference/engine/enums/<Enum>.md
- open cloud (external http with an api key): https://create.roblox.com/docs/cloud/llms.txt
- deprecated api list: https://create.roblox.com/docs/reference/engine/deprecated.md. check it before using an api you remember from older code.
- feature status and guidance: https://create.roblox.com/docs/best-practices.json
- search: https://create.roblox.com/docs/api/search?q=<question>. use it instead of guessing paths, since a guessed path is a 404.
- https://create.roblox.com/docs/llms-full.txt has every page in one file. it is tens of mb, so only stream it.

### community

- devforum (https://devforum.roblox.com): announcements for new features and behaviour changes, community tutorials, bug reports. good for quirks the docs skip. tutorials there are opinions, so check them against the docs.
- luau language: https://luau.org (types, syntax, performance notes).

### studio mcp

the studio mcp lets the agent read and edit the place, run luau, playtest, take screenshots and drive input.
- enable: Assistant > ... > Manage MCP Servers > "Enable Studio as MCP server". beta features live under File > Beta Features.
- transport is stdio. windows config: command `cmd.exe`, args `["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"]`. macos: command `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`.
- the client can read and change any place you can open, not only the open one.
- tools (names change between builds, so list the server's tools at the start of a session and use what it reports):
  - scripts: `script_read`, `multi_edit`, `script_search`, `script_grep`
  - run code: `execute_luau`
  - instances: `search_game_tree`, `inspect_instance`, `explore_subagent` (parallel summary of the place)
  - playtest: `start_stop_play`, `console_output` (some builds: `get_console_output`), `screen_capture`, `playtest_subagent` (a test character that runs scenarios)
  - input: `character_navigation`, `keyboard_input`, `mouse_input` (some builds prefix them with `user_`)
  - assets: `insert_from_creator_store` (some builds: `search_asset` + `insert_asset`)
  - generation: `generate_mesh`, `generate_material`, `generate_procedural_model`, and on some builds `generate_animation`, `generate_avatar`, `wait_job_finished`
  - sessions: `list_roblox_studios`, `set_active_studio`. some builds add place tools (`list_place`, `open_place`, `save_place` which never publishes)
- with several studios open, pick one with `set_active_studio` (or the `studio_id` argument on builds that take it). closing a place can give the studio a new id.
- `screen_capture` is the main tool for screenshot-verification. set camera position + look-at for the fixed shot list.
- the old Roblox/studio-rust-mcp-server repo is archived. its tool names (`run_code`, `insert_model`) are outdated.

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
- an exploiter fully controls their own client and its network traffic. any check that only runs on the client will be bypassed.
- the client owns its character's physics, and any unanchored parts it has network ownership of. the server checks character movement it cares about (speed, teleport, noclip into restricted areas).
- the thing the player watches move is, or is driven by, a replicated server-known entity. a client-only stand-in for it forces hacks in streaming, spectating and server checks ([streaming.md](streaming.md)).

### where scripts go

- ServerScriptService: server Scripts and server-only modules. clients never see it.
- ServerStorage: server-only assets and modules.
- ReplicatedStorage: shared modules, remotes, assets both sides need.
- ReplicatedFirst: loading screen code that runs before anything else.
- StarterPlayerScripts: LocalScripts that run once per player session (systems, controllers).
- StarterCharacterScripts: scripts copied into every new character, re-run on every respawn.
- StarterGui: ScreenGuis copied into PlayerGui. ResetOnSpawn = true (default) recreates them on every respawn, so set it false for ui that keeps state. a ScreenGui inside a Folder still resets with its parent.
- a ModuleScript required on the client and on the server is two separate copies with separate state.
- Script.RunContext (Server / Client / Legacy) can run a script from any location. prefer the standard folders above for readability.

### remotes

- RemoteEvent: one-way. RemoteFunction: request/response. UnreliableRemoteEvent: for high-rate stuff that can drop packets (look direction, visual effects): unordered, never resent, payloads over 1000 bytes are dropped.
- avoid server -> client RemoteFunction invokes. a client that never answers hangs the server thread.
- validate every argument on the server: type, range, nan/inf (`math.isfinite`), instance belongs to the right place, player is allowed, cooldown not active. return a reason string on rejection.
- rate limit each remote per player.
- argument limits:
  - non-string table keys become strings (a {Instance: value} map breaks)
  - mixed array/dictionary tables lose data
  - metatables are dropped
  - functions cannot be sent
  - instances not replicated to the receiver arrive as nil
- send small data. ids and enums over full tables, deltas over full state.
- state that every client needs, especially on instances, goes in attributes or replicated values, not remotes.
- systems with many actions, combat hit claims, replicated timers and data shapes: [networking.md](networking.md).

### attributes

- Instance:SetAttribute / GetAttribute / GetAttributeChangedSignal. attributes replicate server -> client and stream in with their instance.
- supported types are primitives and roblox datatypes (string, number, boolean, Vector3, CFrame, Color3, etc). instances and tables are not supported.
- client-set attributes do not replicate to the server.
- good for: door state, item config, per-instance settings, tags of state. avoid for high-frequency values that change every frame.

### CollectionService tags

- tag instances (Door, Interactable, KillPart) and let one system bind a component per tagged instance (`artifacts/tag-components.luau`), instead of a script inside every copy.
- the removed signal fires on untag, destroy and stream out, and the added signal on stream in, so tags are the standard way to handle streamed instances.
- tags replicate server -> client. tags a client adds stay local: hints, never authority. per-instance config goes in attributes on the tagged instance.

### streaming

- with StreamingEnabled, the client only has workspace content near the player. ReplicatedStorage is never streamed. the server always has everything.
- a streamed-out instance is parented to nil, not destroyed, and local changes to it are lost.
- client code expects missing instances: tag signals, WaitForChild with a timeout, Atomic models for anything client code walks into.
- Player:RequestStreamAroundAsync on the server before teleporting a player far away.
- settings, model modes and lod: [streaming.md](streaming.md).

## players and characters

- Players.PlayerAdded can miss players already in game when the script starts (common in studio). also loop Players:GetPlayers() at startup.
- player.CharacterAdded fires on every spawn. the character is a brand new model each time, so anything holding the old character, Humanoid or Animator goes stale.
- LocalScripts in StarterPlayerScripts must handle respawning: listen to CharacterAdded (and handle player.Character already existing), rebind to the new Humanoid/Animator, and clean up connections on CharacterRemoving or Humanoid.Died.
- the same applies on the server for per-character setup.
- wait for parts with character:WaitForChild("Humanoid") / ("HumanoidRootPart"). they may not exist the instant CharacterAdded fires.
- R15 is the standard rig. R6 only when the game's style needs it.
- HumanoidDescription is the clean way to apply outfits and scale.
- Players.CharacterAutoLoads = false with player:LoadCharacter() gives full control of spawning (menus before spawn, custom respawn timers).

## data and backend services

everything that saves, sells, teleports or talks across servers is in `roblox-platform`: ProfileStore sessions, migrations, budgets, ProcessReceipt, passes, MemoryStore, MessagingService, TeleportService, badges, analytics, HttpService, Open Cloud, PolicyService, TextChatService. the rules that touch engine code:
- only plain data is saved (no instances, Vector3, CFrame, nan, mixed tables). convert first.
- teleport data the client sends or reads is not trusted. the server checks `GetJoinData()`.
- player text other players see is filtered on the server first.

## scripting quirks and tricks

- use the task library (task.wait, task.spawn, task.defer, task.delay). wait(), spawn() and delay() are deprecated.
- put `--!strict` on new modules and type public functions. typeof() for roblox types, type() for plain lua types.
- Model:PivotTo / GetPivot over SetPrimaryPartCFrame (deprecated).
- every :Connect returns a connection. disconnect it (or use a Trove/Janitor) when its owner goes away, or it leaks.
- Destroy() on instances removes them and their connections. setting Parent = nil keeps them in memory if referenced.
- Touched is unreliable for anything important (fast parts skip it, it fires many times). use raycasts, shapecasts and overlap queries for hit detection that matters (see [spatial.md](spatial.md)).
- RunService: Heartbeat for game logic, PreSimulation for forces, PreRender on the client for camera and visuals. RenderStepped and Stepped are the superseded names. see [runtime.md](runtime.md).
- tweening on the server replicates every step and looks choppy. tween on the client, set the final state on the server. two tweens on one property: the newer cancels the older.
- Parallel Luau: Actors + task.desynchronize for heavy independent work (pathfinding many npcs, procedural generation).
- string requires (`require("./Module")`) do not wait for streaming or replication. on the client, WaitForChild the module first when it may not exist yet.
- Debris holds at most 1000 items and removes the oldest early when full. clean up long-lived effects yourself.

## physics

- set an npc's root network owner to the server (`SetNetworkOwner(nil)`) before applying impulses. otherwise a nearby client owns it and overwrites them.
- collision groups keep npc and player bodies from colliding when they should pass through each other. define the matrix once, set BasePart.CollisionGroup on every character part each spawn (`artifacts/collision-groups.server.luau`).
- constraint movers only (LinearVelocity, AngularVelocity, AlignPosition, AlignOrientation, VectorForce). BodyVelocity, BodyPosition and BodyGyro are deprecated.
- knockups, dashes, ownership and pathfinding details: [spatial.md](spatial.md).

## animation

- play animations through the Animator inside the Humanoid (or an AnimationController for non-humanoids).
- the local player's character animations play on the client and replicate. npc animations play on the server by default; in crowds, create the npc's Animator on the client and animate there, only for npcs near the player ([performance.md](performance.md)).
- priorities, low to high: Core, Idle, Movement, Action, Action2, Action3, Action4. a higher priority overrides lower ones on the joints it animates.
- AnimationTrack:AdjustWeight blends tracks at the same priority. use it for aim/lean/run mixes.
- a keyframe row only drives the joints it has keys for. joints with no keys stay free for other animations to drive (legs-only run + upper-body aim).
- animations must be owned by the experience owner (the user or the group) or they will not play.
- load each animation once per Animator and reuse the track. do not reload every time it plays. exception: under the server authority model, look tracks up with Animator:GetTrackByAnimationId instead of caching them (see [runtime.md](runtime.md)).
- markers (AnimationTrack:GetMarkerReachedSignal) time sounds, vfx and hit frames to the animation.

## building, models and assets

- 1 stud is roughly 0.28 m. a standard character is about 5 studs tall. check scale against a character.
- simulate in one unit (studs) and scale only at display. two unit scales converted in many places drift apart (`roblox-scripting`).
- MeshParts for detailed models, parts for blockouts and simple kit pieces.
- CollisionFidelity: Box or Hull for most props, PreciseConvexDecomposition only where precise collision is needed, Default loses doorways and holes. non-collide pieces (plants, grass, wave meshes, gun trinkets, particle carriers) use Box with collision off, since the geometry stays in memory either way. RenderFidelity Automatic for lod (lower detail past 250 and 500 studs). Model.LevelOfDetail SLIM (or the legacy StreamingMesh) keeps far static models visible as composite meshes. full rules: `roblox-environment` modeling.md (collision, triangle size) and [streaming.md](streaming.md).
- draw calls cost more than triangles. same MeshId plus same SurfaceAppearance, texture or material batches into one draw call; the importer does not de-duplicate, so import once and duplicate in studio.
- turn CanCollide, CanTouch and CanQuery off on decorative parts that do not need them. this saves physics and query cost.
- CanTouch off on any part, colliding or not, unless touch events involve it: its own `.Touched` or `.TouchEnded`, or another part's touch that must register hitting it (both sides need CanTouch on). the real saving is CanTouch and CanCollide both off. details: [spatial.md](spatial.md).
- Anchored on everything static.
- CastShadow off on small parts, foliage, background props and every invisible part.
- materials: built-in materials plus MaterialVariants for custom looks. SurfaceAppearance for pbr textures on meshes.
- reuse meshes and textures. the same mesh id used many times is cheaper than many unique meshes.
- packages keep shared kit pieces in sync across places.

## lighting, vfx and sound

- Lighting.Technology: Future for realistic local lights and shadows, ShadowMap for cheaper scenes.
- Atmosphere, Sky, Bloom, ColorCorrection, SunRays, DepthOfField set the mood. lighting changed by a LocalScript only changes for that player.
- client-side vfx for everything visual. the server tells clients what happened, each client draws it. effect design, particles, beams and cleanup: `roblox-vfx`.
- ParticleEmitter.LightInfluence defaults to 0 from Instance.new but 1 when inserted in Studio. set it explicitly in code.
- sounds played on the client stay on that client. sounds played on the server are heard by everyone. SoundGroups for volume categories (music, sfx, ui). sound design: `roblox-audio`.

## input

- Input Action System (InputContext, InputAction, InputBinding) for new gameplay actions that bind keyboard, gamepad and touch together. ContextActionService is the older way, fine in existing code. input design lives in `roblox-gameplay` input.md.
- UserInputService for raw input. UserInputService.PreferredInput (or LastInputTypeChanged) switches prompts and glyphs, see `roblox-ui` accessibility.md.
- GuiButton.Activated for ui clicks on every device.
- ProximityPrompt for world interaction. it handles keyboard, gamepad and touch. exploits can fire Triggered from any distance with no hold, so the server rechecks distance, hold time and state (`roblox-gameplay` interaction.md).

## performance and debugging

- developer console (F9): logs from client and server, memory, network.
- MicroProfiler (Ctrl+F6): per-frame cost, find what eats the frame.
- Script Profiler: cpu time per script/function.
- Stats and the network tab: replication traffic per remote.
- profile before optimising, and test on a low-end phone in the Device Emulator and a real device.
- common lag sources: too many unanchored parts, server tweens, per-frame remotes, Touched spam, per-frame spatial queries over the whole map, huge unions, unique meshes everywhere (a scene imported at once), too many shadow-casting lights, big lights that move, layered transparency, Humanoids on npcs that do not need them, server-side npc animation in crowds, connections and per-player tables never cleaned up.
- what to change for each, and why: [performance.md](performance.md). the settings audit: `roblox-verify` render-audit.luau.

## security

- assume every remote is called with the worst possible arguments, as often as possible.
- the server checks: ownership, distance (is the player near the thing), cooldowns, currency, item existence, state (is the door locked).
- never trust a client-sent price, damage number, position for a hit, or "i own this".
- datastore keys come from player.UserId on the server, never from a client argument.

## sources

- https://create.roblox.com/docs/llms.txt
- https://create.roblox.com/docs/en-us/studio/mcp.md
- https://create.roblox.com/docs/en-us/ai/accelerated-workflows.md
- https://devforum.roblox.com/t/assistant-updates-mesh-generation-new-mcp-server-tools-screenshot-tool-and-more/4527258
- https://github.com/Roblox/studio-rust-mcp-server (archived)
- https://create.roblox.com/docs/en-us/scripting/security/security-tactics.md
- https://devforum.roblox.com/t/common-beginner-client-server-mistakes/2426194
- https://devforum.roblox.com/t/stop-building-exploits-into-your-game-a-lesson-on-how-to-secure-your-server/1394825
- side files list their own sources.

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
