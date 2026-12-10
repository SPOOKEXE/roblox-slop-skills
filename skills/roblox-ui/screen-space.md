# screen space

who owns which part of the screen, and how ui avoids piling up. read before placing any hud element, banner, toast, warning or tooltip, and when reviewing a screenshot for clutter.

the usual failure: every system draws its own panel where it likes. two banners overlap at the top, a warning panel sits in the middle of the road, a tooltip covers the prompt the player needs, and the same warning shows twice in two styles. each piece was fine alone; together the player cannot see the game.

## the screen map

every element belongs to a zone, and every zone has an owner and a slot count. write the map in the game notes (or the ui module) before building the hud, and check every new element against it.

| zone | holds | owner and limit |
|---|---|---|
| center keep-clear (the middle ~40% by ~40%) | the action. only the crosshair or reticle, hit markers, the instruction pointer, and world prompts on their targets | nothing else, ever, while playing |
| top center | what decides the win: objective, score, timer, zone name, boss bar | one bar plus one banner slot (the prompt arbiter's) |
| notification spot | toasts, warnings, rewards, system notices | the notification queue, a fixed number of slots |
| left edge | lists that grow: quests, timers, buffs, party | one list container with a max count, "+3 more" past it |
| right edge | docked panels the player reads while playing: shop list, inventory side bar, detail card | one docked panel at a time, the world stays visible beside it |
| bottom center | the player's own state: health, stamina, ability bar, hotbar | fixed layout, same spot every time |
| bottom left and right corners | Roblox's thumbstick and jump zones on touch | nothing interactive of ours |
| top bar row | Roblox's buttons | only TopbarSafeInsets items |
| top left and top right, under the top bar | Roblox's chat window and player list while they are open | ours only where theirs is turned off (`SetCoreGuiEnabled`), or checked with both open |
| full screen | menus and modals, through the menu stack | gameplay hud hidden while open |

- an element without a zone does not ship.
- a zone at its limit queues or collapses; it never overlaps.
- the center rule covers the zone around world prompts too: a screen panel that covers a ProximityPrompt hides the thing the player came to use.

## warnings and important notices

- one warning, one place. the same meaning shown as a banner and as a center panel is two warnings competing; pick one channel per message.
- the strongest warning that is not a decision: an edge vignette or tint, a sound, and one line in the notification spot or top banner. the world can say it too (a sign, a red road edge, darkness).
- a center panel only for a real decision the game waits on, and then it is a modal through the menu stack.
- detail on demand: the short warning is visible ("Deadly: turn back"); the full reason (recommended stats, gear) sits behind a tap, in a detail card at the edge, or on the zone sign in the world.

## tooltips and detail cards

- anchored to their source, offset so they never cover the source itself, the item being compared, or the main action.
- flipped to stay fully on screen. clamped inside the safe area.
- on touch and gamepad they are a fixed detail card at the edge, not a floating tooltip (`flows.md`, "grid selects, card acts").
- one tooltip at a time. opening one closes the last.

## the notification queue

one spot, one queue ([artifacts/notification-queue.luau](artifacts/notification-queue.luau)). systems push notices; the queue decides what shows.
- the spot is fixed (top center under the objective, or the upper right edge), out of the center and clear of the top banner.
- priorities: critical (shows at once, pushes out the oldest info card), important, info. info that waited too long is dropped; it no longer matters.
- the same key merges: "+50 coins" three times is one card "(x3)", and a repeated warning refreshes its timer instead of stacking.
- at most 3 cards visible (6 for a reward feed, `flows.md`). time on screen follows reading time: about 0.3 s per word, with a floor by priority (info 2.5 s, important 4 s, critical 5 s).
- while a menu or cinematic is open, info and important wait; critical still shows.
- one system owns each notice. two systems that both toast the same thing double it.

## overlap checks

- run [artifacts/ui-overlap-audit.luau](artifacts/ui-overlap-audit.luau) in a client playtest in the worst case: every queue full, a warning firing, chat and the player list open, a phone viewport, the player's text size at largest.
- it lists panels from different owners that overlap, panels inside the center keep-clear box, and panels off screen.
- then the screenshots: the same worst case over real gameplay in the real lighting, on phone, tablet, desktop and TV.

## picking a design from references

the reference study itself (two or three games, a reference sheet each) is in [design.md](design.md), "choosing a design". the patterns it usually turns up:
- action games: a thin frame at the edges, the center bare, status at bottom center, the minimap in a corner, the score and clock top center.
- shop and inventory while playing: a docked side panel with a list (icon, name, price aligned right), the detail card beside the list, the world still visible.
- strategy and management: dense docked windows with tabs, tables with icon columns and sortable headers, portraits as anchors, the map still showing on one side.
- casual and mobile-first: few, large buttons, big numbers, one panel at a time.

judge each pattern by the screen map: does it keep the center clear, give each zone one owner, and survive a phone?
