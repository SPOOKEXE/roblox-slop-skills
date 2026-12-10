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
- a ProximityPrompt or interaction trusted as fired: no server check of distance, hold time or state
- placement or build positions taken from the client instead of grid cells re-fit on the server
- a dev product that grants twice when its receipt is replayed, or a join that plays on when the data store is down
- paid random items or ads shown without the server-side PolicyService check
- an action only reachable with a mouse and keyboard, so gamepad-only or touch-only play gets stuck
- a competitive leaderboard scored by a stat (speed x time) with no skill input, or player choices with no visible consequence
- grade words (Fail, Perfect) computed from a stat instead of what the player did, so new players always see Fail
- bots shown with real users' names or headshots, or without a bot label
- a round timer sent as a deadline instead of computed from the shared clock, so late joiners see a stale timer
- free rewards as flat values that the core source outruns, left out of the economy curve test
- currency spent before checking the grant can land, with no mailbox for a grant that fails
- tutorial steps driven by the client or granting rewards, or a gated system that never says why or when it unlocks
- a random reward rolled at reveal instead of at purchase, so rejoining rerolls it
- client-claimed movement progress (distance, pickups, milestones) accepted without bounds against elapsed time and speed
- FOV restored from the live FieldOfView instead of composed from base and modifiers, so effects ratchet it
- a chore timer or tedious manual step that exists to sell automation
- a flat XP curve against level gates at 2, 3 and 5, so every gate lands in the first minutes
- quests or stats that count clicks instead of meaningful actions
- one currency named two ways across ui, quests and code
- a free loop that is incomplete without a pass
- solo instances that split friends into separate copies of the world
- a zone-only control that shows everywhere, or a zone rule enforced only by hiding the button
- pacing with no target: stages that last minutes in a game planned for hours
- currencies, rarities or systems the plan never named, invented while building content
- hard gates that block an under-geared player outright where a risk gradient would do
- a stat bonus written straight onto the final value instead of through the stat pipeline, so unequipping leaves drift
- one class or code path per item type where one item kind with capability fields would do
- late enemies that differ from early ones only in health and damage
- an uncapped percent stat (cooldown reduction, resistance, dodge) that stacked sources push to 100%
- an item with no source, a material with no use, or a buy price below the sell price somewhere in a craft chain
- a paid boost left out of the balance table, so the maxed paying player falls outside every band
- more systems than the loop can carry: a dozen half-built progression systems where three finished ones would play better
