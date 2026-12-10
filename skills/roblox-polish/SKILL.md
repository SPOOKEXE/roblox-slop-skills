---
name: roblox-polish
description: Take a working Roblox piece to high polish through the three-step polish ladder, reusable kits and stacked small details. Use when polishing any Roblox build, model, ui, animation, effect or system, or deciding how much polish a piece deserves.
---

# roblox-polish

every **solvable piece** climbs the polish ladder. each **ladder step** ends with `roblox-verify` (evidence) and `roblox-critic` (scores) before the next step starts.

## the ladder

1. blockout: the simple base. plain shapes, right scale, right layout. scale is checked next to a standard character here.
2. detail and vary: add detail to the base, then make a few variants by changing some parts (worn, broken, taller, different trim).
3. combine and layer: combine the variants into clusters that look better together than any single piece, then stack the finishing layers (lighting, particles, foliage, sound, secondary motion).

each step locks facts the later steps never change. scale and footprint lock at blockout, structure and silhouette at detail and vary, finish at combine and layer. a later step that needs to change a locked fact goes back down the ladder. problems found late cost the most, so each step is clean before climbing.

the big jump in quality comes from step 3. one detailed piece looks fine. variants combined, with several finishing layers stacked on top, look awesome. example, a voxel world: flat colored cubes (1) -> textured blocks, trees, a hotbar (2) -> grass blades and flowers poking over block edges, soft lighting and shadows, detailed creatures, mixed biomes (3).

### the ladder per domain

- building: blocky placeholder parts for mass and layout (1) -> detailed kit pieces with variants (2) -> clusters, density, set dressing, lighting and atmosphere (3).
- city zones: districts as flat colored rectangles with main roads (1) -> block types, landmarks, side streets, what each zone is for (2) -> transitions between zones, variety per block, story spots, sightlines to landmarks (3).
- modeling (in blender): primitive silhouette (1) -> detail, materials, variants like clean/worn/broken (2) -> kits and combos (stacked crates, gun + scope + mag) shown in context (3).
- animation: key poses (1) -> in-betweens and easing (2) -> secondary motion, layered with the animations that play at the same time (3).
- visual scripting and vfx (`roblox-vfx` has the per-effect ladder and beat sheets): the base feature working plainly (1) -> each visual feature added on its own (tweens, particles, sounds, camera shake), each with an enable/disable option (2) -> all features combined and tuned together (3). toggle layers on and off in screenshots to show each one helps.
- ui: grey wireframe mockup showing layout, hierarchy and flow, put in front of 3 to 5 fresh players with every hesitation written down (`roblox-ui` design.md) (1) -> styled components from the theme with every state, real fonts, icons and copy (2) -> transitions, press feedback, sounds, reward particles, ui reacting to gameplay (3).
- codebase: client/server/shared folders and module names as empty boxes, with what talks to what (1) -> each module with its interface, config and tests (2) -> modules linked with linked tests, profiling hooks and logging (3).

### show each step

take the same shots at the end of every step and keep them side by side on a comparison board (`roblox-verify`). each step should look clearly better than the one before. a step that looks no different was not worth doing, or was done wrong.

## small details stack into the big picture

no single detail makes a scene. many small ones together do. check every finished piece against each layer and ask "would this layer make it better here?"
- lighting: Technology (Future/ShadowMap), sun angle and time of day, point/spot/surface lights on lamps, windows and fires, shadows, Atmosphere, Bloom, ColorCorrection, SunRays, DepthOfField.
- particles: dust, embers, ash, falling leaves, petals, fireflies, rain, snow, drifting fog, flies around trash.
- vfx: muzzle flashes, impacts and sparks, smoke, fire, trails and beams, hit flashes, camera shake, blur on hit.
- surface detail: decals and textures for grime, cracks, stains, puddles, wet surfaces, and material variation so no two surfaces read the same.
- small props: debris, litter, wires, signs, posters, plants growing through cracks.
- water and nature edges: foam where water hits rock, mist at waterfall bases, darker wet surfaces near water, caustics in shallow water, reeds and lily pads, moss on wet sides, rock clusters in mixed sizes.
- motion: swaying foliage and lights, flickering bulbs, spinning fans, drifting clouds, idle breathing and fidgets on characters.
- sound: ambient beds, positional sounds on props, feedback sounds on every action.
- ui feedback: hover states, button tweens, damage numbers, hit markers.

each layer gets its own enable/disable option and a performance check, since particles, lights and shadows cost frame rate first.

## starting feel numbers

tune from these, then adjust by feel in a playtest:
- hitstop: 0.05s on light hits, 0.09s on heavy hits. the attack track and its impact emitters freeze together (`AdjustSpeed(0)`, emitter `TimeScale = 0`).
- camera kick on light hits: 3 discrete offsets over 0.1s, then reset. no per-frame loop. slams and explosions use the trauma shake in `roblox-gameplay` camera.md, so the two never stack.
- hit flash: 0.07s white Highlight on the victim.
- fov punch: +4, eased back over 0.22s, with a flag so overlapping punches never ratchet the base fov.
- the attacking player draws their own impact at once. the server's confirmation only draws it for other players, so nothing is drawn twice.

## feedback rules

- chance-based procs and drops show an effect only on a hit. a miss is never advertised.
- stats show on the character: speed lines, aura and trail strength scale with the stat, so growth is visible without opening a menu.
- one feedback language across mechanics: every tap and hit uses the same pulse shape, and color tells mechanics apart.
- every tier step (rarity, level, evolution, a vehicle or tool upgrade) changes at least two channels: color, silhouette or size, idle motion, sound, vfx. a static rare item reads as broken, and tiers that differ only in tint read as the same thing.
- characters and creatures start minimal: simple eyes, no mouth, a small idle wobble. detailed faces built from parts fail first, so add detail only after the minimal version is approved.
- judge each item in a set on its own before rejecting the set. keep the ones that work, redo the rest.

## polish alone, then in place

each piece gets critic rounds twice: isolated, then placed in its real surroundings. a wrecked car polished alone can be too clean, the wrong color for the district, or the wrong size next to the buildings. same for code: a module passing its own tests still needs the linked tests.

## polish tiers

rank pieces by how much the player sees them, and spend polish there:
- hero: spawn area, main streets, weapons in hand, main character animations, hud, main menu, shop. full ladder plus extra critic rounds.
- common: props and kit pieces used everywhere. full ladder once, then reused everywhere. polish pays most here, since every copy gets better.
- background: far buildings, skyline, out-of-reach areas. ladder up to step 2, judged only from player distance.

## reuse

build pieces that other systems can reuse.
- set the standard first (the chassis, the rig, the size grid, the door hinge), then build variants on it. a piece is proven reusable once a second system uses it unchanged.
- scripting: modular code, adapters, isolated and testable modules, live vs mock.
- building: kit pieces on a size standard, props reusable across environments, procedural placement, the same meshes at different scale and rotation.
- modeling: shared parts across models (magazines, scopes, rigs), clonable armatures, geometry nodes for variants.
- animation: lower-body and upper-body tracks that combine, weights blended into new motion.
- ui: one theme module and shared components.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/detail-layers.luau](artifacts/detail-layers.luau): switch each detail layer on and off by tag, for screenshots and graphics settings
