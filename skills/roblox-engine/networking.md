# networking patterns

read this when designing a system's remotes, checking client-claimed combat hits or movement progress, or shaping data that replicates.

## remote contracts

- remotes carry intent ("open door 12"), never outcomes ("i earned 50 coins"). the server decides the outcome.
- never relay a client payload to other clients until it is validated. rebroadcast only the sanitized minimum.
- each important remote has a written contract: direction, payload shape, who may send, server checks, state it changes, reply, rate limit, behaviour on failure.
- tests fire bad, huge, stale, duplicate and unauthorized payloads at it and expect a clean refusal.
- name the protocol clearly: request vs confirm, predicted vs authoritative, cosmetic vs gameplay, instance ref vs stable id.

## commands and replies

- for systems with many actions, send a numeric action plus a payload with a CommandId that only goes up per session. anything at or below the last id is a replay.
- every request gets a correlated reply, including refusals and no-op writes, so the client can confirm or roll back.
- count malformed payloads per window and warn once per window, never once per payload. a log flood is its own lag spike.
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
- clamp a claim that breaks a bound, never kick on one sample. a sustained breach is flagged.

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
