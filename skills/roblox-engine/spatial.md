# spatial queries, collision groups, pathfinding

read this when code asks "what is here", "is something in the way" or "how do i get there": hit detection, line of sight, placement checks, zones, npc movement.

## pick the query

| question | api | notes |
|---|---|---|
| thin line: bullet, aim, line of sight, ground probe | `workspace:Raycast(origin, direction, params)` | direction length is the range, max 15000 studs |
| a volume moving along a line: dash, big projectile, ledge check | `Spherecast(pos, radius, dir, params)` / `Blockcast(cframe, size, dir, params)` | radius max 256, box max 512, distance max 1024 |
| a weapon or model shaped sweep | `Shapecast(part, dir, params, cframeOverride?, sizeOverride?)` | max 1024. the cast part is always excluded. no terrain parts |
| what is inside this area now | `GetPartBoundsInBox` / `GetPartBoundsInRadius` | bounding boxes only: fast, loose for spheres, wedges, meshes, unions |
| what exactly touches this shape now | `GetPartsInPart(part, params)` | full geometry check, exact for any shape |
| which things of a kind exist | CollectionService tags | narrow by tag first, then by space |

- a cast returns nil on a miss. check for nil before reading `.Instance`, `.Position`, `.Normal`, `.Material` or `.Distance`.
- direction is an offset, not a target point: `(target - origin)`, or `unit * range`. passing a world position as the direction is the classic ray that hits nothing.
- casts never report parts already overlapping at the start. for a sweep that must count starting contact, run `GetPartsInPart` (or a bounds query) first, then the cast.
- on a client with streaming, queries only see streamed-in content ([streaming.md](streaming.md)).
- Touched is not a query. it misses fast parts, fires many times and costs physics. use it only for cheap, forgiving triggers.
- the old `FindPartOnRay*`, `FindPartsInRegion3*` and `IsRegion3Empty*` are deprecated.
- every WorldRoot has these methods, so a WorldModel inside a ViewportFrame can be queried too.

## params

- build RaycastParams / OverlapParams once per query path and reuse them. update the filter only when its members change.
- `FilterType = Enum.RaycastFilterType.Exclude` with the shooter's character, or `Include` with a small named root (a hitbox folder, the map). the filter covers descendants, so one folder or character is one entry.
- `params:AddToFilter(instanceOrList)` appends without rebuilding the array.
- `CollisionGroup = "Name"` makes the query obey that group's collision matrix. one setting replaces long exclude lists (projectiles ignore other projectiles and pickups).
- `RespectCanCollide = true` skips CanCollide=false parts. otherwise CanQuery decides: a part with CanQuery=false is invisible to every query. turn CanQuery off on decorative parts, and on vfx and invisible zone parts that queries should ignore.
- `IgnoreWater = true` on raycasts unless water should stop the ray.
- `OverlapParams.MaxParts` caps results (0 = no cap). set it when only "any hit" matters.
- results are parts. map part -> owning character with `part:FindFirstAncestorOfClass("Model")` plus a Humanoid check, and dedupe victims in a set.

## query rules

- the server re-runs or checks any query that decides damage, rewards or placement. client casts are aim hints.
- bound the candidate set first (tag, team, folder), then query space. a radius query over the whole map every frame is the classic server lag.
- fast projectiles: step a ray each frame from the last position to the next one (`artifacts/projectile-step.luau`), so nothing tunnels through thin walls.
- placement: snap, then `GetPartsInPart` with the candidate's hitbox against an Include list of the plot's placed items, then check the footprint stays inside the plot's bounds. the server repeats the same check before placing. the full placement flow is in `roblox-gameplay`.
- zones (player entered area): either a downward raycast with an Include list of zone floor parts, or a bounds query per zone at 5 to 10 hz. diff the set each tick and fire entered / left. clear a player's zones on death and leave. named zones that drive rules and presentation: `roblox-gameplay` artifacts/zones.luau.
- custom indexes (grid, quadtree, octree) only for many mostly-static things queried often (pickups, foliage, map markers). hide them behind Insert / Remove / Update / Query. a coarse grid of cells keyed by `math.floor(pos / cellSize)` beats a tree for most games.
- debug draws (ray beams, ghost boxes) sit behind a flag and clean themselves up.

## collision groups

- define every group and its matrix in one place, in one script. best at edit time (studio's Collision Groups editor). in code: one server startup pass, `RegisterCollisionGroup(name)` only when `IsCollisionGroupRegistered(name)` is false, then `CollisionGroupSetCollidable(a, b, false)` for each pair that passes through. registration spread over several scripts races: a part gets assigned a group that does not exist yet. matrix changes are server only.
- the methods live on PhysicsService and on every WorldRoot (`workspace:RegisterCollisionGroup`). a WorldModel can hold its own groups for its queries.
- registering, renaming and unregistering cost time that scales with the number of parts in workspace. never do it per round or per spawn.
- assign with `BasePart.CollisionGroup = "Name"`. `SetPartCollisionGroup` and `CreateCollisionGroup` are deprecated.
- groups are per part. a character needs every part set, including accessories and tools added later (DescendantAdded), and again on every respawn. see `artifacts/collision-groups.server.luau`.
- max 32 groups (`PhysicsService:GetMaxCollisionGroups()`). plan a small matrix: Players, Npcs, Projectiles, Pickups, Debris.
- CanCollide (physics contacts), CanTouch (Touched events) and CanQuery (spatial queries) are three separate switches. set each on purpose.
- CanTouch (on by default) decides if `.Touched` and `.TouchEnded` fire. a touch fires only when both parts have CanTouch on. connecting to a part with CanTouch off throws, and turning it off later disconnects the event.
- set CanTouch off on a part unless a script listens to its touches, or to touches from parts that hit it (a projectile's `.Touched` needs the wall it hits to have CanTouch on too). decide per part, colliding floors and walls included.
- the measured win is small and comes from CanTouch and CanCollide both off: those parts skip part to part collision work entirely. they are still hit by raycasts and overlap queries unless CanQuery is off too.
- `Workspace.TouchesUseCollisionGroups` makes touches follow collision groups: parts in non-colliding groups then skip touch events as well.
- collision groups shape physics and queries. they never replace server hit validation.
- NoCollisionConstraint disables collision between exactly two parts. use it for one-off pairs instead of a new group.

## network ownership

- unanchored parts near a player are simulated by that player's client unless set otherwise. that client can move them anywhere.
- `part:SetNetworkOwner(nil)` keeps gameplay-critical assemblies (npcs, physics puzzles, the ball in a sports game) on the server. it costs server cpu, so give cosmetic debris to clients.
- check `part:CanSetNetworkOwnership()` first: anchored and welded-to-anchored parts cannot be set. the server always owns anchored parts.
- setting the owner on one assembly sets it for every assembly in the mechanism. anchoring and unanchoring a lone assembly resets it to automatic, so set the owner again after unanchoring.
- a vehicle goes to its driver: `SetNetworkOwner(player)` when they take the seat, `SetNetworkOwnershipAuto()` when they leave. with automatic ownership the first passenger in can own the car and the driver's input lags.
- the server still checks what a client-owned assembly does (speed, position, where it may go). ownership is a latency choice, never trust.
- competitive games that must stop movement cheats use the server authority model instead (see `runtime.md`).

## movers

- constraint movers only: LinearVelocity, AngularVelocity, AlignPosition, AlignOrientation, VectorForce. BodyVelocity, BodyPosition, BodyGyro and BodyForce are deprecated.
- one Attachment per mover on the root part. RelativeTo / Mode settings decide world vs local space.
- for a one-shot knockback, `root:ApplyImpulse(mass * deltaV)` on the side that owns the part, instead of a mover left on for a few frames.
- zero horizontal velocity before a launch, so knockups go straight up.
- shorten dashes with a spherecast along the dash so they stop before walls.
- movers pressing into the floor store force and fling the body when released. lift slightly or cancel the force first.
- judge "airborne" by height above standing height, not by FloorMaterial alone.

## pathfinding

- `PathfindingService:CreatePath(params)` once per agent size, reused for every compute. params (defaults): AgentRadius 2, AgentHeight 5, AgentCanJump true, AgentCanClimb false, WaypointSpacing 4, Costs nil.
- match params to the rig: a 3 stud wide monster with radius 2 walks into walls and gets stuck in doorways.
- `pcall(path.ComputeAsync, path, start, goal)`, then only use waypoints when `path.Status == Enum.PathStatus.Success`. handle NoPath (pick a fallback goal or idle) and ClosestNoPath / ClosestOutOfRange.
- limits: start to goal straight-line distance at most 3000 studs, and a search budget of 20,000 nodes that open worlds and mazes hit well before that. long trips go through intermediate goals.
- compute from the ground. a path computed while the agent is falling starts from a guessed position.
- `path.Blocked:Connect(function(index)` fires when an obstacle lands on the path. recompute only if `index >= currentWaypointIndex`; blockages behind the agent do not matter.
- `waypoint.Action == Enum.PathWaypointAction.Jump` means set `humanoid.Jump = true` before moving on. `waypoint.Label` carries a PathfindingLink label for custom traversal.
- `Humanoid:MoveTo` gives up after 8 seconds and fires MoveToFinished(false). each waypoint gets its own MoveTo; add stuck detection (no progress for ~1s) that recomputes.
- costs: `Costs = { Water = 20, DangerZone = math.huge }`. material names and PathfindingModifier labels share the table. math.huge forbids, a high finite value makes "last resort".
- PathfindingModifier on an anchored, CanCollide=false, CanQuery=false volume: `Label` for costs, `PassThrough = true` to let paths go through doors that open.
- PathfindingLink between two attachments: ladders, jump gaps, teleporters. its Label shows up on the waypoint so the npc plays the right traversal.
- npc movement and pathing run on the server (`SetNetworkOwner(nil)` on the root). a client path preview is a hint.
- many npcs: stagger recomputes (each npc on its own offset, 0.5 to 2s apart), skip pathing when there is a clear raycast line to the goal, and move straight.
- see `artifacts/path-follower.luau`.

## sources

- https://create.roblox.com/docs/reference/engine/classes/WorldRoot.md
- https://create.roblox.com/docs/workspace/raycasting.md
- https://create.roblox.com/docs/workspace/collisions.md
- https://create.roblox.com/docs/characters/pathfinding.md
- https://create.roblox.com/docs/physics/network-ownership.md
