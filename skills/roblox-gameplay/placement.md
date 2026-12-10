# placement

build modes where the player places things in the world: on a grid or freely, on their own plot or anywhere they are allowed, plus ghost previews of what a purchase or attachment will look like. read when building placement, sandbox building, furniture or base editors, turret or trap placement, or purchase previews.

## one fit function

- the client ghost and the server both call the same snap and fit check ([artifacts/placement.luau](artifacts/placement.luau)). green on the client means the server accepts. a second, slightly different check is how "it was green but failed" bugs happen.
- grid placement: the client sends `(itemId, cellX, cellZ, turns)` as integers. the server rejects non-integers, NaN, out-of-range cells and turns outside 0 to 3, then rebuilds the CFrame itself. the client never sends a CFrame or a size.
- free placement (surfaces, walls, stacking, open world): the client sends a position and a yaw, quantized (about 0.25 studs and 15 degrees). the server checks both are finite, the spot is within reach of the character and inside an allowed region, raycasts itself to find the real surface and its normal, then builds the CFrame and runs the same fit check.
- footprint, model and price come from allowlisted config by id.
- the fit check: `GetPartBoundsInBox` over the footprint, shrunk about 0.2 studs so neighbours touching edge to edge do not count, with `RespectCanCollide` so decoration does not block.

## grid or free

- grid when things must line up (walls, floors, factory lines, tower defense lanes) or when saves and pathing need clean cells. free when placement is about expression (decor, camps, traps on any surface).
- a mix works: free inside a grid cell, or a grid with a fine sub-grid for decor.

## feel

- grid 4 studs for furniture and walls, 1 or 2 for small decor. footprints are whole cells.
- snap the footprint's edges to the grid, not its centre, so 2-wide and 3-wide items both line up.
- clamp to the allowed area (plot, claimed land, build zone), so the ghost stops at the edge and stays green.
- free placement aligns the item's up to the surface normal for things that stick (posters, lights, traps) and keeps it world-up for things that stand (furniture, turrets).
- grid placement rotates in quarter turns and swaps footprint width and depth on odd turns. free placement rotates in the quantized yaw steps.
- glide the ghost to the snapped cell with `1 - exp(-25 * dt)`. instant teleporting between cells reads as jitter.
- mouse aims at the cursor. touch and gamepad aim from the screen centre with a crosshair, place with a button.

## the ghost

[artifacts/placement-preview.client.luau](artifacts/placement-preview.client.luau) builds it.

- clone with every script removed before parenting. CanCollide, CanQuery, CanTouch and CastShadow off, anchored, transparency at least 0.4.
- tint with one Highlight: green when it fits, red when not. the confirm button also disables when it is red, so the state reads without color.
- ghosts are client-only instances, parented under the camera or a local folder.
- destroy on cancel, death, menu open, item change and server denial.
- purchase previews: the same ghost at the item's real final spot, shown when the player is near the buy button.

## persistence and edges

- save placements relative to their owner's plot or area (`{ itemId, cellX, cellZ, turns }`, or a local offset and yaw for free placement), never world positions, so a plot can move or swap slot. persistence goes through `roblox-platform`.
- on load, rerun the fit check. skip and refund anything that no longer fits after a config change.
- one item per request, rate limited. a held place button repeats at most 5 per second.
- moving and removing are requests too: the client names the placed item by its saved index, and the server checks the owner. a remove refunds a set share of the price, all of it within a few seconds of placing, so a misplace is free.
- cap placed items per plot in config and show it as used / limit. the cap bounds the save size, the part count and the rebuild time on join.
- build mode is its own input context and camera mode (`input.md`, `camera.md`): entering it swaps both, leaving it restores both, and death or a menu leaves it.
