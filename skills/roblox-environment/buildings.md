# buildings, floor plans and interiors

read when building or reviewing any building, interior or floor plan: the kit standard, the six-layer detail ladder, breaking the box, room planning with diagonal and curved walls, and building it in studio. composition, lighting and the **landmark ring** around the building are in SKILL.md.

## the kit standard

set the numbers before the first wall, write them in the **style brief**, and build every piece on them. starting numbers for a standard character (about 5 studs tall), tuned per style:

| thing | starting size |
|---|---|
| grid | 4 studs (matches terrain voxels), wall pieces 4, 8 and 16 wide |
| storey height | 14 to 16 studs floor to floor, ceilings 12 or more |
| door | 5 to 6 wide, 8 to 9 tall (4 wide is the minimum, and only for a back door) |
| hall | 8 or more wide, so a character fits with the camera behind it |
| window sill | 3 to 4 studs above the floor, the head of the window in line with the door head |
| wall | 1 stud thick, so recesses and frames have depth to work with |

- one piece per job (wall, wall with window, wall with door, corner, floor, roof run, roof end), each with 2 to 3 variants. a street is built from the kit, never from one-off walls.
- every piece is checked next to a standard character before it is duplicated. a wrong door height copied forty times is forty fixes.

done when a test room built from the kit closes with no gaps and no overlapping faces, and a character walks through its door with the camera following.

## the detail ladder

build a building in six layers, each kept in the next, and shot from the **shot list** after each (`roblox-plan` reference-examples image17):
1. proportions: footprint, floor heights, the window grid, bay widths, the roofline. the grid is right before any detail goes on it.
2. detail: sills, cornices, trims, balconies, a band at every floor line.
3. depth: windows and doors recessed, frames and beams proud of the wall, overhangs. the biggest single jump.
4. texture: a second material in patches where wear happens (the base, corners, under sills), grime decals.
5. personality: one unique feature per building (a mural band, a tower, a shopfront with awnings), picked from a list so neighbors differ.
6. surroundings and life: neighbors, street trees, pavement and kerb, planters, a lit window, a path to the door.

done per layer when its shot, next to the previous layer's on a comparison board (`roblox-verify`), shows the change from the street at player eye height. background-tier buildings stop at layer 3.

## breaking the box

a building reads as a box when it has one footprint, one roof pitch, one wall material and windows flush with the wall (image18, image19, image20). break each:
- split the footprint into wings, a tower or a chimney that rises through the roof. vary the rooflines: pitches, a gable, a dormer, a flared eave.
- a frame proud of the walls: posts at corners, beams at floor lines, braces in gables.
- a palette of 3 to 5 materials in one hue family, picked as a swatch before building and written in the style brief. the darkest on the base, the top and the frames. at most one saturated wall color per building.
- the house is built into its ground: a foundation that steps down the slope, with the terrain left as it lies.

## floor plans and interiors

plan an interior top-down before building it (`roblox-plan` reference-examples image21 to image26):
- rooms by function first: what each room is for, which rooms are public (entry, shop, hall) and which private (bedroom, storage, office). the front door opens into a public room or a hall, and private rooms sit behind it.
- each room reads by its props: a hearth and table is a kitchen, cots in rows are a ward. furniture against the walls, the center and a walking spine from the door kept clear.
- vary the shape. a rectangle with every wall straight reads as a box:
  - L, T and U footprints give more outer wall for windows and a sheltered yard in the corner.
  - a bay (three short walls at 45 degrees) on an outer wall makes a nook with light from three sides.
  - a diagonal wall cuts a corner into a nook, angles a stair, or faces a counter at the door. both sides of a diagonal are usable space: a dead triangle behind it means the wall is in the wrong place.
  - a curved wall softens an inner corner or wraps a special room (a tower, a ward, a shopfront). segments sized for the camera distance (8 or more per quarter circle up close), trim or posts at joints.
  - curved and angled furniture (a curved counter, a hexagon table) varies a straight room cheaply.
- rugs and floor patterns mark zones (where to stand, where to queue). light comes from windows on outer walls and from one source per room, with the brightest source deepest in, pulling the player across (a forge in the far corner).
- posts at every wall junction hide joins and add rhythm.
- a labelled cutaway (rooms named on a cut-open building, plus a small exterior view) is the best planning reference for a building: ask for one, or draw one, before a hero building (image26).

done when the plan names every room's function, marks the walking spine from the door, and shows every door and window, before any wall is placed.

## building it in studio

- walls on the kit grid; diagonals on a 45 degree snap (22.5 for a bay or octagon), so pieces line up.
- generate straight, diagonal and curved walls from plan points with [artifacts/wall-path.luau](artifacts/wall-path.luau): mitered joints, posts at sharp corners and door edges, lintels over doors.
- stairs walk on a ramp: an invisible wedge or sloped part carries the collision and the visible steps have collision off, so characters and cameras glide up. the same for kerbs and thresholds a character should cross without a hop.
- walk every room, hall and stair with a character and the camera following. a ceiling right above the head traps the camera.
- the roof lifts or fades when a player is inside (a local transparency toggle), or the camera is kept inside the room.
- window glass is one thin part per opening. glass stacked behind glass is layered transparency, drawn once per layer (`roblox-engine` performance.md).
- interior props nobody reaches (shelf clutter, ceiling beams, wall trim) have `CanCollide`, `CanTouch` and `CanQuery` off and `CastShadow` off when small.

## done

- the kit test room closes clean, and the building is made from kit pieces.
- one shot per ladder layer reached, on a comparison board, from the street at player eye height.
- the plan (rooms by function, spine, doors, windows) saved beside the shots.
- a character walks the full route: door, every room, every stair, with the camera never clipping a ceiling or wall.
- no dead triangles behind diagonals, no visible flat panels on curves at play distance, no z-fighting at wall joints.
