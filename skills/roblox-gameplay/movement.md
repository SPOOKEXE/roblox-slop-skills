# movement

how the character moves and how that feels. read when tuning walk, jump and sprint, adding dashes or other movement abilities, or replacing default movement. physics facts (network owner, movers, spherecast dashes) are in `roblox-engine`, character animation in `roblox-animation`.

## starting feel numbers

tune from these in a playtest:
- defaults: WalkSpeed 16, JumpHeight 7.2, gravity 196.2. sprint 1.5x walk (24), crouch 0.5x.
- coyote time 0.1 s after leaving a ledge, jump buffer 0.1 s before landing.
- dash: 50 studs/s for 0.15 s through LinearVelocity on the root, stopped early by a spherecast at walls, cooldown 0.6 to 1 s.
- acceleration: the default humanoid reaches full speed instantly. for weight, use the Character Controller Library and set `GroundController.AccelerationTime` about 0.2 and `DecelerationTime` about 0.4.
- `Humanoid.MaxSlopeAngle` (default 89) down to 50 or 60 stops players walking up cliffs that look unclimbable.

## one owner for speed

- one modifier stack sets WalkSpeed: base speed times every active multiplier (sprint, slow, carry weight), recomputed when any changes. two scripts writing WalkSpeed directly always fight.
- stat gains apply while moving: when a stat that drives movement changes past a relative threshold (about 5%), the server re-pushes the movement profile at once, so the player feels what they just earned. not at the next spawn or round.
- timing windows (jump buffers, perfect-hit windows, lane changes) are written in seconds and converted to distance by current speed, so feel holds when speeds differ by orders of magnitude.
- states like stunned, dashing and knocked down come from one owner (the timed-state artifact). movement reads them, it does not keep its own copy.
- `Humanoid:SetStateEnabled` forbids states (FallingDown and Ragdoll off during a dash, Climbing off in a no-climb mode). `ChangeState` is for one-shot transitions.

## character controller library

- the opt-in replacement for the legacy humanoid state machine, enabled in Avatar Settings. a ControllerManager in the character runs GroundController, AirController, ClimbController and SwimController. built-in abilities (Running, Jumping, Climbing) live under `AbilityManagerActor/Abilities` and are tuned with attributes such as `SpeedMultiplier`.
- tune per character on `CharacterAdded` from a server script: `BaseMoveSpeed`, `MoveSpeedFactor`, `TurnSpeedFactor`, acceleration and deceleration times.
- keep Getting Up enabled whenever Falling Down is, or characters trip and never stand.
- custom abilities (wall run, crouch, slide) are not supported by the library yet. build them on top with your own state owner and movers.
- a fully custom ControllerManager (own sensors, `MovingDirection` and `FacingDirection` set every frame) is for momentum games, surfing, custom gravity. HumanoidController is internal, not the route for custom movement.

## authority

- the client simulates its own character. abilities send intent, the server checks state and cooldown, the client predicts.
- the server watches outcomes: distance moved per second against the fastest legit speed times 1.5, and teleport jumps. pull back or flag after a sustained breach, never kick on one sample (lag spikes look like speed hacks).
