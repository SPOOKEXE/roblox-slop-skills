# input

how presses become actions. read when adding controls, touch or gamepad support, input glyphs, rebinding, or haptics. the remote contract behind an action is in `roblox-engine`, on-screen buttons and glyph layout in `roblox-ui`.

## input action system

- new code binds through InputContext > InputAction > InputBinding. one action per intent (Dash, Interact, OpenMap), one binding per device under it. ContextActionService still works in older code. each action is bound through one of the two systems, or it fires twice.
- author contexts in Studio's Input Action Manager (Window > Input): it flags an action with a missing device binding and a key bound twice in one context, and shows every action's live value during a playtest.
- one top-level PlayContext (Priority 2000, Sink on), then a context per mode: MenuContext, VehicleContext, BuildContext. switch modes by toggling `Enabled`, not by connecting and disconnecting handlers. disabling a context fires a final release, so held actions end cleanly.
- Sink on a higher-priority context swallows the keys it binds. contexts at the same priority both receive.
- action types: Bool (jump, dash, shoot), Direction1D (throttle, scope zoom), Direction2D (move, look), Direction3D (flying), ViewportPosition (cursor, tap to select).
- bindings: `KeyCode` for keys and buttons, `Up/Down/Left/Right` (plus `Forward/Backward` for 3D) for composite WASD, `UIButton` links an on-screen GuiButton so touch needs no separate code path, `PrimaryModifier`/`SecondaryModifier` for chords.
- analog: `PressedThreshold` 0.5 and `ReleasedThreshold` 0.2 (defaults) turn a trigger into a Bool with hysteresis. `ResponseCurve` 1 to 10 on thumbsticks gives fine aim near the centre. MouseDelta and TouchDelta need `Scale` about 0.01 to match a thumbstick.
- `StateChanged` fires once per change, so a stick held still is silent. read continuous actions with `GetState()` every frame: BindToRenderStep for camera, Heartbeat for movement.
- under the server authority model (`roblox-engine` runtime.md) contexts are parented to the Player and actions drive the simulation on both sides. [artifacts/input-actions.client.luau](artifacts/input-actions.client.luau) is for classic client-owned games.
- reserved, cannot be rebound: Esc, F9, F11, F12, PrintScreen, gamepad Start. taken unless the core feature is off: `/` chat, Tab player list, backtick backpack, 0 to 9 tools, Backspace drop tool, `\` and gamepad Select for ui selection. Shift is mouse lock unless `StarterPlayer.EnableMouseLockOption` is off, and I, O and the arrow keys drive the default camera. keep the default move, jump and camera bindings players already know.

## parity

- every action reachable on keyboard, gamepad and touch. touch gets one on-screen button per action that matters, at most about 5, clustered under the right thumb.
- `UserInputService.PreferredInput` switches aim: mouse aims at the cursor, gamepad and touch aim from the screen centre or a soft target. it changes mid-session, when a pad or keyboard is picked up.
- glyphs come from the action: `InputAction.PreferredBinding` is the binding for the device in use, with `DisplayName` and `DisplayImage` as overrides and `UserInputService:GetStringForKeyCode` / `GetImageForKeyCode` as the fallback. listen for `PreferredBinding` changing, so a rebind or a device switch updates every hint. an InputActionLabel (beta) does all of this with no code.
- sustained actions (sprint, aim, crouch, block) offer hold or toggle as a setting.
- gameplay handlers ignore presses while `UserInputService:GetFocusedTextBox()` is set.
- tap-anywhere mechanics (tap to boost, tap minigames) ignore taps that land on other UI: check `gameProcessedEvent`, or `PlayerGui:GetGuiObjectsAtPosition` for touch.
- check with a gamepad-only and a touch-only playthrough (`roblox-verify`).

## target capture

aim assist for picking a lane, a target or a slot while moving. it reads intent, so it never stalls, snaps or steals a target:
- judge each row of targets once, when its window opens.
- project the lateral position forward under the current input and keep only targets reachable in time.
- while steering, pick the furthest reachable target in the steer direction. when settled, pick the nearest.
- lock input while easing onto the chosen target's centreline, then release.

## rebinding

- rebind by setting `InputBinding.KeyCode` at runtime. swap with the action that already had the key, refuse reserved keys, Escape cancels a capture.
- save key names (`KeyCode.Name`), not enum items. persistence goes through `roblox-platform`. loading skips unknown names, so an old save never breaks controls.
- rebinds are presentation. the server never sees a key.

## client to server

- input sends intent only: the action and the smallest target (an instance or a config id). the server checks state, cooldown, range and cost.
- local feedback plays at once (animation, sound), then corrects if the server denies.
- an input buffer holds early presses ([combat.md](combat.md)).
- every press answers on the client within 0.1 s, even when the answer is "not yet": a cooldown flash, a dull click, a shake of the button. a press with no answer reads as a dropped input.

## haptics

- prefer the `HapticEffect` instance: `Type` presets UIHover, UIClick, UINotification, GameplayCollision, GameplayExplosion, or Custom with `SetWaveformKeys({ FloatCurveKey.new(ms, 0..1, interpolation) })`. it covers Xbox and PlayStation pads, haptic phones and Quest controllers. `Play()`, destroy on `Ended`. a Looped effect needs `Stop()`, and `Ended` stays silent for a looped effect or one stopped early, so the code that stops it also destroys it.
- `HapticService:SetMotor` for raw motor control: check `IsVibrationSupported` and `IsMotorSupported` first, always set back to 0.
- trigger after the server confirms outcomes that matter (a hit landed). UI clicks and local feel trigger at once.
- one pulse per 0.1 s at most. a stream of hits becomes one longer pulse, never stacked loops.
- stop every loop on death, menu open, round end and window focus lost.
- haptics always pair with a visual and a sound, since many devices have no motor. a settings toggle turns them off.
