---
name: roblox-environment
description: Roblox environments and 3d models, from greybox to lit and dressed. Use when laying out, building, lighting, dressing or reviewing a Roblox map, city, building, interior or floor plan (diagonal and curved walls), terrain, props, spawns and routes, or a round-based level, or when modeling meshes in blender for Roblox (topology, shading, triangle size, collision fidelity, export).
---

# roblox-environment

how to make a place look designed, believable and worth screenshotting, and play well from the player's eye height. the polish ladder is in `roblox-polish`, checks in `roblox-verify`, scoring in `roblox-critic`. engine facts on parts, meshes, lighting and streaming are in `roblox-engine`.

## side files

- [buildings.md](buildings.md): read when building or reviewing any building, interior or floor plan. the kit standard, the six-layer detail ladder, breaking the box, rooms by function, diagonal and curved walls, building it in studio.
- [levels.md](levels.md): read when placing spawns, laying out routes players must find their way through, building an arena or a round-based level, or putting text and displays in the world.
- [terrain.md](terrain.md): read when sculpting or generating terrain, scripting voxel edits, importing a heightmap, setting water, or retexturing terrain materials.
- [modeling.md](modeling.md): read "normals" before calling any model done. read the rest when modeling curved, swept or deforming shapes, cleaning a sculpt, boolean or generated mesh, when shading looks dented or faceted, when setting triangle density and collision, or when exporting from blender and importing into studio.

## order of work

a map, district or scene moves through these steps in order, and each ends with shots from the **shot list** (`roblox-verify`). a single prop or model follows "3d models in blender" instead.

1. read the brief: the **style brief**, the piece's **reference sheet**, the standing rules, and the loop's numbers from the plan (player count, travel time between key places, the largest vehicle). done when every **zone** in the piece has a purpose, a mood and a focal landmark written down.
2. greybox: plain parts for ground, paths, building masses and landmarks at final scale, with a standard character and the largest vehicle standing in it. done when every route has been walked and driven at player eye height, travel times match the plan, and the top-down and eye-height shots are taken. scale and layout lock here.
3. landmarks and rings: each landmark blocked in with its **landmark ring**, spawns placed ([levels.md](levels.md)). done when every structure is enterable, a landmark, or cut, and the spawn shot shows where to go.
4. first light: sun angle, atmosphere and one grade per zone, set on the greybox. light decides which detail is ever seen, so it comes before detail. done on a before and after board.
5. build: the kit standard, then buildings up the detail ladder ([buildings.md](buildings.md)), the terrain sculpt ([terrain.md](terrain.md)), models.
6. dress: nature rules, story and wear, scatter, then the final lighting pass with every source in place.
7. the done checks at the end of this file.

steps 2 to 4 are the blockout **ladder step** in `roblox-polish`, step 5 is detail and vary, step 6 is combine and layer. a later step that needs a new scale or layout goes back to step 2.

## composition

- every main view has three depth layers: foreground frames the view (a rail, a portal, branches), midground holds the subject, background gives scale (mountains, skyline, moon, planet).
- one focal point per view, usually a landmark (windmill, statue, big tree, tower). everything else supports it.
- leading lines guide the eye and the player to it: rivers, paths, roads, walkways, fences, rows of lanterns.
- rhythm: repeated elements (arches, balconies, pillars, lanterns) make a space feel designed. break the rhythm once, at the focal point.
- symmetry for grand, sacred or formal spaces (cathedral, throne room, temple). asymmetry for nature and lived-in places.
- use height. stack spaces vertically where the theme allows (cliff villages, balconies, bridges between levels).
- a repeated accent color across the scene (red banners, pink blossoms) carries the eye from area to area.
- silhouette first: squint at the far shot, or view it with lighting flattened. the skyline reads as distinct shapes of mixed height, with the landmark the tallest or the oddest.

## playable space

roads, bridges and caves built only to connect two points come out too thin to play in. build spaces for the things that move through them.

the default character, to size against (`StarterPlayer` character settings; a game that changes them writes its own numbers in the style brief):

| fact | default | what it sizes |
|---|---|---|
| height | about 5 studs | doors, ceilings, sills, rails |
| walk speed | 16 studs per second | travel time: a 30 second walk is about 480 studs |
| jump | about 7 studs high | ledges meant to block are 9 or more; gaps are sized in a playtest |
| max slope | 89 degrees | a character climbs almost any hill. a cliff that must block is near vertical or has an invisible wall |

- size every path for the biggest thing that uses it: a road fits two vehicles passing plus a margin, bridges and gates fit the widest vehicle, doors and ceilings fit a character with the camera behind them. a roof right above the head traps the camera.
- judge from player eye height while walking and driving. a top-down fly-over is for layout only: canopies, leaf lines and ceilings sit above camera height.
- every building is enterable, a landmark, or cut. filler that no loop uses (a lone garage, a court, one boat in a yard) is clutter, and a swarm of builders multiplies it.
- density and spacing come first, in greybox: how many buildings, how big, how far apart, how long the walk or drive. each building's quality matters less than the layout.
- generated scatter stays off play paths: roads, trails and spawn pads are clear of props, roots and spawns. collision-heavy decor (roots, boulders) sits off the walking line or has collision off.
- variety is per zone: each biome has its own small set of plants, rocks and trail material. every kind mixed everywhere reads as noise.
- a zone's look (light, fog, color, ambience) is one row in the zone config (`roblox-gameplay` zones), so a new biome gets its mood without new code.

## lighting

- every light has a visible source: lantern, lamp, window, fire, chandelier, screen, sun or moon.
- warm against cool: warm practical lights against cool ambient (orange lanterns on a blue night), or a complementary accent (green lanterns in a red room).
- pools of light under each source with darker gaps between. evenly lit scenes look flat.
- golden hour and backlighting give silhouettes and rim light. pick the time of day per area on purpose.
- distance fades into haze and takes on the sky color. the cheapest depth there is.
- god rays and mist only where light has something to pass through (trees, windows, waterfall spray).
- value contrast: the focal point is the brightest or the most contrasting thing in view.
- what turns a flat scene into a finished one is usually light, not layout: a low sun from the side (form and long shadows on everything), haze pooled in valleys, a sky with structured clouds lit by the sun, ground cover at three heights (grass, shrubs and flowers, trees), and colored shadows (blue or green, never grey). `roblox-plan` reference-examples image13, image14 and image16 are before and after pairs.
- each zone gets its own grade in its config row. one warm golden grade on every zone reads as a filter.
- mood rules from the user ("this area is always dark") go in the style brief per zone and hold at every time of day.
- darkness, fog and density can rise with danger: the deeper area reads as threatening before any enemy appears (`roblox-gameplay` zones).
- a light source can be the hazard: lava, fire or a reactor lights what is around it from below (image15). no ray tracing on roblox, so fake the bounce with a few large-range lights, shadows off, near the source.
- lighting and post-processing get their own pass against a reference, owned by one session. effects added on the side of asset work fight each other.
- judge every lighting pass as a before and after pair from the same shot list camera (`roblox-verify` comparison boards).

where each rule is set:

| rule | property |
|---|---|
| sun angle | `Lighting.ClockTime` and `GeographicLatitude` |
| colored shadows | `Lighting.OutdoorAmbient` tints outdoor shade. `Ambient` tints what the sky cannot reach (interiors), and stays at or below OutdoorAmbient per channel |
| sunlit tint | `Lighting.ColorShift_Top`, scaled by `Brightness` |
| haze and depth | `Atmosphere`: `Density` (how much distance hides), `Haze` and `Color` (the tint), `Decay` (the hue away from the sun) and `Glare` (glow around the sun), both needing Haze above 0, `Offset` (horizon silhouette against the sky, or blended into it) |
| sky | a `Sky` in Lighting, and a `Clouds` object parented to Terrain (it renders nowhere else) |
| grade | `ColorCorrectionEffect` per zone, `BloomEffect` kept low, `SunRaysEffect` only with something to pass through |
| look and quality | `Lighting.LightingStyle` (Realistic or Soft) and `PrioritizeLightingQuality`. they replace `Technology`, which is deprecated and cannot be set by script |

## the landmark ring

every landmark brings what it needs to work, and what grows around it over time. ask "what does this need to function, and what would people build next to it?", then build that ring.
- windmill: wheat fields, a stream or road, miller's house, storage, cart path.
- cathedral: plaza, steps, stalls, graveyard, lodging.
- dock: shallow water, reeds, boats, crates, fish market, rope and nets.
- police station: parking, holding cells, a coffee shop nearby, patrol routes.
- zombie city hospital: abandoned ambulances, a military tent line, barricades. zombie city gun shop: broken windows, a looted street.

done when the ring is written as a list before building, and every item on it is placed or cut on purpose.

## buildings

- buildings look built for a purpose: doors, stairs and windows at real heights for a standard character.
- buildings fit their terrain: perched on cliffs, stilts in water, steps cut into slopes, walkways between rocks.
- a building climbs the detail ladder in order: proportions, detail, depth, texture, personality, surroundings and life. depth (recessed windows, proud frames, overhangs) is the biggest single jump, and a box with flush windows is the usual failure.
- the kit standard, the full ladder, breaking the box, floor plans with diagonal and curved walls, and interiors: [buildings.md](buildings.md). read it before the first wall.

## nature rules

- terrain follows height, slope and moisture: grass and plants low and flat, bare rock on steep faces, snow on peaks, moss and reeds where it is wet.
- edges are where detail lives: shorelines, cliff bases, the foot of buildings, where a path meets grass.
- water: color shifts from shallow turquoise to deep blue, with reflections, ripples, foam where it hits rock, and mist at waterfall bases.
- natural things come in clusters of mixed size: one big, a few medium, many small, partly buried, each turned and leaning its own way.
- a grid is the first failure and even random spread is the second. real ground has dense clusters, thin edges and bare patches between them, so scatter by cluster ([artifacts/cluster-scatter.luau](artifacts/cluster-scatter.luau)) and leave ground empty on purpose.
- rock formations (calcite spires, boulders, cliffs) come in groups with varied heights and lean, rising out of the ground or water.
- plants grow where they would really grow: lily pads and reeds in shallow still water, moss on the wet and shaded side, flowers in sunny clearings.

## terrain

- terrain for ground, hills, cliffs, caves and water. parts and meshes for anything with hard edges or a set shape (roads, kerbs, buildings, hero rocks). anything under about 8 studs is a mesh, since terrain voxels are 4 studs.
- generate or import a heightmap for the base, sculpt focal areas by hand, smooth every cut, then scatter props.
- recolor terrain materials from the style brief palette (`SetMaterialColor`). MaterialVariants with TerrainDetail give different top and side textures.
- water reads shallow over light sand and deep over dark floors. calm water uses a small wave size.
- tools, voxel apis, limits and water settings: [terrain.md](terrain.md).

## story and wear

- every area answers "what happened here" (crashed cars, barricades, a last stand spot, abandoned bags).
- wear fits the story: grime, cracks, rust, broken glass, overgrowth, scorch marks.
- density: rich where the player looks, and something to see on every stretch the player walks through.

## building efficiently

- set size standards first (a grid, door and floor heights, a kit of wall pieces), then build variants on them.
- modular kit pieces and props specific to an environment, but reusable across environments.
- reuse the same meshes and primitives with different scale, rotation and color for variety. one mesh used many times is cheaper than many unique meshes.
- procedural placement by script for large areas (scatter rules for rocks, plants, debris), then hand-placed detail at focal points.
- blockouts and building kits can stay as studio parts. move a piece to blender when it needs shapes parts cannot make well.

## 3d models in blender

- a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md). the builder works from the sheet's parts list, palette and signature details, with the image beside it.
- anything past simple part builds (organic shapes, weapons, vehicles, characters, detailed props) is modeled in blender through the blender mcp.
- order: primitive silhouette checked next to a character-height reference, then forms and loops, then materials and wear, then variants (clean, worn, broken). the silhouette reads as the object in flat black before any detail is added.
- normals are proven with **facing shots** on every model: the face orientation overlay (no red) and backface culling (no holes), from all six sides, looked at before export and again in studio. blender draws both sides of a face and roblox does not, so a normal render hides flipped faces (modeling.md, normals).
- other modeling checks happen in blender: merge by distance for loose verts, applied transforms, clean uvs, bevels and modifiers applied before export.
- topology: loops follow the form, enough to read round and no more, quads on anything that deforms, a quad ring around round features on curved surfaces, swept shapes built as sweeps ([modeling.md](modeling.md)).
- set the origin where roblox needs the pivot (a door's origin on its hinge, a gun's at the grip), so `:GetPivot()` and `:PivotTo()` work without fixes.
- take model shots from blender renders while iterating, then again in studio after import, since materials and lighting change.
- render cost: triangles sized for the distance they are seen at (about 8x8 pixels or more on screen), no slivers, visible caps triangulated with beauty before export, hidden faces deleted, big meshes split into chunks. triangle shape can matter as much as count (modeling.md, triangle size).
- collision chosen per piece for what players touch: Box for everything non-collide (plants, grass, wave meshes, trinkets, particle carriers) and small unreachable props, Hull for bumped props, invisible parts for big walkable pieces, Precise rarely (modeling.md, collision).
- export fbx or gltf, import with the 3d importer, check scale next to a standard character, and stay under roblox's per-mesh triangle limit (20,000). settings and texture sizes: modeling.md, export and import.
- reuse in blender too: shared rigs and armatures, kit pieces in one .blend library, geometry nodes for variants, shared parts across models (one magazine for similar guns, one scope set for many guns, one human rig for all clothing).

## done

a scene, map or building, each with its evidence:
- the full **shot list** from `roblox-verify` (eye height, top-down, skyline, close-ups) in the game's real lighting, plus the spawn shot.
- every path walked and driven at its intended width, at player eye height, with travel times against the plan.
- the world audit summary line clean: nothing floating, paths and spawns clear, no terrain through roads, no z-fighting.
- a comparison board against the last round, and the reference side by side, with the reference sheet's signature details marked present or missing.
- the result checked line by line against the style brief: palette, materials, lighting mood per zone, detail level.
- part and triangle counts and frame rate inside the `roblox-verify` budgets.

a model:
- shots from front, side, top and close-up, alone and in context, in blender and again in studio.
- facing shots from all six sides with no red and no holes (modeling.md, normals).
- checked for z-fighting and scale next to a standard character.
- a wireframe and a glossy shot for curved or deforming models, and the checks list in modeling.md.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/cluster-scatter.luau](artifacts/cluster-scatter.luau): mixed-size natural clusters dropped onto the ground, partly buried
- [artifacts/terrain-heightfield.luau](artifacts/terrain-heightfield.luau): seeded noise terrain written in chunks with materials by height and slope, and water below a set level
- [artifacts/wall-path.luau](artifacts/wall-path.luau): walls from plan points: straight, diagonal and arc runs, mitered joints, posts at corners and door edges, lintels over gaps
