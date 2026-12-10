# particles

world-space ParticleEmitter work. 2D particles on ScreenGuis are in [ui-effects.md](ui-effects.md). budgets and graphics scaling are in [performance.md](performance.md).

## where the emitter lives

- parent to an Attachment for an exact origin and direction (hand, muzzle, impact point). particles emit along the attachment's +Y (EmissionDirection Top by default).
- parent to a BasePart when the volume matters: Shape (Box, Sphere, Cylinder, Disc), ShapeStyle (Volume or Surface), ShapeInOut (Outward, Inward, InAndOut), ShapePartial (cylinder: top radius, 0 is a cone; disc: inner radius, 1 is the rim only; sphere: 0.5 is a half dome). Disc with ShapePartial 1 and Outward makes a ring burst.
- effect host parts: Anchored, CanCollide, CanTouch and CanQuery off, Transparency 1, CollisionFidelity Box when the host is a MeshPart. a host that only carries emitters around is better as an Attachment, unless the emitter needs the part's volume shape.
- LockedToPart = true when particles must ride with a moving parent (aura on a running character). VelocityInheritance 0.3 to 1 for exhaust and dust that trails behind instead.

## burst vs stream

- burst: `Enabled = false`, `Rate = 0`, call `:Emit(count)` on the hit frame. impacts, muzzle flashes, explosions, reward pops.
- stream: `Enabled = true` with a Rate for charge-ups, auras, fire, smoke. stop with `Enabled = false` and let particles expire.
- live particles: a stream holds about `Rate x Lifetime.Max`, a burst holds its Emit count. budget with these numbers.
- `:Clear()` is a hard cut. it is for resetting a pooled effect or hiding on purpose.
- streams use Enabled and Rate; `:Emit` is for bursts and emit-over-distance. a hand-rolled pump (calling `:Emit` from Heartbeat to fake a stream) ties the rate to frame rate and fights the quality multiplier.
- emit over distance for fast movers: count studs moved since last frame and `:Emit(math.floor(studs * perStud))`, carrying the remainder. a fixed Rate leaves gaps behind fast objects.

engine limits:
- one emitter makes at most 400 particles per second, 100 on mobile. a heavier stream is several emitters, or a better texture at a lower Rate.
- a particle lives at most 20 seconds. longer Lifetime values are capped.
- `:Emit()` with no count emits 16. always pass the count.
- particles thin out at low graphics levels. anything the player must see (a telegraph, the main shape) is built so it survives that, or built from parts and beams.

## properties that matter

- Lifetime: NumberRange. Lifetime 0 emits nothing.
- Speed with SpreadAngle (Vector2): (0, 0) is a straight jet, (360, 0) a flat circle, (360, 360) a sphere. VelocitySpread is deprecated.
- Drag: exponential slow-down. 5 to 10 gives a sharp pop that stops, 1 to 3 a soft drift.
- Acceleration: gravity on sparks and debris (0, -30 to -60, 0), lift on smoke and fire (0, 2 to 6, 0).
- Size, Transparency, Squash: NumberSequences over life. Transparency always ends at 1, so nothing pops out, and big soft sprites fade in over their first tenth, so nothing pops in.
- Squash: above 0 makes the quad tall and thin, below 0 short and wide. with Orientation VelocityParallel, a streak along the direction of travel needs a negative Squash.
- Orientation: FacingCamera (default), FacingCameraWorldUp (fire, columns that must stay upright), VelocityParallel (streaky sparks, rain, speed lines), VelocityPerpendicular (flat to the direction of travel).
- flat ground rings: Orientation VelocityPerpendicular with Speed 0.01 straight up, so the quad lies flat on the ground and grows by its Size sequence.
- Rotation and RotSpeed: random start rotation 0 to 360 and RotSpeed -30 to 30 on smoke, so puffs never look stamped.
- LightEmission: 0 is normal blend, 1 is additive. additive makes black transparent, so textures on black backgrounds need it. it does not light the world, add a PointLight for that.
- LightInfluence: 0 ignores scene light (glow, magic, ui-like flashes), 1 is lit by the scene (smoke, dust, debris). emitters made with Instance.new start at 0, ones inserted in Studio start at 1. set it on purpose.
- Brightness: scales the emitted color when LightInfluence is 0. 2 to 4 on a core flash lifts it over the Bloom threshold. check in the real lighting.
- ZOffset: studs toward the camera without changing size. layer one origin as flash +1, sparks 0, smoke -1. it also stops layered emitters swapping draw order as the camera moves.
- TimeScale: 0 to 1. slow motion for review, 0 to freeze the impact frame for a screenshot, or freeze during hitstop.
- WindAffectsDrag: lets Workspace.GlobalWind push particles, only when Drag is above 0. ambient leaves, snow and dust only.

## textures

- textures are white or grey on a transparent background, tinted by the Color sequence, so one sheet serves every element and team.
- the image fades to nothing before the edge of the quad. a texture that touches its border shows the square.
- soft shapes for smoke and glow, hard shapes for sparks, shards and debris. the texture carries the style: a painted puff and a photo puff never share an effect.

## flipbooks

- FlipbookLayout Grid2x2 (4 frames), Grid4x4 (16), Grid8x8 (64) or Custom with FlipbookSizeX/Y. the texture size must be an exact multiple of the layout, with transparent spacing around each frame so neighbours do not bleed in.
- FlipbookMode OneShot plays once across each particle's life, so Lifetime sets the speed (explosions, smoke puffs). Loop and PingPong use FlipbookFramerate (max 30). Random crossfades random frames (twinkles).
- FlipbookStartRandom on looping fire, so neighbouring particles are out of phase.
- 512x512 Grid4x4 covers most explosions. 1024 only for hero effects seen close.
- flipbooks cost texture memory, and low-memory phones switch them off. reuse a few sheets across effects, and check the effect still reads without them.

## starting recipes

tune from these. counts are for the common tier on desktop, scaled by the quality multiplier.

impact sparks (burst):
- Emit 8 to 15, Lifetime 0.15 to 0.35, Speed 20 to 40, SpreadAngle (40, 40) along the hit normal.
- Drag 6, Acceleration (0, -40, 0), Size 0.15 to 0.3 shrinking to 0, Orientation VelocityParallel, Squash -1 to -2 for streaks along travel.
- LightEmission 1, LightInfluence 0, Brightness 2, core color near white fading to the element hue.

core flash (burst):
- Emit 1 to 2, Lifetime 0.06 to 0.1, Speed 0, Size 2 growing to 5, Transparency 0 to 1.
- LightEmission 1, LightInfluence 0, ZOffset 1. pair with a PointLight, Range 10 to 16, Brightness 2 to 4, shadows off, tweened to 0 over 0.1 to 0.15s.

smoke puff (burst):
- Emit 4 to 8, Lifetime 0.8 to 1.5, Speed 2 to 6, SpreadAngle (180, 180), Drag 3, Acceleration (0, 2, 0).
- Size 1 growing to 4, Transparency 0.3 to 1, Rotation 0 to 360, RotSpeed -30 to 30.
- LightEmission 0, LightInfluence 1, ZOffset -1.

shockwave ring (burst):
- Emit 1, Lifetime 0.3 to 0.4, Orientation VelocityPerpendicular, Speed 0.01 up, Size 1 growing to the hitbox diameter, Transparency 0 to 1 eased out.

fire (stream):
- Rate 20 to 40, Lifetime 0.5 to 1, Speed 2 to 4, Acceleration (0, 4, 0), Drag 1.
- Size 1.5 shrinking to 0.3, Color yellow, orange, dark red. LightEmission 0.6 to 1, Orientation FacingCameraWorldUp, Grid4x4 Loop flipbook with FlipbookStartRandom.

aura or charge-up (stream):
- Rate 10 to 20, Lifetime 0.6 to 1.2, Speed 1 to 3, Acceleration (0, 2, 0), LockedToPart true.
- for charge-up, emit from a Sphere part with ShapeInOut Inward, so motes converge on the hand. raise Rate as the charge fills.

firework shell:
- the shell moves on a path with a short additive trail. at the top: disable the trail, Emit 60 to 100 from a burst emitter with SpreadAngle (360, 360), Speed 45 to 90, Lifetime 0.7 to 1.4, Drag 3, Acceleration (0, -10, 0).
- layer a core flash, a glitter emitter (Emit 20, Random flipbook twinkle, Lifetime 1.5 to 2.5) and a slow smoke puff. destroy after the longest lifetime.

ambient (background tier):
- embers, dust motes, fireflies: Rate 2 to 5, Lifetime 3 to 6, Speed 0.5 to 2, tiny size. one emitter per area, not one per prop.

## layering

- a strong effect is 3 to 5 simple emitters, each doing one job. one emitter doing everything cannot be tuned.
- each layer gets its own size range. the core is big and short, sparks small and fast, smoke big and slow.
- a better texture or color sequence beats one more high-rate emitter.
- legacy Fire, Smoke and Sparkles objects have almost no controls. use a ParticleEmitter instead.
- Explosion objects carry physics (BlastPressure). for visuals only, set BlastPressure 0 and Visible false, or skip them and build the burst from emitters.
