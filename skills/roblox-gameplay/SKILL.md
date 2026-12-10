---
name: roblox-gameplay
description: Gameplay design for Roblox, how a game or system plays. Covers the core loop, combat and enemy ai, controls, camera, movement, interaction, zones, placement, economy and currency loops (tycoon, simulator, idle, clicker), quests and onboarding, character progression (stats, gear, status effects, abilities, loot tables), rounds and leaderboards, replayability, difficulty and balance. Use when designing, tuning or reviewing any gameplay system or its numbers, including a system not listed here.
---

# roblox-gameplay

how a system plays: what the player does, what answers, what it costs and why they do it again. the code follows `roblox-scripting`. server authority and remote rules are in `roblox-engine`, saving and selling in `roblox-platform`.

a game or mechanic named as a reference is expanded like any other (`roblox-plan` references.md): the loop, the first minute, the controls, the feedback, the moment players talk about, judged good and bad, then rebuilt in this game's theme.

## order of work

1. name the loop. the core loop is one sentence: the verb, the reward, and what the reward buys back into the verb ("mine ore, sell it, buy a pick that mines faster"). a system names the layer of that loop it feeds: seconds, minutes or days. done when the sentence is in the plan and every system has a layer. a system that feeds none is cut or rethought.
2. write the system sheet, one line each:
   - the verbs: what the player presses, and what answers within 0.1 s.
   - the targets: seconds per action, minutes per goal, time to kill ([balance.md](balance.md)).
   - the state it adds, and the one owner of each piece.
   - failure: what the player loses, and how fast they are back in play.
   - the landmark ring: every supporting piece it arrives with.
   - the edge players it must survive (see principles).
   - every reward source, and what the server checks before paying.

   done when no line is blank. a blank is a question for the user, asked with a recommended answer.
3. greybox it and play it. placeholder art, real inputs, real numbers from config. done when the loop runs start to finish in a playtest and the feel numbers have had one tuning round.
4. run the balance pass on one table ([balance.md](balance.md)). numbers typed in while building are placeholders until then.
5. check it against done, below.

## principles

- depth layers: moment-to-moment play (seconds), session goals (minutes), long-term progression (days). every system says which layer it feeds.
- one focal point: one core loop that everything else supports.
- leading lines: quests, paths, rewards and npc behaviour pull the player toward the next thing to do.
- rhythm: pacing alternates tension and rest (fight, loot, safe zone, fight). rewards land at a steady, slightly rising rhythm.
- every light has a source: every reward, death, drop and price has a cause the player can see and understand.
- warm against cool: tense moments against safe moments. a safe zone feels safe because danger exists elsewhere.
- landmark ring: a main feature arrives with its supporting pieces (a boss brings its arena, intro, music, telegraphs, rewards, retry flow, leaderboard).
- edges hold detail: first-time players, rejoining players, reconnecting players, players at max level, players with nothing, a solo player on an empty server, and exploits at every reward source.
- clusters of mixed size: enemy waves, loot drops and rewards mixed in size and rarity.
- nature rules: spawns, weather, prices and difficulty follow rules tied to the world state (time, location, player count, progress), stored as config. new content is a new row.
- level of development locks facts: the core loop is locked and fun with placeholder art before content is made for it.

## the first minute

- the player does the core verb within about 15 s of spawning, gets the first reward inside the first minute and makes the first purchase or upgrade within about 3 minutes.
- the spawn faces the first thing to do, in sight and a few seconds' walk away.
- teach by doing: one instruction on screen at a time, each cleared by the player doing it. the first input comes before any wall of text or long cutscene.
- the onboarding chain, tutorial rules and the first 5 minutes of a currency loop: [currency-loop.md](currency-loop.md).

## failure and loss

- failing costs time. banked progress stays: the player loses the unbanked part of a run, a streak or a position, and keeps what was saved.
- back in play within about 5 s: respawn at a checkpoint or the nearest safe spot (`Players.RespawnTime` defaults to 5), close enough that the walk back is under about 15 s.
- every death names its cause: what hit the player, from where. an unexplained death reads as a bug.
- a waiting player has something to do: spectate, a next-round countdown, a shop. waits stay under about 10 s outside round modes.
- every state has a way forward: a player with no currency, no tool, no ammo or a stuck character can still earn or reset, and a reset costs no banked progress.
- dropping items on death belongs to modes built around it (extraction, open pvp), stated before the player enters.
- repeated failure eases in the open, and difficulty rises as a sawtooth ([balance.md](balance.md)).

## combat

- every damage source goes through one hit resolver in a fixed order: alive and hostile, invulnerability, guard, damage, poise, reaction, confirm. a new damage source is a new caller, so it inherits every defence.
- telegraphs and hit tests call the same geometry function, so the red zone is exactly the hit zone.
- enemies commit to a target, leash home, and reset when they cannot reach the player.
- [combat.md](combat.md): read when designing anything that deals damage: the resolver steps, attack shape, defence options, enemy behaviour and aggro, bosses, pvp and co-op fairness, the test arena.

## controls and camera

- actions are named by intent (Dash, Interact), bound per device through the Input Action System, and reachable on keyboard, gamepad and touch. input only sends intent; the server decides.
- one owner per shared value: one modifier stack sets WalkSpeed, one mode switcher owns the camera, one state owner says stunned or dashing.
- feel is numbers tuned in a playtest: walk 16, sprint 24, coyote time and jump buffer 0.1 s, dash 50 studs/s for 0.15 s.
- camera and haptics are local presentation. shake and rumble respect reduced motion and a settings toggle, and always pair with a visual and a sound.
- [input.md](input.md): read when adding controls, touch or gamepad support, input glyphs, rebinding, or haptics.
- [movement.md](movement.md): read when tuning walk, jump and sprint, adding movement abilities, or using the Character Controller Library.
- [camera.md](camera.md): read when building camera modes, cutscenes, spectate, handovers between cameras, or shake.

## interaction and guidance

- ProximityPrompt for world use. the server rechecks distance, hold time, cooldown and state, because exploits fire prompts from anywhere.
- costly or irreversible actions use a hold (0.5 to 1.5 s). cheap or reversible ones are a tap.
- every interaction registers its cleanup before it yields, and the cleanup runs on every exit path.
- the server decides the current objective, the client shows it. guides hide near the target and can be turned off.
- [interaction.md](interaction.md): read when adding prompts, pickups, doors, npc talk, machines or objective markers.

## zones and context

a **zone** is a named area that changes rules and presentation together: home base, shop, safe zone, a danger ring, a boss arena, a biome. read from one module ([artifacts/zones.luau](artifacts/zones.luau)).
- the server asks the zone before any zone-only action. the client tracks the player's zone, and every layer watches it.
- each layer keys its own config by zone name:
  - hud panels and prompts (`roblox-ui`)
  - music and ambience (`roblox-audio`)
  - Atmosphere, fog, ColorCorrection and light presets (`roblox-environment`)
  - camera mode, input actions, footstep sounds
  - spawn tables, enemy level, weather, drop rates

  a new zone is one row per layer, with no new code.
- a zone-only control is hidden outside its zone and refused by the server outside it. it needs both: hiding alone is not a rule, and a refusal alone is a dead button.
- overlaps resolve by priority (an arena inside a biome). changes fade (music crossfade, a light tween over 1 to 2 s), and a new zone must hold for a moment before it counts, so walking a border stays steady.
- the same watch pattern fits every context state: round phase, day or night, menu open, in a vehicle, carrying something. presentation reads the state and the state has one owner.
- danger reads from the world before combat does: darker light, thicker fog, denser growth, tenser music and weather deeper in.
- an environmental gate (dark, cold, toxic) opened by an upgrade (a lamp, a coat, a filter) makes progress felt. leave slack: an under-geared player can still push in at higher risk. hard locks are for story beats.

## currency loops

- earn from sources, spend at sinks, spending makes sources stronger. tycoons, simulators, idle and clicker games are this loop as the core. sources vary: passive generators, production chains, clicks, kills, territory, trade.
- unlocks are config with effects per source, buy checks run at buy time, every earn goes through one server `Grant`, physical drops are presentation.
- [currency-loop.md](currency-loop.md): read when designing any earn and spend system, unlock tree, prestige, owned plot, random rewards, collections, quests, daily quests, onboarding, a tutorial, or where passes attach to the loop.

## balance and difficulty

- every number a player feels has a written target (time to kill, hits to die, minutes per goal, minutes per stage, hours of content), and the number is derived from the target. pacing with no target comes out far too short.
- one balance table holds every stage side by side, and a test keeps the felt values inside their bands for the starting and the maxed player.
- [balance.md](balance.md): read when writing or tuning any number a player feels, planning pacing, hunting a dominant strategy, setting drop rates, or when a playtest says too easy, too hard or grindy.

## progression

- every bonus reaches a stat through one pipeline in one order (flat adds, percent adds, multipliers, cap). gear, effects, sets, pets and paid boosts are sources into it, and nothing writes a final value.
- an item is a definition row plus a saved instance, one item kind with optional capability fields. a new stat, item, effect, ability or drop is a config row.
- [progression.md](progression.md): read when a game has a stat sheet, levels or mastery, equipment, rolled or upgradeable items, buffs and debuffs, skills, classes, pets or loot tables.

## replayability

- every game serves a few named player motivations, and its loop has a minute action, a repeated action set and a progression engine.
- [replayability.md](replayability.md): read when picking motivations and modes, or adding prestige, offline progress, rotation, seasons, endgame or social hooks.

## events and competition

- the round schedule comes from the shared clock, never a sent deadline. a competitive score needs a skill input that moves it, or it is a stat display.
- [events.md](events.md): read when adding rounds, timed events, leaderboards, teams, relays or bots.

## placement

- the client ghost and the server call the same fit check, so green always means placeable. the client sends grid cells, never a CFrame.
- [placement.md](placement.md): read when building build modes, base editors or purchase previews.

## done

done = a playtest log with each check below that applies, each with its evidence (`roblox-verify`):
- the core loop played start to finish, with the time to the first verb, first reward and first purchase measured against the first minute.
- each edge player played: new, rejoining mid-progress, maxed out, with nothing, alone on a server.
- the loop played gamepad-only and touch-only.
- every number in config, with a target, and the measured values inside their bands ([balance.md](balance.md) done).
- every reward source checked against the exploit tests in `roblox-scripting`: spam, replay, wrong place, wrong state, and it pays once.
- every gated or zone-only control: hidden where it does not apply, refused by the server there, and says why when locked.
- death and failure: the cause is shown, the player is back in play inside the target, and banked progress is intact.
- per system, where the game has it:
  - combat: [combat.md](combat.md) done.
  - stats, items, effects and loot: [progression.md](progression.md) done.
  - currency loop: the curve test and the unlock tree validation pass, a double buy charges once, a rejoin rebuilds the base before any buy.
  - rounds: two clients show the same round and timer, a late joiner sees the live timer, and a score for any round but the live one is refused.
  - placement: every green ghost is accepted by the server, and non-integer, NaN and out-of-range requests are refused.
  - interaction: the test list in [interaction.md](interaction.md) passes.
  - camera and movement: the same feel at 30 and 240 fps, and the active camera mode and input context come back after a respawn.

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
