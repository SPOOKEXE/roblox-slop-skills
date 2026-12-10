---
name: roblox-platform
description: Roblox platform services that outlive one server frame - player data (DataStores, ProfileStore session locking, migrations, budgets), MemoryStore queues and maps, MessagingService, TeleportService and reserved servers, MarketplaceService (ProcessReceipt, passes, subscriptions), the paid catalogue and pricing, retention metrics and discovery, notifications, badges, analytics, configs, HttpService, Open Cloud, OAuth, PolicyService and TextChatService compliance. Use when saving or loading anything, selling anything, moving players between servers, sending data across servers or to the web, or gating features by region or age.
---

# roblox-platform

the services that talk to roblox's backend. every call here yields, can fail, has a budget, and is where data loss, duplication and double grants come from.
client-server, remotes and attributes are in `roblox-engine`. module structure and tests are in `roblox-scripting`. economy loop design (sources, sinks, pacing) is in `roblox-gameplay`; what to sell and for how much is here, in [monetization.md](monetization.md).

## pick the service

| need | use | never |
|---|---|---|
| player save, inventory, currency | ProfileStore over DataStoreService, one key per player | MemoryStore, attributes, leaderstats as truth |
| shared durable record (guild, mailbox, global stock) | DataStore + UpdateAsync | SetAsync from many servers |
| persistent leaderboard | OrderedDataStore, written on save, read every 60s+ | writes on every score change |
| matchmaking, server directory, live auction, cross-server lock | MemoryStore queue / sorted map / hash map | DataStore polling |
| "something happened, go look" to other servers | MessagingService | as the only copy of anything |
| move players between places or servers | TeleportService:TeleportAsync on the server | client Teleport, secrets in teleport data |
| tune values live, feature flags, a/b tests | ConfigService | a DataStore you poll |
| third party web, Open Cloud from a server | HttpService + secrets store | keys in scripts, data stores or replicated instances |

## limits that bite

| thing | limit |
|---|---|
| DataStore value | 4,194,304 chars per key (JSON-encoded). key, store name and scope 50 chars |
| DataStore per-server budget | read and write each 60 + 40 per player per minute. check with GetRequestBudgetForRequestType |
| DataStore per-key throughput | 25 MB read, 4 MB write per minute. same key hammered = KeyThrottled |
| DataStore queue | 30 waiting requests per type, then calls fail with 301-306 |
| DataStore storage | 100 MB + 1 MB per lifetime user per experience |
| MemoryStore memory | 64 KB + 1.2 KB per user, experience wide. full = every growing write fails |
| MemoryStore requests | 1000 + 120 per user per minute, experience wide. 100k per structure |
| MemoryStore item | 32 KB value, 128 char key, max TTL 45 days (3,888,000 s) |
| MessagingService | 1 KB per message. 600 + 240 per player sent per server per minute. 20 + 8 per player subscriptions |
| TeleportAsync | 50 players per call. does not run in studio |
| HttpService | 500 requests per minute per server (Open Cloud calls have their own 2500) |
| Badges | AwardBadgeAsync 50 + 35 per user per minute |
| AnalyticsService | 120 + 20 per CCU events per minute, server only, published games only |

## player data

- use ProfileStore (or an equal session-locking library). raw Get/Set per player loses data the first time two servers hold the same player.
- one record per player, one owner module. other systems call its functions, they never keep the profile table. currency is written only by the wallet owner.
- one shape per field, fixed by a numbered migration. readers never tolerate two shapes.
- every field the game reads exists in the template. `SchemaVersion` in every record. migrate before Reconcile.
- a record with a newer SchemaVersion than the server knows is not loaded or saved: kick with "server out of date".
- kick when the session ends elsewhere. release at once if the player left while loading.
- save on leave, on an autosave loop (ProfileStore does 5 minutes), on purchase, and on close. no per-action writes.
- save only plain data: numbers, strings, booleans, buffers, tables of those. no instances, Vector3, CFrame, nan or inf. array or dictionary per table, never both.
- a failed write may still have landed. before refunding or re-granting, read back with `DataStoreGetOptions.UseCache = false`.
- studio uses a mock store or a separate test experience. live data is only touched on purpose, behind a flag.
- link the key to the user id (`profile:AddUserId`, or the userIds arg) so right-to-be-forgotten deletion can find it.
- deep: [data.md](data.md): read before writing any save, migration, trade, gift, leaderboard or currency loop persistence.

## purchases

- ProcessReceipt is set once, in one server Script, and dispatches through one product id -> handler registry. a test asserts every configured product has a handler; retired products keep one.
- what a receipt buys comes from its product id or a saved purchase record, never server memory: it can arrive on another server.
- grant into the session-locked record, record the PurchaseId in the same record, wait until that save lands, then return PurchaseGranted. anything else returns NotProcessedYet.
- the same receipt can run on two servers at once, and again on every join until granted. the receipt id check plus the session lock make both harmless.
- NotProcessedYet has no timer: it retries on the next purchase or the next join. receipts never expire.
- every reward (paid or free): check every part can land, then spend and grant in one block. what cannot land goes to a saved mailbox, never to nothing.
- game passes: ask Roblox where the perk applies, never a session-long flag. live access: `UserOwnsGamePassAsync` (true during a Pass Free Trial). permanent grants: `GetPassOwnershipAsync(...).Owned` (false during a trial). never save ownership. a one-time grant is a developer product, never a pass.
- subscriptions: check GetUserSubscriptionStatusAsync at join and on Players.UserSubscriptionStatusChanged. benefits stop when it lapses, so never bake them into saved data permanently.
- show prices from GetProductInfoAsync called on the client, never hardcoded: regional pricing, price tests and Plus discounts change them per user. spend is logged from receipts only.
- receipt ids and one-time claims live in an account section of the record that progression resets never touch.
- deep: [purchases.md](purchases.md): products, passes, subscriptions, Robux transfers, badges, store-page purchases, refunds of mistakes.
- deep: [monetization.md](monetization.md): read before choosing what to sell, prices, ladders, bundles, starter packs, subscriptions, season pass, VIP or rewarded ads.

## cross-server

- MemoryStore is fast, shared and forgetful. every write gets the shortest TTL that works, and processed items are removed explicitly.
- queues: ReadAsync hides items for the invisibility timeout (default 30 s). process and RemoveAsync inside it, or the item comes back and is processed twice.
- UpdateAsync callbacks (data store and memory store) may run several times and cannot yield. compute from the passed value only, return nil to abort.
- MessagingService is best effort: late, duplicated, lost, out of order. a message carries ids, the receiver re-reads truth.
- one or a few topics per server, versioned payloads, never a topic per player.
- shard hot keys and big structures: sorted maps and queues live on one partition each.
- deep: [cross-server.md](cross-server.md): memory store shapes, matchmaking, message bus, teleports, reserved servers, soft shutdown, global events.

## teleports

- server only, TeleportAsync with TeleportOptions. wrap in pcall with retries, and handle TeleportInitFailed (fires when the call worked but the hop failed).
- retry Flooded after about 15 s and Failure after a short wait. do not retry GameFull, GameEnded, Unauthorized.
- teleport data is client-visible and editable. send a match id, read real state at the destination.
- set place access to "secure within universe" when places must only be entered by server teleports.
- the destination re-validates everything and saves through the same session-locked data; the old server releases the lock on leave.

## badges, analytics, configs

- AwardBadgeAsync on the server after the in-game achievement is saved. badge failure never blocks or undoes the reward. "already owned" is success.
- CheckUserBadgesAsync takes up to 10 ids per call; use it at join instead of one UserHasBadgeAsync per badge.
- analytics are logged on the server after the state change commits, from a few choke points (wallet, receipt handler, domain events): LogEconomyEvent for every source and sink, LogFunnelStepEvent for onboarding and shop flows, LogCustomEvent for the rest.
- analytics cardinality is small (10 currencies, 10 funnels, 100 custom event names, 3 custom fields). put variety in custom fields, not names.
- ConfigService snapshots replace hardcoded tuning for anything you may change live. values are staged, tested in studio, then published.
- deep: [live-ops.md](live-ops.md): analytics and funnels, a/b tests, configs, codes, daily rewards, quests, season pass, VIP payouts, limited bundles, timed events.
- deep: [growth.md](growth.md): read before setting retention targets, planning updates, publishing, or sending notifications. benchmarks, discovery signals, Creator Rewards.

## web and Open Cloud

- HttpService runs on the server only, with Allow HTTP Requests on. secrets come from the secrets store (`HttpService:GetSecret`) and only go in urls or headers.
- validate status, content type and json shape before using a response. every external call has a timeout path that leaves the game safe.
- Open Cloud from outside roblox: API keys for automation, OAuth 2.0 with PKCE when acting for a user. least scopes, keys restricted by experience and IP.
- deep: [cloud.md](cloud.md): request patterns, rate limit headers, webhooks, OAuth tokens, data store admin and snapshots.

## compliance

- PolicyService:GetPolicyInfoForPlayerAsync gates paid random items, paid item trading, ads, subscriptions, commerce products and user-shared content. on failure, treat as not allowed.
- the gate runs in the server action, not only in the ui. every product with a random outcome (spins, packs, chests) is checked at prompt and at grant. hidden features send no misleading analytics.
- shown odds are the rolled odds: served from the roll's own function, modifiers shown, reel fillers from the real distribution. bots are labelled, never dressed as real users.
- all player-to-player chat goes through TextChatService TextChannels. any other player text (signs, pet names, bios) goes through TextService:FilterStringAsync before anyone else sees it, and is re-filtered when loaded from a save.
- deep: [compliance.md](compliance.md): every policy field, honest odds, bots, engagement rewards, chat and filtering, admin tools, data deletion requests.

## economy persistence (currency loops)

the earn, spend and unlock flow is in `roblox-gameplay` (currency-loop.md). this is what gets saved.

- the saved record holds config ids and numbers (owned unlock ids, upgrade levels, wallet per currency, prestige count), never instances. the base is rebuilt from ids on load.
- earnings tick in memory and reach the store through autosave, never one write per drop or click.
- offline earnings use `os.time()` saved at last save, capped, computed once on load on the server.
- plot ownership is per-server runtime state, never saved. free the plot on leave.
- placements are saved relative to the plot or area (grid cells and turns, or a local offset and yaw), never world positions. on load, run the shared fit check again and refund anything that no longer fits (`roblox-gameplay` placement.md).
- key rebinds are saved as KeyCode names, never enum numbers.
- rebirth, trade and craft are single in-memory edits on session-locked records, then a save. rebirth replaces the progression section, never the account section ([purchases.md](purchases.md)). see [data.md](data.md) for trades and gifts across servers.

## what runs in studio

| service | studio playtest |
|---|---|
| DataStores | only with "Enable Studio Access to API Services", and then it is live data |
| MemoryStore | yes, isolated from production, tiny quota |
| MessagingService | at most loops back to the one test server. real fan-out needs two live servers |
| TeleportService | no. test in a published place |
| Marketplace | prompts are test purchases, no Robux spent; ProcessReceipt still runs |
| AnalyticsService | no events sent |
| secrets | local secrets from Experience Settings > Security only |

## done

- every yielding platform call is in pcall, with capped backoff, and a safe result when it gives up.
- data: session lock, SchemaVersion, migration, too-new guard, mock in studio, save on leave and close, failure path tested (store down at join, store down at leave).
- purchases: receipt replay, two servers at once, player leaves mid-grant, save failure, store-page purchase while offline, full inventory. each grants exactly once, nothing lands in nothing.
- cross-server: duplicate and lost messages are harmless, queue items cannot be processed twice, every MemoryStore write has a TTL.
- teleports: tested in a published place for success, failure, retry and reserved servers. destination trusts nothing in teleport data.
- policy gates checked on the server, defaults closed. all shared player text filtered.
- request budgets estimated for the worst server (full server joining at once) and logged under load.
- selling: no saved or session-cached pass ownership, nothing permanent granted from a trial, no hard-coded price, a progression reset leaves receipts and one-time claims alone, catalogue checked against [monetization.md](monetization.md) "done".
- live ops: daily quests and offers dealt from UTC day plus UserId, events modelled against a normal day, every countdown a real config end time.

## artifacts

copy and adapt. each file says how it is used in its header.
- [artifacts/player-data.luau](artifacts/player-data.luau): ProfileStore session wrapper: load, migrate, reconcile, kick on lost lock, save-and-confirm, receipt ring
- [artifacts/migrations.luau](artifacts/migrations.luau): pure versioned schema steps with a too-new guard, testable in lune
- [artifacts/process-receipt.server.luau](artifacts/process-receipt.server.luau): developer products granted once, confirmed only after the save lands
- [artifacts/product-registry.luau](artifacts/product-registry.luau): product id -> handler registry with retired products and a config coverage check
- [artifacts/reward-grant.luau](artifacts/reward-grant.luau): spend and multi-part grant in one block, overflow to a saved unclaimed mailbox
- [artifacts/retry.luau](artifacts/retry.luau): pcall + capped backoff + jitter, permanent-error detection, data store budget wait
- [artifacts/safe-teleport.luau](artifacts/safe-teleport.luau): TeleportAsync with call retries, TeleportInitFailed retries, batching, reserved servers
- [artifacts/message-bus.luau](artifacts/message-bus.luau): versioned MessagingService envelope with size guard, dedupe and subscribe retry
- [artifacts/match-queue.luau](artifacts/match-queue.luau): MemoryStore queue matchmaking into reserved servers, assignments in a hash map
- [artifacts/policy-gate.luau](artifacts/policy-gate.luau): cached PolicyService answers with closed defaults
