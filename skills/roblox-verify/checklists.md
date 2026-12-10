# checklists

read the sections that match the piece (the table in SKILL.md step 1 names them). each row that applies becomes one row of the evidence table: passed with its proof, or failed with what was seen.

## optimistic ui and remotes

for any change the client shows before the server confirms.
- inject a 0.6s server delay: the change shows at once and stays after acceptance.
- inject a refusal: the ui rolls back to the saved value.
- two rapid edits: the newest wins, the older reply cannot overwrite it.
- a lost reply expires at its deadline.
- an ack followed by a stale snapshot does not undo the change.
- a no-op write does not bump the revision.
- a reset invalidates old request ids.

## ui performance

- measure ms and new gui instances over about 1s after a data update. compare baseline to final, and say so when the two measured different operations.

## phone and menus

run in the Device Emulator, and say it is the emulator, not a physical device.
- small phone landscape and portrait, a notched phone (safe area), a tablet, then back to desktop.
- on each device, check every element's AnchorPoint, Position and Size together: it stays pinned to its edge, keeps its shape, stays inside the safe area, and does not shrink below a tappable size or grow into a wall.
- scroll to the bottom of every page.
- lists with empty data, zero quantity, duplicates and invalid rows.
- switch between touch and desktop mid-flow: drafts survive and menus stay open.
- respawn with a menu open and a draft typed: the menu, the draft and the hud state survive.
- put a temporary button behind each modal: 0 clicks reach it while covered, 1 when uncovered.
- opening a menu hides gameplay and touch controls. closing the last menu restores them, closing one of two keeps them hidden.
- hold a control, then open a menu: the held action is released.
- the close button works through the full-screen backing frame.
- one pass with the player's text size at Largest, one with reduced motion on, one muted (nothing important is carried by sound alone), and one grayscale screenshot (state never shown by color alone).

the full ui done list is in `roblox-ui`.

## streaming and frame rate

- with StreamingEnabled, play on a low-memory emulator device and walk away and back: ui, camera targets, tagged components and npc paths survive stream out and in.
- code that uses frame time runs at 30 and 240 fps (frame rate cap in Studio settings) with the same speeds, cooldowns and distances.

## backend

what a Studio playtest proves, per service, is the "what runs in studio" table in `roblox-platform`. the short version:
- `TeleportAsync` runs in Studio's Test and Team Test modes: the destination place opens as a new test server. test success, failure and retry there.
- real purchases and receipts across servers, analytics events, live secrets, MessagingService fan-out and policy for real accounts need a published test place with two accounts. the evidence says which of the two it used.
- data tests run on a mock store or a test experience, never on live data.

## combat

- scripted input sequences against test dummies, logging positions, health, state and server-accepted actions every frame.
- a scenario matrix: each combo, dodge through a charge, parry, poise stagger, and "a group of enemies cannot flinch-lock the player".
- pose captures of every limb and the weapon tip from front, side and top.

the full combat done list is in `roblox-gameplay` combat.md.

## generated builds

after any procedural, scatter or swarm-built pass, run [artifacts/world-audit.luau](artifacts/world-audit.luau) in edit mode and paste its summary line:
- nothing floating: props, roots, posts and rocks meet the ground.
- paths clear: no props, roots, lamps or low canopy in the clearance box over roads and trails.
- no terrain poking through road parts.
- spawns clear, including vehicle spawns sized for the vehicle.
- no coplanar overlaps (z-fighting).

then walk and drive the main routes at player eye height in the shot list.
