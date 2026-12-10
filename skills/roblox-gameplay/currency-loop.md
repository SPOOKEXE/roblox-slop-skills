# currency loop

a currency loop is any system where the player earns currency from sources, spends it at sinks, and the spending makes their sources stronger (or buys status). tycoons, simulators, idle and clicker games are this loop as the core, and most other genres have one inside (loot and shops in a shooter, gold in an rpg). read when designing any earn and spend system, random rewards, collections, milestone tracks, quest chains, daily quests, onboarding or where paid items attach. saving progress and paid items go through `roblox-platform`. modes, prestige, rotation and social reasons to return: [replayability.md](replayability.md).

## the loop

- source -> wallet -> sink -> a stronger source, a new source, or status. a sink that improves nothing the player cares about is a tax.
- moment (seconds): some earn event the player can see happens every few seconds.
- session (minutes): the next purchase costs about 1 to 3 minutes of current earning, so a goal is always in reach.
- long term (days): prestige (rebirth), collections, rare items, the finished base.
- pick one primary source and 1 or 2 supporting ones. the primary is what the player does most, the others give a break from it.
- an active layer (taps, clicks) can sit on an idle tick, both paying. the server ceiling is the only cap, never a client throttle that drops taps silently. integer stats carry fractional remainders between ticks.

## sources

| source | how it earns | design notes |
|---|---|---|
| passive generators | owned things pay per tick: buildings, machines, workers, buy-buttons that add income | the classic button tycoon. income on a server tick. visible growth is the reward. offline earnings, capped |
| production chains | producers make items, carriers move them, a converter pays: droppers into a collector, farms into a market, mines into a smelter | income is computed from the owned chain. physical items are presentation, unless players can touch them (steal, reroute, sort), then the server simulates a capped count |
| active actions | click or tap, swing a tool, mine, harvest, fish, deliver | one server action per input, rate capped (about 10 to 20 per second for clicks). upgrades raise the yield per action, not the action rate |
| combat | kill enemies, bosses, waves, other players | pay on the server's kill confirm in the hit resolver. split by damage share. no pay from dummies, diminishing pay for spawn camping or farming one player |
| territory | claim land, plots, zones or capture points that pay while held | the server owns ownership and capture timers. contested land needs a visible owner and a clear way to take it |
| trade and sell | sell zones, orders, a market, player trades | prices from config or a server-side market. trades go through `roblox-platform` data.md |
| time and social | daily rewards, playtime, friends or group boosts, codes | live-ops in `roblox-platform` live-ops.md. a bonus on top of the main source, sized in minutes of earning (see numbers) |

## sinks

- unlocks: new sources, areas, tools, tiers of the tree.
- upgrades: yield, speed, capacity, multipliers. each level costs about 1.15 to 1.5 times the last.
- consumables: boosts with a duration (server-time expiry), repairs, fuel, ammo.
- status: cosmetics, titles, base decoration. no power, so spending here never unbalances.
- prestige: resets the wallet and unlocks for a permanent bonus.
- upkeep and fees: tax, rent, repair. keeps a late economy from inflating.
- every source has at least one sink that scales with it. if late income outgrows every price, goals stop meaning anything.

## numbers

- costs grow faster than income, so each goal takes about the same or slightly longer than the last. geometric costs (1.15 to 1.5 per step) against income that grows by additions and a few multipliers.
- the curve test: simulate the whole curve in a pure test, time to each next purchase over a full run, with the starting and maxed player. no early step over about 2 minutes, no late step over the session length the game targets. combat and pacing numbers join the same table ([balance.md](balance.md)).
- prestige: first one after 30 to 60 minutes of play. the bonus is about 10% income per prestige, or paid in a prestige currency spent on permanent upgrades.
- show large numbers abbreviated (1.2K, 3.4M, 5.6B) with a rate (+120/s). doubles stay exact only up to 2^53, so very late economies store a mantissa and exponent, or cap values.
- free rewards (playtime, daily, codes, quest payouts) are sized in minutes of the player's current earn rate, never flat values. flat values get outrun by the core source and retuned forever. include them in the curve test.
- multiple currencies only when each has a job: a soft currency earned everywhere, a prestige or event currency, and a premium one sold for Robux. more than three confuses.
- a live game watches earned against spent per currency per day (`roblox-platform` live-ops.md economy events). earning that outruns spending for a week means the sinks stopped scaling.
- denominations (copper, silver, gold) are one currency shown in parts: one integer in the smallest unit, a round step between parts (100), and prices written in the largest part that fits. they add flavor, never a second wallet.
- one name per currency, the same in ui, quests, toasts and code. "Coins" in the hud and "Gold" in a quest reads as two currencies.
- player levels: tune the XP curve and the level gates together in the curve test. a flat XP curve against gates at 2, 3 and 5 hits every gate in the first minutes and then nothing.

## unlocks as data

- every unlock is config: cost and currency, requirements, prestige needed, and its effects ([artifacts/unlock-tree.luau](artifacts/unlock-tree.luau)). buttons, shop rows and tree nodes are generated from it, not placed by hand.
- an effect adds to or multiplies one source (`Passive`, `Click`, `Kill`, `Territory`), so one tree drives every kind of loop.
- validate the tree in a test: no unknown requirements, no cycles, every item reachable.
- an unlock shows when its requirements are owned. the server checks them again at buy time.
- level gates live in the item config, are shown in the shop ("Level 5") and are enforced on the server at buy time.
- buying is idempotent: buying something already owned does nothing, so a double tap or replayed remote never charges twice.
- owned unlocks are saved as ids. on join, rebuild from the ids, a few per frame, so a full base does not hitch.

## the server owns the wallet

- every earn goes through one server function, `Grant(player, currency, amount, reason)`. multipliers, caps, analytics and exploit logs live there, and nothing else changes the wallet.
- check that everything can land (space, caps, ownership) before spending, then spend and grant in one step with no yield between. a grant that still fails goes to the unclaimed mailbox (`roblox-platform` data.md), never to nothing.
- passive income ticks on the server (about 1 s). the client shows a predicted counter between ticks.
- touch and click sources debounce per player and check ownership. costly buys use a ProximityPrompt with a hold or a confirm.
- auto-play, auto-collect and auto-prestige (often sold as passes) call the same gated server function as the button. a pass skips the press, never the checks.
- the manual version of anything sold as automation is fun on its own. a chore timer that nags until the player buys auto is a ransom note.

## random rewards and duplicates

- persist the roll, reveal later: buying a random reward (egg, crate, pack) rolls on the server and saves the hidden result on the owned item in the same write as the spend. the reveal is a begin and confirm pair. rejoining replays the same result, so rejoin-rerolling is impossible. odds and policy rules are in `roblox-platform` compliance.md.
- an unrevealed item can wait on a timer in server time, with a paid skip.
- duplicates feed a merge: N copies of one item merge into one at the next level (about +15% per level, N grows with level: 3, then 4, then 5). duplicates from random drops stay wanted.
- a collection index logs each new variant and raises something useful (inventory capacity, a small permanent boost). collecting pays every day, not just a badge.

## milestone tracks and quests

- milestone tracks over lifetime stats: each track watches a stat that already exists (distance, items hatched, rounds played). rung n needs `base * growth^(n-1)`. each rung is claimed by hand for a permanent boost, and stays banked if the stat drops. bounded stats (level, collection size) are paced against their ceiling. nothing new is stored but the claimed rung, and the claim is the reward moment.
- one stat-recording choke point (`RecordStat(player, stat, amount)`) feeds milestone tracks, daily tasks, quests and onboarding. a new quest names only stats that choke point records.
- count meaningful actions (a crop harvested, an enemy killed, an item sold), never clicks. a quest for 500 clicks rewards autoclickers.
- daily quests: 3 from a pool, picked by a seeded shuffle of the UTC day (`os.time() // 86400`) and the UserId. every server deals the same 3, nothing to save but progress and claims.
- one main quest chain with exactly one link active. the first finishes in one sitting, counts ramp gently (2, 4, 6, 8). progress counts only from when the quest appears, so the player always has a visible next action.
- affordability nudge: after onboarding, the server pushes "the best thing your wallet reaches" as replicated state, re-sent only when it changes. guidance points at it (`interaction.md`). it closes the gap right after the tutorial lets go.

## the first 5 minutes

- the first-minute targets are in SKILL.md. by minute 5 the player has bought something, seen it make them stronger, and can see the short, mid and long goals (next buy, next area, the prestige or big unlock).
- early XP thresholds are low, so the first levels land in the first minutes.
- the onboarding chain follows the loop in order, one step per loop action, each with the item's icon and a payout that ramps (e.g. place, install, plant 5, add 3, harvest 10, sell 10, paying 50 rising to 150).
- the starting bag holds everything the first producer needs, so the first loop never stalls on space.
- the tutorial ends on a designed moment of joy: a big first sale, a rare drop, a level-up burst.

## tutorial

- tutorial steps are server state. the server advances them, the client shows them.
- rewards come from the real action a step teaches, through `Grant`. the step itself pays nothing.
- a returning player skips it: the tutorial state is saved, and a rejoin resumes at the current step.
- every gated system says why it is locked and when it unlocks. a silent dead button is a bug.

## where paid items attach

- each paid item attaches to one loop step: automation to the manual action, multipliers to the earn, capacity to the bag or plot, luck to the roll, timed boosts to a session. name the step for every pass and product in the plan.
- the free loop is complete without any of them. a pass makes the loop faster or bigger, never possible.
- catalogue, pricing and anchors: `roblox-platform` monetization.md. receipts and grants: `roblox-platform` purchases.md.

## presentation

- every earn is visible and audible: a number pop, a sound, the counter ticking up. bigger earns get bigger feedback (`roblox-polish`, `roblox-vfx` ui-effects.md).
- growth is visible: the base builds up, tools and machines look stronger at higher tiers, the land changes color when claimed.
- show the multiplier on whatever applies it, so the player sees why the number jumped.
- presentation objects (drops, coins, ore chunks) are capped per player and cleaned up.

## plots and owned space

for games where each player builds on their own space (plots, land claims, bases):
- one owner per plot. claim on join (first free plot), by touching a claim pad, or by capture. release and reset on leave.
- every buy and placement checks that the plot belongs to the player.
- other players' bases are visible for social proof, and their buttons answer only to the owner.
- placement on the plot: [placement.md](placement.md).

## edges

- a new player with nothing can earn on their first action: a free first source, or an active source that needs no purchase.
- a rejoining player gets their base rebuilt and offline earnings granted before they can buy.
- a maxed player sees the prestige offer and what it unlocks.
- leaving mid-buy finishes or refunds, never half-applies.
- a player who spams the earn action hits the cap and sees no error, just no extra pay.
- a player who leaves during a reveal sees the same result on rejoin.
