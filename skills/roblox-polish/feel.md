# feel

how an action feels, and how the game answers the player. read when tuning hits, pickups, movement abilities, rewards or any other thing the player triggers.

the numbers are starting points: tune them in a playtest, then hand the feel to the user with a short list of what to try (`roblox-verify`). trauma shake and the composed FOV are in `roblox-gameplay` camera.md, effect layers and the impact frame in `roblox-vfx`, button press feedback in `roblox-ui`, sound timing in `roblox-audio`.

## the answer comes at once

- every player action answers on the input frame, on the player's own client: the animation starts, a sound plays, something on screen changes. the server's confirmation only draws it for other players, so nothing is drawn twice.
- three channels per action: motion, sound and a visual change. an action that feels thin is usually missing a channel. add the missing one before making an existing one bigger.
- a refused action answers too: a dull sound, a short shake of the thing pressed, the reason in text. silence reads as lag.
- when the server refuses an action the client already drew, the client cancels its effect through the effect's own cancel path (`roblox-vfx`).

## starting feel numbers

- hitstop: 0.05s on light hits, 0.09s on heavy hits. the attack track and its impact emitters freeze together (`AdjustSpeed(0)`, emitter `TimeScale = 0`), then resume.
- hitstop is local presentation. the attacker's client freezes its own track and emitters; server time, other players and the victim's controls keep running.
- one swing stops once. a swing that hits five enemies plays one hitstop, never five in a row.
- camera kick on light hits: 3 discrete offsets over 0.1s, then reset. no per-frame loop. slams and explosions use the trauma shake in `roblox-gameplay` camera.md, so the two never stack.
- hit flash: 0.07s white Highlight on the victim. keep one Highlight per character and switch `Enabled`, since adding and removing Highlights rebuilds geometry and causes spikes. a client shows at most 255 Highlights, and a disabled one still holds a slot.
- fov punch: +4, eased back over 0.22s, with a flag so overlapping punches never ratchet the base fov.
- squash and stretch on pickups, landings and bouncy props: scale to about 1.15 wide by 0.85 tall over 0.06s, then settle to 1 over 0.12s with Back Out.

## arrivals and exits

- everything that appears arrives: 0.1 to 0.25s, scaled up from about 0.8 with Back Out, faded in, or dropped in. everything that leaves exits a little faster (0.1 to 0.2s) and leaves a beat behind (a puff, a sound, a number).
- Out easing (Quad, Quint, Back) on anything that answers the player, so most of the motion lands in the first frames. Linear is for constant motion only: conveyors, spinners, progress bars.
- anticipation before, follow-through after: a short pull back before a big move and an overshoot that settles after it. the same shape on a door, a chest lid and a ui card.

## scale the answer to the event

feedback comes in steps the player can tell apart, and the biggest step is rare.

| event | hitstop | camera | added on top of the step above |
|---|---|---|---|
| light hit | 0.05s | the discrete kick | hit flash, sparks, a sound with about ±8% pitch |
| heavy hit | 0.09s | a stronger kick | dust or debris, a lower and longer sound |
| kill, crit or finisher | 0.09s | fov punch | a second effect layer, a sting, the number in a bigger style |
| slam, explosion, boss beat | 0.09s when it lands on a target | trauma shake | a shockwave, a light flash, a moment of quiet after |

- when everything shakes, nothing does. screen-level feedback (shake, kick, fov punch, hitstop) fires for the biggest event of the moment, once, and smaller events in the same frame keep only their local layers (sparks, flash, sound).
- rewards follow the same steps: small, big and jackpot each add a channel (count, sound, particles, a pause), never only a bigger number (`roblox-vfx` ui-effects.md has the counts).
- `GuiService.ReducedMotionEnabled` and the game's own shake option drop the kick, the shake and the fov punch. the hit flash, sparks and sound stay, so the hit still reads.

## feedback rules

- chance-based procs and drops show an effect only on a hit. a miss is never advertised.
- stats show on the character: speed lines, aura and trail strength scale with the stat, so growth is visible without opening a menu.
- one feedback language across mechanics: every tap and hit uses the same pulse shape, and color tells mechanics apart.
- every tier step (rarity, level, evolution, a vehicle or tool upgrade) changes at least two channels: color, silhouette or size, idle motion, sound, vfx. a static rare item reads as broken, and tiers that differ only in tint read as the same thing.

## checks

- channel toggle: play the action with sound off, then with effects off, then with camera feedback off. it must still read each time, and feel worse each time. a channel nobody misses is cut.
- spam the action for 10 seconds: nothing stacks, sticks or drifts (fov back at base, camera back at rest, scale back at 1).
- hit five targets with one swing: one hitstop, one kick.
- reduced motion on: the action still reads.
- the list of what to try goes to the user. driving, movement, camera and hit feel are judged by a person.
