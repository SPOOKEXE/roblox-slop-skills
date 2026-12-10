# streaming and lod

read this when the place uses StreamingEnabled, the map is bigger than a few hundred studs, client code reads anything in workspace, or distant scenery needs lod.

## what streaming changes

- the client only has workspace content near its replication focus (the character's PrimaryPart by default). ReplicatedStorage and ReplicatedFirst are never streamed: always all there.
- the server always has everything. streaming never changes server code, only client assumptions.
- a streamed-out instance is parented to nil, not destroyed. the old parent gets ChildRemoved / DescendantRemoving. local-only property changes on it are lost when it streams back in.
- a reference the client kept to a streamed-out instance still reads, but returns the last replicated value, which can be arbitrarily old. re-find the instance instead of trusting the reference.
- instances the client creates are never streamed out, unless parented under a server-created instance.
- client physics only simulates in streamed-in areas, even for persistent models and locally created parts.
- StreamingEnabled is on by default in new places and is set in studio. game scripts cannot toggle it.

## workspace settings

set in studio (Properties, or `execute_luau` in Edit). game scripts cannot write them.

| property | use | why |
|---|---|---|
| StreamingMinRadius | 64 (default) | never streams out inside it. raising it costs client memory and server bandwidth |
| StreamingTargetRadius | 1024 (default), larger than min | the gap is the buffer for network pauses. smaller means less server work and memory |
| StreamingIntegrityMode | PauseOutsideLoadedArea | pauses the player instead of letting them fall through unloaded ground |
| StreamOutBehavior | Opportunistic | streams out past the target radius without waiting for memory pressure (default LowMemory only does it under pressure) |
| ModelStreamingBehavior | Improved | a model arrives with its non-part children when its first part is eligible, and leaves with its last part. part-less models replicate soon after join and never stream out. the default Legacy sends every model container at join |
| PredictiveStreamingMode | Enabled | prefetches along likely paths, at predicted spawns and on big focus jumps. Default behaves like Disabled |
| EnableSLIMAvatars | Enabled | far R15 player avatars render as cheap animated stand-ins instead of vanishing (see lod below) |

## Model.ModelStreamingMode

- Nonatomic (default): parts come and go one by one. never assume a sibling part exists.
- Atomic: all initial descendants arrive and leave together. `WaitForChild` the model, then its parts are there. use for anything client code walks into (doors, machines, npcs, vehicles).
- atomic covers the first replication only. an instance added under an atomic model later streams like any other, so code that adds parts at runtime still waits for them.
- Persistent: sent after join, before `workspace.PersistentLoaded` fires, never streamed out. rare: only for things client code must always have (a global scoreboard model). every persistent model is memory on every phone.
- PersistentPerPlayer: persistent for players added with `Model:AddPersistentPlayer(player)`, atomic for everyone else (a player's own plot or house).
- assemblies stream as whole units with their constraints and attachments. anchored assemblies are the exception: only parts in range come in.
- setting a mode on a model only works under workspace. an atomic model in ReplicatedStorage gets no atomic replication.
- structure models for streaming: one Model per prop or building piece, grouped by what is close together. one container Model holding every npc or prop streams badly and cannot use lod. keep hierarchies flat: a persistent model nested inside an atomic one makes the whole atomic model persistent.

## client patterns

- tags over paths. `GetTagged` + `GetInstanceAddedSignal` / `GetInstanceRemovedSignal` fire as tagged instances stream in and out, so one tag binder handles streaming for free (see `artifacts/tag-components.luau`).
- `WaitForChild(name, timeout)` with a timeout for anything that might never arrive. no timeout means a yield that can hang forever and a warning after 5s.
- `FindFirstChild` and nil checks on every workspace read in hot paths. never cache a part reference and assume it stays parented.
- for persistent models, wait for `workspace.PersistentLoaded` before reading them.
- teleporting a player far: `player:RequestStreamAroundAsync(position, timeout)` on the server first, then move them.
- extra foci (`Player.ReplicationFocus`, `AddReplicationFocus` / `RemoveReplicationFocus`) keep a second area loaded (a vehicle cam, a spectated arena). each one costs about as much server work as another player. remove them when done.
- remotes do not wait for streaming. an instance passed in a remote arrives as nil if that client has not streamed it in. send ids or positions for things that may be far away.
- client code that writes to streamed instances (local door state, local lighting on a part) re-applies on stream in, from attributes or its own state, because the write is lost on stream out.
- client-only copies are the exception, not a pattern. a local clone from ReplicatedStorage into workspace gets no server updates. a server instance the client destroys or reparents locally streams back in with its server state.
- client spatial queries (`Raycast`, `GetPartBoundsInBox`, `Model:GetBoundingBox`) only see streamed-in content. a query that must reflect the whole world (line of sight to a far target) runs on the server. bounds known at edit time are stored as attributes on the model and read from there.
- client pathfinding only sees streamed-in geometry and routes through walls that exist on the server. npc pathing runs on the server ([spatial.md](spatial.md)).

what stops working for a client when its part streams out:
- a Sound or AudioPlayer parented to it stops. ambience that must persist sits on a persistent model or outside workspace (SoundService).
- BillboardGuis, SurfaceGuis, Beams and Highlights adorned to it stop rendering.
- `Touched`, ProximityPrompts, ClickDetectors and DragDetectors on it do nothing for that player. interaction that must work from any range needs a persistent model or another mechanism.

## long and procedural levels

- the plan is the level, models are a view. store a long or generated course as numbers (segment offset, pitch, count, seed per segment). build models only inside a window around the action and destroy them behind it. live instance count stays flat however long the level is, and boot never builds the whole thing at once.
- on the server the window is the union of every player's window. each client builds only its own.
- move the replication focus to where the action is (`Player.ReplicationFocus` or a focus part), not only the avatar, when the player watches something far from their character.
- the thing the player watches move is, or is driven by, a replicated server-known entity. a client-only actor with the real character parked at the start forces focus hacks, rebuilding other players' actors on every client, spectator pose plumbing and server checks that cannot see the truth.

## lod and render cost

- `Model.LevelOfDetail = SLIM` builds a cloud-made composite of the whole model at several detail levels, cutting draw calls, triangles and memory at range, and keeps the model visible after it streams out. use it on landmarks, skyline buildings and dense static clusters.
- SLIM needs StreamingEnabled, a place saved to roblox (not a local file) and Team Create. only the user can publish and turn on Team Create.
- SLIM fits static models only: no Humanoid inside, no animation, no parts added, removed or changed at runtime. a part that changes goes in its own Model, added or removed whole. it reads Parts, MeshParts, unions, SpecialMeshes, Decals, Textures and SurfaceAppearances.
- group parts that belong together (all the parts of one car) in a Model, not a Folder, and keep each SLIM model to roughly 64 studs across, so the real model streams in as one piece. split bigger builds into modular models.
- generation is not instant: after enabling, publish or playtest, wait a minute or two and rejoin. the SlimTintMode debug view (developer console > DebugVisualizations, or Studio's Visualization Options) colors models by lod, data model state and transcoder status.
- `Workspace.EnableSLIMAvatars = Enabled` does the same for player avatars: standard R15 only. R6, npcs, custom proportions and changes made after `CharacterAppearanceLoaded` (tools, accessory swaps, Highlights) fall back to normal rendering. it shows only with two or more players, so test in a Server and Clients playtest.
- `StreamingMesh` is the legacy version: one coarse colored wrap with no textures, drawn outside the streaming radius. `Automatic` currently means disabled.
- composite meshes (SLIM and StreamingMesh) have no physics, collision or raycasts. gameplay never depends on what only the composite shows.
- `MeshPart.RenderFidelity = Automatic` (default) drops to generated lower detail past 250 studs and again past 500, each about half the triangles; best on untextured meshes. Precise only for hero meshes seen up close.
- per-mesh limit: 20,000 triangles.

impostor cards, for distant mass that SLIM does not cover (a forest ring, crowds of the same tree, a backdrop beyond the play space):
- a card is a flat mesh with a baked picture of the object on it. roblox has no custom shaders, so the multi-view and ray-marched impostors of other engines are out; crossed cards (two or three planes through the center) are the practical form and hold up from most side angles.
- bake the picture from the real model in the scene's light, with a normal map, and put both on a SurfaceAppearance (AlphaMode Transparency) so the card still takes the sun.
- trim the card to the silhouette with a few extra vertices instead of a square of mostly clear pixels. clear pixels still cost (overdraw); this is the one place more triangles makes it cheaper.
- every card shares one mesh and one atlas SurfaceAppearance, so a whole forest ring batches into few draw calls.
- cards live where the camera never gets close: past the playable edge, or swapped in by the client cull below at a range where the swap does not read. BillboardGui is not a card: it is unlit ui and costs like ui.
- judge the swap on a comparison board from the play camera: full model, card, and the two side by side at the swap distance.
- engine streaming plus imposters cover most worlds. build a custom client cull only when the profiler shows draw cost from tagged props that streaming keeps loaded (dense foliage inside the target radius).

custom client cull rules, when one is needed:
- the server owns the instances. the client only reparents its local view (into a cache folder under ReplicatedStorage and back). client-only visibility is never truth for gameplay or saving.
- index candidates by tag in a grid or quadtree on X/Z. query around the camera on a fixed cadence (4 to 10 hz), not every frame.
- render distance per tag (grass 150, bushes 300, trees 600 studs). above a speed threshold (fast vehicles) show only the cheapest tags.
- spread big reparent batches over frames (a few hundred per frame) to avoid hitches.
- only Models and BaseParts enter the index. reparenting can fail for constrained children (bones, attachments), so pcall it and skip the object.
- interiors are culled by zone (the player is inside a volume), not by distance.
- keep the active set as a set keyed by instance. `table.find` in a per-tick loop over thousands of entries is the classic stall.

## verify

streaming bugs show at the edge of the loaded area and during transitions, so a walk around spawn proves nothing.
- one pass with `StreamingTargetRadius` set to 64, the smallest loaded area, then back to the real value.
- play the full traversal: walk to the map edges and back, teleport between far areas, revisit an area after leaving it.
- use the things that touch the world during stream out: camera modes, ui that points at parts, client pathing previews, tools, weapons, interactions.
- read the output for `attempt to index nil with ...`: on a client it usually marks a missing WaitForChild or nil check.
- studio's streaming debug overlay (and Stats in the f9 console) show what is loaded. frame rate on a low-memory phone in the device emulator; memory only on a real device.
- done when every pass above ran with zero client errors and nothing the player uses went missing.

## sources

- https://create.roblox.com/docs/workspace/streaming.md
- https://create.roblox.com/docs/workspace/streaming/techniques.md
- https://create.roblox.com/docs/workspace/streaming/slim.md
- https://create.roblox.com/docs/reference/engine/enums/ModelStreamingMode.md
- https://create.roblox.com/docs/reference/engine/enums/ModelLevelOfDetail.md
