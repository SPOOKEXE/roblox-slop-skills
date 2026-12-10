# ui effects

2D effects on ScreenGuis: particles and interaction effects. layout, states, theme and the press pop of a themed button are in `roblox-ui` (its `button.luau`). code: [artifacts/ui-particles.luau](artifacts/ui-particles.luau).

ui effects make state obvious. hover says "interactive", press says "accepted", cooldown says "not ready", a reward says "this matters". every ui effect is local to the client, and is presentation only: the server has already decided the result, and the effect shows it without ever holding back the next input.

## ui particles

- a ParticleEmitter does not render in a ScreenGui. 2D particles are ImageLabels moved by script (`ui-particles.luau`), or a `ParticleEmitter2D`.
- `ParticleEmitter2D` is the engine's own 2D emitter: parented to any GuiObject, driven by Rate or `:Emit()`, with flipbooks and a `Blend` property (1 is additive). it is a Studio beta (File > Beta Features > UI Particles). use it once it renders in a published test place; until then ship the pooled ImageLabel emitter. docs: https://create.roblox.com/docs/en-us/ui/2D-particle-emitters.md
- units in `ui-particles.luau` are pixels: Speed in px/s, Size in px, Acceleration in px/s² with +Y pointing down the screen. `ParticleEmitter2D` also works in pixels (offset units), and its Size value is half the drawn size.
- one shared update loop for every live ImageLabel particle (`RunService.RenderStepped`), connected only while particles are alive. a connection or a tween per particle does not scale.
- pool the ImageLabels. a burst reuses hidden labels instead of creating new ones.
- ImageLabels have no additive blending. their glow comes from a soft glow texture with transparent edges; a black-background sprite shows its black.
- put particles in their own full-screen Frame (or one per panel), ZIndex above the panel, `Active = false` so they never block clicks.

starting counts:
- button press burst: 8 to 16 particles, Lifetime 0.3 to 0.5s, Speed 150 to 300 px/s, Drag 4.
- normal reward: 12 to 24. rare reward: 40 to 80. legendary gets a second wave, not a bigger first one.
- confetti: from the top edge, upward speed 200 to 400 px/s, gravity 600 to 900 px/s², spin RotSpeed -360 to 360.
- ui firework: 360 degree spread from the center, fast speed, Lifetime 0.4 to 0.7s.
- cursor sparkle: 1 to 2 per 0.05s around the pointer, Lifetime 0.25s. desktop only.
- ambient menu motes: 2 to 4 per second, slow, low alpha. cut first on low graphics.
- cap live ui particles at about 150 on phone, 300 on desktop.

## interaction effects

- hover: tween a UIScale to 1.04 to 1.08 over 0.1s, brighten the color, thicken the UIStroke. back on leave. no hover on touch.
- press: scale to 0.95, overshoot to 1.06, settle at 1, about 0.15s total, with a sound. use `Activated`, which covers mouse, touch and gamepad.
- gamepad selection gets the same highlight as hover, so the selected button is obvious.
- invalid or not affordable: a short red tint and a horizontal shake of 3 to 4 offsets of 4 to 8 px, restored within 0.25s, plus the reason text.
- cooldown: dim the icon, a fill overlay draining by Size or a UIGradient Offset, a one-time edge pulse near 90%, then a flash and a sound when ready.
- rarity reveal: hide the card, scale or flip it in, sweep a UIGradient across it, burst sparkles in the rarity color, then settle. same order for every rarity.
- rarity adds stages, not just size: common gets 1 stage, the rarest up to 5, each stage adding layers (rays, a second burst, a shake, a color wash). author the layers in one folder named by stage prefix (`S1_Glow`, `S3_Rays`), so stage n plays every layer up to n. the card pops in (Back Out, 0.26s), holds, then drops toward the inventory button.
- reveals are skippable with a tap: jump to the final pose, keep the result. flows in `roblox-ui` (its flows.md).
- shine sweep: tween a UIGradient's Offset (or Rotation) across. the Color sequence is set once and stays.
- group fades: a CanvasGroup fades a whole panel in one tween. it renders to a texture, so use it for transitions, not for every static panel.
- number count-up: tween a NumberValue and write the text on Changed, ending on the exact server value.
- text toasts: a UIGradient shine sweep across the words, and a UIStroke whose thickness is a fraction of the viewport height, so the outline holds on phone and TV.
- cheer words ("Nice!", "Perfect!") drift up from the event point over 0.6s with a little random x jitter, fading out.

## reward flights

the reward travels to where it is kept. the counter changes when it lands, not when the server says so.
- gain chip: pops in over its source with overshoot (Back Out), hangs a beat, then flies to the counter shrinking. the counter punches (a short scale pop) and counts up on arrival.
- payout coins: split the payout into N coin sprites, N = clamp(ceil(sqrt(count) x 5), 12, 24), released 35ms apart along a curve to the counter. the counter rises per landed coin and pulses. a timeout snaps it to the true server value, so a dropped frame never leaves a wrong number.
- selling: sold tiles fly into a bin on a quadratic bezier, spinning and shrinking, and the bin lid opens. "sell all" staggers the tiles (capped like any stagger), then the payout coins fly.
- one shared celebration `Burst(anchor)` for every win: 2D confetti from the ui particles, plus a real 3D ParticleEmitter for glow ImageLabels cannot do, placed with `camera:ViewportPointToRay(x, y)` at a fixed depth (a few studs) in front of the camera. 3D particles render under every ScreenGui, so keep the panel behind the burst see-through there.
- rapid gains merge: gains landing within about 0.3s of each other join one chip and one count-up, so a fast earner never fills the screen with flights.
- chance-based drops play an effect only on a hit. a miss shows nothing.

## rules

- a new tween on an element cancels the old one, so spam clicks never stick halfway.
- closing a ui stops its loops, disconnects its updater and returns its particles to the pool. open and close it 50 times: instance count stays flat.
- grid cells (inventory, shop) stay still. effects play on interaction or on a single featured item (spinning rays or a wiggle with rest, see `roblox-ui` design.md).
- the bigger the effect, the rarer the event. a button press gets a pop, a purchase a burst, a legendary a sequence. an effect the player sees every few seconds is under 0.3s and never covers the thing they are reading.
- multi-beat ui sequences check a generation token between beats, so closing or skipping stops them. an inline wait chain has no way to cancel.
- hidden or off-screen panels run no effects.
- `GuiService.ReducedMotionEnabled`: no shakes, no bursts bigger than a few particles, slides become fades.
- color is never the only signal: locked, cooldown and rarity also get an icon, a label or a shape.
- test with mouse, touch and gamepad, on phone and desktop sizes in the Device Emulator.
