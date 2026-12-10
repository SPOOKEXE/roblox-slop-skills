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
