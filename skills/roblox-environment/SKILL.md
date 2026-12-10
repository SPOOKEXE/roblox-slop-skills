---
name: roblox-environment
description: Design and build Roblox environments and 3d models. Use when building maps, cities, terrain, interiors and floor plans (diagonal and curved walls), buildings, props or scene lighting, or modeling meshes in blender for Roblox (topology, edge flow, shading, triangle size, collision fidelity).
---

# roblox-environment

how to make a place look designed, believable and worth screenshotting. the polish ladder is in `roblox-polish`, checks in `roblox-verify`, scoring in `roblox-critic`. engine facts on parts, meshes, lighting and streaming are in `roblox-engine`.

## composition

- every main view has three depth layers: foreground frames the view (a rail, a portal, branches), midground holds the subject, background gives scale (mountains, skyline, moon, planet).
- one focal point per view, usually a landmark (windmill, statue, big tree, tower). everything else supports it.
- leading lines guide the eye and the player to it: rivers, paths, roads, walkways, fences, rows of lanterns.
- rhythm: repeated elements (arches, balconies, pillars, lanterns) make a space feel designed. break the rhythm once, at the focal point.
- symmetry for grand, sacred or formal spaces (cathedral, throne room, temple). asymmetry for nature and lived-in places.
- use height. stack spaces vertically where the theme allows (cliff villages, balconies, bridges between levels).
- a repeated accent color across the scene (red banners, pink blossoms) carries the eye from area to area.

## playable space

roads, bridges and caves built only to connect two points come out too thin to play in. build spaces for the things that move through them.
- size every path for the biggest thing that uses it: a road fits two vehicles passing plus a margin, bridges and gates fit the widest vehicle, doors and ceilings fit a character with the camera behind them. a roof right above the head traps the camera.
- judge from player eye height while walking and driving, never only from a top-down fly-over. canopies, leaf lines and ceilings sit above camera height.
- every building is enterable, a landmark, or cut. filler that no loop uses (a lone garage, a court, one boat in a yard) is clutter, and a swarm of builders multiplies it.
- density and spacing come first, in greybox: how many buildings, how big, how far apart, how long the walk or drive. each building's quality matters less than the layout.
- generated scatter stays off play paths: no props, roots or spawns on roads, trails and spawn pads. collision-heavy decor (roots, boulders) sits off the walking line or has collision off.
- variety is per zone: each biome has its own small set of plants, rocks and trail material. every kind mixed everywhere reads as noise.
- a zone's look (light, fog, color, ambience) is one row in the zone config (`roblox-gameplay` zones), so a new biome gets its mood without new code.

## lighting

- every light has a visible source: lantern, lamp, window, fire, chandelier, screen, sun or moon.
- warm against cool: warm practical lights against cool ambient (orange lanterns on a blue night), or a complementary accent (green lanterns in a red room).
- pools of light under each source with darker gaps between. evenly lit scenes look flat.
- golden hour and backlighting give silhouettes and rim light. pick the time of day per area on purpose.
- distance fades into haze and takes on the sky color (Atmosphere density and haze). the cheapest depth there is.
- god rays and mist only where light has something to pass through (trees, windows, waterfall spray).
- value contrast: the focal point is the brightest or the most contrasting thing in view.
- lighting and post-processing (Atmosphere, ColorCorrection, Bloom, shadows) get their own pass against a reference, owned by one session. effects added on the side of asset work fight each other.
- mood rules from the user ("this area is always dark") go in the style brief per zone and hold at every time of day.
- darkness, fog and density can rise with danger: the deeper area reads as threatening before any enemy appears (`roblox-gameplay` zones).
- what turns a flat scene into a finished one is usually light, not layout: a low sun from the side (form and long shadows on everything), haze pooled in valleys, a sky with structured clouds lit by the sun, ground cover at three heights (grass, shrubs and flowers, trees), and colored shadows (blue or green, never grey). `roblox-plan` reference-examples image13, image14 and image16 are before and after pairs.
- a warm golden grade on every zone reads as a filter. each zone gets its own grade in its config row.
- a light source can be the hazard: lava, fire or a reactor lights what is around it from below (image15). no ray tracing on roblox, so fake the bounce with a few large-range lights, shadows off, near the source.
- judge every lighting pass as a before and after pair from the same shot list camera (`roblox-verify` comparison boards).

## the landmark ring

every landmark brings what it needs to work, and what grows around it over time. ask "what does this need to function, and what would people build next to it?", then build that ring.
- windmill: wheat fields, a stream or road, miller's house, storage, cart path.
- cathedral: plaza, steps, stalls, graveyard, lodging.
- dock: shallow water, reeds, boats, crates, fish market, rope and nets.
- police station: parking, holding cells, a coffee shop nearby, patrol routes.
- zombie city hospital: abandoned ambulances, a military tent line, barricades. zombie city gun shop: broken windows, a looted street.

buildings fit their terrain: perched on cliffs, stilts in water, steps cut into slopes, walkways between rocks. buildings look built for a purpose: doors, stairs and windows at real heights for a standard character.

## buildings: the detail ladder

build a building in six layers, each kept in the next, and shot after each (`roblox-plan` reference-examples image17):
1. proportions: footprint, floor heights, the window grid, bay widths, the roofline. nothing else until these are right.
2. detail: sills, cornices, trims, balconies, a band at every floor line.
3. depth: windows and doors recessed, frames and beams proud of the wall, overhangs. the biggest single jump.
4. texture: a second material in patches where wear happens (the base, corners, under sills), grime decals.
5. personality: one unique feature per building (a mural band, a tower, a shopfront with awnings), picked from a list so neighbors differ.
6. surroundings and life: neighbors, street trees, pavement and kerb, planters, a lit window, a path to the door.

breaking the box (image18, image19, image20):
- split the footprint into wings, a tower or a chimney that rises through the roof. vary the rooflines: pitches, a gable, a dormer, a flared eave.
- a frame proud of the walls: posts at corners, beams at floor lines, braces in gables.
- a palette of 3 to 5 materials in one hue family, picked as a swatch before building and written in the style brief. the darkest on the base, the top and the frames. at most one saturated wall color per building.
- the house is built into its ground: a foundation that steps down a slope, never a flattened pad.

## floor plans and interiors

plan an interior top-down before building it (`roblox-plan` reference-examples image21 to image26):
- rooms by function first: what each room is for, which rooms are public (entry, shop, hall) and which private (bedroom, storage, office). the door opens into a public room or a hall, never straight into a bedroom.
- each room reads by its props: a hearth and table is a kitchen, cots in rows are a ward. furniture against the walls, the center and a walking spine from the door kept clear.
- vary the shape. a rectangle with every wall straight reads as a box:
  - L, T and U footprints give more outer wall for windows and a sheltered yard in the corner.
  - a bay (three short walls at 45 degrees) on an outer wall makes a nook with light from three sides.
  - a diagonal wall cuts a corner into a nook, angles a stair, or faces a counter at the door. both sides of a diagonal must be usable space, never a dead triangle.
  - a curved wall softens an inner corner or wraps a special room (a tower, a ward, a shopfront). segments sized for the camera distance, trim or posts at joints.
  - curved and angled furniture (a curved counter, a hexagon table) varies a straight room cheaply.
- rugs and floor patterns mark zones (where to stand, where to queue). light comes from windows on outer walls and from one source per room, with the brightest source deepest in, pulling the player across (a forge in the far corner).
- posts at every wall junction hide joins and add rhythm.
- a labelled cutaway (rooms named on a cut-open building, plus a small exterior view) is the best planning reference for a building: ask for one, or draw one, before a hero building (image26).

building it in studio:
- walls on the kit grid; diagonals on a 45 degree snap (22.5 for a bay or octagon), so pieces line up.
- generate straight, diagonal and curved walls from plan points with [artifacts/wall-path.luau](artifacts/wall-path.luau): mitered joints, posts at sharp corners and door edges, lintels over doors.
- doors 4 to 6 studs wide, halls wide enough for a character with the camera behind it, ceilings 12 studs or more. walk every room and stair with a character.
- the roof lifts or fades when a player is inside (a local transparency toggle), or the camera is kept inside the room.

## nature rules

- terrain follows height, slope and moisture: grass and plants low and flat, bare rock on steep faces, snow on peaks, moss and reeds where it is wet.
- edges are where detail lives: shorelines, cliff bases, the foot of buildings, where a path meets grass.
- water: color shifts from shallow turquoise to deep blue, with reflections, ripples, foam where it hits rock, and mist at waterfall bases.
- natural things come in clusters of mixed size: one big, a few medium, many small, partly buried. never a grid, never all the same size or rotation.
- rock formations (calcite spires, boulders, cliffs) come in groups with varied heights and lean, rising out of the ground or water.
- plants grow where they would really grow: lily pads and reeds in shallow still water, moss on the wet and shaded side, flowers in sunny clearings.

## terrain

- terrain for ground, hills, cliffs, caves and water. parts and meshes for anything with hard edges or a set shape (roads, kerbs, buildings, hero rocks). anything under about 8 studs is a mesh, since terrain voxels are 4 studs.
- generate or import a heightmap for the base, sculpt focal areas by hand, smooth every cut, then scatter props.
- recolor terrain materials from the style brief palette (`SetMaterialColor`). MaterialVariants with TerrainDetail give different top and side textures.
- water reads shallow over light sand and deep over dark floors. calm water uses a small wave size.
- [terrain.md](terrain.md): read when sculpting or generating terrain, scripting voxel edits, setting water, or retexturing terrain materials.

## story and wear

- every area answers "what happened here" (crashed cars, barricades, a last stand spot, abandoned bags).
- wear fits the story: grime, cracks, rust, broken glass, overgrowth, scorch marks.
- density: rich where the player looks, no empty patches the player walks through with nothing to see.

## building efficiently

- set size standards first (a grid, door and floor heights, a kit of wall pieces), then build variants on them.
- modular kit pieces and props specific to an environment, but reusable across environments.
- reuse the same meshes and primitives with different scale, rotation and color for variety. one mesh used many times is cheaper than many unique meshes.
- procedural placement by script for large areas (scatter rules for rocks, plants, debris), then hand-placed detail at focal points.
- blockouts and building kits can stay as studio parts. move a piece to blender when it needs shapes parts cannot make well.

## round-based levels

- swap the level behind a wall: during the podium or countdown the round seed already points at the next round (`roblox-gameplay` events.md), so the next course is built behind a "next round" wall and players never see it change.
- gates keep their rule in code and never toggle collision. only the signage changes (open, closed, countdown), so nobody is left inside collision that turned back on.
- world-space text (countdowns on walls, signs, scoreboards) uses a fixed pixels per stud (`SurfaceGui.SizingMode = PixelsPerStud`, about 50), so it keeps its size on any wall scale.
- a live display at a shop counter: a model with its root anchored, turning slowly (about 20 degrees per second) while an animation plays on its limbs. client only.

## 3d models in blender

- a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md). the builder works from the sheet's parts list, palette and signature details, with the image beside it.
- anything past simple part builds (organic shapes, weapons, vehicles, characters, detailed props) is modeled in blender through the blender mcp.
- modeling checks happen in blender: face orientation overlay for flipped normals, merge by distance for loose verts, applied transforms, clean uvs, bevels and modifiers applied before export.
- topology: loops follow the form, enough to read round and no more, quads on anything that deforms, a quad ring around round features on curved surfaces, swept shapes built as sweeps. [modeling.md](modeling.md): read when modeling curved, swept or deforming shapes, cleaning a sculpt or boolean, when shading looks dented or faceted, or when setting triangle density and collision.
- set the origin where roblox needs the pivot (a door's origin on its hinge, a gun's at the grip), so `:GetPivot()` and `:PivotTo()` work without fixes.
- take model shots from blender renders while iterating, then again in studio after import, since materials and lighting change.
- render cost: triangles sized for the distance they are seen at (about 8x8 pixels or more on screen), no slivers, visible caps triangulated with beauty before export, hidden faces deleted, big meshes split into chunks. triangle shape can matter as much as count (modeling.md, triangle size).
- collision chosen per piece for what players touch: Box for everything non-collide (plants, grass, wave meshes, trinkets, particle carriers) and small unreachable props, Hull for bumped props, invisible parts for big walkable pieces, Precise rarely (modeling.md, collision).
- export fbx (or obj / gltf), import with the 3d importer, check scale next to a standard character, and stay under roblox's per-mesh triangle limit (20,000).
- reuse in blender too: shared rigs and armatures, kit pieces in one .blend library, geometry nodes for variants, shared parts across models (one magazine for similar guns, one scope set for many guns, one human rig for all clothing).

## done

done = the full shot list from `roblox-verify`, every path walkable and drivable at its intended width, the world audit clean (nothing floating, paths and spawns clear, no terrain through roads, no z-fighting), and the result matches the style brief. models: shots from front, side, top and close-up, alone and in context, checked for normals, holes, z-fighting and scale, plus a wireframe and a glossy shot for curved or deforming models. changes between rounds shown on a comparison board.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/cluster-scatter.luau](artifacts/cluster-scatter.luau): mixed-size natural clusters dropped onto the ground, partly buried
- [artifacts/terrain-heightfield.luau](artifacts/terrain-heightfield.luau): seeded noise terrain written in chunks with materials by height and slope, and water below a set level
- [artifacts/wall-path.luau](artifacts/wall-path.luau): walls from plan points: straight, diagonal and arc runs, mitered joints, posts at corners and door edges, lintels over gaps
