---
name: roblox-engine
description: Roblox engine and platform reference for agents. Use when writing or reviewing anything that touches Roblox APIs, client-server, remotes, datastores, characters, streaming, the studio mcp, or when unsure how Roblox behaves.
---

# roblox-engine

roblox platform knowledge for every kind of roblox work. where to look things up, how the engine expects things done, and the quirks that bite.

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
- tools as of 2026-12 (names change, so list the server's tools at the start of a session):
  - scripts: `script_read`, `multi_edit`, `script_search`, `script_grep`
  - run code: `execute_luau` with `datamodel_type` Edit, Client or Server
  - instances: `search_game_tree`, `inspect_instance`
  - playtest: `get_studio_state`, `start_stop_play`, `get_console_output`
  - screenshots: `screen_capture` (viewport capture with optional camera position and look-at target, can record video during playtest. stills are cheaper)
  - input: `character_navigation`, `user_keyboard_input`, `user_mouse_input`
  - assets: `search_asset`, `insert_asset`, `upload_image`, `store_image`
  - generation: `generate_mesh`, `generate_material`, `generate_procedural_model`, `generate_animation`, `generate_avatar`, `wait_job_finished`
  - places: `list_place`, `open_place`, `save_place` (never publishes), `close_place`, `list_roblox_studios`
  - docs: `http_get` (roblox doc urls only)
- every tool call takes a `studio_id`. closing a place can give the studio a new id.
- `screen_capture` is the main tool for screenshot-verification. set camera position + look-at for the fixed shot list.
- the old Roblox/studio-rust-mcp-server repo is archived. its tool names (`run_code`, `insert_model`) are outdated.

### tooling outside studio

- rojo: sync files on disk into studio, so code lives in git.
- wally or pesde: package managers.
- rokit: installs the toolchain versions per project.
- luau-lsp: types and autocomplete in the editor.
- selene: linter. stylua: formatter.
- lune: run luau scripts outside roblox (build scripts, some tests).
- tests: jest-lua or testez inside studio, run through `execute_luau` or a playtest.

### common libraries

pick one per job and stick with it.
- data: ProfileStore (session locking built in)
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

### where scripts go

- ServerScriptService: server Scripts and server-only modules. clients never see it.
- ServerStorage: server-only assets and modules.
- ReplicatedStorage: shared modules, remotes, assets both sides need.
- ReplicatedFirst: loading screen code that runs before anything else.
- StarterPlayerScripts: LocalScripts that run once per player session (systems, controllers).
- StarterCharacterScripts: scripts copied into every new character, re-run on every respawn.
- StarterGui: ScreenGuis copied into PlayerGui. ResetOnSpawn = true (default) recreates them on every respawn, so set it false for ui that keeps state.
- a ModuleScript required on the client and on the server is two separate copies with separate state.
- Script.RunContext (Server / Client / Legacy) can run a script from any location. prefer the standard folders above for readability.

### remotes

- RemoteEvent: one-way. RemoteFunction: request/response. UnreliableRemoteEvent: for high-rate stuff that can drop packets (look direction, visual effects).
- avoid server -> client RemoteFunction invokes. a client that never answers hangs the server thread.
- validate every argument on the server: type, range, nan/inf, instance belongs to the right place, player is allowed, cooldown not active. return a reason string on rejection.
- rate limit each remote per player.
- argument limits:
  - non-string table keys become strings (a {Instance: value} map breaks)
  - mixed array/dictionary tables lose data
  - metatables are dropped
  - functions cannot be sent
  - instances not replicated to the receiver arrive as nil
- send small data. ids and enums over full tables, deltas over full state.
- state that every client needs, especially on instances, goes in attributes or replicated values, not remotes.

### commands and replies

- for systems with many actions, send a numeric action plus a payload with a CommandId that only goes up per session. anything at or below the last id is a replay.
- every request gets a correlated reply, including refusals and no-op writes, so the client can confirm or roll back.
- count malformed payloads per window and warn once per window, never once per payload. a log flood is its own lag spike.
- when client and server disagree on timing (combo windows, cancels), the server recomputes from its own record, replies with the authoritative value, and the client resyncs.

### attributes

- Instance:SetAttribute / GetAttribute / GetAttributeChangedSignal. attributes replicate server -> client and stream in with their instance.
- supported types are primitives and roblox datatypes (string, number, boolean, Vector3, CFrame, Color3, etc). instances and tables are not supported.
- client-set attributes do not replicate to the server.
- good for: door state, item config, per-instance settings, tags of state. avoid for high-frequency values that change every frame.

### CollectionService tags

- tag instances (Door, Interactable, KillPart), then GetTagged + GetInstanceAddedSignal + GetInstanceRemovedSignal set up and clean up behaviour.
- tags replicate. with streaming, the client's added/removed signals fire as instances stream in and out, which makes tags the standard way to handle streamed instances.

### streaming

- with StreamingEnabled, the client only has parts of the map near the player. any client code touching the workspace must expect instances to be missing.
- use WaitForChild (with a timeout where it might never come), or tag signals, on the client.
- Model.ModelStreamingMode: Atomic (streams in whole), Persistent (always present for everyone), PersistentPerPlayer (present for chosen players).
- Player:RequestStreamAroundAsync before teleporting a player far away.
- the server always has everything. streaming never changes server code.

### client-claimed hits

- for melee, the client sweeps what it sees and sends the victims it hit. the server re-checks each one against its own positions, timing window and facing, with a slack of `math.min(player:GetNetworkPing(), 0.3)`.
- hitboxes the server builds from its own lagging copy of a client-moved character miss moving targets, especially when the active window is shorter than the ping.
- cap hits per victim and distinct victims per action, then send every accepted hit through the one shared hit resolver.

### replicated timers and secrets

- timed states store an end time from `workspace:GetServerTimeNow()` in an attribute. clients compute the remaining time themselves, with no per-frame traffic.
- unreleased or secret config stays in ServerStorage. each player is sent only the rows they own, as bundle/add/remove messages.
- replicated data updates say which top-level keys changed, and unchanged records keep their table identity, so listeners can skip work.

## players and characters

- Players.PlayerAdded can miss players already in game when the script starts (common in studio). also loop Players:GetPlayers() at startup.
- player.CharacterAdded fires on every spawn. the character is a brand new model each time, so anything holding the old character, Humanoid or Animator goes stale.
- LocalScripts in StarterPlayerScripts must handle respawning: listen to CharacterAdded (and handle player.Character already existing), rebind to the new Humanoid/Animator, and clean up connections on CharacterRemoving or Humanoid.Died.
- the same applies on the server for per-character setup.
- wait for parts with character:WaitForChild("Humanoid") / ("HumanoidRootPart"). they may not exist the instant CharacterAdded fires.
- R15 is the standard rig. R6 only when the game's style needs it.
- HumanoidDescription is the clean way to apply outfits and scale.
- Players.CharacterAutoLoads = false with player:LoadCharacter() gives full control of spawning (menus before spawn, custom respawn timers).

## data

### datastores

- use ProfileStore (or an equal session-locking library) for player data, never raw DataStoreService calls.
- session locking stops two servers loading the same player at once, which causes data loss and duplication.
- UpdateAsync over SetAsync for anything read-modify-write.
- save on PlayerRemoving, on autosave, and in game:BindToClose (the server gets about 30s on shutdown).
- datastore calls fail and are rate limited. wrap them in pcall, retry with backoff, and never retry forever.
- each key has a size limit (4 MB). keep data compact and versioned, with a migration step when the format changes.
- studio does not write to live datastores unless "Enable Studio Access to API Services" is on. then it writes to the real game's data, so use a separate test place or ProfileStore's mock mode.
- only types datastores can serialize go in saved data (no instances, no Vector3/CFrame directly, no mixed tables). convert to plain tables first.

### data sessions

- kick the player when their session is released elsewhere, unless they are mid-teleport.
- if the player left while their data was loading, release the session right away.
- migrations are gated by a save version number in the data.
- defaults are reconciled by deep copy, so two saves never share a nested table.
- tests that change data use a fixture save or a separate test place, never a live save. mock mode is a config flag, not code commented in and out.

### other data services

- MemoryStoreService: fast, expiring cross-server data (queues, matchmaking, short-lived leaderboards).
- MessagingService: cross-server messages (global announcements, cross-server trades with care).
- OrderedDataStore: persistent leaderboards.

### purchases

- MarketplaceService.ProcessReceipt is set once, on the server. it must be idempotent: grant only after the grant is saved, then return PurchaseGranted. returning NotProcessedYet makes roblox retry later.
- track handled receipt ids in the player's data, so a retried receipt never grants twice.
- gamepass ownership: UserOwnsGamePassAsync on the server, cached per session, plus PromptGamePassPurchaseFinished for live updates.

## scripting quirks and tricks

- use the task library (task.wait, task.spawn, task.defer, task.delay). wait(), spawn() and delay() are deprecated.
- put `--!strict` on new modules and type public functions. typeof() for roblox types, type() for plain lua types.
- Model:PivotTo / GetPivot over SetPrimaryPartCFrame (deprecated).
- every :Connect returns a connection. disconnect it (or use a Trove/Janitor) when its owner goes away, or it leaks.
- Destroy() on instances removes them and their connections. setting Parent = nil keeps them in memory if referenced.
- Touched is unreliable for anything important (fast parts skip it, it fires many times). use GetPartsInPart / spatial queries / raycasts for hit detection that matters.
- raycasts: RaycastParams with a filter list. filter out the shooter's own character.
- RunService: Heartbeat for general per-frame logic, PreSimulation/PostSimulation for physics-step work, BindToRenderStep / PreRender on the client for camera and visual updates.
- tweening on the server replicates every step and looks choppy. tween on the client, set the final state on the server.
- Parallel Luau: Actors + task.desynchronize for heavy independent work (pathfinding many npcs, procedural generation).
- HttpService requests only work on the server, with http requests enabled in game settings.
- player text (chat, names for pets, signs) must be filtered with TextService before other players see it.
- PolicyService for region rules (paid random items, ads, links).
- teleport data from the client is not trusted. pass anything important through the server or a datastore.

## physics

- set an npc's root network owner to the server (`SetNetworkOwner(nil)`) before applying impulses. otherwise a nearby client owns it and overwrites them.
- collision groups keep npc and player bodies from colliding when they should pass through each other.
- zero horizontal velocity before a launch, so knockups go straight up.
- shorten dashes with a spherecast so they stop before walls.
- movers pressing into the floor store force and fling the body when released. lift slightly or cancel the force first.
- judge "airborne" by height above standing height, not by FloorMaterial alone.

## animation

- play animations through the Animator inside the Humanoid (or an AnimationController for non-humanoids).
- the local player's character animations play on the client and replicate. npc animations play on the server.
- priorities, low to high: Core, Idle, Movement, Action, Action2, Action3, Action4. a higher priority overrides lower ones on the joints it animates.
- AnimationTrack:AdjustWeight blends tracks at the same priority. use it for aim/lean/run mixes.
- a keyframe row only drives the joints it has keys for. joints with no keys stay free for other animations to drive (legs-only run + upper-body aim).
- animations must be owned by the experience owner (the user or the group) or they will not play.
- load each animation once per Animator and reuse the track. do not reload every time it plays.
- markers (AnimationTrack:GetMarkerReachedSignal) time sounds, vfx and hit frames to the animation.

## building, models and assets

- 1 stud is roughly 0.28 m. a standard character is about 5 studs tall. check scale against a character.
- MeshParts for detailed models, parts for blockouts and simple kit pieces.
- CollisionFidelity: Box or Hull for most props, PreciseConvexDecomposition only where precise collision is needed. RenderFidelity Automatic for lod.
- turn CanCollide, CanTouch and CanQuery off on decorative parts that do not need them. this saves physics and query cost.
- Anchored on everything static.
- materials: built-in materials plus MaterialVariants for custom looks. SurfaceAppearance for pbr textures on meshes.
- reuse meshes and textures. the same mesh id used many times is cheaper than many unique meshes.
- packages keep shared kit pieces in sync across places.

## lighting, vfx and sound

- Lighting.Technology: Future for realistic local lights and shadows, ShadowMap for cheaper scenes.
- Atmosphere, Sky, Bloom, ColorCorrection, SunRays, DepthOfField set the mood. lighting changed by a LocalScript only changes for that player.
- ParticleEmitter:Emit(n) for bursts (muzzle flash, impact). Beam and Trail for tracers and swooshes.
- client-side vfx for everything visual. the server tells clients what happened, each client draws it.
- sounds played on the client stay on that client. sounds played on the server are heard by everyone.
- SoundGroups for volume categories (music, sfx, ui) and settings sliders.

## input

- ContextActionService for gameplay actions (binds keyboard, gamepad and touch buttons together).
- UserInputService for raw input and the active input type (UserInputService.PreferredInput / LastInputTypeChanged) to switch prompts.
- GuiButton.Activated for ui clicks on every device.
- ProximityPrompt for world interaction. it handles keyboard, gamepad and touch.

## performance and debugging

- developer console (F9): logs from client and server, memory, network.
- MicroProfiler (Ctrl+F6): per-frame cost, find what eats the frame.
- Script Profiler: cpu time per script/function.
- Stats and the network tab: replication traffic per remote.
- profile before optimising, and test on a low-end phone in the Device Emulator and a real device.
- common lag sources: too many unanchored parts, server tweens, per-frame remotes, Touched spam, huge unions, unique meshes everywhere, too many shadow-casting lights.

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
- https://create.roblox.com/docs/scripting/data/player-data-purchasing
- https://madstudioroblox.github.io/ProfileStore/troubleshooting
- https://devforum.roblox.com/t/session-locking-explained-datastore/846799
- https://devforum.roblox.com/t/common-beginner-client-server-mistakes/2426194
- https://devforum.roblox.com/t/stop-building-exploits-into-your-game-a-lesson-on-how-to-secure-your-server/1394825

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/remote-guard.luau](artifacts/remote-guard.luau): per-player rate limit and argument checks on a RemoteEvent
- [artifacts/character-lifecycle.client.luau](artifacts/character-lifecycle.client.luau): LocalScript that rebinds on every respawn and cleans up
- [artifacts/players-bootstrap.server.luau](artifacts/players-bootstrap.server.luau): PlayerAdded plus already-joined players, saving on leave and BindToClose
- [artifacts/process-receipt.server.luau](artifacts/process-receipt.server.luau): developer products granted exactly once
- [artifacts/hit-claim.luau](artifacts/hit-claim.luau): pure server check of a client-claimed hit: window, reach, height, facing
- [artifacts/command-intake.luau](artifacts/command-intake.luau): one remote per system: action routes, replay ids, rate limits, correlated replies, malformed budget
