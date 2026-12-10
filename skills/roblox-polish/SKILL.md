---
name: roblox-polish
description: Polish a Roblox piece up the three-step polish ladder (blockout, detail and vary, combine and layer), with polish tiers, stacked small-detail layers, game feel numbers and reusable kits. Use when polishing any Roblox build, model, ui, animation, effect or system, deciding how much polish a piece deserves, tuning hit feel and feedback (hitstop, camera kick, fov punch), or when work looks unfinished, default or cheap.
---

# roblox-polish

polish is the order work is finished in, and how far each piece goes. every **solvable piece** climbs the polish ladder as far as its **polish tier** says. each **ladder step** ends with `roblox-verify` (evidence) and `roblox-critic` (scores) before the next step starts.

how to build each kind of thing is in its domain skill (`roblox-environment`, `roblox-ui`, `roblox-vfx`, `roblox-animation`, `roblox-audio`, `roblox-gameplay`, `roblox-scripting`).

- [feel.md](feel.md): read when tuning how an action feels or how the game answers the player. the starting feel numbers (hitstop, the light-hit camera kick, hit flash, fov punch), squash and stretch, arrivals and exits, scaling feedback to the size of the event, and the feedback rules (tier steps change two channels, a miss stays quiet).

## order of work

1. set the piece's polish tier. done when `pieces.md` shows it.
2. climb the ladder one step at a time, to the last step the tier asks for. each step is done when its "done when" line holds, with shots.
3. clear the blemishes before stacking any finishing layer.
4. polish alone, then in place.
5. stop at the done bar.

## polish tiers

rank pieces by how much the player sees and uses them, and spend polish there:
- hero: spawn area, main streets, weapons in hand, main character animations, hud, main menu, shop. full ladder plus extra critic rounds.
- common: props and kit pieces used everywhere. full ladder once, then reused everywhere. polish pays most here, since every copy gets better.
- background: far buildings, skyline, out-of-reach areas. ladder up to step 2, judged only from player distance.

picking the tier:
- frequency counts as much as size. the action a player repeats a thousand times a session (the swing, the click, the pickup, the footstep) is hero even when it is small.
- the first minute is hero: the spawn view, the first interaction, the first reward. a player who leaves there never sees the rest.
- judge at the gameplay camera and at gameplay speed. detail that only shows in a fly-cam close-up is background, wherever it sits.
- raise the floor before the ceiling. a view is judged by its weakest visible piece, and one finished piece beside placeholders makes the placeholders look worse. bring everything in a shot list view to the same ladder step before any piece in it climbs higher.

## the ladder

1. blockout: the simple base. plain shapes, right scale, right layout, and working when it has a job to do.
   done when: a shot next to a standard character shows the scale is right, the footprint and layout are approved (the user for hero pieces, the critic for the rest), and the piece does its job in plain form (the door opens, the path is walkable, the screen flow clicks through).
2. detail and vary: add detail to the base, then make a few variants by changing some parts (worn, broken, taller, different trim).
   done when: every line of the piece's reference sheet, or of the **style brief** where it has none, is present on the base, and at least two variants exist that differ in shape or state. a tint is a recolor, never a variant.
3. combine and layer: combine the variants into clusters that look better together than any single piece, then stack the finishing layers (lighting, particles, foliage, sound, secondary motion).
   done when: the piece sits in its real scene and lighting, every finishing layer has a toggle and a toggle shot proving it helps, the frame rate holds the `roblox-verify` budgets, and the scores meet the critic's done bar for the tier.

each step locks facts the later steps never change. scale and footprint lock at blockout, structure and silhouette at detail and vary, finish at combine and layer. a later step that needs to change a locked fact goes back down the ladder. problems found late cost the most, so each step is clean before climbing.

the big jump in quality comes from step 3. one detailed piece looks fine. variants combined, with several finishing layers stacked on top, look awesome. example, a voxel world: flat colored cubes (1) -> textured blocks, trees, a hotbar (2) -> grass blades and flowers poking over block edges, soft lighting and shadows, detailed creatures, mixed biomes (3).

### the ladder per domain

- building: blocky placeholder parts for mass and layout (1) -> detailed kit pieces with variants (2) -> clusters, density, set dressing, lighting and atmosphere (3).
- city zones: districts as flat colored rectangles with main roads (1) -> block types, landmarks, side streets, what each zone is for (2) -> transitions between zones, variety per block, story spots, sightlines to landmarks (3).
- modeling (in blender): primitive silhouette (1) -> detail, materials, variants like clean/worn/broken (2) -> kits and combos (stacked crates, gun + scope + mag) shown in context (3).
- characters and creatures: a minimal body with simple eyes, no mouth and a small idle wobble (1). detailed faces built from parts fail first, so detail comes only after the minimal version is approved (2) -> accessories, expressions, secondary motion, shown in a group (3).
- animation: key poses (1) -> in-betweens and easing (2) -> secondary motion, layered with the animations that play at the same time (3).
- visual scripting and vfx (`roblox-vfx` has the per-effect ladder and beat sheets): the base feature working plainly (1) -> each visual feature added on its own (tweens, particles, sounds, camera shake), each with an enable/disable option (2) -> all features combined and tuned together (3). toggle layers on and off in screenshots to show each one helps.
- ui: grey wireframe mockup showing layout, hierarchy and flow, put in front of 3 to 5 fresh players with every hesitation written down (`roblox-ui` design.md) (1) -> styled components from the theme with every state, real fonts, icons and copy (2) -> transitions, press feedback, sounds, reward particles, ui reacting to gameplay (3).
- audio: the event list with one placeholder sound per event (1) -> final sounds with 3+ variations on every frequent one (2) -> layered events mixed across SoundGroups in a playtest (3).
- gameplay: the core loop playable in greybox (1) -> content kinds and their numbers in config (2) -> balance, feedback on every action ([feel.md](feel.md)) and the edge players (3).
- codebase: client/server/shared folders and module names as empty boxes, with what talks to what (1) -> each module with its interface, config and tests (2) -> modules linked with linked tests, profiling hooks and logging (3).

### show each step

take the same shots at the end of every step and keep them side by side on a comparison board (`roblox-verify`). each step should look clearly better than the one before. a step that looks no different was not worth doing, or was done wrong.

## blemishes come before layers

one blemish costs more than one missing detail: players forgive plain, and read broken as unfinished. before step 3 adds anything, walk the piece at player height and clear:
- z-fighting, gaps and visible seams between kit pieces, light leaking through corners.
- props floating above or sunk into the ground, parts clipping through each other.
- stretched or mis-scaled textures, tiling that repeats in plain sight.
- things that pop in or out with no transition, and animations that snap.
- scale that is off next to a standard character.
- leftovers: debug parts, helper beams, test buttons, placeholder text.

## replace the defaults

a default the player can see says nobody chose it. each one is replaced, or kept on purpose and noted in the style brief:
- the new-place Sky, Lighting and Atmosphere settings.
- medium grey smooth plastic parts and stud surfaces.
- the default font, the unstyled TextButton, the default cursor.
- the default ProximityPrompt look (`Style = Custom` and the game's own prompt ui).
- the default health bar, backpack and leaderboard, when the game has its own (`StarterGui:SetCoreGuiEnabled`).
- default character animations and character sounds.
- the legacy Fire, Smoke, Sparkles and Explosion objects.
- the default loading screen (`roblox-ui` flows.md) and the SpawnLocation decal.

hero views replace all of them. background pieces need only the ones seen from player distance.

## small details stack into the big picture

no single detail makes a scene. many small ones together do. check every finished piece against each layer and ask "would this layer make it better here?"
- lighting: `LightingStyle` (Realistic or Soft), sun angle and time of day, point/spot/surface lights on lamps, windows and fires, shadows, Atmosphere, Bloom, ColorCorrection, SunRays, DepthOfField.
- particles: dust, embers, ash, falling leaves, petals, fireflies, rain, snow, drifting fog, flies around trash.
- vfx: muzzle flashes, impacts and sparks, smoke, fire, trails and beams, hit flashes, camera shake, blur on hit.
- surface detail: decals and textures for grime, cracks, stains, puddles, wet surfaces, and material variation so no two surfaces read the same.
- small props: debris, litter, wires, signs, posters, plants growing through cracks.
- water and nature edges: foam where water hits rock, mist at waterfall bases, darker wet surfaces near water, caustics in shallow water, reeds and lily pads, moss on wet sides, rock clusters in mixed sizes.
- motion: swaying foliage and lights, flickering bulbs, spinning fans, drifting clouds, idle breathing and fidgets on characters.
- sound: ambient beds, positional sounds on props, feedback sounds on every action.
- ui feedback: hover states, button tweens, damage numbers, hit markers.

where the layers go:
- layers gather at the focal point and along edges, with quiet stretches between. the same detail density everywhere reads as noise, and a quiet area is what makes the rich one read.
- each layer gets its own enable/disable option ([artifacts/detail-layers.luau](artifacts/detail-layers.luau)) and a performance check, since particles, lights and shadows cost frame rate first.
- a layer stays only when its toggle shot looks worse with it off.

## polish alone, then in place

each piece gets critic rounds twice: isolated, then placed in its real surroundings. a wrecked car polished alone can be too clean, the wrong color for the district, or the wrong size next to the buildings. same for code: a module passing its own tests still needs the linked tests.

a set (five swords, eight pets, a row of shop icons) is judged item by item. keep the ones that work, redo the rest.

## when to stop

- the done bar for the tier is met: stop. polish past the bar on a common or background piece is spend taken from a hero piece.
- a round shows no visible difference on the comparison board: undo it. the next round changes something else.
- two failed rounds at one ladder step: stop tweaking and follow `roblox-critic` (research, then a new method).
- a layer breaks a performance budget: swap it for cheaper detail (`roblox-verify` performance), keeping the layers that carry the most.

## reuse

build pieces that other systems can reuse.
- set the standard first (the chassis, the rig, the size grid, the door hinge), then build variants on it. a piece is proven reusable once a second system uses it unchanged.
- scripting: modular code, adapters, isolated and testable modules, live vs mock.
- building: kit pieces on a size standard, props reusable across environments, procedural placement, the same meshes at different scale and rotation.
- modeling: shared parts across models (magazines, scopes, rigs), clonable armatures, geometry nodes for variants.
- animation: lower-body and upper-body tracks that combine, weights blended into new motion.
- ui: one theme module and shared components.

## done

done = the piece stands at the last ladder step its tier asks for (step 3 for hero and common, step 2 for background), with:
- a comparison board of every step from the same shot list cameras, each step visibly better than the last.
- the blemish list clear and no unchosen default in view.
- a toggle shot per finishing layer, and the frame rate inside the `roblox-verify` budgets with every layer on.
- critic scores at the done bar for the tier, alone and in place.
- for anything the player triggers: the feel checks in [feel.md](feel.md), with the feel handed to the user to try.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/detail-layers.luau](artifacts/detail-layers.luau): switch each detail layer (particles, lights, decals, small props, motion) on and off by tag, for toggle shots and graphics settings
