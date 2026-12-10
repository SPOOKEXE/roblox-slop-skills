# ui flows

the screens around the core loop: joining, being told what to do, buying and equipping, and getting rewards. effects for reveals and reward flights are in `roblox-vfx` (its ui-effects.md). code: [artifacts/loading-screen.luau](artifacts/loading-screen.luau), [artifacts/prompt-arbiter.luau](artifacts/prompt-arbiter.luau), [artifacts/wheel-spin.luau](artifacts/wheel-spin.luau).

## loading and join

- the loading screen lives in ReplicatedFirst and calls `ReplicatedFirst:RemoveDefaultLoadingScreen()` first.
- arm the watchdog before any yield: a hard cap of about 15s closes the screen whatever is still loading, and a teardown backstop destroys the gui even if the close animation errors.
- the bar eases exponentially toward about 0.92 and never fills while waiting. when loading is truly done it jumps to full in 0.25s, then the screen closes (an iris: the root's UIScale to 0). a bar that reaches 100% and then waits reads as frozen.
- preload in two waves: the first screen's content ids (hud icons, the first menu, the first sounds) in one `ContentProvider:PreloadAsync` call while the screen is up, everything else after it drops. one call per wave, not one call per descendant.
- "done" is latched (a local attribute or a module flag plus a `WhenDone(callback)` that runs at once if already done), so a listener that starts late still sees it.
- the client tells the server when its screen drops. the server sets a replicated attribute on the Player, and other players see a "still loading" state on that player (nameplate, race bar, team list) until it flips.
- post-join popups (daily reward, offers, update notes, tutorial) wait for the load-complete signal, then go through the prompt arbiter or the menu stack one at a time, most important first. after the first, the rest wait as badge dots on their menu buttons. a pile of popups over a loading screen is closed unread.
- the rewards screen opens on join only when something is claimable. otherwise it stays a menu button.

## the instruction look

every place the game tells the player what to do (tutorial caption, banner, guide arrow, the cut-out ring around a highlighted control) shares one look: e.g. a near-black panel, white text and one instruction accent. it lives in its own theme token group (`Instruct`) and is never reused by shop or reward screens, so the player learns that this look means "do this".

## prompt arbitration

one coordinator owns the shared banner and the guide beam or pointer ([artifacts/prompt-arbiter.luau](artifacts/prompt-arbiter.luau)). prompts never draw them.
- each prompt only says whether it wants to show (a claim with its text and target). the arbiter picks.
- priority order is one list in one place, not numbers scattered across controllers.
- a quiet gap of a few seconds (about 3s) before a different prompt takes over, so banners never flicker from one to the next.
- a blocked prompt is asked again, not queued. if the player did the thing while it waited, it never shows.
- claims expire unless renewed (every 1 to 2s), so a controller that errors releases the banner instead of holding it forever.
- the banner hides while a menu or cinematic is open (the menu stack's blocked signal) and returns with its entrance pop when they close.
- targets: a world beam only for world targets (a counter, a door, a pad). on-screen buttons get a pointer and the cut-out ring, never a beam into the screen.

discovery nudges, for systems the tutorial never shows:
- fire once, when the feature first becomes usable (enough currency, level reached, first item that can be upgraded), saved so it never repeats.
- borrow the banner and pointer through the arbiter for a bounded time (about 8 to 15s), then give it back.
- one-time navigation hints ("open your bag here") disappear on first use of that control, not on a timer.

"you can afford the next X" nudge: the server works out the best item the wallet now reaches and pushes it to the client, re-sent only when that answer changes, and only after onboarding is finished. the client never polls for it.

## shop and inventory

- grid selects, card acts. tapping a tile only selects it. one detail card shows the selection with one button whose label is the state: Buy, Equip, Equipped, or the lock reason ("Reach zone 3"). a mis-tap costs a glance, never a purchase.
- locked items can be selected and inspected. hiding what the player is working toward removes the goal.
- selection follows hover on desktop and tap on touch. with nothing selected, the card shows the equipped item.
- the shop swatch or preview is read from the real asset template, and equipping clones that same template. the preview cannot drift from what is sold.
- reward previews ("+120 per second") call the server's own payout function with every boost included, global ones too, so preview and payout always match.
- a shop can be a proximity prompt at a counter in the world instead of a blocking modal. walking away is leaving, and the world stays live around it.
- a bought cosmetic is worn at once. buying and then hunting for the equip button is a second purchase flow.
- inventory conveniences, all in the first version: equip best, merge or fuse all, unequip all, favourite (protected from sell and merge), and a trash mode for selling many at once.
- a gear card compares against the equipped item in the same slot: each stat as a signed difference with an arrow as well as a color, a missed requirement in the danger color with current and needed ("Strength 12 / 20"), and roll quality as a percent of the best roll.
- an upgrade or skill card shows the current value beside the next level's ("120 to 135 damage"), read from the same config the server uses.
- a hotbar slot is bound to an item id, not to one stack: it shows the bag's total and keeps working when a stack runs out.
- "new" badges on collection and inventory entries, with a gradient sweep. viewing them clears them with one server call, not one per item.
- prices, odds and wheel text come from config, never from strings typed into the ui. Robux prices come from Roblox (`roblox-platform` purchases.md), never from config or the ui.
- one rarity color resolver (`Theme.RarityOf`) used by every surface: reel, card, billboard, podium, odds panel. two surfaces with their own color tables drift.
- the shop updates on events (wallet changed, stock changed), not a polling loop, and does nothing while closed.

## paid items

- paid items are a tab beside the normal Buy and Sell tabs, using the same grid and card, not a separate store screen.
- a pass whose id is not set yet shows "soon", never a broken buy button.
- a claimed one-time product hides itself. owned state flips live the moment a purchase lands, with no rejoin.
- consumables are offered with x1, x5 and x10 buttons or a quantity picker. players buying one unit ten times in a row are a missing button.
- place offers where the need is: intermission, the pre-run shop, 3D displays in the lobby, the moment the player hits a limit (bag full, slot cap). one offer at a time through the menu stack, so purchase modals never stack.
- roblox's purchase prompt is core ui: it cannot be styled and it draws over everything. while it is open the buy button shows pending and opens no second prompt. a cancel returns to idle with no error toast. the purchase is celebrated when the server's grant arrives, not when the prompt closes (`roblox-platform` purchases.md).
- in-world buy buttons sit along the paths players already walk.
- a daily rotating offer shows exactly what is inside before buying, then "sold out" until the next rotation.
- wording stays calm for a young audience: "View", not "GET IT NOW". no fake timers or guilt copy (`roblox-platform` compliance.md).
- season pass: a claim button plus a badge on its menu button when a tier is ready, rewards shown as 3D models in viewports, and the premium track visible to free players with its rewards locked.

## reveals

- reveals are skippable with a tap. a skip jumps to the final state and still announces the result once.
- multi-beat sequences (reveals, toast queues, cinematics) check a generation token between beats. closing or restarting bumps the token, and the old sequence stops at its next beat. never an inline `task.wait` chain with no way out.
- batch reveal layout comes from the count: slots centred and handed out centre-outward, so one reveal sits in the middle and ten form even rows.
- rarity adds stages, not just size: rarer results get more reveal stages (1 for common, up to 5 for the rarest), each adding layers. the card pops in (Back Out, 0.26s), holds, then drops toward the inventory button. effect numbers in `roblox-vfx` ui-effects.md.
- chance-based drops show an effect only on a hit. never advertise a miss.

## wheel spin

[artifacts/wheel-spin.luau](artifacts/wheel-spin.luau). the result comes from the server and is stored before the wheel moves. the spin only shows it.
1. wind back 14 deg over 0.28s (Quad Out).
2. throw 7 turns over 4.2s (Quint Out), stopping 2.5 deg short of the result.
3. settle the last 2.5 deg over 0.45s (Sine Out).

- the result is announced exactly once: on stop, or on an early close or skip.
- the wedge's stop angle is measured from the same marker or function that places its icon, so the pointer always lands on the icon shown.
- the prize: clone the icon at its wedge and lift it to the centre (Back Out, 0.45s), a ring stroke expands to 2.4x and fades over 0.7s, the prize holds 1.0s, then flies to its counter or slot.
- with reduced motion on, the wheel snaps to the result.

## reward feeds

- rewards within 4s of each other merge into the active card. duplicates collapse to "(x3)" with a 1.28x scale pulse.
- at most 6 cards on screen, 4 per row, each living 6s.
- one place fires each notice ([screen-space.md](screen-space.md), the notification queue).
- the card's icon falls back to the item definition's icon when the event carries none.
- the same events fill a "recently received" list in the inventory (the last 50 grants, each with its reason), so a reward whose card the player missed can still be found.
- countdowns (event timers, restocks) tick locally from a replicated server end time and are corrected on every sync, never by a remote per second.
