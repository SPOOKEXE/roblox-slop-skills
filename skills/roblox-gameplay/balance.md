# balance

setting and tuning the numbers: damage, health, prices, income, drop rates, timers, difficulty. read when writing any number a player will feel, when planning pacing for a stage or a whole game, or when a playtest says too easy, too hard, too slow or grindy. the economy half (cost growth, the curve test, free rewards) is in [currency-loop.md](currency-loop.md) numbers. combat numbers apply to [combat.md](combat.md).

numbers typed in while building content are placeholders. balance is its own pass, done on one table, after the loop plays.

## targets first

write what the player should feel as a target, then derive the number from it. a number with no target cannot be wrong, so it cannot be tuned.

| target | starting range |
|---|---|
| time to kill a fodder enemy | 1 to 3 hits |
| time to kill a standard enemy | 2 to 5 s |
| time to kill an elite | 10 to 20 s |
| boss, first clear | 60 to 180 s |
| hits a player survives from a same-stage standard enemy | 4 to 6 |
| first reward of the session | inside the first minute |
| session | 10 to 20 minutes with a clean stopping point |
| each stage or zone | a target in minutes, set in the plan |
| the whole content | a target in hours, set in the plan |

- economy targets (seconds per earn event, minutes per purchase, minutes to the first prestige): [currency-loop.md](currency-loop.md) the loop and numbers.
- derive from the target: enemy health = the player's expected damage per second at that stage x the target time to kill. price = income per minute at that stage x the target minutes.
- pacing with no target comes out far too short: a stage meant to last an evening gets finished in ten minutes.

## the balance table

- one table holds every stage side by side: expected player power (damage per second, health), enemy health and damage, income per minute, the price of the next goal. it lives in one config module, the only home of those values.
- the felt columns are computed from it by a pure function: time to kill, hits to die, minutes to the next goal. a test asserts each stays inside its target band for the starting player and the maxed player (the curve test in [currency-loop.md](currency-loop.md) is the same test for the economy).
- ratios hold while numbers climb. player power and enemy power grow on the same kind of curve, so time to kill at stage 10 matches stage 1. a linear player against geometric enemies turns into a wall, the reverse into a walkover.
- a new content row (enemy, weapon, zone) is added to the table first and passes the band test before it is built.

## the difficulty curve

- a sawtooth, not a ramp: each new zone starts a little easier than the end of the last, climbs, and ends on a spike (a boss, a gate). after the spike comes a rest and a reward that makes the player stronger.
- one new thing at a time: a new enemy, hazard or mechanic first appears alone in a safe setup, then under pressure, then mixed with the old ones.
- the player gets stronger in ways they can feel: a power gain under about 20% is not noticed. fewer, bigger steps beat many +2% steps.
- late stages get harder by behaviour, never by health alone: a new role, a telegraph to learn, two roles that cover each other. player power compounds across every source while a health number only stretches the same fight ([progression.md](progression.md) power growth).
- when players fail the same thing three times in a row, ease it in the open: a hint, a checkpoint, an offered easier variant. the player sees the help and can refuse it.

## tuning in a playtest

- change one value per test, and measure the felt column before and after.
- double or halve first. when a value is wrong the size of the error is unknown, and 10% steps never find it. once the two sides bracket the feel, bisect.
- measure, then compare to the target: time to each goal, time to kill, deaths per stage, where players stop. a live game reads the same numbers from funnels (`roblox-platform` live-ops.md).
- values that may change after launch are read from live config (`roblox-platform` live-ops.md), so a retune ships without a publish.

## dominant strategies

- for every stage, name the best weapon, build, source and route. one option that is best everywhere makes the rest dead content.
- every option wins somewhere: a situation, an enemy role, a team role, a stage of the game. an option with no winning situation is cut or given one.
- keep the fun dominant strategies and give them an answer (a counter enemy, a cost). fix the degenerate ones (safe spots, infinite loops, reward farms).
- in a live game, raise the weak options before lowering a favourite. a nerf takes something the player earned.

## randomness

- vary the situation before the player decides (which enemies, which offers, which layout) more than the result after it (a swing that misses on a roll). the first makes each run different, the second makes skill feel ignored.
- streaks are longer than they feel fair: at a 1% drop, 37% of players still have nothing after 100 tries and 5% after 300. at 10%, a third have nothing after 10 tries.
- so rare drops carry bad-luck protection the player can see ("guaranteed within 12 more"), written into the shown odds. the rolled odds always equal the shown odds (`roblox-platform` compliance.md).
- crits, procs and drop rolls come from the server's seeded roll, and misses stay quiet (`roblox-polish` feel.md, feedback rules).

## what a playtest says

| what you see | likely cause | look at |
|---|---|---|
| players walk past enemies | fighting pays less per minute than moving on | reward per kill against time to kill |
| everyone uses one weapon or route | a dominant strategy | the best pick per stage |
| consumables pile up unused | too rare to risk, or no clear moment to use them | drop rate, and a use that is obviously right |
| players stop at one stage | a wall: minutes to the next goal over target | the curve test at that stage |
| late enemies die in one hit, or soak hits with nothing new to do | player power compounds across sources while enemies only gained health | the maxed-player column with every stat source on ([progression.md](progression.md)) |
| the boss dies before its last phase | health below damage per second x the phases' length | boss health per phase |
| new players die to the first enemy | the teaching step is missing | the first encounter alone, with one attack |
| the wallet keeps growing with nothing to buy | sinks stopped scaling with sources | the late end of the curve test |
| a session ends mid-goal | no stopping point | goal length against the session target |

## done

- every number in the pass has a written target and sits in the balance table.
- the band test passes for the starting and the maxed player.
- a playtest log gives the measured felt columns next to their targets, with every miss either retuned or accepted by the user.
- the best pick per stage is named, and no option is best everywhere.
