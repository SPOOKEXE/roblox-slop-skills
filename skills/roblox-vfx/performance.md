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
- textures: 256 to 512 px for sprites, 1024 only for hero flipbooks. reuse sheets across effects, since every unique texture costs memory.
- emitter property changes are costly. set an emitter's properties once per effect and drive it with `:Emit(n)` or `Enabled`; never rewrite Rate, Color, Size or Transparency every frame on many emitters.
- particles, decals and textures batch poorly, so each emitter adds draw calls. one emitter with more particles beats many emitters with few.
- server: zero cosmetic instances.

## graphics level scaling

- the player's graphics level changes how particles, beams and trails look. review every effect at the lowest and highest Editor Quality Level in Studio settings.
- readable from a LocalScript: `UserSettings():GetService("UserGameSettings").SavedQualityLevel` (Automatic or levels 1 to 10). on Automatic the real level is unknown, so default to a mid multiplier and give players an in-game effects setting (Low, Medium, High).
- scale Emit counts and Rates by one multiplier (`vfx-quality.luau`): about 0.4 at levels 1 to 3, 0.7 at 4 to 6, 1 at 7 to 10.
- low settings cut layers in this order: ambient emitters and ui motes, secondary sparks and glitter, smoke, extra beams and lights, trail length. the core flash, the main shape and every telegraph always stay.
- a telegraph is gameplay. it never scales down to unreadable.

## cleanup

- one-shot effects: wait the max lifetime, then destroy. compute it from the template (longest Lifetime.Max, trail Lifetime, sound TimeLength, tween time) plus 0.2s, or set it as a `MaxLifetime` attribute.
- `Debris:AddItem(instance, seconds)` is fine for fire-and-forget clones. it holds at most 1000 items, and past that the oldest are destroyed early, so spammed effects pop out. it cannot be cancelled, so it is not for pooled objects.
- `task.delay` with a cancel handle when the effect can be stopped early or returned to a pool.
- streams end with `Enabled = false`, then destroy after the max particle lifetime. destroying first kills live particles instantly.
- an effect stopped early fades through one shared helper ([artifacts/vfx-fade.luau](artifacts/vfx-fade.luau)): Transparency sequences scaled toward 1 (value up, envelope down) on emitters, beams and trails, parts and lights faded, then destroyed. not a fade written per effect.
- connections: store each one and disconnect on end and on cancel. a Heartbeat loop per effect is ended by the effect's cleanup, never left to check a flag forever.
- sounds made for the effect are stopped and destroyed with it.
- the effect host is destroyed with its owner: an effect parented to a character dies with the character, and a cleanup that runs later must not error on a destroyed instance.

## pooling

- pool only effects that spawn several times a second (hit sparks, muzzle flashes, footstep dust, bullet tracers). get plain clone and destroy right first.
- reset everything mutable on return: `:Clear()` emitters and trails, beams disabled, transparency and size restored, attributes reset, parent set to nil or a storage folder outside Workspace.
- trails `:Clear()` after the move into place, before re-enabling.
- cap the pool size. when it runs dry, clone, and destroy extras on return.

## streaming and loading

- with StreamingEnabled, the target instance may not exist on this client. effect events carry world positions, and fall back to them when the instance is missing.
- an effect attached to something that streams out disappears with it. long effects on far targets play at a fixed position instead.
- preload the textures, flipbooks and meshes of the first abilities a player sees with `ContentProvider:PreloadAsync`, so the first cast is not blank.

## review checklist

readability:
- the start point is visible. hostile attacks warn fairly. the hit frame is obvious. the danger clearly ends.
- one main shape, not noise. colors match element and team, shape backs up color.
- camera shake short and local.
- reviewed from caster, victim and third-party cameras.

world effects:
- burst emitters disabled by default, Emit counts bounded and scaled.
- Transparency sequences end at 1.
- trails cleared before reuse, beams have both attachments, Terrain attachments destroyed.
- layered emitters have ZOffset set so they do not swap order.
- LightInfluence set on purpose on every emitter.

ui effects:
- one updater for all ui particles, labels pooled, closed ui leaves nothing behind.
- no idle particles in grid cells.

accessibility:
- no full-screen flash more than 3 times per second.
- reduced motion and a low effects setting both work.
- never red versus green alone.

leaks:
- cast 100 times, interrupt 10 times: Workspace and Terrain descendant counts return to the start value, memory flat in the developer console, no output errors.

measure before optimizing. a review does not demand zero particles, it demands a reason for each one.
