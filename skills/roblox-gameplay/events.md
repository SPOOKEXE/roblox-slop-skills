# events

round-based and timed competitive events: races, score attacks, team relays, king of the hill, any mode where players compete for a ranked result inside a window. read when adding a round, a timed event, a leaderboard mode, teams or bots. matchmaking across servers is in `roblox-platform`, the level swap between rounds in `roblox-environment` levels.md.

## the schedule comes from the clock

- compute the round index and phase from the shared clock: `round = floor((now - epoch) / cycle)`, phase from the time into the cycle ([artifacts/round-schedule.luau](artifacts/round-schedule.luau)). `now` is `workspace:GetServerTimeNow()` on both sides.
- no deadline is ever sent. every server and client computes the same round, late joiners see the live timer, and nothing needs resyncing.
- seed everything random about a round (course, layout, bot picks) from the round index, so every machine builds the same round without sending it.
- key scores and payouts by round index. a score for any round but the live one is refused.

## drop in, no lobby

- default to a rolling window with no queue: about 120 s active, then about 5 s frozen podium, then the next round. a joiner is playing within seconds.
- score accumulates across as many attempts as fit in the window. a short attempt is never a loss, just less score.
- the podium freezes input and shows the top three plus the viewer's own place. it is the payout beat, and the level swap hides behind it.
- a queue or lobby only when the mode needs fixed teams or a fair start for everyone at once.

## teams, relays and bots

- relay legs cut at designer-placed relay points (tagged parts, read in order), so linear and looping courses share one code path.
- players who never picked a team are put on the least-populated team at the deadline. bots fill empty slots so every team can finish.
- bots are labelled as bots everywhere, with made-up names and generic looks, never a real user's name or headshot (`roblox-platform` compliance.md).
- teams are balanced on what decides the mode: player count first, then a power or skill stat, re-evened between rounds. friends in a party stay together.
- assert authored part counts at load (relay points, start pads, team zones). a missing part errors at boot, not mid-round.

## scoring

- a competitive leaderboard needs a skill input that moves the score. a score that is a stat times time (speed x duration, power x clicks) is a stat display: put it on a stats board, not a podium.
- every player choice has a visible consequence on score or outcome. steering that only picks which obstacle to hit is not a choice.
- a round stays open until late: the leader can be caught through skill (a later, higher-value stage, a score multiplier that resets on a mistake). a round decided in its first 20 s empties the server for the other 100.
- grade words (Fail, OK, Great, Perfect) judge what the player did this attempt, compared to what was possible for them. tiers that come from a stat get neutral names (Tier 1, Bronze), so a new player never sees "Fail" for being new.
- timing windows in seconds and stat gains felt mid-attempt: `movement.md`. lane and target picking that reads intent: `input.md` target capture.

## run milestones

- authored milestones along a run, spaced by a geometric ratio (about 1.3 to 1.6), paid cumulatively. the first is reachable on the very first attempt, and reward per unit of distance rises with depth.
- there is no failed attempt, only a shorter one. the ratio is the one tuning lever: lower packs early rewards, higher stretches the late game.

## meters and taps

- fill-and-drain meter: fills from play, drains slowly at rest. the boosted state drains on a ramp (slow, then faster), so it ends with warning. combos add fill. one color ramp (green, yellow, orange) runs across the fill.
- an active tap layer on top of an idle tick: both pay, the server ceiling is the only cap (`currency-loop.md` the loop).
- tap-anywhere minigames ignore taps that land on other UI (`input.md`).

## the server checks progress claims

- when the client simulates movement and claims progress (distance, pickups, milestones), the server bounds every claim against elapsed time and speed and banks milestones in order with catch-up (`roblox-engine` networking.md client-claimed progress).
- better still, the thing the player watches move is a replicated server-known entity (`roblox-engine` streaming.md), so the server reads progress instead of trusting it.

## edges

- a player joining mid-round plays the rest of it and scores only what they earn.
- a player leaving mid-round keeps what was banked, loses the unbanked rest.
- a server with one player still runs rounds, with bots on the other teams.
- the payout is granted once per round index per player, on the server, at the podium. a rejoin during the podium sees the same result and gets nothing twice.
