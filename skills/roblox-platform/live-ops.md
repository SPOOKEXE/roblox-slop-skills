# live ops in depth

read before adding analytics, live-tunable values, codes, daily rewards or timed events.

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
- economy `endingBalance` is the saved balance after the change. `transactionType` uses `Enum.AnalyticsEconomyTransactionType` names (IAP, Shop, Gameplay, ContextualPurchase, TimedReward, Onboarding).
- funnel steps reported by the client go through a remote and the server checks the step is the next valid one before logging.
- no player text, names or secrets in any field. ids and enums only.
- an analytics error never blocks gameplay: pcall and move on.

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
- claim, grant and record happen in one edit on the session-locked record, so two servers or two clicks cannot claim twice.
- timed boosters store an end time (`os.time()` + duration), not a countdown, so they survive leaving and server hops. replicate the end time as `workspace:GetServerTimeNow()`-based attributes for the ui.

## timed events

- deploy early, hide behind a config flag, flip it on: no server restart needed.
- event start and end are absolute times in config. every server computes the state from the clock, so late-starting servers agree.
- per-event rewards are keyed by event id in the player record.
- event data that should vanish (event leaderboard) goes to MemoryStore with a TTL a little longer than the event, then the final standings are copied to a data store.
