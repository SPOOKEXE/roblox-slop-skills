# live ops in depth

read before adding analytics, a/b tests, live-tunable values, codes, daily or playtime rewards, boosts or timed events.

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

limits (they group extra values into "Other" or drop events):
- 120 + 20 per CCU events per minute, experience wide. batch noisy events into one with a value.
- 10 currencies, 10 funnels, 100 steps per funnel, 100 custom event names, 3 custom fields, 8,000 combined custom field values, 20 transaction types, 100 item skus.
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

- the funnel cap is per experience (check the current limit; it has been 10). keep the list in the constants module and assert its length at require time: an extra funnel logs nothing, silently.
- steps are a monotonic ladder. a player who skips a step gets the skipped steps auto-completed, so step counts never rise down the funnel.
- dashboard filters read step 1, so put the cohort (a/b arm, platform, new or returning) on step 1.
- `funnelSessionId` has a length limit (check the current one; it has been 50 chars) and an over-long id drops the step silently. build ids from short codes, not guids plus names.
- never re-label a step number once it has shipped. a changed flow is a new funnel name.

### a/b tests

- the arm is a pure function of UserId (hash of id and experiment name), so it is stable across servers and rejoins with nothing saved.
- the arm is appended to the cohort in one choke point, at most one experiment per funnel (asserted), with an exposed event when the player first sees the difference and a session-end event.
- an admin command forces or reads a player's arm for testing.
- good subjects: economy values (prices, drop rates, free reward sizes) and tutorial length. ConfigService `GetConfigForPlayerAsync` can serve the values.

## ConfigService (live configs)

- `ConfigService:GetConfigAsync()` returns a snapshot; `snapshot:GetValue(key)` reads a value (nil if the key is missing). server only.
- snapshots do not change on their own. connect `snapshot.UpdateAvailable` to `snapshot:Refresh()` where live change is safe, and `GetValueChangedSignal(key)` to react. in a running match, refresh between rounds.
- `GetConfigForPlayerAsync(player)` for experiments: different players get different values.
- every key has a code default. the first load can throw; pcall it and run on defaults rather than failing the server.
- up to 1,000 configs; string and JSON values up to 100,000 chars. changes are staged, tested in studio (`SetTestingValue`), then published (5 or 15 minute rollout). history allows restore.
- good uses: feature flags, prices of soft-currency items, drop rates, event start times, kill switches for a broken feature.
- not for per-player state or anything a player owns.

## codes

- codes live in config (ConfigService JSON or a server module), keyed lowercase, with start time, end time, max uses per player and reward id. never in a client-visible module.
- redemption is a server function: normalize the input (trim, lowercase, max length), look up, check time window with `os.time()`, check the player's record, grant, and record the code id in the same record.
- per-player rate limit on the redeem remote (a few tries per minute), so codes cannot be brute forced.
- global limited codes (first 1000 players) use a data store counter with UpdateAsync, claimed before granting; the grant is still recorded per player.
- debug and admin codes check an admin list on the server, never only a hidden name.

## daily rewards and streaks

- time comes from `os.time()` on the server. never the client clock.
- store `lastClaimDay = os.time() // 86400` (UTC day number) and the streak count. claim allowed when today > lastClaimDay; streak continues when today == lastClaimDay + 1.
- a missed day does not wipe the streak to 1. give a grace day (or a paid or earned streak freeze), or cycle the reward ladder without resetting.
- claim, grant and record happen in one edit on the session-locked record, so two servers or two clicks cannot claim twice. check the reward can land first; if it cannot (bag full), it goes to the mailbox, the claim is never spent on nothing ([purchases.md](purchases.md), "grants that cannot fail halfway").
- timed boosters store an end time (`os.time()` + duration), not a countdown, so they survive leaving and server hops. replicate the end time as `workspace:GetServerTimeNow()`-based attributes for the ui.
- free rewards are sized in minutes of the player's current earn rate, not flat amounts. a flat drip either stops mattering or outgrows the core source and needs retuning every update (`roblox-gameplay` currency-loop.md).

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

- deploy early, hide behind a config flag, flip it on: no server restart needed.
- event start and end are absolute times in config. every server computes the state from the clock, so late-starting servers agree.
- per-event rewards are keyed by event id in the player record.
- a global rotating stock (shop items that change every window) is derived from the clock: window id = `os.time() // windowLength`, items = a seeded pick from that id. every server shows the same rotation with no shared store. a paid restock re-rolls for that player only, saved against the window id.
- event data that should vanish (event leaderboard) goes to MemoryStore with a TTL a little longer than the event, then the final standings are copied to a data store.
