---
name: roblox-gameplay
description: Design Roblox gameplay systems such as combat, controls, camera, movement, interaction, building placement, currency loops (tycoons, simulators, idle, clicker), round-based events and leaderboards, npcs, economy, quests, progression, replayability, spawning, weather and zones. Use when designing or reviewing how a Roblox game plays, or planning any gameplay system, including ones not listed here.
---

# roblox-gameplay

how a system plays. the code for it follows `roblox-scripting`, security and data rules are in `roblox-engine`.

a game or mechanic named as a reference is expanded like any other (`roblox-plan` references.md): the loop, the first minute, the controls, the feedback, the moment players talk about, judged good and bad, then rebuilt in this game's theme.

## principles

- depth layers: moment-to-moment play (seconds), session goals (minutes), long-term progression (days). every system says which layer it feeds.
- one focal point: one core loop that everything else supports. a system that supports nothing gets cut or rethought.
- leading lines: quests, paths, rewards and npc behaviour pull the player toward the next thing to do.
- rhythm: pacing alternates tension and rest (fight, loot, safe zone, fight). rewards land at a steady, slightly rising rhythm.
- every light has a source: every reward, death, drop and price has a cause the player can see and understand.
- warm against cool: tense moments against safe moments. a safe zone feels safe because danger exists elsewhere.
- landmark ring: a main feature arrives with its supporting pieces (a boss brings its arena, intro, music, telegraphs, rewards, retry flow, leaderboard).
- edges hold detail: first-time players, rejoining players, reconnecting players, players at max level, players with nothing, and exploits at every reward source.
- clusters of mixed size: enemy waves, loot drops and rewards mixed in size and rarity, never uniform.
- nature rules: spawns, weather, prices and difficulty follow rules tied to the world state (time, location, player count, progress), stored as config.
- level of development locks facts: the core loop is locked and fun with placeholder art before content is made for it.
- pacing has numbers: target minutes per stage and hours to the end of the content, set in the plan. without them pacing comes out far too short.
- balance is its own pass: enemy damage and health, prices and income in one table, scaled against the player's stage. numbers typed in while building content are placeholders.

## combat systems

combat comes in many shapes: action melee, shooters, tower defense, turn-based, pvp arenas, wave survival. the resolver and server checks apply to all of them; guard, parry and poise only where the design has them.
- every damage source (basic attacks, skills, boss patterns, area zones) goes through one hit resolver, in a fixed order:
  1. alive and hostile (team, pvp rules, safe zones)
  2. invulnerability frames and perfect evade
  3. guard, parry, shields, armor
  4. damage
  5. poise or stagger
  6. hit reaction
  7. confirm to clients (and any reward, through the economy's `Grant`)
  
  skip the steps the game does not have, keep the order. an attack that skips the resolver also skips every defence.
- with enemy crowds, attack tokens cap how many enemies attack one player at once. the rest circle and wait.
- in action combat, players have poise too, so groups of enemies cannot flinch-lock them.
- telegraphs and hit tests call the same geometry function, so the red zone is exactly the hit zone.
- bosses are data: phases by health fraction, attack recipes drawn from the shared skill registry, and a selection mode. a stunned boss is interrupted between recipe steps.
- an input buffer holds a few early presses. a press into a full buffer replaces the last one.
- soft targeting scores `distance * (2 - dot)`, preferring targets in front over targets that are merely close.
- timed states (hitstun, stagger, knockdown) have priorities: higher replaces lower, and knockdown is never refreshed, only outranked.

## controls and camera

- actions are named by intent (Dash, Interact), bound per device through the Input Action System, and reachable on keyboard, gamepad and touch. input only sends intent; the server decides.
- one owner per shared value: one modifier stack sets WalkSpeed, one mode switcher owns the camera, one state owner says stunned or dashing.
- feel is numbers tuned in a playtest: walk 16, sprint 24, coyote time and jump buffer 0.1 s, dash 50 studs/s for 0.15 s.
- camera and haptics are local presentation. shake and rumble respect reduced motion and a settings toggle, and are never the only signal.
- [input.md](input.md): read when adding controls, touch or gamepad support, rebinding, or haptics.
- [movement.md](movement.md): read when tuning walk, jump and sprint, adding movement abilities, or using the Character Controller Library.
- [camera.md](camera.md): read when building camera modes, cutscenes, spectate, handovers between cameras, or shake.

## interaction and guidance

- ProximityPrompt for world use. the server rechecks distance, hold time, cooldown and state, because exploits fire prompts from anywhere.
- costly or irreversible actions use a hold (0.5 to 1.5 s). cheap or reversible ones are a tap.
- every interaction registers its cleanup before it yields, and the cleanup runs on every exit path.
- the server decides the current objective, the client shows it. guides hide near the target and can be turned off.
- [interaction.md](interaction.md): read when adding prompts, pickups, doors, npc talk, machines or objective markers.

## zones and context

a zone is a named area that changes rules and presentation together: home base, shop, safe zone, a danger ring, a boss arena, a biome. read from one module ([artifacts/zones.luau](artifacts/zones.luau)).
- the server asks the zone before any zone-only action. the client tracks the player's zone, and every layer watches it.
- each layer keys its own config by zone name:
  - hud panels and prompts (`roblox-ui`)
  - music and ambience (`roblox-audio`)
  - Atmosphere, fog, ColorCorrection and light presets (`roblox-environment`)
  - camera mode, input actions, footstep sounds
  - spawn tables, enemy level, weather, drop rates

  a new zone is one row per layer, not new code.
- a zone-only control is hidden outside its zone and refused by the server outside it. hiding alone is not a rule, and a refusal alone is a dead button.
- overlaps resolve by priority (an arena inside a biome). changes fade (music crossfade, a light tween over 1 to 2 s), and a new zone must hold for a moment before it counts, so walking a border never flickers.
- the same watch pattern fits every context state: round phase, day or night, menu open, in a vehicle, carrying something. presentation reads the state and never keeps its own copy.
- danger reads from the world before combat does: darker light, thicker fog, denser growth, tenser music and weather deeper in.
- an environmental gate (dark, cold, toxic) opened by an upgrade (a lamp, a coat, a filter) makes progress felt. leave slack: an under-geared player can still push in at higher risk. hard locks are for story beats.

## currency loops

- earn from sources, spend at sinks, spending makes sources stronger. tycoons, simulators, idle and clicker games are this loop as the core. sources vary: passive generators, production chains, clicks, kills, territory, trade.
- unlocks are config with effects per source, buy checks run at buy time, every earn goes through one server `Grant`, physical drops are presentation.
- [currency-loop.md](currency-loop.md): read when designing any earn and spend system, unlock tree, prestige, owned plot, random rewards, collections, quests, daily quests, onboarding, a tutorial, or where passes attach to the loop.

## replayability

- every game serves a few named player motivations, and its loop has a minute action, a repeated action set and a progression engine.
- [replayability.md](replayability.md): read when picking motivations and modes, or adding prestige, offline progress, rotation, seasons, endgame or social hooks.

## events and competition

- the round schedule comes from the shared clock, never a sent deadline. a competitive score needs a skill input that moves it, or it is a stat display.
- [events.md](events.md): read when adding rounds, timed events, leaderboards, teams, relays or bots.

## placement

- the client ghost and the server call the same fit check, so green always means placeable. the client sends grid cells, never a CFrame.
- [placement.md](placement.md): read when building build modes, base editors or purchase previews.

## test arena

build a test area into the place: dummies of each enemy type that never die, refill health, walk home and grant no rewards, plus one dummy that attacks so defence can be practised. debug commands spawn and reset them.

## done

done = a playtest log showing the core loop works start to finish, plus the edge players tested (new, rejoining, maxed out, broke), the loop played gamepad-only and touch-only, and every reward source checked against the exploit tests in `roblox-scripting`.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/spawn-table.luau](artifacts/spawn-table.luau): config-driven waves mixed by size, unlocked by progress, scaled by player count
- [artifacts/timed-state.luau](artifacts/timed-state.luau): combat states with priority, server-time expiry in attributes, and revision-guarded timers
- [artifacts/input-actions.client.luau](artifacts/input-actions.client.luau): input contexts and actions built from a table, one binding per device, rebinding with swap on conflict, save and load as key names
- [artifacts/camera-shake.client.luau](artifacts/camera-shake.client.luau): trauma shake that undoes its offset each frame so the default camera never drifts, scaled by reduced motion
- [artifacts/interactions.server.luau](artifacts/interactions.server.luau): one server entry point for all ProximityPrompts with distance, hold time, cooldown and lock checks
- [artifacts/placement.luau](artifacts/placement.luau): shared grid snap, cell validation and fit check used by both the ghost and the server
- [artifacts/placement-preview.client.luau](artifacts/placement-preview.client.luau): the placement ghost, snapped, gliding and tinted from the shared fit check
- [artifacts/unlock-tree.luau](artifacts/unlock-tree.luau): unlocks for any currency loop as pure functions: buy checks per currency, available unlocks, next goal, yield per source, tree validation
- [artifacts/objective-beam.client.luau](artifacts/objective-beam.client.luau): world-space guidance beam to the current objective, re-resolved twice a second
- [artifacts/zones.luau](artifacts/zones.luau): named zones from tagged parts: priority on overlap, a server check for zone-only actions, and a client tracker that tells ui, audio and lighting when the zone changes
- [artifacts/round-schedule.luau](artifacts/round-schedule.luau): round index, phase and seconds left from the shared clock (active window, podium window), with a seed per round
