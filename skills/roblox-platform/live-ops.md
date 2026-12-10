# live ops in depth

read before adding analytics, funnels, experiments, live-tunable values and kill switches, codes, daily or playtime rewards, daily quests, a season pass, VIP payouts, limited bundles, boosts or timed events.
what to sell and at what price is in [monetization.md](monetization.md). retention targets and update cadence are in [growth.md](growth.md). why players come back is designed in `roblox-gameplay` replayability.md.

## AnalyticsService

events are sent from the server only, and only from published games (studio and clients send nothing). log after the state change commits, so dashboards match saves.

| method | use for |
|---|---|
| `LogEconomyEvent(player, flowType, currency, amount, endingBalance, transactionType, itemSku?, customFields?)` | every currency source and sink |
| `LogOnboardingFunnelStepEvent(player, step, stepName)` | first-time user tutorial, one fixed funnel |
| `LogFunnelStepEvent(player, funnelName, sessionId?, step, stepName)` | shop flows, upgrade paths, any recurring funnel |
| `LogProgressionStartEvent` / `CompleteEvent` / `FailEvent` | levels, stages, quests with a path name and level number |
| `LogCustomEvent(player, eventName, value?, customFields?)` | everything else; value aggregates (time spent, kills) |
| `GetPlayerSegmentsAsync(player)` | coarse payer and tenure buckets for offers and onboarding; `HasData = false` when unknown |

limits (they group extra values into "Other" or drop events; counts reset daily, and an event name falls off the dashboard 90 days after its last data):
- 120 + 20 per CCU events per minute, experience wide. batch noisy events into one with a value.
- 10 funnels, 100 steps per funnel, 100 custom event names, 3 custom fields, 8,000 combined custom field values, 20 transaction types, 100 item skus.
- currencies: the api reference and the economy dashboard say 5, the limits table says 10. design for 5.
- put variety in custom fields (`Enum.AnalyticsCustomFieldKeys.CustomField01..03`): one `XP` currency with the class as a field, not `WarriorXP` and `MageXP`.

rules:
- names come from one constants module, so a refactor never forks a dashboard.
- analytics hangs off a few choke points: the wallet (every source and sink), the receipt handler, and a handful of domain events. hundreds of calls mixed into gameplay drift, double count and hide which events exist.
- economy `endingBalance` is the saved balance after the change. `transactionType` uses `Enum.AnalyticsEconomyTransactionType` names (IAP, Shop, Gameplay, ContextualPurchase, TimedReward, Onboarding).
- steps the client may report come from a server allowlist, each with a per-key cooldown, and the server checks the step is the next valid one before logging.
- custom events get a capped share of the shared event budget (about 60%), so funnel and economy events never starve. high-frequency events are buffered and flushed as one event with a value every 30 s or so.
- a threshold event (reached level 10, earned 1M) emits once per threshold crossed, including several crossed in one jump.
- no player text, names or secrets in any field. ids and enums only.
- an analytics error never blocks gameplay: pcall and move on. a silent failure (funnel over the cap, missing cohort) logs a warning once, so nobody reads an empty dashboard as "no one did it".

### funnels

- the funnel cap is 10 per experience. keep the list in the constants module and assert its length at require time: an extra funnel logs nothing, silently.
- steps are a monotonic ladder from step 1. a player who skips a step gets the skipped steps counted as completed, so step counts never rise down the funnel.
- a one-time funnel (onboarding) passes no session id, and a repeated step is ignored. a recurring funnel (shop, upgrade) passes a `funnelSessionId` made when the flow opens. ignored repeats still spend the event budget, so do not log a step every frame it is true.
- dashboard filters read step 1, so put the cohort (a/b arm, platform, new or returning) on step 1.
- `funnelSessionId` has a length limit (check the current one; it has been 50 chars) and an over-long id drops the step silently. build ids from short codes, not guids plus names.
- never re-label a step number once it has shipped. a changed flow is a new funnel name.

### experiments (a/b tests)

- first choice: Roblox Experiments (Creator Hub) on a config key. Roblox assigns players, keeps them in their group, and reports playtime, payer conversion, ARPU and retention with significance. the code only reads the key with `GetConfigForPlayerAsync(player)` and uses the value.
- an experiment has a control and up to two variants, and runs 14 to 60 days. pick the goal metric and up to three custom metrics (built from events, currencies or funnels already logging) before the start: metrics are fixed once it runs, and so is how the code logs those events.
- one difference per experiment, read from one key at one choke point. a second change shipped to everyone mid-run muddies the result.
- watch the first 24 hours: playtime, payer conversion and ARPU update every 5 minutes then, and the early harm webhook ([cloud.md](cloud.md)) can page you.
- good subjects: economy values (prices of soft-currency items, drop rates, free reward sizes), tutorial length, a rewarded ad placement.
- a hand-rolled arm is the fallback for what a config value cannot express. the arm is a pure function of UserId (hash of id and experiment name), stable across servers with nothing saved, appended to the funnel cohort in one choke point, with an exposed event when the player first sees the difference. an admin command forces or reads a player's arm.

## ConfigService (live configs)

- `ConfigService:GetConfigAsync()` returns a snapshot; `snapshot:GetValue(key)` reads a value (nil if the key is missing). server only.
- snapshots do not change on their own. connect `snapshot.UpdateAvailable` to `snapshot:Refresh()` where live change is safe, and `GetValueChangedSignal(key)` to react. in a running match, refresh between rounds.
- `GetConfigForPlayerAsync(player)` returns this player's values: experiment groups and conditional configs (rules on country, language, new or returning, payer status, tenure, engagement; up to 100 conditions per game, 20 per key). `GetConfigAsync` applies neither.
- every key has a code default. the first load can throw; pcall it and run on defaults rather than failing the server.
- values are validated like any outside input: type, range, known ids. a typo in the dashboard must not crash every server at once; a bad value keeps the last good one and logs.
- up to 1,000 configs; string and JSON values up to 100,000 chars. changes are staged (visible in Studio play sessions, or forced with `SetTestingValue`), then published at once (15 s to a minute) or over 15 minutes. history allows restore.
- good uses: feature flags, prices of soft-currency items, drop rates, event start times, kill switches for a broken feature.
- config holds tuning, never per-player state or anything a player owns.

kill switches:
- every new system that grants, sells or writes shared state ships with a boolean key, off in the code default until tested live. flipping it off is the rollback, minutes faster than a publish and restart.
- off means safe, not broken: the entry point hides, the server refuses with "unavailable", and items or currency already inside the system stay owned and are returned or usable once it is back on.
- a published value reaches every running server, including ones on the last place version. a flag that needs new code also checks `game.PlaceVersion >= minVersion` from the same config.
- flip each switch once in a test place before launch. an untested switch is a guess.

## codes

- codes live in config (ConfigService JSON or a server module), keyed lowercase, with start time, end time, max uses per player and reward id. never in a client-visible module.
- redemption is a server function: normalize the input (trim, lowercase, max length), look up, check time window with `os.time()`, check the player's record, grant, and record the code id in the same record.
- per-player rate limit on the redeem remote (a few tries per minute), so codes cannot be brute forced.
- global limited codes (first 1000 players) use a data store counter with UpdateAsync, claimed before granting; the grant is still recorded per player.
- debug and admin codes check an admin list on the server, never only a hidden name.

## daily rewards and streaks

design:
- evidence is mixed: one Roblox a/b test found no playtime lift. daily rewards only help a game that is already fun. they are a nudge, not a retention plan.
- noticeable but never the main income. tie rewards to gameplay items (a spin, a crate key, a boost, a cosmetic) over raw coins; stacking many coin drips dilutes each one.
- test a 5 to 7 day cycle before a 30 day one.
- prefer cumulative (claim number n, whenever it happens) over consecutive. consecutive streaks read as punishment when broken. if a streak exists, give grace days and never hard-reset a 30 day streak.
- never sell a streak restore on a loss the game created ([monetization.md](monetization.md)).
- the rewards screen opens on join only when something is claimable. otherwise it stays a button with a badge.

mechanics:
- time comes from `os.time()` on the server. never the client clock.
- the day rolls over while players are online. a timer at the next UTC midnight (not only the join path) re-deals quests, re-opens the claim and pays day-based rewards, and the ui shows the countdown to it.
- store `lastClaimDay = os.time() // 86400` (UTC day number) and the claim count. claim allowed when today > lastClaimDay; a consecutive streak continues when today == lastClaimDay + 1.
- a missed day does not wipe the streak to 1. give a grace day (or an earned streak freeze), or cycle the reward ladder without resetting.
- claim, grant and record happen in one edit on the session-locked record, so two servers or two clicks cannot claim twice. check the reward can land first; if it cannot (bag full), it goes to the mailbox, the claim is never spent on nothing ([purchases.md](purchases.md), "grants that cannot fail halfway").
- timed boosters store an end time (`os.time()` + duration), not a countdown, so they survive leaving and server hops. replicate the end time as `workspace:GetServerTimeNow()`-based attributes for the ui.
- free rewards are sized in minutes of the player's current earn rate, not flat amounts. a flat drip either stops mattering or outgrows the core source and needs retuning every update (`roblox-gameplay` currency-loop.md).

## VIP daily payout

- VIP (pass or subscription) pays a fixed amount once per UTC day played. store `lastVipPayoutDay` in the record; pay on join or on the day rolling over mid-session, when today > lastVipPayoutDay and `GetPassOwnershipAsync(...).Owned` is true. a payout is a permanent grant, so a free trial does not pay it.
- ownership is asked of Roblox at payout time, never saved ([purchases.md](purchases.md)), so a refund or lapse stops the payout with no extra code.
- the payout is sized from the earn rate like any free reward, and shown in the rewards screen as claimed or claimable.

## quests

cadence:
- dailies: finished in one session, small reliable rewards. weak: 3 to 5 a day, mixing ~5 minute and 15 to 20 minute tasks.
- mid-term chains run days to weeks. achievements run months. hard challenge achievements re-engage veterans.
- quest goals are things the game already wants played. never "spend Robux" or "buy X".

dealing dailies:
- today's set is a seeded pick from (UserId, UTC day): `seed = hash(userId, os.time() // 86400)`, drawn from the config pool with no repeats in a day. every server and every rejoin deals the same set, and only progress is saved.
- progress is saved against the day number. a new day number means new quests and zeroed progress, without a reset job.
- rerolling one quest (free once a day, or paid) saves the replacement id for that day only.
- the same seed pattern deals the daily rotating shop offer ([monetization.md](monetization.md)).

## season pass

the Roblox design guidance (strong) plus data rules:
- start with ~1 month and ~10 tiers. at least 1 week between seasons.
- the free track auto-enrolls everyone. the premium track is a superset of free. a mid-season upgrade grants premium rewards for every tier already done.
- premium is a developer product keyed by season id, or unlocked by a subscription ([monetization.md](monetization.md)). never a pass.
- daily missions reset daily, rarely repeat, and mix easy, medium and hard across 3+ categories. optional hard weeklies. missions never require spending premium currency.
- double XP in the final week.
- a claim button plus a badge on the menu entry. unclaimed rewards are auto-granted at season end through the mailbox.
- the final reward is a new asset retired after the season. rewards are shown as 3D models, not icons.
- record: `season = { id, xp, claimedFree, claimedPremium, premium }`. when the config season id differs from the saved one, the old season's unclaimed rewards go to the mailbox, then the section resets for the new id.

## limited bundles

- the recurring limited bundle is what brings payers back over months ([monetization.md](monetization.md)). contents, price product id, start and end time live in config; a new bundle is a config change, not a deploy.
- one purchase per player per bundle id, recorded from the receipt in the account section of the record ([purchases.md](purchases.md)).
- the countdown shows the real config end time. it never restarts, and an expired bundle disappears ([compliance.md](compliance.md), "fair presentation").

## playtime rewards

- daily currency earned by play (spins, tickets) is credited as `earned(playtimeToday) - claimedToday`, both saved. a rejoin or a missed tick then neither loses nor doubles any.
- bought units of the same currency are kept separately and survive the daily reset.
- a playtime ladder runs on a fixed UTC window (e.g. 12 h, so two ladders a day). progress is saved against the window id, so rejoining keeps it.
- offline earnings: capped, computed once on load, shown in one popup. a "x2 for Robux" claim is a fair upsell; the base amount is always claimable free.

## prompts for engagement

- an in-game review or feedback prompt: one-time reward on submit, the typed draft kept if they leave, and no saved field for players who never typed anything.
- rewards for favouriting, liking or joining a group: check Roblox's current rules first, and never grant from a client-only check ([compliance.md](compliance.md)).

## social and server-wide boosts

- a friend boost needs `IsFriendsWith` per pair, a web call. cache the answer per pair for the session and, on join, check only the new player against those present. recomputing every pair on every join is O(n^2) web calls.
- server-wide paid boosts: one end time per boost type, tiers extend it, replicated for countdowns ([purchases.md](purchases.md)).

## timed events

design:
- an event has its own currency, separate from the main economy. it is spent in the event shop and expires or converts at a fixed rate when the event ends.
- model the event's expected value against a normal day: currency, XP and items per hour of event play vs normal play. an unmodelled event that out-earned normal play inflated the main currency and revenue fell.
- size limited content so most players need weeks to finish it, not one weekend.
- weekly fixed-time drops spike concurrent players but go stale without depth behind them ([growth.md](growth.md)).
- list the event in Experience Events (up to 10 listed).

mechanics:
- deploy early, hide behind a config flag, flip it on: no server restart needed.
- event start and end are absolute times in config. every server computes the state from the clock, so late-starting servers agree.
- per-event rewards and the event currency are keyed by event id in the player record.
- a global rotating stock (shop items that change every window) is derived from the clock: window id = `os.time() // windowLength`, items = a seeded pick from that id. every server shows the same rotation with no shared store. a paid restock re-rolls for that player only, saved against the window id.
- event data that should vanish (event leaderboard) goes to MemoryStore with a TTL a little longer than the event, then the final standings are copied to a data store.
