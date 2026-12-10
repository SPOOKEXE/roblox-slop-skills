# terrain

smooth terrain by tool and by script. read when sculpting or generating landscapes, importing a heightmap, carving caves and craters, setting water, or recoloring and retexturing terrain materials. the look rules (slope, moisture, clusters, edges) are in SKILL.md under nature rules.

## terrain or parts

- terrain for ground, hills, cliffs, caves and water at landscape scale. it is one object, streams well, and gives free buoyancy, swimming and animated grass.
- parts and meshes for anything with hard edges or a set shape: roads, kerbs, paths with borders, buildings, rocks that need a silhouette.
- mix them: terrain ground, mesh rocks pushed into it, part roads laid on top with terrain flattened under them.
- terrain detail is 4-stud voxels. anything smaller than about 8 studs reads as a blob. use a mesh.

## by hand

- Generate tool for a quick biome base, or import a heightmap (bright = high) with an optional colormap for exact layouts. one heightmap pixel is 4 studs, up to 4096x4096 pixels, png or jpg. black and white span the height of the selection region, so set that height to the relief the plan calls for.
- a heightmap is the way to make terrain match a top-down sketch: paint the sketch's hills, valleys and flat build pads as grey levels, with every road and building pad a flat tone.
- sculpt with the brush tools: Draw and Sculpt (Ctrl subtracts, Shift smooths), Flatten for building pads and roads, Paint to set materials. smooth every cut.
- Sea Level fills or evaporates water in a box. far easier than painting water.
- wrap edits made by script in edit mode in a ChangeHistoryService recording so they can be undone.

## by script

- high-level fills for simple shapes: `FillBlock`, `FillBall`, `FillCylinder`, `FillWedge`, `FillRegion`. `FillBall(center, r, Enum.Material.Air)` carves a crater or a cave room.
- voxel APIs for exact control: `ReadVoxels` / `WriteVoxels` (material + occupancy), `ReadVoxelChannels` / `WriteVoxelChannels` (adds `LiquidOccupancy`, so one voxel can hold rock and water at a shoreline).
- voxel regions must be on the 4-stud grid (`Region3:ExpandToGrid(4)`), resolution 4, arrays sized exactly to the region, and under 4,194,304 voxels per call.
- partial occupancy on the surface voxel is what makes terrain smooth. writing only 0 and 1 gives stairs.
- generate in chunks (64 studs square) with `task.wait()` between them, seeded so the same seed rebuilds the same land (artifact).
- `ReplaceMaterial(region, 4, from, to)` for biome swaps and seasonal changes.
- copy a region with `CopyRegion` before a destructive edit if it must be restored (round reset, destructible ground), and put it back with `PasteRegion`.
- terrain edits at runtime happen on the server, except purely local effects.
- every edit goes through the fill and voxel apis above. the legacy cell apis (`SetCell`, `GetCell`, `SetCells`) belong to a terrain engine that was removed.
- `workspace:Raycast` hits terrain and returns `RaycastResult.Material`, so footsteps, spawns and scatter can read the ground type.

## materials and color

- `Terrain:SetMaterialColor(material, color)` recolors a material for the whole place. set it from the style brief palette: the default grass is too saturated for most styles.
- custom terrain looks: a MaterialVariant in MaterialService with a terrain base material (Grass, Rock, Sand), set as the override with `MaterialService:SetBaseMaterialOverride`.
- TerrainDetail children of a MaterialVariant (Top, Side, Bottom, at most one each) give different textures by face: dense grass on top, roots and soil on the sides.
- animated grass: `Terrain.Decoration` on, `GrassLength` 0.1 to 1. sway follows global wind (`workspace.GlobalWind`) and slows under reduced motion.

## water

- `WaterColor`, `WaterTransparency`, `WaterReflectance`, `WaterWaveSize` (max wave height in studs), `WaterWaveSpeed` on the Terrain object. calm lake: wave size 0.05 to 0.15. ocean: 0.5 or more.
- shallow-to-deep color comes from depth plus transparency about 0.3 to 0.6 over a light sand floor. a dark floor makes all water look deep.
- water is a terrain material, so a water part never behaves like terrain water. use terrain for anything swimmable.

## performance

- terrain cost scales with visible surface area and water, not with volume. huge flat oceans are cheap, complex cave networks are not.
- keep terrain inside the playable area plus a background ring. distant mountains can be low-detail meshes.
- after any generate or large fill, flatten under every road, pad and building footprint and re-check that no terrain pokes through road parts (the world audit in `roblox-verify`).
- grass decoration costs on low-end phones. check in the device emulator, and keep grass off areas players never see up close.
- with streaming on, terrain streams in by region like parts. cutscenes and teleports request the area first (`roblox-engine`).
