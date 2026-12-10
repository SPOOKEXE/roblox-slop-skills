# playtest

a playtest proves what Studio observed, on the sides and devices it ran. say which ones, and say what it could not prove.

## pick the mode for the claim

| claim | mode |
|---|---|
| one player's behaviour, ui, input | Play (or Play Here to start at the camera) |
| server logic with no character (npcs, timers, world systems) | Run |
| replication, remotes, ownership, joins and leaves, trades | Server and Clients with 2+ clients, or `StudioTestService` |
| phones, tablets, consoles, safe areas | Device Emulator (say it is the emulator) |
| gamepad paths and focus order | Controller Emulator |
| locale, text length, region policy | Player Emulator |
| lag, jitter, out-of-order replies | Studio's network simulation (incoming replication lag) during Server and Clients |
| a teleport between places | Test or Team Test: `TeleportAsync` opens the destination place as a new test server |

Studio cannot prove: real purchases and receipts, live datastore and MessagingService behaviour across servers, analytics events, policy for real accounts, a real low-end phone. those need a published test place or a device, and the evidence says so.

## the loop with the studio mcp

tool names change between builds. list the server's tools first and match these steps to what exists. every call takes the `studio_id` of the Studio it targets.

1. static checks pass first (`roblox-scripting` check script). a playtest does not replace a type check.
2. confirm the right Studio and place (`list_roblox_studios` for the `studio_id`, `get_studio_state`). a Studio gets a new id when its place closes, so list again after closing one.
3. start the playtest (`start_stop_play`).
4. wait for ready: the system loader sets `Started = true` on each systems folder. [artifacts/playtest-check.luau](artifacts/playtest-check.luau) waits for it.
5. run the Studio specs with `execute_luau` on Server (and Client for client modules). keep the `TESTS passed=N failed=M` line.
6. drive the scenario: input tools (`character_navigation`, `user_keyboard_input`, `user_mouse_input`) for what a player does, `execute_luau` calling the same admin or debug commands gameplay uses for setup (grant an item, set a boss phase). a result counts only when it came through the same public functions gameplay uses, never from internal state set directly.
7. assert state with `playtest-check.luau` on Server, then on Client. both sides must agree on anything replicated.
8. read the console with `get_console_output` as well. every error is a failure. every warning is explained or fixed.
9. screenshots and frame strips per the shot list (see [artifacts/capture-steps.md](artifacts/capture-steps.md)).
10. stop the playtest. restore anything changed (see cleanup in SKILL.md).

## multi-client tests

- `StudioTestService:ExecuteMultiplayerTestAsync(players, args)` starts a server with up to 8 clients and yields until the server calls `StudioTestService:EndTest(result)`, then returns that result. it needs plugin security and only one session runs at a time.
- the server reads `GetTestArgs()` to pick the scenario, drives it, asserts, and ends the test with a result string (`"pass"` or the first failure).
- `AddPlayers(n)` on the server adds clients mid-test (late joins, staggered joins). `LeaveTest()` on a client (after `CanLeaveTest()`) tests leaving mid-action.
- `ExecutePlayModeAsync(args)` and `ExecuteRunModeAsync(args)` do the same for a solo Play or Run session.
- when these are not reachable, run Server and Clients from the Test tab and use `execute_luau` per client.
- scenarios worth a multi-client run: two players buying the last item, a trade where one leaves, a door opened by one and seen by the other, a late joiner seeing current state, a player leaving mid-combat.

## timing and flakiness

- a check that fails one run in three is a race, not flake. find it.
- wait on a condition with a timeout (attribute set, instance exists). a fixed `task.wait(5)` is slow when the game is ready and wrong when it is not.
- run timing-sensitive scenarios at least three times, and once with network lag on.

## evidence block

write one block per playtest into the piece's evidence:

```
mode: Server and Clients, 2 clients, desktop
specs: TESTS passed=14 failed=0
[playtest server] ready yes | checks 4/4 | errors 0 | warnings 0
[playtest client] ready yes | checks 3/3 | errors 0 | warnings 1 (explained: ...)
scenario: player 1 buys last sword while player 2 buys it, one succeeds, one refused "SoldOut"
screenshots: shop-hero-step2-round1.png, ...
not proven here: real purchase receipt (needs published place)
```
