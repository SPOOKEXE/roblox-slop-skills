# streaming and lod

read this when the place uses StreamingEnabled, the map is bigger than a few hundred studs, or client code reads anything in workspace.

## what streaming changes

- the client only has workspace content near its replication focus (the character's PrimaryPart by default). ReplicatedStorage and ReplicatedFirst are never streamed: always all there.
- the server always has everything. streaming never changes server code, only client assumptions.
- a streamed-out instance is parented to nil, not destroyed. the old parent gets ChildRemoved / DescendantRemoving. local-only property changes on it are lost when it streams back in.
- instances the client creates are never streamed out, unless parented under a server-created instance.
- client physics only simulates in streamed-in areas, even for persistent models.
- StreamingEnabled is set in studio. scripts cannot toggle it.

## workspace settings

| property | use | why |
|---|---|---|
| StreamingMinRadius | 64 (default) | never streams out inside it. raising it costs client memory |
| StreamingTargetRadius | 1024 (default), larger than min | the gap is the buffer for network pauses |
| StreamingIntegrityMode | PauseOutsideLoadedArea | pauses the player instead of letting them fall through unloaded ground |
| StreamOutBehavior | Opportunistic | streams out past the target radius without waiting for memory pressure (default LowMemory only does it under pressure) |
| ModelStreamingBehavior | Improved | models arrive with their non-part children when the first part is eligible. part-less models replicate at join and never stream out |
| PredictiveStreamingMode | Enabled | prefetches around spawn and recently left spots |

## Model.ModelStreamingMode

- Nonatomic (default): parts come and go one by one. never assume a sibling part exists.
- Atomic: all initial descendants arrive and leave together. `WaitForChild` the model, then its parts are there. use for anything client code walks into (doors, machines, npcs, vehicles).
- Persistent: sent after join, before `workspace.PersistentLoaded` fires, never streamed out. rare: only for things client code must always have (a global scoreboard model). every persistent model is memory on every phone.
- PersistentPerPlayer: persistent for players added with `Model:AddPersistentPlayer(player)`, atomic for everyone else (a player's own plot or house).
- assemblies stream as whole units with their constraints and attachments. anchored assemblies are the exception: only parts in range come in.
- setting a mode on a model only works under workspace. an atomic model in ReplicatedStorage gets no atomic replication.

## client patterns

- tags over paths. `GetTagged` + `GetInstanceAddedSignal` / `GetInstanceRemovedSignal` fire as tagged instances stream in and out, so one tag binder handles streaming for free (see `artifacts/tag-components.luau`).
- `WaitForChild(name, timeout)` with a timeout for anything that might never arrive. no timeout means a yield that can hang forever and a warning after 5s.
- `FindFirstChild` and nil checks on every workspace read in hot paths. never cache a part reference and assume it stays parented.
- for persistent models, wait for `workspace.PersistentLoaded` before reading them.
- teleporting a player far: `player:RequestStreamAroundAsync(position, timeout)` on the server first, then move them.
- extra foci (`Player.ReplicationFocus`, `AddReplicationFocus` / `RemoveReplicationFocus`) keep a second area loaded (a vehicle cam, a spectated arena). each one costs about as much server work as another player. remove them when done.
- remotes do not wait for streaming. an instance passed in a remote arrives as nil if that client has not streamed it in. send ids or positions for things that may be far away.
- client code that writes to streamed instances (local door state, local lighting on a part) re-applies on stream in, from attributes or its own state, because the write is lost on stream out.

## long and procedural levels

- the plan is the level, models are a view. store a long or generated course as numbers (segment offset, pitch, count, seed per segment). build models only inside a window around the action and destroy them behind it. live instance count stays flat however long the level is, and boot never builds the whole thing at once.
- on the server the window is the union of every player's window. each client builds only its own.
- move the replication focus to where the action is (`Player.ReplicationFocus` or a focus part), not only the avatar, when the player watches something far from their character.
- the thing the player watches move is, or is driven by, a replicated server-known entity. a client-only actor with the real character parked at the start forces focus hacks, rebuilding other players' actors on every client, spectator pose plumbing and server checks that cannot see the truth.

## lod and render cost

- `Model.LevelOfDetail = SLIM` builds a cloud-made composite of the whole model at several detail levels, cutting draw calls, triangles and memory at range. it needs StreamingEnabled, a place saved to roblox and team create, and only fits static models (no Humanoid inside). use it on landmarks, skyline buildings and dense static clusters.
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

- play solo with streaming on and the device emulator set to a low-memory phone. walk to the map edges and back.
- test stream out during the things that touch the world: camera modes, ui that points at parts, client pathing previews, interactions.
- studio's streaming debug overlay (and Stats in the f9 console) show what is loaded.

## sources

- https://create.roblox.com/docs/workspace/streaming.md
- https://create.roblox.com/docs/workspace/streaming/techniques.md
- https://create.roblox.com/docs/reference/engine/enums/ModelStreamingMode.md
- https://create.roblox.com/docs/reference/engine/enums/ModelLevelOfDetail.md
