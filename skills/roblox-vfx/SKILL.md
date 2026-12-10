---
name: roblox-vfx
description: Roblox visual effects (vfx) that read, sync and clean up, from the beat sheet to the performance budget. Use when making or reviewing particles, beams, trails, lightning, telegraphs, ability and hit effects, ui particles or ui interaction effects, when syncing an effect to animation, sound and the damage frame, or when effects leak, lag, pop, draw twice or fail to read.
---

# roblox-vfx

an effect tells the player what happened, where, and when it is safe again. pretty comes second. the polish ladder is in `roblox-polish`, capture steps in `roblox-verify`, scoring in `roblox-critic` with `rubrics/effects.md`. animation markers are in `roblox-animation`, sound layers in `roblox-audio`, press feedback in `roblox-ui`.

## side files

- [particles.md](particles.md): read before building or tuning any ParticleEmitter. property meanings, engine limits, starting recipes with numbers, flipbooks, textures, layering.
- [beams-trails.md](beams-trails.md): read when the effect is a line, a ribbon or moves on a path. lasers, tethers, slashes, tracers, lightning, and math paths (bezier, arc, ring, spiral).
- [choreography.md](choreography.md): read when the effect belongs to an ability or an animation. markers and fallbacks, the impact frame, camera, speed cues, telegraph timing across clients, worked examples.
- [ui-effects.md](ui-effects.md): read when the effect lives on a ScreenGui. 2D particles, hover and press effects, reveals, reward flights.
- [performance.md](performance.md): read before the first effect of a project and before calling any effect done. budgets, overdraw, graphics level scaling, distance, how cleanup and pooling are carried out, streaming, the review checklist.

## order of work

1. answer the brief.
2. write the **beat sheet**.
3. climb the ladder: blockout, detail and vary, combine and layer.
4. run the done checks.

particles come at step 3. an effect built before its beat sheet is pretty and says nothing.

## the brief

a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md): shapes, colors over time, timing per beat, sound. the beat sheet is written from it.

answer these first:
- trigger, and origin (hand attachment, mouse hit, target, ground, sky, ui object).
- who sees it: caster, victim, others.
- duration, element, **polish tier**, budget.
- what it must leave visible: the player's own character, enemy telegraphs, the aim point.

done when each line has a written answer at the top of the beat sheet.

## the beat sheet

the read comes first. the beat sheet lists what each beat looks like, its time in seconds, its sound, and what the gameplay does on that frame.
1. anticipation: origin, charge, telegraph, aim line. it says "something is coming, from here".
2. travel or build: projectile, wave, beam, growing ring.
3. impact: the brightest, biggest frame. flash, sparks, shake, sound, damage, all on the same frame.
4. dissipation: smoke, embers, fading ring, scorch mark. the longest and quietest beat. it says "it is over".

- a telegraph says when as well as where: an inner fill grows to the rim and touches it on the damage frame, so the player can time the dodge.
- a lingering field (fire patch, poison cloud, heal circle) shows its edge for its whole life and shows its end coming: it thins or pulses over its last 0.5s.
- the miss, the cancel and the blocked hit each get a line. they are the variants that get forgotten.

example, ice slam: pale blue ground ring grows over 0.25s (telegraph, exact hitbox radius) -> shards rise on a spiral and converge -> lift at 0.25s, slam and damage at 0.65s with a white flash, snow burst and a camera kick -> cracks and mist fade over 1.2s. half the shard count on low graphics.

done when every beat has its time, look, sound and gameplay event, the damage frame is named, and the total length fits the brief's duration.

## the ladder for an effect

1. blockout: neon parts or one plain emitter, tweened size and transparency, with the final timing, origin and hitbox size.
   done when: it plays in-game next to the animation, every beat lands on its beat sheet time, and the telegraph matches the hitbox drawn over it. timing, origin and hitbox lock here.
2. detail and vary: add each layer on its own (core flash, sparks, smoke, light, trail, shake, sound), each behind an enable/disable option (the detail-layers kit in `roblox-polish`). then variants: per element, crit, rarity, team, plus the miss and the cancel.
   done when: every layer has a toggle, every variant on the beat sheet exists, and the main shape still reads in a grayscale shot. shape and palette lock here.
3. combine and layer: all layers tuned together in the real scene and lighting, synced with animation and sound, tested on bright and dark backgrounds and at low graphics.
   done when: the done checks below pass.

### polish tiers for effects

- hero: signature abilities, ultimates, the main weapon's fire and impact, big rewards. 4 to 6 layers, full ladder, own variants, extra critic rounds.
- common: hit sparks, footstep dust, pickups, muzzle flashes. 2 to 3 layers, pooled, cheap, reused everywhere.
- background: ambient embers, waterfall mist, chimney smoke, fireflies. 1 to 2 low-rate layers, judged from player distance.

## timing

times at 60 fps. tune from these:
- player ability windup: 2 to 8 frames (0.03 to 0.13s). longer feels laggy.
- enemy telegraph: 0.4 to 0.8s for normal attacks, 1 to 1.5s for big ones. damage lands when the telegraph ends, never before.
- impact flash: 1 to 3 frames at full brightness, then gone.
- impact sparks: 0.15 to 0.35s lifetime.
- dissipation: 0.4 to 1.5s. scorch decals and cracks: 3 to 8s, then fade.
- hitstop, hit flash, camera kick and fov punch numbers: `roblox-polish` feel.md.
- fast in, slow out. a sharp attack and a long soft tail reads better than even speed.

## shape and color

- one main shape per effect (ring, slash arc, column, burst sphere). it must read in grayscale and at thumbnail size. layers support it, never compete.
- the main shape is often a mesh, with particles dressing it: a slash arc, a shockwave dome or a pillar as an anchored MeshPart (collision, touch, query and shadows off) tweened in size and transparency.
- size it against a standard character (about 5 studs tall): a common hit spans 2 to 4 studs, a hero impact 10 to 20.
- three colors: a near-white core, the main hue, a darker accent for contrast. value contrast matters more than hue.
- color language is fixed per game: each element has one palette, enemy danger has one color family, friendly effects another. shape carries the meaning too, so friend and enemy read apart in grayscale.
- the danger area drawn is the hitbox, drawn from the same geometry as the hit test, edge for edge.
- telegraphs are built from parts, decals or beams. particles thin out at low graphics levels, and a telegraph must look the same at every level.
- glow (additive) vanishes on bright backgrounds like sky, snow and sand. put a darker normal-blend layer under it so it reads on both bright and dark scenes.
- stacked additive layers clip to white and lose their hue. pure additive is for the short core; the main hue sits on a normal-blend or partly additive layer (LightEmission 0.3 to 0.7) that keeps its color when ten of them overlap.
- Neon parts lose their glow at low graphics levels. check the blockout shape there before relying on it.

starting palettes (core, main, accent), adjusted to the **style brief**:
- fire: pale yellow, orange, deep red and dark smoke.
- ice: white, pale cyan, deep blue.
- lightning: white, electric blue or violet, dark blue glow.
- poison: pale lime, acid green, dark purple.
- holy and heal: white, warm gold or soft green, pale cream.
- shadow and void: pale violet core, deep purple, black wisps (normal blend, since additive black is invisible).

## anatomy of a hit

a common-tier impact, every layer starting on the hit frame. counts and properties are the recipes in [particles.md](particles.md).
- core flash: additive, in front of the rest, gone within 0.1s.
- sparks: fast, high drag, falling, stretched along their travel, gone within 0.35s.
- dust or smoke: slow, lit by the scene, behind the flash, up to 1.5s.
- light: one PointLight, shadows off, faded out within 0.15s.
- sound, hit flash on the victim, hitstop, and camera feedback sized to the hit (`roblox-polish` feel.md).

a hero impact adds a shockwave ring, debris, a lingering mark and a second smoke layer. more of the same sparks only adds noise.

## templates

- effects live as templates in `ReplicatedStorage.VFX`, one Model each, with an invisible anchored PrimaryPart and Attachments holding the emitters, beams, trails, lights and sounds.
- authored in Studio, tuned by attributes (`EmitCount`, `EmitDelay`, `EmitDuration` on emitters, `MaxLifetime` and `PoolSize` on the Model), so tuning needs no code change. `vfx-player.luau` reads them.
- one template per effect variant family. a crit or rarity variant is a second template or an attribute, never a branch inside a giant do-everything config.
- combinations stay additive. actions x families (6 x 4) is one base timeline per action plus small per-family overrides (palette, texture, count): 6 timelines and 4 override rows in place of 24 hand-written timelines. asset ids live in one assets module.

## where effects run

- the server decides what happened. every client draws it. cosmetic particles exist on clients only.
- the caster draws their own effect at once on input. the server broadcast draws it for everyone else, and the caster ignores their own broadcast, so nothing is drawn twice.
- when the server refuses the action, the caster's client cancels its local effect through the cancel variant.
- the server sends a compact event: effect id, origin, target position (plus instance if any), seed, server start time (`workspace:GetServerTimeNow()`), variant. the effect itself is built on each client from its template.
- late clients skip beats already over: jump into the beat matching `now - startTime`, and skip the whole effect when it is older than its lifetime.
- the seed drives every random choice (lightning shape, shard angles) through `Random.new(seed)`, so all clients see the same shape.
- purely cosmetic events go through an UnreliableRemoteEvent. telegraphs that warn of damage go through a reliable RemoteEvent.

## crowded fights

ten players casting at once is the normal case, and the one that buries the read.
- the local player's own effects, and anything that can hurt them, play in full.
- other players' effects keep the main shape and the core flash, and drop or halve secondary sparks, smoke and lights. screen-level layers (shake, fov punch, hitstop) play only for the players the event involves.
- big friendly fields stay see-through enough that an enemy telegraph under them still shows.
- a repeating effect on one target (burn ticks, aura pulses, rapid hits) refreshes one copy. a new copy per tick stacks into a white blob.
- cap live copies per template (start at 8 for a common hit) and skip the newest when at the cap. telegraphs are exempt from every cap.

## cleanup

a beautiful leak is still a bug.
- every effect has a max lifetime: the longest particle lifetime, trail lifetime, sound length or tween, plus a small margin. destroy or return to the pool after it.
- end streams with `Enabled = false` and let particles fade out. destroying the emitter's parent kills live particles instantly, a visible pop.
- temporary attachments on `workspace.Terrain` are destroyed with the effect.
- a pooled or teleported object with a trail: disable the trail, move, `:Clear()`, then enable. any other order draws a line across the map.
- every connection made for the effect (markers, Heartbeat, Stopped) is disconnected when it ends or is cancelled.
- how to carry these out (Debris vs explicit cleanup, the shared fade, pooling, streaming, preloading): [performance.md](performance.md).

## principles

- depth layers: core flash, main shape, secondary sparks or shards, smoke and dust, light, screen layer (shake, fov, ui). build in that order.
- one focal point: the impact frame and its origin. the hit frame stays in clear view through every other layer.
- leading lines: trails, aim lines and charge motes point to where the hit will land.
- rhythm: a weapon's effects share a palette, shape and timing family, so a crit reads as the big version of the normal hit.
- every light has a source: a PointLight flash comes from the impact point, smoke comes from something burning.
- warm against cool: bright against dark, fast against slow, big against small.
- landmark ring: an ability brings its telegraph, cast, travel, impact, miss, cancel and end variants.
- edges hold detail: interrupted casts, the caster dying mid-cast, the target streaming out, ten players casting at once.
- clusters of mixed size: a few big sprites with many small ones. all one size looks like noise.
- nature rules: sparks fall and slow with drag, smoke rises and spreads, debris bounces, embers drift with wind.

## done

done = the `roblox-verify` capture of the effect plus these checks, each with its evidence:
- a frame strip from the player's view at gameplay distance (anticipation, impact frame, mid-dissipation, end), plus one close-up of the impact. freeze emitters with `TimeScale = 0` to hold the impact frame for the close-up.
- shot in the game's real lighting, over one bright and one dark background.
- seen from caster, victim and a third player.
- telegraphs: a shot with the hitbox drawn over the telegraph, edges matching, and damage landing on the frame the fill reaches the rim.
- a layer-toggle strip: each layer off once, to show it earns its place.
- synced: flash, sound and damage on the same frame, checked by stepping frames, not by feel.
- cast 100 times (and interrupted mid-cast 10 times): workspace descendant count and Terrain attachment count back to the start value, no errors in output.
- ten casts at once and the lowest graphics level in the Device Emulator: still reads, frame rate within the `roblox-verify` budgets.
- live particles, lights and beams within the budgets in [performance.md](performance.md), and its review checklist clean.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/vfx-player.luau](artifacts/vfx-player.luau): play effect templates by name with attribute-driven bursts, quality scaling, pooling and timed cleanup
- [artifacts/vfx-quality.luau](artifacts/vfx-quality.luau): one effects multiplier from the game's own effects setting (Low, Medium, High), plus the reduced motion check
- [artifacts/vfx-paths.luau](artifacts/vfx-paths.luau): bezier, ring and spiral sampling, fitting a Beam to a bezier, and a seeded lightning arc
- [artifacts/ability-timeline.luau](artifacts/ability-timeline.luau): run an ability's cues on animation markers with fallback times and clean cancel
- [artifacts/ui-particles.luau](artifacts/ui-particles.luau): pooled 2D ImageLabel particles with one shared update loop
- [artifacts/vfx-fade.luau](artifacts/vfx-fade.luau): one fade-out for any effect tree: scales Transparency sequences on emitters, beams and trails, fades parts and lights, then destroys
