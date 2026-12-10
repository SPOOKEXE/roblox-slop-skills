# scripting rubric

| metric | what it checks |
|---|---|
| correctness | does what was asked, verified by tests and a playtest on every side it touches |
| security | server authoritative, remotes validated (types, `math.isfinite`, ranges, ownership) and rate limited |
| robustness | race conditions, respawns, streaming, data failures, players leaving mid-action handled |
| types | `--!strict`, zero type errors, public functions typed, outside data `unknown` until refined, no blind casts |
| readability | a dev can follow it in one read, names match the game's words, modern luau |
| structure | deep modules, seams only where two adapters exist, config as data, one-way dependencies, one owner per save key, layout by feature, no dead code |
| performance | hot paths measured with labels, no per-frame allocation or scans, within the verify budgets |
| tests | public-function tests with known literals, refused and hostile cases, races, run on the right surface |
| observability | logs on major branches, profiling labels on expensive paths, both behind flags |

## common mistakes

- code never run in a playtest, or output never read
- trusting the client (prices, damage, positions, ownership)
- remotes with no type checks, range checks or rate limits; nan and infinity passing a range check because `math.isfinite` was skipped
- connections never disconnected, so they leak
- LocalScripts that break on respawn (holding the old character or Animator)
- client code that assumes streamed instances exist
- raw datastore calls with no session locking, or SetAsync for read-modify-write
- no replay protection on commands, and one warning per bad payload instead of per window
- per-player tables keyed by name and never cleared on leave
- replication that re-encodes every data table each second to find changes, or a full resync on every respawn
- wait loops that warn every few frames after a timeout
- `wait`, `spawn`, `delay`, `tick`, `getfenv` or `loadstring` in new code; `a and b or c` where `b` can be false
- missing `--!strict`, `any` spread through public apis, `:: any` casts hiding real type errors, unions with no discriminant field
- state shared across a yield and never re-read, so a second request slips through
- systems requiring each other directly instead of receiving siblings in Init, or circular requires
- shallow pass-through modules and "managers" that only forward calls; a seam with one adapter
- save fields written from many systems instead of through the owner's commands (`Wallet.Grant`); spends that bypass the wallet; admin commands that write save data or reimplement grants
- getters that normalise, mutate or mark the save dirty
- siblings looked up by string inside methods, wrapped in `pcall`, feature-detected or left as `any`; a missing dependency that silently returns, so the player is not paid
- systems named after a noun that grew into god services: public api over ~20 functions, three or more nouns, functions over ~150 lines
- tutorial, onboarding or experiment branches inside core systems; a new method per experiment; two live copies of one flow behind a flag
- constants copied between files with a "must match" comment; tuning numbers outside config; config that calls services or ships admin lists to clients
- dead code shipped: temp copies, graveyard folders, commented-out functions, empty files, modules nothing requires
- two libraries for one job, declared packages never required, forwarding wrappers around a framework, a hand-kept boot list or loose entry scripts
- timers set from summed estimated delays with no run token; `while true do task.wait` polling for a known deadline
- `CurrentCamera`, `Character` or `WaitForChild` on per-life instances captured at module top, dead after respawn
- ad hoc `Ensure*` save patches on every load instead of numbered migrations with tests
- one Heartbeat connection per entity, `FindFirstChild` or `GetDescendants` every frame, tables and closures built per frame in a hot loop
- `--!native` on every script with no before and after measurement
- `debug.profilebegin` without a matching `profileend` on an early return, or labels built from strings every frame
- tests that poke internals, recompute expected values the way the code does, or only check that a module loads
- no tests on currency, trade, purchase or save code while onboarding funnels are covered
- tests kept for deleted features, or the same behaviour tested at three layers
- a lune pass reported as proof that networking or replication works
- files so long (thousands of lines) that no one can read them in one sitting
- comments or docs that disagree with the code (a "one hour" constant of 360 seconds, a doc calling shipped work "next"); file paths in headers; changelog comments ("previously", "was:")
- a toolchain file that pins only some of the tools the docs require; a stale sourcemap that turns types into `any`
- test datastore names, mock switches or test specs shipped in the production project file
