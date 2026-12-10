# cross-server in depth

read before building matchmaking, server lists, global events, cross-server locks, teleports and reserved servers, a server restart, or anything two servers must agree on.
code: [artifacts/match-queue.luau](artifacts/match-queue.luau), [artifacts/message-bus.luau](artifacts/message-bus.luau), [artifacts/safe-teleport.luau](artifacts/safe-teleport.luau).

## the three layers

- truth: DataStores (durable). anything that must exist tomorrow.
- shared now: MemoryStore (seconds to days, forgets). anything every server must see within a second or two.
- nudge: MessagingService. "go look", carrying ids. lost messages cost latency, never correctness.

a design where losing every message only makes things slower is correct. a design where a lost message loses a reward is broken.

server clocks agree to within a second or two, not exactly. leases, windows and TTLs carry slack, and no rule depends on two servers reading the same second.

## MemoryStore shapes

| shape | good for | key facts |
|---|---|---|
| queue | matchmaking tickets, work items | FIFO or priority. ReadAsync max 100 items, hides them for the invisibility timeout, RemoveAsync(id) after processing |
| sorted map | server directory, live leaderboards, auctions, expiring sets | ordered by sort key then key. GetRangeAsync max 200 per call, costs 1 unit per item returned |
| hash map | per-user or per-match facts, locks, caches | auto-sharded, no size cap per map, UpdateAsync costs 2+ units. ListItemsAsync scans partitions: avoid in hot paths |

- every write takes an expiration in seconds, max 3,888,000 (45 days). use the shortest that works. TTL is the safety net, RemoveAsync is the cleanup.
- memory quota is experience wide: 64 KB + 1.2 KB per concurrent user, and it shrinks only 8 days after players leave. long TTLs on big values can fill it, and then every growing write in the game fails.
- request quota is 1000 + 120 per user units per minute, experience wide, plus 100,000 units per minute on any single structure. a queue polled by every server is one structure.
- a partition starts throttling at roughly 30,000 units per minute (Roblox's estimate, not a promise), and one hash map key at about 5,000 writes and 15,000 reads per minute. a queue or sorted map is one partition; a hash map spreads its keys over many.
- values are 32 KB max, keys 128 chars. a queue or sorted map holds at most 1,000,000 items and 100 MB. store ids and small records, not whole inventories.
- calls only work on the server. studio data is separate from live data, and the quota for one studio user is tiny.
- errors to handle: `DataUpdateConflict` (back off 2, 4, 8 s), `TotalMemoryOverLimit`, `RequestThrottled`, `PartitionRequestsOverLimit`, `ItemValueSizeTooLarge`.
- a full memory quota is an incident: growing writes fail game-wide. the way out is shorter TTLs, explicit removes, or the Open Cloud flush ([cloud.md](cloud.md)). Extended Services sells quota beyond the default.

### queues

- ReadAsync(count, allOrNothing, waitTimeout): allOrNothing true takes a full match or nothing. waitTimeout -1 waits, and a long wait costs an extra unit every 2 s.
- the invisibility timeout (GetQueue second arg, default 30 s) must cover read, work and remove. if work runs over, the items reappear and another server processes them too. so the work is safe to do twice: a match id written with the assignment, checked before acting.
- removing is by the read id, which covers every item from that read.
- the same player can sit in the queue twice (double click, rejoin). dedupe by ticket id on the player's own server, and let a stale assignment be ignored.

### sorted maps

- numeric sort keys sort before string sort keys, which sort before items with none.
- UpdateAsync returns nil to abort, e.g. keep only the highest bid instead of storing every bid.
- sorted maps and queues live on one partition each. well before the partition limit (about 30,000 units per minute), shard by key range (A to G, H to N...) or by a hash of the key. a ranged read costs one unit per item returned, so a 200-item page read by 50 servers every 10 s is already 60,000.

### hash maps

- one key per fact. a single "metadata" key holding a nested table makes every read and write hit one partition.
- a value every server reads often (event state, global multiplier) is copied to several keys and read from a random one, or cached locally for 30 s.

## patterns

### server directory

- each server writes `jobId -> { players, region, version, joinable }` to a sorted map every 30 s with a 60 s TTL. a crashed server ages out by itself.
- readers page with GetRangeAsync and cache the result for at least 30 s.
- joining a listed server: TeleportAsync with `TeleportOptions.ServerInstanceId`.

### cross-server lock or lease

- hash map UpdateAsync: if empty or expired, write `{ owner = game.JobId, until = now + 30 }`, else return nil. the TTL on the key matches the lease.
- the owner renews before half the lease passes and checks it still owns the lease before each step. work done under a lease is idempotent, because a stalled owner can lose it mid-step.
- a lease is coordination only. money and items are still protected by session locks and receipt ids.

### global events (meteor shower at 8 pm, world boss)

- schedule lives in ConfigService or a data store record: start time (os.time), id, params.
- every server reads it at start and on a slow poll, and a MessageBus nudge triggers an immediate re-read.
- rewards are granted per player by their own server, keyed by event id in their record, so duplicate nudges grant once.

### cross-server chat or announcements

- publish an announcement id or a filtered string. text from players is filtered with TextService before publishing and shown only through TextChatService system messages.

## MessagingService

- limits: 1 KB per message. sent per server 600 + 240 per player per minute. received per topic 40 + 80 per server per minute, and 400 + 200 per server for the whole game. subscriptions per server 20 + 8 per player. 240 subscribe calls per minute. topic names 1 to 80 chars.
- received-per-topic is the one that bites: a topic every server publishes to grows with server count squared. publish from one elected server, or batch.
- topic names are constants, never built from player input. payloads carry a version and are ignored when unknown.
- SubscribeAsync yields and can fail: retry with backoff. Disconnect the returned connection when a dynamic subscription ends.
- `message.Data` is the payload, `message.Sent` is the send time. handlers re-read state and are safe to run twice.

## matchmaking

- for public servers, use the built-in matchmaking: custom attributes and signals (skill, language, party size) score servers without any of your own code.
- for lobby to match flows (reserved servers, fixed teams), use a MemoryStore queue: see [artifacts/match-queue.luau](artifacts/match-queue.luau). the matcher names the reserved server id and writes assignments, and each player's own server teleports them. a server can only teleport its own players.
- `TextChatService:GetChatGroupsAsync(players)` groups players who can chat with each other; use it to keep parties chat-compatible. do not store the ids after they leave.
- the match server validates its roster from the match record, not from who showed up. missing players time out, extra players are sent back.
- every queue state the player can be in has a timeout they can see: searching (ticket TTL), found (assignment TTL), travelling (teleport retries). when one runs out the ui returns to the lobby state and the ticket is dropped, so nobody waits on a match that will never come.

## teleports

- server only: `TeleportAsync(placeId, players, options)`. 50 players max per call, one experience per group. client `Teleport` is deprecated and unsafe.
- options pick the destination, one routing field per call (two set together error):
  - `ServerInstanceId`: a specific public server.
  - `ReservedServerId`: a reserved server, named by a GUID you make (`HttpService:GenerateGUID(false)`). the first teleport with a new id creates the server; any server that reuses the id reaches the same one.
  - `VipServerId`: a player-bought private server, set to that server's `game.PrivateServerId`.
  - `ForcePublicServer = true`: a public server, even when the player came from a private server the engine would otherwise send them back to.
- a match's reserved id is made by the matcher and shared through the match record (memory store for minutes, data store for longer), so players spread across servers all arrive together with no reserve call.
- `ReserveServerAsync`, `ReservedServerAccessCode` and `ShouldReserveServer` are deprecated. they still run in old code; new code uses `ReservedServerId`.
- detect a reserved server: `game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0`. PrivateServerId equals the ReservedServerId and stays the same across restarts of one reserved server; JobId does not.
- failure is two-stage: TeleportAsync can throw (pcall, retry), and it can succeed but the hop fails later, which fires `TeleportInitFailed(player, result, message, placeId, options)` on the server. the options it passes are rebuilt to reach the same destination; retry with them.
- retry `Flooded` after about 15 s and `Failure` after a short delay, a few times. `GameFull`, `GameEnded`, `Unauthorized`, `GameNotFound` go to a fallback (another server, back to lobby) and a message.
- the player is still on the old server until they arrive. keep them safe (frozen, invulnerable) and their data session alive until PlayerRemoving.

### teleport data and arrival

- `TeleportOptions:SetTeleportData(t)` travels through the client. it is readable and editable by the player. ids only.
- on arrival the server reads `player:GetJoinData()`. TeleportData there was sent by a roblox server in the last 48 hours with this player, and `SourcePlaceId` names the place that sent it: check it against your own place ids.
- even then, look up the real state (match record, saved data) from the id. never grant from teleport data.
- custom loading screen: `TeleportService:SetTeleportGui(gui)` on the client before the teleport, `GetArrivingTeleportGui()` at the destination to fade it out. scripts inside it do not run.

### place access

- Creator Dashboard > Access Control for Places: "secure within universe only" means non-start places can only be entered through server teleports. use it when a place must not be joined directly (match places, gated areas, test places).
- friends following into a secure place fail; route them through the start place or a server teleport.

### testing teleports

- `TeleportAsync` runs in a Studio Test (F5) playtest and in Team Test, unpublished: the destination place opens as a new test server with the debugger attached. only places of the same experience, and only `TeleportAsync` (the deprecated methods do nothing there).
- what differs from production: in Test, `PrivateServerId` and `JobId` are always empty; in Team Test every server is private, so `PrivateServerId` is never empty. code that branches on either is checked in a published place. `VipServerId` teleports fail in testing.
- a published test place with two accounts proves the rest: two real servers, a full server, a failed hop, friends joining.

## updates and shutdown

- Creator Dashboard > Server Management > Restart Servers, with "only outdated versions", migrates players to the new version by itself and keeps each server's players together. custom soft-shutdown scripts are not needed.
- "delay server restart" gives players 1 to 60 minutes. `game.ServerRestartScheduled(restartTime, source)` fires on those servers: show a countdown and save early.
- when the save format changed, restart servers instead of letting old ones drain, and keep the too-new guard so an old server never saves a new record.
- `BindToClose` still runs on every shutdown. save there and let in-flight teleports finish.
- a restart is the worst data store minute of the week: every player rejoins at once. spread it with the delay option, and check the join path against the request budget first ([data.md](data.md)).
