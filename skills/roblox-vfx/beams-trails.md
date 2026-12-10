# beams, trails and paths

lines, ribbons and math-driven motion. code for paths and lightning is in [artifacts/vfx-paths.luau](artifacts/vfx-paths.luau).

## attachments

- beams and trails are only as good as their attachments. Beam and Trail need both Attachment0 and Attachment1, and both must be under Workspace.
- `Attachment.WorldCFrame` and `WorldPosition` place a point in world space. `workspace.Terrain` is an invisible host for temporary world-space attachments.
- attachment orientation matters: a beam's curve and a trail's ribbon plane both come from it.
- every temporary Terrain attachment is destroyed with its effect. leaked attachments pile up silently on Terrain.

## beams

- a Beam is a cubic bezier made of straight segments. P0 is Attachment0, P1 is CurveSize0 studs along Attachment0's +X, P2 is CurveSize1 studs along Attachment1's -X, P3 is Attachment1. so any cubic bezier can be drawn by one beam: point each attachment's +X along its handle and set CurveSize to the handle length (`VfxPaths.FitBeam`).
- Segments: default 10. 1 to 2 for straight beams, 10 to 20 for curves, 30+ only for long tight curves. a Color or Transparency sequence with n keypoints needs at least n-1 segments to show.
- FaceCamera true for lasers, tethers and lightning seen from every angle. false for flat ground marks and slash planes that should keep their orientation.
- TextureMode: Wrap and Static repeat the texture every TextureLength studs, so it keeps its size as the beam grows (scrolling energy, arrows, chains). Stretch repeats it TextureLength times across the whole beam whatever its length (TextureLength 1 for a one-off slash or bolt).
- TextureSpeed is cycles per second, Attachment0 toward Attachment1. negative reverses. 2 to 5 on lasers, 0.5 to 1 on tethers.
- Width0 and Width1 taper the ends. a tether tapers toward the target, a laser stays even.
- two beams on the same attachments: a thin bright core and a wide dim glow (LightEmission 1). give them different ZOffset values so they do not flicker against each other.
- LightEmission, LightInfluence and Brightness work like particles: glow does not light the world. set LightInfluence on purpose on every beam and trail too.
- a beam ends where the damage ends: its far attachment sits on the hit point of the same raycast the damage uses, so it stops at walls.
- a beam needs something at both ends: an origin flash and an impact burst or light. a bare beam reads as a floating line.

beam recipes:
- laser: core Width 0.2 to 0.4, glow Width 1 to 1.5 at Transparency 0.6, TextureSpeed 3, FaceCamera, Segments 1. a PointLight at the hit point.
- healing tether: soft gradient Width 0.6 to 0.3, TextureSpeed 1 from healer to target, CurveSize0 2 to 4 for a gentle sag.
- target or aim line: Static arrow texture, TextureSpeed 1, the enemy danger color.
- telegraph sweep: a wide flat beam (FaceCamera false) along the ground, Transparency tweened from 0.8 to 0.3 as the hit nears.
- speed lines: a set of short beams on attachments in an invisible anchored part moved to the camera every frame (bound after the last camera writer, see `roblox-gameplay` camera.md). place them at a fixed depth and scale their sideways offsets by `tan(fov / 2) / tan(baseFov / 2)` and the horizontal ones by the aspect ratio, so they stay at the screen edges when FOV or window shape changes. width and opacity scale with speed. they show while any source in a keyed set wants them (`wanted[sourceKey] = true`), so a dash ending cannot switch off a boost's lines.

## trails

- a Trail draws a ribbon between its two attachments as they move. the distance between the attachments is the ribbon width.
- Enabled only during the active frames (the swing marker window, the projectile flight). Enabled false stops new segments and lets old ones expire.
- `:Clear()` removes existing segments. when reusing or teleporting a trailed object: disable the trail, move, `:Clear()`, then enable, or a giant line crosses the map.
- Lifetime: 0.1 to 0.2s for sword slashes, 0.05 to 0.1s for bullet tracers, 0.3 to 0.6s for dashes and projectiles.
- MinLength (default 0.1) stops jitter segments. MaxLength (default 0, unlimited) caps long trails on fast objects.
- WidthScale 1 to 0 and Transparency 0.2 to 1 for a tapering tail.
- FaceCamera true for tracers, false for slashes and tire marks that must keep their plane.
- a trail adds segments as its attachments move, frame by frame. a fast swing at 30 fps gives 4 or 5 straight segments, so hero slashes use a mesh arc or a flipbook slash, and trails carry common swings and anything slower.

trail recipes:
- sword slash: attachments at blade base and tip, Lifetime 0.15, enabled between the swing start and end markers, additive core plus a darker outer trail.
- bullet tracer: a short-lived part or attachment pair moved along the shot over 1 to 3 frames, Lifetime 0.06, Width 0.1 to 0.2. hitscan tracers can be a Beam flashed for 2 frames instead.
- dash afterimage: limb trails enabled for the dash only, Lifetime 0.3.
- ghost afterimage: clone the character's visible parts (anchored, no collision, one flat color) every 0.2s, 4 ghosts per dash, each living 1s from 0.3 transparency to 1. cap at 6 ghosts and 32 parts live, oldest removed first.

## paths

pick the simplest path that reads. a straight line beats a cubic bezier when the player cannot tell the difference.
- ring: runes, area markers, orbit spawn points, radial shockwaves. orient it to the ground normal or the camera.
- spiral: vortexes, healing motes, charge-up shards. start radius, end radius, start height, end height, turns.
- quadratic bezier: simple arcs, lobbed rocks, thrown daggers. control point above the midpoint, about 0.3 to 0.5 x the distance high.
- cubic bezier: homing magic, curved slashes, stylish projectiles. two handles give an S or a hook.
- a path for many-point artist curves only when quadratic and cubic are not enough.
- sampling: fixed t steps for placement (a ring of 12 shards), `elapsed / duration` clamped to 0 to 1 for motion, with an easing curve for anticipation or impact.
- face along the path with `CFrame.lookAt(point, point + tangent)`. the tangent is the derivative, or the next sample minus this one.
- move one object along the path, and let a ParticleEmitter handle the swarm. hundreds of single spark parts moved per frame is the slow way to draw one emitter.
- a projectile's visual path matches its hitbox path. a curve that bends away from where damage lands is a lie.
- telegraph paths are exact and repeatable. randomness is for cosmetic layers only, seeded.

## lightning

- a jagged line of 6 to 10 points from start to end. offset each middle point sideways by up to 10 to 15% of the total length, less near the ends.
- draw with one Beam per segment between moved Terrain attachments, FaceCamera true, Width 0.2 to 0.5, plus a wider dim glow beam on the main segments.
- flicker: re-randomize the points every 2 to 3 frames, 3 to 5 times, over 0.15 to 0.3s, then fade Transparency to 1.
- branches: 1 to 2 short forks of 2 to 3 segments from random middle points, thinner and dimmer.
- a PointLight flash at the strike point, 0.1s.
- chain lightning: hop target to target with a short delay (0.05 to 0.1s) per hop, sparks at each node, a final burst on the last.
- seed the Random from the server event, so every client sees the same bolt.
