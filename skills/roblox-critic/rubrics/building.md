# building rubric

covers environments, architecture and city layout.

| metric | what it checks |
|---|---|
| composition | strong silhouettes, skyline, focal points, sightlines to landmarks |
| depth layers | every main view has a foreground, midground and background |
| layout and flow | paths make sense, everything walkable, players find their way without a map |
| architecture | buildings look built for a purpose (doors, structure, windows at real heights) |
| detail layers | proportions, detail, depth, texture, personality and surroundings all present; walls have depth, not flat boxes |
| floor plan | rooms by function, clear walking spine, varied shapes (L, bay, diagonal, curve) that each make usable space |
| landmark rings | each landmark has the surroundings it needs to work |
| storytelling | every area answers "what happened here" |
| density | rich where the player looks, no dead empty patches |
| diversity | district identity, variety between blocks, mixed props |
| consistency | one scale standard, one material language per area |
| light sources | every light has a visible source, pools of light with darker gaps |
| lighting and atmosphere | mood matches the style brief, readable in every play condition |
| edges and clusters | detail at edges, natural things in mixed-size clusters, nothing on a grid |

## common mistakes

- bad alignment: gaps, floating parts, z-fighting, clipping
- layouts that are not functional (doors too small, stairs too steep, dead ends)
- the same prop copy-pasted and recognisable in one shot
- flat even lighting with no sources
- empty patches between points of interest
- buildings with no surroundings that explain them
- a round's level rebuilt in view of players instead of behind a wall or countdown
- gates that toggle collision, trapping anyone standing in them
- world-space text that scales with its wall instead of a fixed pixels per stud
- paths built to connect points, not to play in: roads too thin for two vehicles, bridges narrower than the widest vehicle, ceilings that trap the camera
- filler structures no loop uses (a lone garage, a court, one boat), often added by builders working in parallel
- props, roots, lamps or spawns on roads and trails; terrain poking through road parts
- every plant and rock kind mixed everywhere instead of a set per zone
- a landmark with no reference that reads as a different building type
- box buildings: one footprint, one roof pitch, one wall material, windows flush with the wall
- detail added before proportions are right, so the grid is wrong under all of it
- every building on a street with the same personality feature
- interiors with every wall straight, furniture in the middle of rooms, a door opening into a bedroom
- diagonal walls that leave dead triangles; curves with too few segments, visible as flat panels
- the same warm grade on every zone; lighting judged without a before and after from the same camera
