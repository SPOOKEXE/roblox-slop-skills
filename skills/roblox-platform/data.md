# player data in depth

read before writing a save, load, migration, trade, gift, leaderboard or any data that must survive a server.
code: [artifacts/player-data.luau](artifacts/player-data.luau), [artifacts/migrations.luau](artifacts/migrations.luau), [artifacts/retry.luau](artifacts/retry.luau).

## why session locking

without a lock, this happens on every rejoin under load:
1. server A saves on leave, slowly.
2. the player joins server B, which loads the old copy before A's save lands.
3. B saves later and overwrites A's save. progress lost, or items traded away on A come back on B (a dupe).

a session lock writes "owned by server X" into the record. any other server that loads it waits for X to save and release, or asks X to release. ProfileStore does this, plus autosave, shutdown saves and a mock store. do not hand-roll it unless the library cannot be used.

## ProfileStore shape

- `ProfileStore.New(storeName, template)`, then `store:StartSessionAsync(key, { Cancel = fn })`. Cancel returns true once the player left, so a slow lock wait does not leak a session.
- the key is `tostring(player.UserId)`, built on the server. never from a client argument or the player name (names change).
- `profile.Data` is the live table. `profile.LastSavedData` is the last copy confirmed on the backend; check it to confirm a save.
- `profile:Save()` forces a save soon. `profile:EndSession()` saves and releases. `profile.OnSessionEnd` fires when the lock is lost or released.
- `profile:Reconcile()` fills missing template keys with deep copies. it never removes keys, so dead fields stay until a migration removes them.
- `store.Mock` is an in-memory store with the same api, for studio and tests.
- offline messages (gifts, admin grants, refunds) go through the library's message api, so they are applied once inside the owner's session.

## load order

1. start the session. nil means the store is down or the lock wait was cancelled: kick with a clear message, never let them play on defaults (their next save would wipe the real record).
2. run migrations. "too new" means a newer deploy wrote this record: end the session and kick. an old server must never save a record it does not understand.
3. AddUserId, Reconcile.
4. if the player already left, end the session now.
5. publish the record to the rest of the game (Loaded event, leaderstats mirror, replicated snapshot).

## schema and migrations

- `SchemaVersion` is the first field of every record. records with none are version 1.
- one migration step per version bump, appended, never edited after it ships. steps handle partial data (missing fields) because old records are messy.
- steps are numbered pure functions, each with a before and after fixture in a spec. no ad hoc "ensure this field is right" patches run on every load beside them: those pile up, run in no fixed order, and nobody knows which records still need them.
- renames and type changes are migrations. adding a field with a default is only a template change.
- one shape per field. when a table can hold two nestings, or readers write `item.level or item.Level`, the fix is a migration to one shape, never more tolerant readers.
- write the invariants next to the template: currency never negative, item ids exist in config, unique items appear once, derived fields recomputed on load rather than trusted.
- split the record into an account section (receipt ids, one-time claims, purchase log, redeemed codes) and progression sections. resets replace a progression section whole and never touch the account section ([purchases.md](purchases.md)).
- keep record keys stable and short. ids from config, not display names. dictionaries keyed by id, not arrays searched by name.
- validate on load: clamp numbers, drop unknown item ids into a quarantine list (not silently), and log once per player.
- test every migration with fixture records of every old version, including a corrupted one, in lune or a studio test.

## size and shape

- limit 4,194,304 chars per value, measured as the JSON encoding. check `#HttpService:JSONEncode(data)` in a test with a maxed-out record and keep it under a quarter of the limit.
- buffers are supported and compact for bulky data (build grids, replays). strings must be valid UTF-8.
- inf, -inf and nan break JSON: the value saves wrong or fails. sanitize numbers at the edges.
- a table with both array and dictionary parts loses data. numeric keys in a sparse table become strings.
- per-key throughput is 4 MB written per minute. a huge record autosaved often by many servers is a hot key.

## budgets and retries

- default per-server budget per minute: standard read 60 + 40 per player, standard write 60 + 40 per player, ordered write 30 + 5 per player, list and ordered list 5 + 2 per player. experience-wide caps also apply (250 + 40 per CCU reads, 250 + 20 per CCU writes).
- UpdateAsync spends one read and one write.
- a full server joining at once (server start, soft shutdown arrivals) is the worst case. `GetRequestBudgetForRequestType` before bulk work. servers get a startup burst.
- `SetRateLimitForRequestType` lowers per-server limits, once at startup. use it to stop one feature from starving player saves.
- each request type queues 30 calls, then new calls fail with 301-306. backing off is mandatory, not polite.
- retry transient errors (5xx, throttles) with capped exponential backoff and jitter. never retry 101-107 (bad key, bad value, too large): they fail forever and burn budget.
- `GetAsync` caches each key for 4 seconds per store object. reads right after a write, or to verify a failed write, pass `DataStoreGetOptions` with `UseCache = false`.
- a failed write may have landed. for money and items, design so a repeat is harmless (idempotent ids), or verify with an uncached read before compensating.

## shutdown

- the server gets about 30 seconds after `game:BindToClose` callbacks start. ProfileStore ends every session on close by itself.
- custom data layers save all players in parallel inside BindToClose and wait for all of them. sequential saves time out with a full server.
- data store calls fail with 401/402 once the DataModel is torn down; anything not saved by then is lost.
- studio playtests also run BindToClose. skip the wait in studio when using the mock store, or stopping a test hangs.

## UpdateAsync rules

- the transform may run many times (another server wrote between read and write). compute from the passed value only, no side effects, no yields.
- return nil to cancel the write. return the existing userIds and metadata from `keyInfo` or they are cleared.
- use UpdateAsync for any key more than one server writes: shared counters, guild records, mailboxes, global stock.
- `IncrementAsync` for plain integer counters. OnUpdate is deprecated; use MessagingService to announce changes.

## versions, backups, recovery

- every Set/Update/Increment keeps a version. old versions expire 30 days after being overwritten; the latest never expires.
- restore one player: `ListVersionsAsync(key, Descending, nil, maxTimeMillis)`, `GetVersionAsync`, then write it back with the same metadata. build this as an admin command before launch.
- before any update that changes save logic, take an Open Cloud data store snapshot (once a day allowed). a bad deploy then cannot overwrite data written before the snapshot.
- prefix keys (`/User_1234/profiles/mage`) and list by prefix instead of new scopes. scopes are legacy.
- fewer stores, related data together. test data goes in a test experience, not a new store in production.

## trades, gifts and shared economies

- same-server trade: both records loaded and active, validate both sides, swap in one uninterrupted block (no yields between the two edits), stamp the same trade id in both records, save both. swapping in memory and leaving each side to its own autosave dupes or deletes items on a crash between the saves.
- for stronger safety, write a saved escrow record (trade id, both sides, state) first, apply it to both records, and replay any unfinished escrow on load. a trade id already in a record is never applied twice.
- items move through the inventory owner's public functions (remove, add, capacity check). trade code never reaches into the owner's private tables or methods.
- trade rails worth keeping:
  - after both accept, a server-run countdown. any offer change cancels it through a token, so a last-second swap cannot ride an old accept.
  - capacity checked as `current - out + in` on both sides, plus a "keep at least one" rule where the game needs it.
  - per-player block-all and block list, and pending requests that expire.
  - trading locked until onboarding is done, and paid items gated by `IsPaidItemTradingAllowed` ([compliance.md](compliance.md)).
- never trade across servers by editing another server's player. send a gift through a mailbox key (UpdateAsync, append with a unique gift id) or the profile message api; the owner claims it inside their session and records the id.
- unique items carry a unique id minted once on the server. an audit on load drops duplicates of the same unique id and logs them.
- refund and admin grant paths use the same functions and ids as normal grants, so they are idempotent too.
- each record has an unclaimed mailbox: a saved list of rewards that could not land (full bag, slot cap, failed part of a pack). claimed from a ui when there is room. a reward that cannot land goes there, never to nothing ([artifacts/reward-grant.luau](artifacts/reward-grant.luau)).
- currency is written only by the wallet owner module. other systems ask it to add or spend; none edit the balance field.

## leaderboards

- OrderedDataStore values are integers. scale decimals (score * 100) and keep them non-negative.
- write a player's score on autosave and leave, not on every change. ordered writes are the smallest budget.
- `GetSortedAsync(false, 100)` max page 100. refresh every 60 seconds or more on one server and share it through attributes or MemoryStore.
- for live, short-lived boards (this hour, this event) use a MemoryStore sorted map with a TTL, then copy the final result to an ordered store.
- ordered stores have no versions. treat them as a rebuildable index, never the only copy of a value.

## right to be forgotten

- pass userIds when writing (or `profile:AddUserId`) so the deletion tooling can find every key holding a user.
- data stores can be set to delete RTBF keys automatically. memory store data with user info must also be removed within 30 days of a request.
- keep user ids out of key names of shared stores when you can, so deletion is a key delete, not a rewrite.

## failure tests

| case | expected |
|---|---|
| store down at join | kicked with a message, nothing saved over the real record |
| store down at leave | retried by the library, session released when it recovers |
| rejoin during a slow save | new server waits for the lock, no rollback |
| record from a newer deploy | old server refuses it, no save |
| record from three versions back | migrates step by step, values correct |
| two receipts for one purchase, or the same receipt fired 20 times in one frame | one grant |
| same trade fired 20 times in one frame | one trade |
| server crash between the two trade saves | escrow replay or trade id audit leaves both sides whole, no dupe |
| maxed-out record | encodes under a quarter of 4 MB |
