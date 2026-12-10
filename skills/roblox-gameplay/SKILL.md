---
name: roblox-gameplay
description: Design Roblox gameplay systems such as combat, npcs, economy, quests, progression, spawning and weather. Use when designing or reviewing how a Roblox game plays, or planning any gameplay system, including ones not listed here.
---

# roblox-gameplay

how a system plays. the code for it follows `roblox-scripting`, security and data rules are in `roblox-engine`.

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

## done

done = a playtest log showing the core loop works start to finish, plus the edge players tested (new, rejoining, maxed out, broke) and every reward source checked against the exploit tests in `roblox-scripting`.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/spawn-table.luau](artifacts/spawn-table.luau): config-driven waves mixed by size, unlocked by progress, scaled by player count
