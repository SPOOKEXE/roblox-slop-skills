# movement

how the character moves and how that feels. read when tuning walk, jump and sprint, adding dashes or other movement abilities, or replacing default movement. physics facts (network owner, movers, spherecast dashes) are in `roblox-engine`, character animation in `roblox-animation`.

## starting feel numbers

tune from these in a playtest:
- defaults: WalkSpeed 16, JumpHeight 7.2 (JumpPower 50 while `UseJumpPower` is on: set one of the two, in StarterPlayer), gravity 196.2. sprint 1.5x walk (24), crouch 0.5x.
- a jump clears about one and a half characters (7.2 studs against a 5 stud character). size gaps, ledges and cover from the jump numbers, and lock them with the map's scale: a jump retune after the map is built breaks every gap.
- coyote time 0.1 s after leaving a ledge, jump buffer 0.1 s before landing.
- dash: 50 studs/s for 0.15 s through LinearVelocity on the root, stopped early by a spherecast at walls, cooldown 0.6 to 1 s.
- acceleration: the default humanoid reaches full speed almost at once. for weight, use the Character Controller Library and set `GroundController.AccelerationTime` about 0.2 and `DecelerationTime` about 0.4.
- `Humanoid.MaxSlopeAngle` (default 89) down to 50 or 60 stops players walking up cliffs that look unclimbable.

## one owner for speed

- one modifier stack sets WalkSpeed: base speed times every active multiplier (sprint, slow, carry weight), recomputed when any changes. two scripts writing WalkSpeed directly always fight.
- stat gains apply while moving: when a stat that drives movement changes past a relative threshold (about 5%), the server re-pushes the movement profile at once, so the player feels what they just earned. not at the next spawn or round.
- timing windows (jump buffers, perfect-hit windows, lane changes) are written in seconds and converted to distance by current speed, so feel holds when speeds differ by orders of magnitude.
- states like stunned, dashing and knocked down come from one owner ([artifacts/timed-state.luau](artifacts/timed-state.luau)). movement reads them from there.
- `Humanoid:SetStateEnabled` forbids states (FallingDown and Ragdoll off during a dash, Climbing off in a no-climb mode). `ChangeState` is for one-shot transitions.

## character controller library

- the opt-in replacement for the legacy humanoid state machine. it is a beta: turn on the beta feature (File > Beta Features > AvatarAbilities Character Controller Library), then pick it in Avatar Settings > Movement > Abilities. the api is still moving, so read https://create.roblox.com/docs/en-us/characters/character-controller-library.md before building on it.
- a ControllerManager in the character runs GroundController, AirController, ClimbController and SwimController. `ControllerManager.BaseMoveSpeed` and `BaseTurnSpeed` are the base, each controller scales them with `MoveSpeedFactor` and `TurnSpeedFactor`.
- built-in abilities (Running, Sprinting, Crouching, Jumping, Climbing, Swimming and more) are Configurations in the character's `Abilities` folder, tuned by attributes such as `SpeedMultiplier`. fetch one with `AvatarAbilities.getAbilityConfigurationForCharacter(character, name)` (`require("@rbx/AvatarAbilities")`), which works whether or not the folder sits under `AbilityManagerActor`.
- tune per character on `CharacterAdded` from a server script, after waiting for the Running ability to register (it creates the GroundController).
- sprint and crouch are built in: set their `SpeedMultiplier` instead of writing a second speed owner.
- keep Getting Up enabled whenever Falling Down is, or characters trip and never stand.
- custom abilities (dash, wall run, slide, glide) are an `AbilityDefinition` table in a shared ModuleScript, added per character on the server with `AvatarAbilities.addAbilityForCharacter(character, module)`:
  - `StartsWhen` and `RunsWhile` are conditions over sensors (`Sensor.Ground`, `Sensor.Ceiling`, `Sensor.Water`) and labels, combined with `Rule.All`, `Rule.Any` and `Rule.Not`.
  - labels are how abilities coordinate. `TimedLabels` give a window and a cooldown with no timer code (`OnStart = { DashWindow = 0.2 }`, `OnStop = { DashCooldown = 1 }`, and `StartsWhen` holds `Not("DashCooldown")`).
  - `Blocks`, `Stops`, `Suspends` and `ExclusiveGroup` settle which abilities can run together.
  - `Input = { InputName, Mode = "Press" | "Hold" | "Toggle", ActionSlot }` binds through the Input Action System. slots 1 to 7 become touch buttons.
  - callbacks (`OnStart`, `OnUpdate`, `OnStop`) run in both the predicted client simulation and the server's. keep them deterministic, and never yield or destroy instances inside one: set an attribute and react from a normal script.
- with the library on, movement states are abilities and labels. a stun or a root is an ability whose label the others test (`Not("Stunned")`) or that `Blocks` them, so each state still has one source.
- a fully custom ControllerManager (own sensors, `MovingDirection` and `FacingDirection` set every frame) is for momentum games, surfing, custom gravity.

## authority

- the client simulates its own character. abilities send intent, the server checks state and cooldown, the client predicts.
- the server watches outcomes: distance moved per second against the fastest legit speed times 1.5, and teleport jumps. pull back or flag after a sustained breach of several samples: one lag spike looks exactly like a speed hack.
