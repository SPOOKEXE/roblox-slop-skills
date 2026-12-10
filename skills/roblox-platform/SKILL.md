---
name: roblox-platform
description: Roblox backend and live-game services. Use when saving or loading anything (DataStore, ProfileStore, migrations), selling or granting anything (ProcessReceipt, passes, subscriptions, prices, the paid catalogue), moving players or state across servers (teleports, matchmaking, MemoryStore, MessagingService), calling the web or Open Cloud, adding analytics, live configs, a/b tests, codes, daily rewards, timed events, badges or notifications, setting retention targets, or gating by region or age (PolicyService, paid random items, chat and text filtering).
---

# roblox-platform

the services that talk to roblox's backend. every call here yields, can fail, has a budget, and is where data loss, duplication and double grants come from.
client-server, remotes and attributes are in `roblox-engine`. module structure and tests are in `roblox-scripting`. economy loop design (sources, sinks, pacing) is in `roblox-gameplay`; what to sell and for how much is here, in [monetization.md](monetization.md).

three questions catch most bugs in this skill. ask them of every platform call:
- what if it fails, or fails after it landed? the answer is a retry that is harmless to repeat (an id recorded with the grant), never a blind refund or re-grant.
- what if it runs twice, or on two servers at once? a session lock and a recorded id make the second run a no-op.
- what if the server dies on the next line? money and items are safe only once the save is confirmed, so the confirm comes before telling roblox or the player it is done.

## side files

SKILL.md holds the rules every branch needs. open the side file for the branch before writing its code:
- [data.md](data.md): read before writing any save, load, migration, trade, gift, mailbox, leaderboard, data restore, or deciding what a gameplay system saves.
- [purchases.md](purchases.md): read before selling or granting anything bought (developer products, passes, subscriptions, Robux transfers), handling a refund, showing a price, or awarding badges.
- [monetization.md](monetization.md): read before choosing what to sell, at what price and where: the catalogue, ladders, packs, starter pack, bundles, subscriptions, season pass, VIP, rewarded ads.
- [cross-server.md](cross-server.md): read before matchmaking, server lists, global events, cross-server locks, teleports and reserved servers, or planning a server restart.
- [live-ops.md](live-ops.md): read before adding analytics, funnels, experiments, live configs and kill switches, codes, daily or playtime rewards, quests, a season pass, limited bundles or timed events.
- [growth.md](growth.md): read before setting retention or revenue targets, reading the dashboard, planning update cadence, publishing, or sending notifications.
- [compliance.md](compliance.md): read before paid random items, odds, sales and countdowns, bots, trading, ads, chat, any player text others can see, admin tools, or a data deletion request.
- [cloud.md](cloud.md): read before calling the web from a server, building a tool against Open Cloud, receiving Roblox webhooks (refunds, subscriptions, erasure), or OAuth.

## pick the service

| need | use | never |
|---|---|---|
| player save, inventory, currency | ProfileStore over DataStoreService, one key per player | MemoryStore, attributes, leaderstats as truth |
| shared durable record (guild, mailbox, global stock) | DataStore + UpdateAsync | SetAsync from many servers |
| persistent leaderboard | OrderedDataStore, written on save, read every 60s+ | writes on every score change |
| matchmaking, server directory, live auction, cross-server lock | MemoryStore queue / sorted map / hash map | DataStore polling |
| "something happened, go look" to other servers | MessagingService | as the only copy of anything |
| move players between places or servers | TeleportService:TeleportAsync on the server | client Teleport, secrets in teleport data |
| a private match server | TeleportOptions.ReservedServerId set to a GUID you generate | the deprecated ReserveServerAsync and access codes in new code |
| tune values live, feature flags, kill switches | ConfigService | a DataStore you poll |
| a/b test of a value | Roblox Experiments on a config key, read with GetConfigForPlayerAsync | an arm saved in player data |
| third party web, Open Cloud from a server | HttpService + secrets store | keys in scripts, data stores or replicated instances |

## limits that bite

| thing | limit |
|---|---|
| DataStore value | 4,194,304 chars per key (JSON-encoded). key, store name and scope 50 chars |
| DataStore per-server budget | read and write each 60 + 40 per player per minute; ordered write 30 + 5; list and sorted read 5 + 2. check with GetRequestBudgetForRequestType |
| DataStore experience budget | reads 300 + 40 per CCU, writes 300 + 20 per CCU per minute, shared with Open Cloud tools |
| DataStore per-key throughput | 25 MB read, 4 MB write per minute, across all servers. same key hammered = KeyThrottled |
| DataStore queue | 30 waiting requests per type, then calls fail with 301-306 |
| DataStore storage | 500 MB + 1 MB per lifetime user per experience, counted on the latest version of each key |
| MemoryStore memory | 64 KB + 1.2 KB per user, experience wide. full = every growing write fails |
| MemoryStore requests | 1000 + 120 per user units per minute, experience wide. one queue or sorted map sits on one partition, throttled from about 30,000 units per minute |
| MemoryStore item | 32 KB value, 128 char key, max TTL 45 days (3,888,000 s). queue or sorted map: 1,000,000 items, 100 MB |
| MessagingService | 1 KB per message. sent 600 + 240 per player per server per minute. received per topic 40 + 80 per server. subscriptions 20 + 8 per player |
| TeleportAsync | 50 players per call |
| HttpService | 500 requests per minute per server (Open Cloud calls have their own 2500) |
| Badges | AwardBadgeAsync 50 + 35 per user per minute |
| AnalyticsService | 120 + 20 per CCU events per minute, server only, published games only |
| PolicyService | more than 100 calls in flight errors: one cached call per player per session |

numbers drift. before building on one that the design depends on, re-read it at `https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits.md` or the service's page (`roblox-engine` has the docs index).

## player data

- use ProfileStore (or an equal session-locking library). raw Get/Set per player loses data the first time two servers hold the same player.
- a failed load kicks the player with a clear message. a player left to play on default data overwrites their real save on the next write.
- every remote and system waits for the loaded record and refuses until it exists. gameplay never builds a fallback record of its own.
- one record per player, one owner module. other systems call its functions, they never keep the profile table. currency is written only by the wallet owner.
- one shape per field, fixed by a numbered migration. readers never tolerate two shapes.
- every field the game reads exists in the template. `SchemaVersion` in every record. migrate before Reconcile.
- a record with a newer SchemaVersion than the server knows is not loaded or saved: kick with "server out of date".
- kick when the session ends elsewhere. release at once if the player left while loading.
- save on leave, on an autosave loop (ProfileStore does 5 minutes), on purchase, and on close. no per-action writes.
- save only plain data: numbers, strings, booleans, buffers, tables of those. no instances, Vector3, CFrame, nan or inf. array or dictionary per table, never both.
- a failed write may still have landed. before refunding or re-granting, read back with `DataStoreGetOptions.UseCache = false`.
- studio uses a mock store or a separate test experience. live data is only touched on purpose, behind a flag.
- link the key to the user id (`profile:AddUserId`, or the userIds arg) and keep the user id in the key name, so a deletion request can find it.
- what currency loops, placements and key rebinds save, trades, restores and the failure tests: [data.md](data.md).

## purchases

- ProcessReceipt is set once, in one server Script, and dispatches through one product id -> handler registry. a test asserts every configured product has a handler; retired products keep one.
- what a receipt buys comes from its product id or a saved purchase record, never server memory: it can arrive on another server.
- grant into the session-locked record, record the PurchaseId in the same record, wait until that save lands, then return PurchaseGranted. anything else returns NotProcessedYet.
- the same receipt can run on two servers at once, again on every join until granted, and once more after PurchaseGranted when roblox failed to record the answer. the receipt id check plus the session lock make all three harmless.
- NotProcessedYet has no timer: it retries on the next purchase or the next join. receipts never expire.
- every reward (paid or free): check every part can land, then spend and grant in one block. what cannot land goes to a saved mailbox, never to nothing.
- game passes: ask Roblox where the perk applies, never a session-long flag. live access: `UserOwnsGamePassAsync` (true during a Pass Free Trial). permanent grants: `GetPassOwnershipAsync(...).Owned` (false during a trial). never save ownership. a one-time grant is a developer product, never a pass.
- subscriptions: check GetUserSubscriptionStatusAsync at join and on Players.UserSubscriptionStatusChanged. benefits stop when it lapses, so never bake them into saved data permanently.
- show prices from GetProductInfoAsync called on the client, never hardcoded: regional pricing, price tests and Plus discounts change them per user. spend is logged from receipts only.
- receipt ids and one-time claims live in an account section of the record that progression resets never touch.
- a refunded pass is revoked by roblox. a refunded developer product is still in the save: the purchase log maps each receipt id to what it granted, so the refund webhook can take it back.
- the receipt contract, passes, refunds, badges and the test table: [purchases.md](purchases.md). what to sell: [monetization.md](monetization.md).

## cross-server

- MemoryStore is fast, shared and forgetful. every write gets the shortest TTL that works, and processed items are removed explicitly.
- queues: ReadAsync hides items for the invisibility timeout (default 30 s). process and RemoveAsync inside it, or the item comes back and is processed twice.
- UpdateAsync callbacks (data store and memory store) may run several times and cannot yield. compute from the passed value only, return nil to abort.
- MessagingService is best effort: late, duplicated, lost, out of order. a message carries ids, the receiver re-reads truth.
- one or a few topics per server, versioned payloads, never a topic per player.
- shard hot keys and big structures: sorted maps and queues live on one partition each.
- memory store shapes, matchmaking, the message bus, global events and restarts: [cross-server.md](cross-server.md).

## teleports

- server only, TeleportAsync with TeleportOptions. wrap in pcall with retries, and handle TeleportInitFailed (fires when the call worked but the hop failed).
- retry Flooded after about 15 s and Failure after a short wait. do not retry GameFull, GameEnded, Unauthorized.
- a reserved server is a GUID in `TeleportOptions.ReservedServerId`: the first teleport with a new id creates the server, the same id reaches it again.
- teleport data is client-visible and editable. send a match id, read real state at the destination.
- set place access to "secure within universe" when places must only be entered by server teleports.
- the destination re-validates everything and saves through the same session-locked data; the old server releases the lock on leave.
- options, arrival checks and Studio testing: [cross-server.md](cross-server.md).

## badges, analytics, configs

- AwardBadgeAsync on the server after the in-game achievement is saved. badge failure never blocks or undoes the reward. "already owned" is success.
- CheckUserBadgesAsync takes up to 10 ids per call; use it at join instead of one UserHasBadgeAsync per badge.
- analytics are logged on the server after the state change commits, from a few choke points (wallet, receipt handler, domain events): LogEconomyEvent for every source and sink, LogFunnelStepEvent for onboarding and shop flows, LogCustomEvent for the rest.
- analytics cardinality is small (5 currencies on the economy dashboard, 10 funnels, 100 custom event names, 3 custom fields). put variety in custom fields, not names.
- ConfigService snapshots replace hardcoded tuning for anything you may change live. values are staged, tested in studio, then published. every key has a code default, and every risky feature ships behind a config kill switch.
- a config change reaches servers running old code too. a flag for a feature that needs new code also checks `game.PlaceVersion`.
- analytics, experiments, configs, codes, rewards, quests and events: [live-ops.md](live-ops.md). targets, discovery and notifications: [growth.md](growth.md).

## web and Open Cloud

- HttpService runs on the server only, with Allow HTTP Requests on. secrets come from the secrets store (`HttpService:GetSecret`) and only go in urls or headers.
- validate status, content type and json shape before using a response. every external call has a timeout path that leaves the game safe.
- Open Cloud from outside roblox: API keys for automation, OAuth 2.0 with PKCE when acting for a user. least scopes, keys restricted by experience and IP.
- Open Cloud data store tools share the game's request budget. a bulk job is rate limited so it cannot throttle live saves.
- request patterns, webhooks, OAuth tokens and data store admin: [cloud.md](cloud.md).

## compliance

- PolicyService:GetPolicyInfoForPlayerAsync gates paid random items, paid item trading, ads, subscriptions, commerce products and user-shared content. on failure, treat as not allowed.
- the gate runs in the server action, not only in the ui. every product with a random outcome (spins, packs, chests) is checked at prompt and at grant. hidden features send no misleading analytics.
- shown odds are the rolled odds: served from the roll's own function, modifiers shown, reel fillers from the real distribution. bots are labelled, never dressed as real users.
- all player-to-player chat goes through TextChatService TextChannels. any other player text (signs, pet names, bios) goes through TextService:FilterStringAsync before anyone else sees it, and is re-filtered when loaded from a save.
- every policy field, honest odds, fair presentation, chat, admin tools and deletion requests: [compliance.md](compliance.md).

## what runs in studio

| service | studio playtest |
|---|---|
| DataStores | only with "Enable Studio Access to API Services", and then it is live data |
| MemoryStore | yes, isolated from production, tiny quota |
| MessagingService | at most loops back to the one test server. real fan-out needs two live servers |
| TeleportService | TeleportAsync works in a Test (F5) playtest and in Team Test: the destination place opens as a new test server. the deprecated teleport methods do not. JobId and PrivateServerId are empty in Test, and every Team Test server is private |
| Marketplace | prompts are test purchases, no Robux spent; ProcessReceipt still runs. a Pass Free Trial lasts one hour |
| AnalyticsService | no events sent |
| secrets | local secrets from Experience Settings > Security only |

what Studio cannot prove (cross-server fan-out, analytics, live secrets, store-page purchases) is tested in a published test place with two accounts, and the evidence says which (`roblox-verify`).

## done

done = every line below that the piece touches is shown with evidence: a test result, a playtest log, or a published-place run.
- every yielding platform call is in pcall, with capped backoff, and a safe result when it gives up.
- data: session lock, SchemaVersion, migration, too-new guard, mock in studio, save on leave and close, and the failure table in [data.md](data.md) passes (store down at join, store down at leave, rejoin during a slow save).
- purchases: the test table in [purchases.md](purchases.md) passes: receipt replay, two servers at once, player leaves mid-grant, save failure, store-page purchase while offline, full inventory, refund. each grants exactly once, nothing lands in nothing.
- cross-server: duplicate and lost messages are harmless, queue items cannot be processed twice, every MemoryStore write has a TTL.
- teleports: success, failure, retry and reserved servers tested in a Studio Test playtest or a published place, and the evidence names which. destination trusts nothing in teleport data.
- policy gates checked on the server, defaults closed. all shared player text filtered.
- request budgets estimated for the worst server (a full server joining at once) and logged under load.
- selling: no saved or session-cached pass ownership, nothing permanent granted from a trial, no hard-coded price, a progression reset leaves receipts and one-time claims alone, catalogue checked against [monetization.md](monetization.md) "done".
- live ops: every new feature has a config kill switch that was flipped once in testing, daily quests and offers dealt from UTC day plus UserId, events modelled against a normal day, every countdown a real config end time.

## artifacts

copy and adapt. each file says how it is used in its header.
- [artifacts/player-data.luau](artifacts/player-data.luau): ProfileStore session wrapper: load, migrate, reconcile, kick on lost lock, save-and-confirm, receipt ring
- [artifacts/migrations.luau](artifacts/migrations.luau): pure versioned schema steps with a too-new guard, testable in lune
- [artifacts/process-receipt.server.luau](artifacts/process-receipt.server.luau): developer products granted once, confirmed only after the save lands
- [artifacts/product-registry.luau](artifacts/product-registry.luau): product id -> handler registry with retired products and a config coverage check
- [artifacts/reward-grant.luau](artifacts/reward-grant.luau): spend and multi-part grant in one block, overflow to a saved unclaimed mailbox
- [artifacts/retry.luau](artifacts/retry.luau): pcall + capped backoff + jitter, permanent-error detection, data store budget wait
- [artifacts/safe-teleport.luau](artifacts/safe-teleport.luau): TeleportAsync with call retries, TeleportInitFailed retries, batching, reserved servers by id
- [artifacts/message-bus.luau](artifacts/message-bus.luau): versioned MessagingService envelope with size guard, dedupe and subscribe retry
- [artifacts/match-queue.luau](artifacts/match-queue.luau): MemoryStore queue matchmaking into reserved servers, assignments in a hash map
- [artifacts/policy-gate.luau](artifacts/policy-gate.luau): cached PolicyService answers with closed defaults
