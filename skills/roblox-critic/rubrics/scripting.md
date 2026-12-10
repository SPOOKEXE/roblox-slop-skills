# scripting rubric

| metric | what it checks |
|---|---|
| correctness | does what was asked, verified by tests and a playtest |
| security | server authoritative, remotes validated and rate limited |
| robustness | race conditions, respawns, streaming, datastore failures handled |
| readability | a dev can follow it in one read, naming is clear |
| structure | deep modules, clean cut points, reuse, config where useful |
| tests | public-function tests with known literals, compound tests, race tests |
| observability | logs on major branches, profiling hooks on expensive paths |

## common mistakes

- code never run in a playtest, or output never read
- trusting the client (prices, damage, positions, ownership)
- remotes with no type checks, range checks or rate limits
- connections never disconnected, so they leak
- LocalScripts that break on respawn (holding the old character or Animator)
- client code that assumes streamed instances exist
- raw datastore calls with no session locking, or SetAsync for read-modify-write
- tests that poke internals or recompute expected values the way the code does
- no replay protection on commands, and one warning per bad payload instead of per window
- per-player tables keyed by name and never cleared on leave
- replication that re-encodes every data table each second to find changes, or a full resync on every respawn
- wait loops that warn every few frames after a timeout, or `tick()` for timing
- systems requiring each other directly instead of receiving siblings in Init
- files so long (thousands of lines) that no one can read them in one sitting
- comments or docs that disagree with the code (a "one hour" constant of 360 seconds, a doc calling shipped work "next")
- a toolchain file that pins only some of the tools the docs require
- test datastore names or mock switches hard-coded into production code
