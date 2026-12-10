# engine performance

read when a scene, npc crowd or network path is slow, before a content pass that adds many parts, npcs or effects, when picking settings for scenery, or when load time or memory is the problem. code-level tuning (hot loops, allocation, native, profiling labels) is in `roblox-scripting` performance.md, budgets and the audit in `roblox-verify`, mesh density and collision in `roblox-environment` modeling.md.

measure first: MicroProfiler and the dev console before and after each change, one change at a time. a fix is done when the before and after numbers are written down from the same spot and the same device. [render-audit.luau](../roblox-verify/artifacts/render-audit.luau) lists the settings below that cost frame time for nothing.

where the time goes, by MicroProfiler scope:

| scope | means |
|---|---|
| physicsStepped, worldStep | physics: too many simulated assemblies, constraints or precise collision |
| stepHumanoid, stepAnimation | humanoid control and animation: too many Humanoids or animated rigs |
| updateInvalidatedFastClusters (over about 4 ms) | rigs or avatars built or changed too often |
| ProcessPackets | incoming network: remotes and property changes |
| Allocate Bandwidth and Run Senders | outgoing replication on the server |

## scenery settings

- Anchored on every static part, so the engine skips physics simulation on scenery.
- CastShadow off on small parts, foliage, background props and every invisible part (carriers, hitboxes, zones). keep it on the pieces whose shadow reads (buildings, trees, characters, big props).
- CanCollide, CanTouch and CanQuery off where unused, and Box collision on anything non-collide (rules in [spatial.md](spatial.md) and `roblox-environment` modeling.md).
- Transparency is 0 or 1 wherever the look allows. overlapping partial transparency draws the same pixels again for every layer (overdraw). delete layered transparencies: stacked glass, fog cards and leaf planes over each other.
- big lights stay still. a large shadow-casting light that moves or changes range every frame redraws its shadows each frame. few shadow-casting lights, spread out, never dense clusters.
- RenderFidelity Precise only on hero meshes seen close; many Precise meshes is a known frame cost.
- physics stepping stays adaptive (`Workspace.PhysicsSteppingMethod`). Fixed steps every assembly at 240 hz, four times a frame.
- mechanisms keep few constraints, and ragdoll limbs get NoCollisionConstraints or limits so they do not collide with each other.

## draw calls and batching

- draw calls cost more than triangles. meshes batch into one draw call when they share the MeshId and the same SurfaceAppearance (or texture, or material).
- import each asset once and duplicate it in studio. importing a whole scene at once gives every copy its own MeshId, so nothing batches. the audit flags MeshParts with the same name and different MeshIds.
- decals, textures and particles batch poorly and add draw calls. watch them in dense areas.
- particle emitter property changes are costly. set them once per effect, not every frame (`roblox-vfx` performance.md).
- object density: if frame rate drops when the camera faces one area, that area has too many objects. thin it, merge kit pieces into fewer meshes, or make it a SLIM model ([streaming.md](streaming.md)).

## clusters and models

the engine groups parts into clusters for drawing. some changes force a rebuild:
- size and scale changes, and other property changes on parts in a cluster. keep them out of play, above all on many parts at once.
- too many parts in one Model: any change can rebuild the whole thing. split big builds into several Models by area or by piece.
- skinned MeshParts moving inside a Model with no Humanoid keep re-sorting into spatial clusters. putting a Humanoid in that Model forces one cluster for it, so moving stops causing rebuilds. only for skinned meshes that really move: it costs memory and loses the spatial gain. profile before and after.

## moving many parts

- batch transforms: `workspace:BulkMoveTo(parts, cframes)` for many loose parts, or one rig moved by its joints, instead of setting CFrame part by part in a loop.
- procedural animation (aim, lean, recoil, look-at) writes the joint's `Transform`, the property meant to change every frame, never `C0` and `C1`. R15 avatar joints are AnimationConstraints (C0 and C1 are read-only there), older and custom rigs use Motor6Ds: find the joint by class and multiply into `Transform` in PreSimulation on the client. IKControl does look-at and reach without joint math.
- attach extra parts (held items, effects) outside the avatar Model, welded or attached, not inserted into the character hierarchy after it spawns.

## humanoids and npcs

a Humanoid is expensive. per npc:
- no Humanoid when it is not needed. a static npc (shopkeeper, statue that waves) uses an AnimationController. a moving npc can use its own movement controller (constraint movers plus raycasts) with an AnimationController.
- when a Humanoid stays, disable every state it never uses with `Humanoid:SetStateEnabled` (Climbing for an npc that never climbs, Swimming away from water, and so on).
- animate npcs on the client in crowds: create the Animator on the client and play tracks there. the server skips the animation work and replication, and each client can animate only the npcs near it.
- pool npcs that respawn often: deactivate and park them, then reset and reuse, instead of destroying and cloning. building rigs and layered clothing is heavy.
- spawn npcs only when players are near, and remove or park them when players leave the range.
- an npc's hierarchy is finished before it spawns. adding parts, resizing or swapping accessories afterwards rebuilds its cluster each time.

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
- set `Workspace.PlayerCharacterDestroyBehavior` to Enabled, so the engine destroys the old character on every respawn and the Player object on leave. without it, destroy them yourself: `task.defer(character.Destroy, character)` on `CharacterRemoving` and `task.defer(player.Destroy, player)` on `PlayerRemoving`.
- per-frame work that cannot be removed is split: a 100 ms job run once a second is a visible stutter, the same job at 5 ms a frame is not. event-driven beats per-frame wherever an event exists.

## load time and memory

before play starts, the client downloads everything in ReplicatedFirst and ReplicatedStorage, the first contents of workspace, and whatever scripts preload.
- streaming on is the biggest lever for both join time and memory ([streaming.md](streaming.md)). few persistent models.
- ReplicatedStorage holds only what clients need at join. big models, maps and audio the player has not reached wait in ServerStorage and are sent when needed.
- ReplicatedFirst holds the loading screen and nothing else.
- `ContentProvider:PreloadAsync` only for the loading screen's images, key menu art and the spawn area. preloading every asset in the game is the common mistake.
- texture memory follows pixel count, not file size: 1024x1024 costs four times 512x512. 512x512 is enough unless the image fills much of the screen, 256x256 for minor ones. tint one texture with `SurfaceAppearance.Color` instead of uploading a copy per color. trim sheets and sprite sheets (`ImageRectOffset`, `ImageRectSize`) share one image across many surfaces.
- one upload per asset. the same mesh or image uploaded twice is two ids, loaded twice and never batched. packages keep ids shared.
- collision geometry is memory too: Default and Precise fidelity cost the most, Box the least ("PhysicsParts" in the memory view).
- audio loaded all at once is a quiet memory cost. load the sounds an area needs when the player gets there.
- Studio runs server and client in one process, so its memory readings run high and the device emulator does not model device memory. memory is judged on a real low-end device.

## workspace organisation

- folders in Workspace by area or system (Map, Props, Npcs, Effects, Zones), so streaming, audits and scripts have clear roots.
- CollectionService tags mark targets for systems (Door, Hazard, Pickup, Path) instead of name searches and deep paths ([runtime.md](runtime.md) tag components).
- keep Models sized to how they are used: one Model per prop or building piece, not one Model holding the whole map.

## sources

- https://create.roblox.com/docs/performance-optimization/improve.md
- https://create.roblox.com/docs/performance-optimization/design.md
- https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint.md
- https://create.roblox.com/docs/reference/engine/classes/BasePart.md (CanTouch)
