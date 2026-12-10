# gameplay rubric

| metric | what it checks |
|---|---|
| core loop | the main thing the player does is fun on its own, repeated |
| responsiveness | input to visible reaction is instant |
| clarity | the player knows their goal, their state and why they failed |
| progression | rewards and pacing keep the player coming back |
| fairness | deaths and losses feel earned, not random or laggy |
| exploit resistance | every reward source holds up against spam, dupes and bad data |

## common mistakes

- no clear goal for a new player
- rewards a player can farm or dupe
- uniform enemy waves and drops with no variety
- content built before the core loop is fun
- no path for rejoining or reconnecting players
- a damage path that skips the shared hit resolver, so dodge, guard and poise do nothing against it
- server hitboxes built from a lagging copy of a client-moved character
- npc physics left owned by a nearby client, which overwrites server impulses
- client and server timing windows on separate clocks with no authoritative resync
- telegraphs drawn from different geometry than the hit test
- no attack limit, so a crowd attacks at once
