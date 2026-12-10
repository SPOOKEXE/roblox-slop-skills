# engine performance

read when a scene, npc crowd or network path is slow, before a content pass that adds many parts, npcs or effects, or when picking settings for scenery. code-level tuning (hot loops, allocation, native, profiling labels) is in `roblox-scripting` performance.md, budgets and the audit in `roblox-verify`, mesh density and collision in `roblox-environment` modeling.md.

measure first: MicroProfiler and the dev console before and after each change, one change at a time. [render-audit.luau](../roblox-verify/artifacts/render-audit.luau) lists the settings below that cost frame time for nothing.

## scenery settings

- Anchored on every static part, so the engine skips physics simulation on scenery.
- CastShadow off on small parts, foliage, background props and every invisible part (carriers, hitboxes, zones). keep it on the pieces whose shadow reads (buildings, trees, characters, big props).
- CanCollide, CanTouch and CanQuery off where unused, and Box collision on anything non-collide (rules in [spatial.md](spatial.md) and `roblox-environment` modeling.md).
- semi-transparent parts sparingly. overlapping partial transparency draws the same pixels again for every layer (overdraw). delete layered transparencies: stacked glass, fog cards and leaf planes over each other.
- big lights stay still. a large shadow-casting light that moves or changes range every frame redraws its shadows each frame. few shadow-casting lights, spread out, never dense clusters.
- RenderFidelity Precise only on hero meshes seen close; many Precise meshes is a known frame cost.

## draw calls and batching

- draw calls cost more than triangles. meshes batch into one draw call when they share the MeshId and the same SurfaceAppearance (or texture, or material).
- import each asset once and duplicate it in studio. importing a whole scene at once gives every copy its own MeshId, so nothing batches. the audit flags MeshParts with the same name and different MeshIds.
- decals, textures and particles batch poorly and add draw calls. watch them in dense areas.
- particle emitter property changes are costly. set them once per effect, not every frame (`roblox-vfx` performance.md).
- object density: if frame rate drops when the camera faces one area, that area has too many objects. thin it, merge kit pieces into fewer meshes, or make it a SLIM model ([streaming.md](streaming.md)).

## clusters and models

the engine groups parts into clusters for drawing. some changes force a rebuild:
- size and scale changes, and other property changes on parts in a cluster. avoid them during play, especially on many parts at once.
- too many parts in one Model: any change can rebuild the whole thing. split big builds into several Models by area or by piece.
- skinned MeshParts moving inside a Model with no Humanoid keep re-sorting into spatial clusters. putting a Humanoid in that Model forces one cluster for it, so moving stops causing rebuilds. only for skinned meshes that really move: it costs memory and loses the spatial gain. profile before and after.
- MicroProfiler tags `updateInvalidatedFastClusters` over about 4 ms usually mean avatars or rigs are being built or changed too often.

## moving many parts

- batch transforms: `workspace:BulkMoveTo(parts, cframes)` for many loose parts, or one rig moved by its joints, instead of setting CFrame part by part in a loop.
- procedural animation (aim, lean, recoil, look-at) writes `Motor6D.Transform`, not `C0` and `C1`, per the roblox performance docs. Transform is the property meant to change every frame.
- attach extra parts (held items, effects) outside the avatar Model, welded or attached, not inserted into the character hierarchy after it spawns.

## humanoids and npcs

a Humanoid is expensive. per npc:
- no Humanoid when it is not needed. a static npc (shopkeeper, statue that waves) uses an AnimationController. a moving npc can use its own movement controller (constraint movers plus raycasts) with an AnimationController.
- when a Humanoid stays, disable every state it never uses with `Humanoid:SetStateEnabled` (Climbing for an npc that never climbs, Swimming away from water, and so on).
- animate npcs on the client in crowds: create the Animator on the client and play tracks there. the server skips the animation work and replication, and each client can animate only the npcs near it.
- pool npcs that respawn often: deactivate and park them, then reset and reuse, instead of destroying and cloning. building rigs and layered clothing is heavy.
- spawn npcs only when players are near, and remove or park them when players leave the range.
- do not change an npc's hierarchy after it spawns (adding parts, resizing, swapping accessories) unless needed.

## replication

the server sends changes every frame; more data means more cpu on both ends.
- state on change, not every frame: replicate a character's state when it changes.
- deltas, not snapshots: send what changed (the bought item), not the whole inventory.
- tolerant high-rate updates (positions, aim, cosmetic state) go through UnreliableRemoteEvent, small (under 1000 bytes), at a fixed rate.
- remotes fired from player input have a throttle on the client and a rate limit on the server.
- visuals on the client: the server decides the outcome and sends the location; each client draws the explosion or spell. first-person view models never exist on the server.
- npc movement: replicate the waypoints or the target and a start time, and let clients interpolate, instead of syncing positions every frame.
- tweens run on the client. a server tween replicates the property every frame and jitters with latency; the server sets the final state.
- creating or destroying large instance trees (whole maps, big rooms) at runtime floods replication. load them in chunks over several frames, or keep them in the place and stream.
- strip Animation Editor metadata (the `AnimSaves` folders under rigs) before publishing, or every clone of that rig replicates it.

## frame events and memory

- expensive work on `RunService.PreAnimation`, `PreRender`, `PreSimulation`, `PostSimulation` or `Heartbeat` runs every frame. throttle it with an accumulator (5 to 20 hz for checks that do not need every frame, [runtime.md](runtime.md)) or move it to an event.
- a connection keeps its callback and everything it references alive until it is cleaned up. every connection ends one of three ways: `:Disconnect()`, `:Destroy()` on the instance that owns the event, or destroying the script it traces back to.
- tables keyed by player are cleared on `PlayerRemoving`. a table that only grows is a leak, and every loop over it gets slower.
- enable `Workspace.PlayerCharacterDestroyBehavior` so player objects and character models are destroyed automatically after a player leaves. without it, destroy them yourself: `task.defer(character.Destroy, character)` on `CharacterRemoving` and `task.defer(player.Destroy, player)` on `PlayerRemoving`.

## workspace organisation

- folders in Workspace by area or system (Map, Props, Npcs, Effects, Zones), so streaming, audits and scripts have clear roots.
- CollectionService tags mark targets for systems (Door, Hazard, Pickup, Path) instead of name searches and deep paths ([runtime.md](runtime.md) tag components).
- keep Models sized to how they are used: one Model per prop or building piece, not one Model holding the whole map.

## sources

- https://create.roblox.com/docs/performance-optimization/improve
- https://create.roblox.com/docs/performance-optimization/design
- https://create.roblox.com/docs/reference/engine/classes/BasePart (CanTouch)
