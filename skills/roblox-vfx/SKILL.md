---
name: roblox-vfx
description: Design, build and ship Roblox visual effects, from the beat sheet to cleanup and performance. Use when making or reviewing particles, beams, trails, lightning, ability and hit effects, ui particles and ui interaction effects, or when effects leak, lag or fail to read.
---

# roblox-vfx

an effect tells the player what happened, where, and when it is safe again. pretty comes second. the polish ladder is in `roblox-polish`, capture steps in `roblox-verify`, scoring in `roblox-critic` with `rubrics/effects.md`. animation markers are in `roblox-animation`, sound layers in `roblox-audio`, press feedback in `roblox-ui`.

## the read comes first

before any particle, write a beat sheet for the effect: what each beat looks like, its time in seconds, and what the gameplay does on that frame.
1. anticipation: origin, charge, telegraph, aim line. it says "something is coming, from here".
2. travel or build: projectile, wave, beam, growing ring.
3. impact: the brightest, biggest frame. flash, sparks, shake, sound, damage, all on the same frame.
4. dissipation: smoke, embers, fading ring, scorch mark. the longest and quietest beat. it says "it is over".

a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md): shapes, colors over time, timing per beat, sound. the beat sheet is written from it.

answer these first: trigger, origin (hand attachment, mouse hit, target, ground, sky, ui object), who sees it (caster, victim, others), duration, element, **polish tier**, budget.

example, ice slam: pale blue ground ring grows over 0.25s (telegraph, exact hitbox radius) -> shards rise on a spiral and converge -> lift at 0.25s, slam and damage at 0.65s with a white flash, snow burst and a camera kick -> cracks and mist fade over 1.2s. half the shard count on low graphics.

## timing

times at 60 fps. tune from these:
- player ability windup: 2 to 8 frames (0.03 to 0.13s). longer feels laggy.
- enemy telegraph: 0.4 to 0.8s for normal attacks, 1 to 1.5s for big ones. damage never lands before the telegraph ends.
- impact flash: 1 to 3 frames at full brightness, then gone.
- impact sparks: 0.15 to 0.35s lifetime.
- dissipation: 0.4 to 1.5s. scorch decals and cracks: 3 to 8s, then fade.
- hitstop, hit flash and fov punch numbers: see `roblox-polish` starting feel numbers.
- fast in, slow out. a sharp attack and a long soft tail reads better than even speed.

## shape and color

- one main shape per effect (ring, slash arc, column, burst sphere). it must read in grayscale and at thumbnail size. layers support it, never compete.
- three colors: a near-white core, the main hue, a darker accent for contrast. value contrast matters more than hue.
- color language is fixed per game: each element has one palette, enemy danger has one color family, friendly effects another. shape carries the meaning too, never color alone.
- the danger area drawn is the hitbox, drawn from the same geometry as the hit test. never bigger, never smaller.
- glow (additive) vanishes on bright backgrounds like sky, snow and sand. put a darker normal-blend layer under it so it reads on both bright and dark scenes.

starting palettes (core, main, accent), adjusted to the **style brief**:
- fire: pale yellow, orange, deep red and dark smoke.
- ice: white, pale cyan, deep blue.
- lightning: white, electric blue or violet, dark blue glow.
- poison: pale lime, acid green, dark purple.
- holy and heal: white, warm gold or soft green, pale cream.
- shadow and void: pale violet core, deep purple, black wisps (normal blend, never additive black).

## anatomy of a hit

a common-tier impact, all on the hit frame. recipes with full numbers in [particles.md](particles.md).
- core flash: 1 to 2 particles, 0.06 to 0.1s, additive, ZOffset in front.
- sparks: 8 to 15, 0.15 to 0.35s, fast, high drag, falling, stretched along velocity.
- dust or smoke: 4 to 8, 0.8 to 1.5s, slow, lit by the scene, behind the flash.
- light: one PointLight, Range 10 to 16, faded out over 0.1 to 0.15s, shadows off.
- sound, hit flash on the victim, hitstop. camera kick only on heavy hits.

a hero impact adds a shockwave ring, debris, a lingering mark and a second smoke layer, not more of the same sparks.

## templates

- effects live as templates in `ReplicatedStorage.VFX`, one Model each, with an invisible anchored root part and Attachments holding the emitters, beams, trails, lights and sounds.
- authored in Studio, tuned by attributes (burst count, delay, stream duration, max lifetime, pool size), so tuning needs no code change. `vfx-player.luau` reads them.
- one template per effect variant family. a crit or rarity variant is a second template or an attribute, never a branch inside a giant do-everything config.
- combinations never multiply files. actions x families (6 x 4) is one base timeline per action plus small per-family overrides (palette, texture, count), never 24 hand-written timelines. asset ids live in one assets module.

## principles

- depth layers: core flash, main shape, secondary sparks or shards, smoke and dust, light, screen layer (shake, fov, ui). build in that order.
- one focal point: the impact frame and its origin. nothing hides the hit frame.
- leading lines: trails, aim lines and charge motes point to where the hit will land.
- rhythm: a weapon's effects share a palette, shape and timing family, so a crit reads as the big version of the normal hit.
- every light has a source: a PointLight flash comes from the impact point, smoke comes from something burning.
- warm against cool: bright against dark, fast against slow, big against small.
- landmark ring: an ability brings its telegraph, cast, travel, impact, miss, cancel and end variants. the miss and the cancel are the ones that get forgotten.
- edges hold detail: interrupted casts, the caster dying mid-cast, the target streaming out, ten players casting at once.
- clusters of mixed size: a few big sprites with many small ones. all one size looks like noise.
- nature rules: sparks fall and slow with drag, smoke rises and spreads, debris bounces, embers drift with wind.

## the ladder for an effect

1. blockout: neon parts or one plain emitter, tweened size and transparency, with the final timing, origin and hitbox size. timing, origin and hitbox lock here. play it in-game next to the animation before adding anything.
2. detail and vary: add each layer on its own (core flash, sparks, smoke, light, trail, shake, sound), each behind an enable/disable option (the detail-layers kit in `roblox-polish`). then variants: per element, crit, rarity, team. shape and palette lock here.
3. combine and layer: all layers tuned together in the real scene and lighting, synced with animation and sound, tested on bright and dark backgrounds and at low graphics. toggle each layer off in a screenshot to prove it helps.

## polish tiers for effects

- hero: signature abilities, ultimates, the main weapon's fire and impact, big rewards. 4 to 6 layers, full ladder, own variants, extra critic rounds.
- common: hit sparks, footstep dust, pickups, muzzle flashes. 2 to 3 layers, pooled, cheap, reused everywhere.
- background: ambient embers, waterfall mist, chimney smoke, fireflies. 1 to 2 low-rate layers, judged from player distance.

## where effects run

- the server decides what happened. every client draws it. the server never creates cosmetic particles.
- the caster draws their own effect at once on input. the server broadcast draws it for everyone else, so nothing is drawn twice.
- the server sends a compact event: effect id, origin, target position (plus instance if any), seed, server start time (`workspace:GetServerTimeNow()`), variant. never a cloned instance tree.
- late clients skip beats already over: jump into the beat matching `now - startTime`, and skip the whole effect when it is older than its lifetime.
- the seed drives every random choice (lightning shape, shard angles) through `Random.new(seed)`, so all clients see the same shape.
- purely cosmetic events go through an UnreliableRemoteEvent. telegraphs that warn of damage go through a reliable RemoteEvent.

## cleanup

a beautiful leak is still a bug.
- every effect has a max lifetime: the longest particle lifetime, trail lifetime, sound length or tween, plus a small margin. destroy or return to the pool after it.
- end streams with `Enabled = false` and let particles fade out. destroying the emitter's parent kills live particles instantly, a visible pop.
- temporary attachments on `workspace.Terrain` are destroyed with the effect.
- trails call `:Clear()` before a pooled object moves, or they draw a line across the map.
- every connection made for the effect (markers, Heartbeat, Stopped) is disconnected when it ends or is cancelled.
- full rules (Debris vs explicit cleanup, pooling, streaming, preloading): [performance.md](performance.md).

## done

done = the `roblox-verify` capture of the effect plus these checks, each with its evidence:
- a frame strip from the player's view at gameplay distance (anticipation, impact frame, mid-dissipation, end), plus one close-up of the impact. freeze emitters with `TimeScale = 0` to hold the impact frame for the close-up.
- shot in the game's real lighting, over one bright and one dark background.
- seen from caster, victim and a third player.
- a layer-toggle strip: each layer off once, to show it earns its place.
- synced: flash, sound and damage on the same frame, checked by stepping frames, not by feel.
- cast 100 times (and interrupted mid-cast 10 times): workspace descendant count and Terrain attachment count back to the start value, no errors in output.
- ten casts at once and the lowest graphics level in the Device Emulator: still reads, frame rate within the `roblox-verify` budgets.
- live particles, lights and beams within the budgets in [performance.md](performance.md).

## when to read the side files

- [particles.md](particles.md): building any ParticleEmitter. property meanings, starting recipes with numbers, flipbooks, layering.
- [beams-trails.md](beams-trails.md): lines, ribbons, tethers, lasers, lightning, slashes, and math paths (bezier, arc, ring, spiral).
- [choreography.md](choreography.md): syncing an ability's vfx with animation markers, sound, camera and hitstop, and multiplayer timing.
- [ui-effects.md](ui-effects.md): 2D particles and interaction effects on ScreenGuis.
- [performance.md](performance.md): budgets, overdraw, graphics level scaling, pooling, cleanup and the review checklist.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/vfx-player.luau](artifacts/vfx-player.luau): play effect templates by name with attribute-driven bursts, quality scaling, pooling and timed cleanup
- [artifacts/vfx-quality.luau](artifacts/vfx-quality.luau): one effects multiplier from the player's graphics level, an in-game setting and reduced motion
- [artifacts/vfx-paths.luau](artifacts/vfx-paths.luau): bezier, ring and spiral sampling, fitting a Beam to a bezier, and a seeded lightning arc
- [artifacts/ability-timeline.luau](artifacts/ability-timeline.luau): run an ability's cues on animation markers with fallback times and clean cancel
- [artifacts/ui-particles.luau](artifacts/ui-particles.luau): pooled 2D ImageLabel particles with one shared update loop
- [artifacts/vfx-fade.luau](artifacts/vfx-fade.luau): one fade-out for any effect tree: scales Transparency sequences on emitters, beams and trails, fades parts and lights, then destroys
