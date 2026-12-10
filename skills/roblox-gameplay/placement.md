# placement

build modes where the player places items on a plot, and ghost previews of what a purchase or attachment will look like. read when building placement, sandbox building, furniture or base editors, or purchase previews.

## one fit function

- the client ghost and the server both call the same snap and fit check (artifact). green on the client must mean the server accepts. a second, slightly different check is how "it was green but failed" bugs happen.
- the client sends `(itemId, cellX, cellZ, turns)` as integers. the server rejects non-integers, NaN, out-of-range cells and turns outside 0 to 3, then rebuilds the CFrame itself. the client never sends a CFrame or a size.
- footprint, model and price come from allowlisted config by id.
- the fit check: `GetPartBoundsInBox` over the footprint, shrunk about 0.2 studs so neighbours touching edge to edge do not count, with `RespectCanCollide` so decoration does not block.

## grid and feel

- grid 4 studs for furniture and walls, 1 or 2 for small decor. footprints are whole cells.
- snap the footprint's edges to the grid, not its centre, so 2-wide and 3-wide items both line up.
- clamp to the plot so the ghost never leaves it, rather than going red at the edge.
- rotate in quarter turns. swap footprint width and depth on odd turns.
- glide the ghost to the snapped cell with `1 - exp(-25 * dt)`. instant teleporting between cells reads as jitter.
- mouse aims at the cursor. touch and gamepad aim from the screen centre with a crosshair, place with a button.

## the ghost

- clone with every script removed before parenting. CanCollide, CanQuery, CanTouch and CastShadow off, anchored, transparency at least 0.4.
- tint with one Highlight: green when it fits, red when not. never color alone: the confirm button also disables when it is red.
- parent ghosts under the camera or a local folder, never somewhere the server replicates.
- destroy on cancel, death, menu open, item change and server denial.
- purchase previews: the same ghost at the item's real final spot, shown when the player is near the buy button.

## persistence and edges

- save placements as `{ itemId, cellX, cellZ, turns }` relative to the plot, never world positions, so a plot can move or swap slot. persistence goes through `roblox-platform`.
- on load, rerun the fit check. skip and refund anything that no longer fits after a config change.
- one item per request, rate limited. a held place button repeats at most 5 per second.
