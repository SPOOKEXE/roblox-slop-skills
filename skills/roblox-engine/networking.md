# networking patterns

read this when designing a system's remotes, checking client-claimed combat hits or movement progress, or shaping data that replicates.

## remote contracts

- remotes carry intent ("open door 12"), never outcomes ("i earned 50 coins"). the server decides the outcome.
- a client payload reaches other clients only after the server validates it, and then only as the sanitized minimum the server rebuilt.
- each important remote has a written contract: direction, payload shape, who may send, server checks, state it changes, reply, rate limit, behaviour on failure.
- tests fire bad, huge, stale, duplicate and unauthorized payloads at it and expect a clean refusal.
- name the protocol clearly: request vs confirm, predicted vs authoritative, cosmetic vs gameplay, instance ref vs stable id.

## what the engine guarantees

- RemoteEvents arrive in the order they were fired. UnreliableRemoteEvents can arrive late, out of order or never, and drop any payload over 1000 bytes. buffers and some datatypes are compressed on the wire, so the size is hard to know before firing: keep unreliable payloads far under the limit.
- a remote and a property or attribute change are not ordered against each other. set a value then fire an event, and the client can see the event first. the event carries what its handler needs, or the handler waits on the changed signal.
- a remote is a moment. late joiners, and clients that stream the instance in later, never see it. lasting state lives in attributes, values or instances; the remote only triggers the transient effect.
- an instance argument the receiver does not have (streamed out, server-only, not yet replicated) arrives as nil. send a stable id or a position for anything that may be far away.
- RemoteEvents fired before the other side has connected a handler are buffered, then dropped with a "Remote event invocation discarded" error once the buffer fills. UnreliableRemoteEvents are not buffered. connect handlers at startup, before anything can fire.
- clients can send about 500 remote requests per second, shared across all RemoteEvents (and separately across all UnreliableRemoteEvents). the per-remote, per-player rate limit in `artifacts/remote-guard.luau` sits far below that.
- `OnServerEvent` always receives the sending Player as its first argument, set by the engine. a player argument sent by the client is never read.

## commands and replies

- for systems with many actions, send a numeric action plus a payload with a CommandId that only goes up per session. anything at or below the last id is a replay.
- every request gets a correlated reply, including refusals and no-op writes, so the client can confirm or roll back.
- count malformed payloads per window and warn once per window. a warning per payload turns a flood of bad requests into a log flood, which is its own lag spike.
- when client and server disagree on timing (combo windows, cancels), the server recomputes from its own record, replies with the authoritative value, and the client resyncs.

## client-claimed hits

- for melee, the client sweeps what it sees and sends the victims it hit. the server re-checks each one against its own positions, timing window and facing, with a slack of `math.min(player:GetNetworkPing(), 0.3)`.
- hitboxes the server builds from its own lagging copy of a client-moved character miss moving targets, especially when the active window is shorter than the ping.
- cap hits per victim and distinct victims per action, then send every accepted hit through the one shared hit resolver.

## client-claimed progress

- when the client simulates movement and claims progress (distance, pickups, checkpoints), bound each claim against physics on the server:
  - distance claimed at most `elapsed * speed * tolerance` (about 1.2), from the server's own clock and the speed it last pushed
  - pickups claimed at most `distance / tightest authored spacing`
  - checkpoints and milestones banked strictly in order, with catch-up, so one rejected claim never locks out the rest of the run
- clamp a claim that breaks a bound and flag a sustained breach. one bad sample is lag more often than cheating, so it never kicks.

## replicated timers and secrets

- timed states store an end time from `workspace:GetServerTimeNow()` in an attribute. clients compute the remaining time themselves, with no per-frame traffic.
- repeating schedules (rounds, rotations, shop refreshes) are computed from the clock on both sides, not sent at all (`roblox-gameplay` events.md).
- unreleased or secret config stays in ServerStorage. each player is sent only the rows they own, as bundle/add/remove messages.
- replicated data updates say which top-level keys changed, and unchanged records keep their table identity, so listeners can skip work.

## data shapes and getters

- keep four shapes apart: Config (authored, immutable, keyed by stable id), SaveData (player-owned, versioned), RuntimeState (server only: cooldowns, locks, connections), ReplicatedView (sanitized, only what the client may see).
- registries are keyed by stable id, and a record's Id matches its key. validate links (an ability naming a missing effect) at startup or in a test. a duplicate key in a table literal silently overwrites, so build big registries from a row list that errors on duplicates.
- other systems read through getters (`GetItem(id)`, `GetEquipped(player)`): cheap, synchronous, no yields or side effects, return nil for missing, and never hand out the mutable save table. `table.freeze` is shallow.
- writes go through named commands (`GrantItem`, `Equip`) that check authority and invariants first.
