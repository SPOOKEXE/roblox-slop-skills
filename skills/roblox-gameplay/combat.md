# combat

how fights resolve, how enemies behave and how fights stay fair. read when designing or reviewing any system that deals damage: melee, guns, abilities, tower defense, wave survival, turn-based, pvp, bosses or enemy ai. guard, parry and poise apply only where the design has them. the resolver, the server checks and the fairness rules apply to all of them.

the server check of a client-claimed hit is in `roblox-engine` networking.md. hitstop, hit flash and camera kick numbers are in `roblox-polish` feel.md, windup and telegraph times in `roblox-vfx`, swing and hit animation in `roblox-animation`. the numbers behind health and damage: [balance.md](balance.md).

## the hit resolver

every damage source (basic attacks, skills, boss patterns, area zones, traps) goes through one hit resolver, in a fixed order:

1. alive and hostile (team, pvp rules, safe **zones**, spawn protection)
2. invulnerability frames and perfect evade
3. guard, parry, shields, armor
4. damage
5. poise or stagger
6. hit reaction
7. confirm to clients (and any reward, through the economy's `Grant`)

skip the steps the game does not have, keep the order. an attack that skips the resolver also skips every defence, so a new damage source is a new caller of the resolver.

- telegraphs and hit tests call the same geometry function, so the red zone is exactly the hit zone.
- the resolver returns what happened (blocked, parried, evaded, hit for N, killed) and every reaction reads that result: damage numbers, sounds, the attacker's hitstop, the kill feed.
- spawn protection is a ForceField. `Humanoid:TakeDamage` respects it and a direct `Health` write ignores it, so the resolver applies damage through `TakeDamage` or checks for the ForceField in step 1.

## the shape of an attack

- every attack has three parts: windup (the telegraph), active (it can hit), recovery (the attacker is open). recovery is the price of the attack: the bigger the hit, the longer the recovery.
- each attack row in config holds those three times, its damage, poise damage, reach and what may cancel it. a cancel table (dodge cancels recovery, nothing cancels a heavy windup) is data, read by the state owner.
- damage lands only after the telegraph ends, and the active window is the frames the weapon visibly crosses the target.
- an input buffer holds a few early presses (about 0.2 s). a press into a full buffer replaces the last one.
- soft targeting scores `distance * (2 - dot)`, preferring targets in front over targets that are merely close.
- timed states (hitstun, stagger, knockdown) have priorities: higher replaces lower, and knockdown is never refreshed, only outranked ([artifacts/timed-state.luau](artifacts/timed-state.luau)).

## defence

every defence has a cost and a counter, so no option is always right:

| option | starting numbers | cost | countered by |
|---|---|---|---|
| dodge | invulnerable 0.2 to 0.4 s of a 0.5 s roll | stamina or a 0.6 to 1 s cooldown | delayed and multi-hit attacks |
| block | takes 10 to 30% as chip damage | no attacking, drains guard | heavy attacks and grabs break guard |
| parry | 0.1 to 0.2 s window at the start of the block | a miss takes the full hit | feints, unblockable attacks marked by their own color |
| poise | absorbs light hits without flinching | breaks into a long stagger | many small hits in a short time |

- players have poise too, so a group of enemies cannot flinch-lock them.
- a full-health player dies in one hit only to an attack with a telegraph of 1 s or more.

## enemy behaviour

- an enemy is a small server state machine: idle, alert, chase, attack, return. it thinks 5 to 10 times a second, and sleeps when no player is within about 150 studs (cost rules: `roblox-engine` performance.md).
- notice: sight inside a range and a cone with a line of sight check (about 40 to 60 studs), plus any damage taken. alert lasts about 0.5 s with a visible tell (a bark, an icon, a turn) before the chase, so the player sees they were spotted.
- pick a target by threat: damage dealt, plus healing done in co-op. keep the current target for at least 2 to 3 s, and switch only to a target with about 1.2 times its threat, so the enemy commits instead of flickering between two players.
- leash: past a set radius from its home (about 60 to 100 studs) the enemy returns, ignores damage on the way and heals to full on arrival. a leash stops players dragging a boss into a safe zone.
- an unreachable target resets the fight: when pathing to the target fails for about 3 s, the enemy uses a ranged attack or returns home. an enemy the player can hit from a ledge it cannot reach is a free reward source.
- attack tokens cap how many enemies attack one player at once (2 or 3 in melee). the rest circle and wait, and enemies in front of the camera get tokens first, so hits come from where the player is looking.
- an off-screen attack carries a sound cue the player can turn toward.
- disposition is a config field per enemy kind: passive (never attacks, flees when hit), defensive (fights back at whoever hit it), aggressive (attacks on notice). the player can read it before the first hit, from a name color, a stance or a sound.
- who fights whom is a faction table (hostile, neutral, friendly per pair), read in resolver step 1. predators that hunt wildlife and two camps at war are rows in it. a kill made by an npc pays nobody, and a player's reward follows their damage share, so a fight between npcs is never a free farm.
- an enemy that heals, eats or calls for help mid-fight does it as a telegraphed action of 1 to 2 s that a hit or a stagger interrupts. a heal the player cannot stop is only more health.
- roles over stats: fodder, ranged, rusher, tank, support. a wave mixes roles and sizes ([artifacts/spawn-table.luau](artifacts/spawn-table.luau) mixes one big, a few medium and many small, and adds 25% count per extra player). a new enemy appears alone first, then mixed into waves.
- spawns are out of sight and at least about 30 studs from any player, with a cap on living enemies per player.

## bosses

- bosses are data: phases by health fraction, attack recipes drawn from the shared skill registry, and a selection mode. a stunned boss is interrupted between recipe steps.
- each phase adds one new thing to learn and keeps the old ones. the fight teaches a pattern in phase 1 and tests it under pressure later.
- a boss brings its landmark ring: arena, intro, music, telegraphs, rewards, retry flow, leaderboard. the retry puts the player back at the arena door within seconds, never at the far end of the map.
- a boss resets (full health, phase 1) when every fighter is dead or outside the arena for a few seconds.

## pvp and co-op

- time to kill sets the feel of pvp: under 1 s rewards the first shot, 3 to 6 s leaves room to react, counter and escape. pick it on purpose and tune health against it.
- spawn protection lasts 2 to 3 s and ends early on the player's first attack. spawn points are picked farthest from enemies and outside their line of sight.
- pvp is a place or a choice: a pvp zone, an arena queue, a flag the player turns on. safe zones refuse damage in resolver step 1.
- gear widens options more than power. cap the advantage of the best gear over a starter kit (about 20 to 30% in open pvp), or normalise stats inside arenas.
- kill credit goes to the last hit, assists to anyone who dealt damage in the last 10 s. rewards split by damage share, and pay shrinks for killing the same player again within a few minutes.
- a player who leaves mid-fight with loot at stake counts as killed.
- co-op loot is per player, so nobody races a friend for the drop. a late joiner earns for the part they fought.
- difficulty scales with player count on one knob per enemy kind: more enemies for waves (the spawn table), more health for a boss (about +50% per extra player).
- co-op deaths go to a downed state with a revive (hold 2 to 3 s) before a respawn, so a death is something teammates act on.

## test arena

build a test area into the place: dummies of each enemy type that never die, refill health, walk home and grant no rewards, plus one dummy that attacks so defence can be practised. debug commands spawn and reset them (`roblox-scripting` debug commands).

## done

- every damage source calls the resolver: a search of the code for health writes finds one place.
- the `roblox-verify` combat checklist passes: scripted input sequences against dummies, the scenario matrix (each combo, dodge through a charge, parry, poise stagger, a crowd cannot flinch-lock the player), pose captures.
- measured time to kill and hits to die per enemy role sit inside the targets in the balance table ([balance.md](balance.md)).
- an enemy hit from an unreachable spot resets, and a leashed enemy returns and heals.
- reward sources: dummies pay nothing, repeat kills of one player pay less, and a kill is paid once on the server's confirm.
