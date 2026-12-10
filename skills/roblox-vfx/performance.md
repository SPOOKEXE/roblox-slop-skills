# performance, cleanup and review

budgets, graphics scaling, runtime cleanup and the review checklist. frame rate budgets and the perf snapshot are in `roblox-verify`.

## budgets

defaults, unless the game notes set others. live particles = Emit counts plus `Rate x Lifetime.Max` for streams.

| | desktop | low-end phone |
|---|---|---|
| live particles on screen, total | 1500 | 400 |
| one hero ability | 200 | 60 |
| one common hit | 30 | 10 |
| one ambient emitter | 40 | 10 |
| PointLights from effects at once | 8 | 2 |
| beams and trails from effects at once | 40 | 15 |
| unique flipbook sheets in a scene | 6 | 2 |

- size costs more than count. a few sprites covering a quarter of the screen (overdraw) cost more than hundreds of small sparks. big transparent smoke near the camera is the usual frame rate killer.
- keep big sprites short-lived and few. fade them before they fill the screen.
- effect lights: Range 16 or less, shadows off, lit for 0.1 to 0.3s. a long-lived light belongs to the environment, not the effect.
- hit flashes reuse one Highlight per character, switched with `Enabled`. adding and removing Highlights rebuilds geometry and spikes the frame, and a client draws at most 255 of them.
- textures: 256 to 512 px for sprites, 1024 only for hero flipbooks. reuse sheets across effects, since every unique texture costs memory.
- emitter property changes are costly. set an emitter's properties once per effect and drive it with `:Emit(n)` or `Enabled`. Rate, Color, Size and Transparency rewritten every frame on many emitters is a frame cost with nothing to show for it.
- particles, decals and textures batch poorly, so each emitter adds draw calls. one emitter with more particles beats many emitters with few.
- server: zero cosmetic instances.

## graphics level scaling

- the player's graphics level changes how particles, beams and trails look. review every effect at the lowest and highest Editor Quality Level in Studio settings.
- the engine scales rendering to the device by itself, and thins particles at low graphics levels. leave that to it: the docs advise against changing effects in scripts based on `UserGameSettings.SavedQualityLevel`, since it fights the automatic scaling.
- the game's own control is an in-game effects setting (Low, Medium, High), saved with the player's settings. it scales Emit counts and Rates by one multiplier (`vfx-quality.luau`): 0.4, 0.7, 1.
- low settings cut layers in this order: ambient emitters and ui motes, secondary sparks and glitter, smoke, extra beams and lights, trail length. the core flash, the main shape and every telegraph always stay.
- a telegraph is gameplay. it stays at full size and opacity at every setting.
- the review at the lowest Editor Quality Level, with the effects setting on Low, is what shows the worst real result.

## distance and view

- effects far from the camera cost frame time for a few pixels. as a start: past about 150 studs play the main shape only, past about 300 skip cosmetic effects.
- the same trims apply to other players' effects in a crowd (SKILL.md, crowded fights).
- a telegraph that can reach the local player plays in full at any distance.

## cleanup

the cleanup rules are in SKILL.md. this is how to carry them out:
- max lifetime: computed from the template (longest Lifetime.Max, trail Lifetime, sound TimeLength, tween time) plus 0.2s, or set as a `MaxLifetime` attribute. `vfx-player.luau` does this once per template.
- `Debris:AddItem(instance, seconds)` is fine for fire-and-forget clones. it holds at most 1000 items, and past that the oldest are destroyed early, so spammed effects pop out. it cannot be cancelled, so pooled objects use `task.delay`.
- `task.delay` with a cancel handle when the effect can be stopped early or returned to a pool.
- an effect stopped early fades through one shared helper ([artifacts/vfx-fade.luau](artifacts/vfx-fade.luau)): Transparency sequences scaled toward 1 (value up, envelope down) on emitters, beams and trails, parts and lights faded, then destroyed. one fade for every effect, written once.
- connections: store each one and disconnect on end and on cancel. a Heartbeat loop per effect is ended by the effect's cleanup.
- sounds made for the effect are stopped and destroyed with it.
- the effect host is destroyed with its owner: an effect parented to a character dies with the character, and a cleanup that runs later checks the instance still exists before touching it.

## pooling

- pool only effects that spawn several times a second (hit sparks, muzzle flashes, footstep dust, bullet tracers). get plain clone and destroy right first.
- reset everything mutable on return: `:Clear()` emitters and trails, beams disabled, transparency and size restored, attributes reset, parent set to nil or a storage folder outside Workspace. on reuse, trails follow the disable, move, clear, enable order (beams-trails.md).
- cap the pool size. when it runs dry, clone, and destroy extras on return.

## streaming and loading

- with StreamingEnabled, the target instance may not exist on this client. effect events carry world positions, and fall back to them when the instance is missing.
- an effect attached to something that streams out disappears with it. long effects on far targets play at a fixed position instead.
- preload the textures, flipbooks and meshes of the first abilities a player sees with `ContentProvider:PreloadAsync`, so the first cast is not blank.

## review checklist

for reviewing a template and its code. the evidence checks (frame strips, three views, the leak test) are the done list in SKILL.md.

readability:
- the start point is visible. hostile attacks warn fairly. the hit frame is obvious. the danger clearly ends.
- one main shape, not noise. colors match element and team, shape backs up color.
- camera shake short and local.
- reviewed from caster, victim and third-party cameras.

world effects:
- burst emitters disabled by default, Emit counts passed, bounded and scaled.
- Transparency sequences end at 1.
- trails cleared before reuse, beams have both attachments, Terrain attachments destroyed.
- layered emitters have ZOffset set so they do not swap order.
- LightInfluence set on purpose on every emitter, beam and trail.
- effect parts anchored, with collision, touch, query and shadows off.
- telegraphs built from parts, decals or beams, drawn from the hit test's geometry.
- no cosmetic instance created on the server, no effect code in a server script beyond firing the event.
- every stream, connection, sound and thread has an owner that ends it on finish and on cancel.

ui effects:
- one updater for all ui particles, labels pooled, closed ui leaves nothing behind.
- no idle particles in grid cells.

accessibility:
- no full-screen flash more than 3 times per second.
- reduced motion and a low effects setting both work.
- never red versus green alone.

leaks:
- the cast 100, interrupt 10 test from the done list, plus memory flat in the developer console.

measure before optimizing. a review does not demand zero particles, it demands a reason for each one.
