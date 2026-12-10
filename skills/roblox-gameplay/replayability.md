# replayability

several ways to play and reasons to come back. read when planning which players the game serves, adding a mode, prestige, offline progress, rotation, seasons, endgame or social systems. update cadence and retention metrics are in `roblox-platform` growth.md, live systems in live-ops.md. the earn and spend loop itself is [currency-loop.md](currency-loop.md).

## the loop has three layers

- minute action: the thing the player does every few seconds (swing, plant, jump, shoot).
- repeated action set: the handful of minute actions chained into what a session is spent on (clear a wave, fill a bag and sell it, finish a run).
- progression engine: what the repeated set feeds (levels, unlocks, prestige, collections). without it, the game turns repetitive and shallow by day two.
- retention follows the layers: day 1 rides on the minute action, onboarding and performance; day 7 on progression; day 30 on updates and friends.

## pick the motivations

pick 3 to 5 the game serves, write them in the game notes, and give each a feature. one mode that serves none of them gets cut.

| motivation | what the player wants | roblox pairing |
|---|---|---|
| destruction | to break things and see it | physics debris, breakable props, a wrecking tool, chain reactions |
| excitement | speed and surprise | races, falling floors, random events mid-round, rare drops with a big reveal |
| competition | to beat others | rounds with a skill input, daily, weekly and all-time leaderboards, duels |
| community | to be with friends | shared plots, co-op bosses, parties, trading, gifting |
| challenge | to master something hard | obby stages, hard modes, timed trials, bosses with telegraphs |
| strategy | to plan and outthink | build layouts, loadouts, input mixes, a pre-run shop |
| completion | to fill every slot | collection index, badges, milestone tracks |
| power | to see the numbers climb | upgrades, prestige, multipliers shown on what applies them |
| fantasy | to be someone else | roleplay jobs, avatars, themed worlds, vehicles |
| story | to find out what happens | quest chains, npc dialogue, area lore that unlocks with progress |
| design | to make something their own | base decorating, placement, outfits, plot themes |
| discovery | to find hidden things | secret areas, hidden badges, new zones behind gates, rare spawns |

## progression that does not end

- prestige is open-ended: no last rebirth. each one costs more and pays a little more, so there is always a next one.
- a reputation prestige never resets: earned from produced goods, capped (e.g. +0.25% sell price per point, to +25%). goods bought from another player or a shop earn none, which closes the buy-to-resell exploit.
- output quality comes from the input mix, not just the count: e.g. 70% or more of one input grades the output as that variety, worth more. players rearrange what they own instead of only adding more.
- endgame content for veterans: a mode, a boss or a ladder only maxed players reach, so they have a reason to stay after the last unlock.

## time away

- offline or async progress: capped, computed once on load, shown in one popup (`roblox-platform` live-ops.md).
- decay sims (crops that rot, pets that starve) pause instead: on load, shift every saved timestamp forward by the time away. nothing dies while the player is gone.
- safety net: when the last producer dies (last pet, last plant), grant one free replacement, at most once per UTC day. a player never lands in a state with no way to earn.

## sessions and runs

- run-based sessions: a short run with its own start, rising stakes and end. a pre-run shop spends earnings on the next run, so every run feeds the next.
- emergent player-vs-player play: steal, raid, race for a spawn, contest territory. other players are content that never runs dry. give the loser something (a share, a cooldown, a protected minimum) so losing is not quitting.

## rotation and seasons

- rotate what is on offer: shop stock, daily quests, world events, restocks. derive each from the clock so every server agrees (`roblox-platform` live-ops.md timed events).
- scarcity is real: a "limited" item that comes back next week teaches players to ignore every limit.
- seasons rotate multipliers (this season fire items earn x2, next season water), so the best choice changes and old items come back into use.
- daily quests: dealt from the UTC day and a per-player seed, 3 from a pool, the same on every server ([currency-loop.md](currency-loop.md) quests).

## social hooks

- compact maps where players see each other. no solo instances that split friends into separate copies of the world.
- co-op goals (shared bosses, server-wide targets), trading, parties that join and teleport together.
- leaderboards in three windows: daily, weekly, all-time. a new player can top a daily board, never an all-time one.
- veterans can gift newcomers (spare items, a starter boost), so experienced players have a reason to help.

## avoiding content drought

new content ideas, from the gap to tested idea cards: `roblox-new-content-explore`.
- build reusable systems first (a zone kind, an enemy kind, an event kind), then make content as data on them.
- cheap variants: recolours, new item sets on an existing system, remixed layouts. most of a drop should be these.
- never build a new system inside a cadence release. ship the system early behind a flag, then fill it with content drops.
- do not let most players finish a drop at once. gate part of it by progress or time, so the next drop lands before the last one is done.
- weekly fixed drops spike play but go stale without depth: each drop needs something to chase for weeks, not an afternoon.

## edges

- a brand new player and a veteran in the same server both have something to do.
- a player back after a month sees what changed and has a goal on their first screen.
- a solo player on an empty server still has a full loop, with bots or solo goals where the mode needs others.
