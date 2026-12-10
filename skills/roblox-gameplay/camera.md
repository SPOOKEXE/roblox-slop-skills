# camera

who owns the view and how it moves. read when building custom camera modes, aim or shoulder cameras, cutscenes, spectate, handovers between cameras, or shake. FOV punch and the light hit kick are in `roblox-polish` feel.md.

## default first

- each client owns `workspace.CurrentCamera`. hits and rewards are decided from server-known positions, never from a camera.
- tune the default camera before replacing it: `StarterPlayer.CameraMaxZoomDistance` (default 128, lower for tight maps), `CameraMinZoomDistance`, `DevCameraOcclusionMode` (Zoom pulls in, Invisicam fades walls), `CameraMode` LockFirstPerson.
- small changes ride on the default camera:
  - `Humanoid.CameraOffset` for over the shoulder (about `Vector3.new(1.75, 0.5, 0)`).
  - `FieldOfView` for sprint and zoom (default 70, sprint +8 over 0.2 s).
  - `UserInputService.MouseBehavior = LockCenter` while aiming.
- FOV is composed, never read back: `base * menu * boost`, clamped (about 30 to 120), written by one owner. reading the live `FieldOfView` as a restore target stacks effects (a menu x1.25 over a boosted 112 gives 140).

## full control

- save `CameraType`, `CameraSubject` and `FieldOfView`, set `CameraType = Scriptable`, then write `CFrame` each frame in `BindToRenderStep` at `Enum.RenderPriority.Camera.Value`. restore everything on exit, death, respawn and menu close.
- one bound step per camera mode, unbound on exit. one mode switcher decides which runs.
- keep one written render-step order table for every camera writer and camera-attached effect (shake, follow, attached particles, viewmodels). effects attached to the camera bind after the last camera writer (`Last.Value + 1` when the main camera binds at `Last`), or they draw a frame stale.
- set `Focus` to what the player is looking at. the engine prioritises lighting and detail near it.
- smooth with `alpha = 1 - math.exp(-k * dt)` (k about 10 for follow, 20 for aim), so the feel is the same at 30 and 240 fps. a fixed lerp factor speeds up with frame rate.
- custom cameras do their own occlusion: `workspace:Spherecast` (radius 0.5) from the focus toward the wanted position, stop 0.5 studs short of the hit, filter the character and parts with CanQuery off.

## handover

- a driver taking over solves its own yaw, pitch and distance from the current camera CFrame, so its first frame equals the last frame of the previous driver. no jump, no snap.
- the handover fires when the previous move ends (its tween's Completed, the pan's last step). a parallel timer drifts from the move it is timing.
- pan onto a subject, then hand over to the follow camera. the subject walks to the start while the camera sweeps, and the action starts when it crosses the line, not when the pan ends.
- bystander fade: characters near the segment from the camera to the subject fade with `LocalTransparencyModifier` (about 0.7), picked by distance from that segment (cheap, no raycast). prime the fade before a pan into a crowd. fade state lives outside any one driver, so it survives a handover.

## modes

- top-down or isometric: fixed pitch about -55 degrees, distance about 40, FieldOfView 30 to 40 for a flatter look.
- side view (2.5D): camera locked to one axis at a fixed distance, following the character on the other two with a dead zone. movement input is projected onto the play plane.
- cutscene: disable the play input context, hide the HUD, tween `CFrame` and `Focus` between keyframes or follow an animated camera part. skippable after the first viewing. restore on end and on skip. call `player:RequestStreamAroundAsync(position)` first when streaming is on.
- spectate: `CameraSubject` = target humanoid. when the target dies, leaves or streams out, move to the next target, and back to self when none is left.
- aim: the client aims from the camera centre, the server rechecks the shot from the character (`roblox-engine` hit claims).

## shake

- light hits: the discrete kick in `roblox-polish` feel.md. explosions, quakes, slams: trauma shake ([artifacts/camera-shake.client.luau](artifacts/camera-shake.client.luau)), strength = trauma squared, decays about 1.5 per second.
- an offset written onto `CFrame` must be removed before the camera scripts run next frame, or the default camera drifts. the artifact undoes at `Camera.Value - 1` and applies at `Camera.Value + 1`. `Humanoid.CameraOffset` shake avoids drift too.
- scale shake and FOV punch down when `GuiService.ReducedMotionEnabled`, and expose a shake slider in settings.
- shake is local: the server sends the event, each client shakes by its own distance. a camera CFrame is never replicated.

## edges

- `CameraSubject` resets on respawn. restore the active mode on `CharacterAdded`.
- touch: a camera drag starts only on empty screen, outside UI buttons and the move stick.
- tight interiors: walk every room with the camera at its max zoom. a ceiling right above the head traps it (`roblox-environment` playable space).
- gamepad: `ResponseCurve` on the look binding (`input.md`), and invert-Y in settings.
