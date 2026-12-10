# player data in depth

read before writing a save, load, migration, trade, gift, mailbox, leaderboard, restore tool, or any data that must survive a server.
code: [artifacts/player-data.luau](artifacts/player-data.luau), [artifacts/migrations.luau](artifacts/migrations.luau), [artifacts/retry.luau](artifacts/retry.luau).

## why session locking

without a lock, this happens on every rejoin under load:
1. server A saves on leave, slowly.
2. the player joins server B, which loads the old copy before A's save lands.
3. B saves later and overwrites A's save. progress lost, or items traded away on A come back on B (a dupe).

a session lock writes "owned by server X" into the record. any other server that loads it waits for X to save and release, or asks X to release. ProfileStore does this, plus autosave, shutdown saves and a mock store. use the library; hand-roll a lock only when it cannot be used.

## ProfileStore shape

- `ProfileStore.New(storeName, template)`, then `store:StartSessionAsync(key, { Cancel = fn })`. Cancel returns true once the player left, so a slow lock wait does not leak a session.
- the key is `tostring(player.UserId)`, built on the server. never from a client argument or the player name (names change).
- `profile.Data` is the live table. `profile.LastSavedData` is the last copy confirmed on the backend; check it to confirm a save.
- `profile:Save()` forces a save soon. `profile:EndSession()` saves and releases. `profile.OnSessionEnd` fires when the lock is lost or released.
- `profile:Reconcile()` fills missing template keys with deep copies. it never removes keys, so dead fields stay until a migration removes them.
- `store.Mock` is an in-memory store with the same api, for studio and tests.
- offline messages (gifts, admin grants, refunds): `store:MessageAsync(key, message)` queues a message for a player on any server or offline, and `profile:MessageHandler(fn)` applies it once inside the owner's session.
- `store:GetAsync(key, version?)` reads a record without starting a session, for admin views and support tools. it never autosaves, so nothing written to it counts.
- `{ Steal = true }` takes a session without letting the old server save. it is a support tool for a stuck lock, never a load path.
- `ProfileStore.OnError` and `OnCriticalToggle` feed the log and an in-game "saving is delayed" notice. while `IsCriticalState` is true, pause purchase prompts and trades rather than taking money the save may not record.

## load order

1. start the session. nil means the store is down or the lock wait was cancelled: kick with a clear message. a player left to play on defaults wipes the real record with their next save.
2. run migrations. "too new" means a newer deploy wrote this record: end the session and kick. an old server must never save a record it does not understand.
3. AddUserId, Reconcile.
4. if the player already left, end the session now.
5. publish the record to the rest of the game (Loaded event, leaderstats mirror, replicated snapshot).

until step 5, the player has no record. every remote handler and system gets it through one accessor that waits with a timeout (`PlayerData.WaitFor(player, 10)`) and refuses with a reason when it is absent. a handler that builds its own defaults for a missing record is the same wipe by another road.

## schema and migrations

- `SchemaVersion` is the first field of every record. records with none are version 1.
- the store name is part of the schema. a new name is an empty store: every player starts over. change it only as a planned move, with a migration that reads the old store.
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
- per-key throughput is 4 MB written and 25 MB read per minute, across every server, rounded up to the next KB per request. a huge shared record written often is a hot key.
- a shared key many servers read (global event state, a stock table) is copied to a few keys (`Weather_1` to `Weather_3`), each server reading the one its JobId hashes to. this fixes read throttling only.
- storage is capped at 500 MB + 1 MB per lifetime user, counted on the compressed latest version of each key. store data uncompressed, and delete keys that are truly dead.

## budgets and retries

- default per-server budget per minute: standard read 60 + 40 per player, standard write 60 + 40 per player, ordered write 30 + 5 per player, list and ordered list 5 + 2 per player.
- experience-wide caps per minute: reads 300 + 40 per CCU, writes 300 + 20 per CCU, lists 300 + 2 per CCU. Open Cloud tools spend the same budget ([cloud.md](cloud.md)).
- UpdateAsync spends one read and one write.
- worked example, a 40-player server: 1,660 writes per minute. ProfileStore autosave uses about 8. the budget is eaten by per-action writes, leaderboards and list calls, so those are what to count.
- a full server joining at once (server start, restart arrivals) is the worst case. `GetRequestBudgetForRequestType` before bulk work. servers get a one-time startup burst.
- `SetRateLimitForRequestType(type, base, perPlayer)` overrides a per-server limit, once per type at startup (the `Standard*` and `Ordered*` types go up to 10,000 + 200 per player). lower one to keep a feature from starving player saves, raise one for a server doing bulk work. the experience-wide cap still applies.
- each request type queues 30 calls, then new calls fail with 301-306. so every caller backs off.
- retry transient errors (5xx, throttles) with capped exponential backoff and jitter. 101-107 (bad key, bad value, too large) fail forever and burn budget: log them and stop.
- `GetAsync` caches each key for 4 seconds per store object. reads right after a write, or to verify a failed write, pass `DataStoreGetOptions` with `UseCache = false`.
- a failed write may have landed. for money and items, design so a repeat is harmless (idempotent ids), or verify with an uncached read before compensating.

## shutdown

- the server waits 30 seconds for `game:BindToClose` callbacks, then shuts down anyway. ProfileStore ends every session on close by itself.
- custom data layers save all players in parallel inside BindToClose and wait for all of them. sequential saves time out with a full server.
- data store calls fail with 401/402 once the DataModel is torn down; anything not saved by then is lost.
- studio playtests also run BindToClose. skip the wait in studio when using the mock store, or stopping a test hangs.

## UpdateAsync rules

- the transform may run many times (another server wrote between read and write). compute from the passed value only, no side effects, no yields.
- return nil to cancel the write. return the existing userIds and metadata from `keyInfo` or they are cleared.
- use UpdateAsync for any key more than one server writes: shared counters, guild records, mailboxes, global stock.
- a shared record's key is an id minted when it is created (`HttpService:GenerateGUID(false)`), never the name players typed. the name is a field inside, so a rename, a filtered name or two groups wanting one name never touch the key.
- `IncrementAsync` for plain integer counters. OnUpdate is deprecated; use MessagingService to announce changes.

## versions, backups, recovery

- every Set/Update/Increment keeps a version. old versions expire 30 days after being overwritten; the latest never expires.
- restore one player: `GetVersionAtTimeAsync(key, timestampMillis)` reads the version that was current at a time (or `ListVersionsAsync(key, Descending, nil, maxTimeMillis)` then `GetVersionAsync`), then write it back with the same metadata. build this as an admin command before launch, and run it once on a test account.
- a restore keeps the newest account section (receipt ids, one-time claims, purchase log) and rolls back only progression. rolling back the whole record erases paid grants whose receipts roblox already counts as delivered.
- the player is offline or kicked for the restore. writing under a live session is overwritten by that session's next save.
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
- a player on another server is edited only by their own server. send a gift through a mailbox key (UpdateAsync, append with a unique gift id) or `store:MessageAsync`; the owner claims it inside their session and records the id.
- the sender's item leaves their record, and that save is confirmed, before the gift is sent. sent first, a crash leaves the item on both sides.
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
- a public record (a board row, a first clear, a fastest run) holds the UserId, and the name is looked up when shown (`Players:GetNameFromUserIdAsync` in a pcall, results cached). a renamed account never shows a stale name. a setting lets a player appear as "Anonymous" on records other players read.

## right to be forgotten

- automated deletion matches key names: a deletion template (Creator Hub > Configurations > Data stores manager > RTBF Deletion, up to 100) holds a `{UserId}` token in the key name, scope or store name, such as `User_{UserId}`. so every per-player key carries the user id in a fixed pattern.
- also pass userIds when writing (or `profile:AddUserId`), so a tool can list the keys that hold a user.
- a shared record that holds many users (a guild roster, a mailbox of gifts) cannot be matched by a template. keep user data in per-player keys and store only ids in shared ones, or handle the erasure webhook yourself ([cloud.md](cloud.md)).
- memory store data with user info must also be removed within 30 days of a request. short TTLs do this without code.

## what gameplay systems save

the earn, spend and unlock flow is in `roblox-gameplay` (currency-loop.md). this is what reaches the record.
- the record holds config ids and numbers (owned unlock ids, upgrade levels, wallet per currency, prestige count), never instances. the base is rebuilt from ids on load.
- earnings tick in memory and reach the store through autosave, never one write per drop or click.
- a currency with denominations (copper, silver, gold) is one integer in the smallest unit. the split is a display format, and nothing saves or spends the parts.
- items: stackables as `definition id -> count`; rolled gear as rows of unique id, definition id and its rolled fields, each roll saved as a fraction of its range, never the computed stat (`roblox-gameplay` progression.md). final stats are recomputed on load.
- offline earnings use `os.time()` saved at last save, capped, computed once on load on the server.
- plot ownership is per-server runtime state, never saved. free the plot on leave.
- placements are saved relative to the plot or area (grid cells and turns, or a local offset and yaw), never world positions. on load, run the shared fit check again and refund anything that no longer fits (`roblox-gameplay` placement.md).
- key rebinds are saved as KeyCode names, never enum numbers.
- rebirth, trade and craft are single in-memory edits on session-locked records, then a save. rebirth replaces the progression section, never the account section ([purchases.md](purchases.md)).

## failure tests

| case | expected |
|---|---|
| store down at join | kicked with a message, nothing saved over the real record |
| remote fired before the record loaded | refused with a reason, no default record created |
| store down at leave | retried by the library, session released when it recovers |
| rejoin during a slow save | new server waits for the lock, no rollback |
| record from a newer deploy | old server refuses it, no save |
| record from three versions back | migrates step by step, values correct |
| two receipts for one purchase, or the same receipt fired 20 times in one frame | one grant |
| same trade fired 20 times in one frame | one trade |
| server crash between the two trade saves | escrow replay or trade id audit leaves both sides whole, no dupe |
| maxed-out record | encodes under a quarter of 4 MB |
| one player restored to yesterday | progression rolls back, receipt ids and one-time claims stay, no paid item lost or granted twice |
| gift sent, then the sender's server crashes | the item is gone from the sender and in the receiver's mailbox, exactly one copy |

run these with fault hooks (a flag that makes the store fail, a forced crash between two saves) on the mock store or a test experience, and remove the hooks after (`roblox-verify` cleanup).
