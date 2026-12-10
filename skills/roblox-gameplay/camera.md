# camera

who owns the view and how it moves. read when building custom camera modes, aim or shoulder cameras, cutscenes, spectate, or shake. FOV punch and the light hit kick are in `roblox-polish`.

## default first

- each client owns `workspace.CurrentCamera`. the server never reads it for hits or rewards.
- tune the default camera before replacing it: `StarterPlayer.CameraMaxZoomDistance` (default 128, lower for tight maps), `CameraMinZoomDistance`, `DevCameraOcclusionMode` (Zoom pulls in, Invisicam fades walls), `CameraMode` LockFirstPerson.
- small changes ride on the default camera:
  - `Humanoid.CameraOffset` for over the shoulder (about `Vector3.new(1.75, 0.5, 0)`).
  - `FieldOfView` for sprint and zoom (default 70, sprint +8 over 0.2 s).
  - `UserInputService.MouseBehavior = LockCenter` while aiming.

## full control

- save `CameraType`, `CameraSubject` and `FieldOfView`, set `CameraType = Scriptable`, then write `CFrame` each frame in `BindToRenderStep` at `Enum.RenderPriority.Camera.Value`. restore everything on exit, death, respawn and menu close.
- one bound step per camera mode, unbound on exit. one mode switcher decides which runs.
- set `Focus` to what the player is looking at. the engine prioritises lighting and detail near it.
- smooth with `alpha = 1 - math.exp(-k * dt)` (k about 10 for follow, 20 for aim), never a fixed lerp factor that changes with frame rate.
- custom cameras do their own occlusion: `workspace:Spherecast` (radius 0.5) from the focus toward the wanted position, stop 0.5 studs short of the hit, filter the character and parts with CanQuery off.

## modes

- top-down or isometric: fixed pitch about -55 degrees, distance about 40, FieldOfView 30 to 40 for a flatter look.
- side view (2.5D): camera locked to one axis at a fixed distance, following the character on the other two with a dead zone. movement input is projected onto the play plane.
- cutscene: disable the play input context, hide the HUD, tween `CFrame` and `Focus` between keyframes or follow an animated camera part. skippable after the first viewing. restore on end and on skip. call `player:RequestStreamAroundAsync(position)` first when streaming is on.
- spectate: `CameraSubject` = target humanoid. when the target dies, leaves or streams out, move to the next target or back to self. never error in a loop.
- aim: the client aims from the camera centre, the server rechecks the shot from the character (`roblox-engine` hit claims).

## shake

- light hits: the discrete kick in `roblox-polish`. explosions, quakes, slams: trauma shake (artifact), strength = trauma squared, decays about 1.5 per second.
- an offset written onto `CFrame` must be removed before the camera scripts run next frame, or the default camera drifts. the artifact undoes at `Camera.Value - 1` and applies at `Camera.Value + 1`. `Humanoid.CameraOffset` shake avoids drift too.
- scale shake and FOV punch down when `GuiService.ReducedMotionEnabled`, and expose a shake slider in settings.
- shake is local. never replicate a camera CFrame. the server sends the event, each client shakes by its own distance.

## edges

- `CameraSubject` resets on respawn. restore the active mode on `CharacterAdded`.
- touch: a drag that turns the camera must not start on a UI button or the move stick.
- gamepad: `ResponseCurve` on the look binding (`input.md`), and invert-Y in settings.
