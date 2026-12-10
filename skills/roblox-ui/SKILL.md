---
name: roblox-ui
description: Design and build Roblox game UI and UX that fits the theme, reads at a glance and works on every device. Use when making or reviewing any HUD, menu, shop, inventory, prompt, world-space label or other Roblox UI, from figma or html mockup to Luau code.
---

# roblox-ui

the one home for game ui and ux: design principles for games and the roblox build. ui is part of the game's look and feel, not a layer slapped on top. it fits the theme, reads at a glance mid-action, and is fun to use.

ui code follows `roblox-scripting`. engine facts are in `roblox-engine`. ui particles and interaction juice effects (hover glints, click bursts, reward confetti) are in `roblox-vfx` (its ui-effects.md). input bindings and guidance marker logic are in `roblox-gameplay`. scoring is in `roblox-critic`.

## side files

read the one that matches the job:
- [design.md](design.md): hierarchy, grid and spacing, type, color, motion, states, hud data display, tokens, prototyping and critique. read before designing or reviewing any screen.
- [layout.md](layout.md): UDim2, anchors, list, flex and grid layouts, per-device scale, safe areas, StyleSheets, appearance objects, world-space ui. read before building a layout in studio.
- [accessibility.md](accessibility.md): player text size, transparency and reduced motion settings, contrast, touch, gamepad navigation, input prompts, localization. read before calling any screen done.
- [handoff.md](handoff.md): what a mockup must specify, figma structure, the design-to-roblox property map, asset export. read when porting a mockup.
- [pitfalls.md](pitfalls.md): known roblox ui bugs with fixes, plus StarterGui, PlayerGui and SetCore. read when ui breaks on one device, or when reviewing ui code.
- [screen-space.md](screen-space.md): the screen map (zones, owners, slot limits, the center keep-clear box), warnings, tooltips, the notification queue, overlap checks, and picking a hud design from references. read before placing any hud element, banner, toast, warning or tooltip, and when reviewing a screenshot for clutter.
- [flows.md](flows.md): loading and join, the instruction look, prompt arbitration, shop and inventory, paid items and season pass, reveals, wheel spins and reward feeds. read before building any of those flows.
- [store-page.md](store-page.md): game icon, thumbnails, logo, and pass and product icons and names. read before making or reviewing store art.

## theme first

the ui style comes from the **style brief**. a zombie apocalypse game gets stencil and hand-written fonts, taped paper, worn metal, radio static on transitions. a cute simulator gets round chunky shapes, bright colors and bouncy motion. a sci-fi game gets thin lines, glow and scan lines.

if the ui could be dropped into any other game unchanged, it is too generic. pick one signature element (a frame, a font, a transition) and keep everything else quiet and consistent.

## mockup first

0. a reference image, game or named asset from the user is expanded into a **reference sheet** before any work (`roblox-plan` references.md): frame shapes, type, color tokens, button style, motion.
1. grey box the flow first: shapes, real copy, every state. no color until a fresh player finds the main action.
2. design the styled screens in figma (through a figma mcp when available) or as html/css rendered to screenshots, at a desktop frame and a phone frame. iterating there is much faster than in studio.
3. the mockup goes through `roblox-verify` and `roblox-critic` (theme, states, hierarchy) before any roblox ui is built.
4. port it with [handoff.md](handoff.md): tokens into the theme module, shared components first, then screens composed from them.
5. the approved mockup is the reference image for the side-by-side check of the finished roblox ui.

## layout and hierarchy

- one job per screen and one focal point that does it: the biggest, brightest or most central thing.
- depth layers, each its own ScreenGui with a DisplayOrder from the theme: hud (always there, minimal), world-space ui (nameplates, prompts, markers), menus (full attention), modals, toasts.
- hud zones: win-condition info (score, timer, objective) top center, peripheral status (health, ammo, currency, minimap) at the edges in the same spot every time, and the center kept clear for the action. every element has a zone on the screen map, each zone one owner and a slot limit; a full zone queues or collapses, never overlaps ([screen-space.md](screen-space.md)).
- notices go through one notification spot and queue: merged by key, ranked by priority, never in the center. one meaning is shown once, in one place.
- the hud shows only what the player needs now. health when full, ammo when not armed and shop currency outside the shop fade out and come back when they matter.
- in-world (diegetic) ui where the theme suits it: ammo on the gun, health on the character, screens inside the map. strong for horror and immersive games.
- rhythm: a 4 px spacing scale (4, 8, 12, 16, 24, 32, 48, 64), gaps between groups at least twice the gaps inside them, and a few component sizes repeated everywhere.
- clusters of mixed size: one featured item among smaller ones, never a page of equal cards.
- touch: the thumbstick (bottom left) and jump button (bottom right) zones belong to roblox. main actions sit near the jump button in thumb reach, nothing important under the top bar.

## states

a main screen arrives with all its states designed: default, hover, selected (gamepad), pressed, disabled with its reason, empty, loading, error, first-time, success and "not enough currency". plus its toasts, confirmations and tooltips. blank states are unfinished work.

### context-scoped ui

controls and panels that belong to a place or a moment (start wave at home, sell at the shop, vote during intermission) show only there. they watch the zone or phase (`roblox-gameplay` zones and context), and the server refuses the action anywhere else. a button that shows everywhere and fails outside its place reads as a bug.

## typography and copy

- one font family for the theme, at most a second for display text and numbers. set through FontFace so weight and style are controlled.
- a fixed type scale in the theme (about 1.33 ratio: 12, 14, 18, 24, 32, 42 at the 1920x1080 reference), used everywhere. body at least 14 px on a phone, around 24 px on a TV.
- fixed TextSize tokens under a root UIScale for body text, so the player's text size setting still works. TextScaled only for short display text that must fit a box, always with a UITextSizeConstraint.
- counters, timers and prices use a font with even-width digits, so changing numbers do not jitter.
- text over the game world gets a UIStroke, a backing panel or a shadowed panel so it reads over bright and dark scenes.
- copy is short and says what happens. a button says "Buy 50 Coins", not "OK". the same action keeps its name everywhere (button "Equip", toast "Equipped"). big numbers follow one format game-wide (999, 1.2K, 3.4M).

## feel and motion

- every press answers within 0.1s: a UIScale pop (0.94 in about 0.08s), a color shift and a sound.
- screens open with Out easing in 0.2 to 0.3s and close with In easing a little faster (0.15 to 0.2s), never popping in. list items stagger 0.02 to 0.05s, capped so the last lands within about 0.3s.
- motion answers events: a press, a reward, a change of state. no idle loops on ui. one pulse on the next thing to press, or on one featured item a wiggle with rest (1.5s wiggle, 2s still), off with reduced motion.
- rewards are celebrated in proportion: counting-up numbers (0.4 to 0.8s), a sound sting, particles from `roblox-vfx`.
- one accent color only for interactable and important things. everything else stays calm.
- errors say why and what to do, using the server's reason strings ("Need 120 more coins").
- every tween reads its time and easing from the theme, which drops motion when the player turns on reduced motion.

## cross-platform

- pick a scale strategy per screen (scale + aspect lock, offset + root UIScale, or layout-driven). never offset only with no UIScale. details in [layout.md](layout.md).
- ScreenGui.ScreenInsets = CoreUISafeInsets for anything interactive or important. None only for non-interactive backgrounds.
- GuiService.ViewportDisplaySize (Small, Medium, Large) picks the layout. UserInputService.PreferredInput picks prompts and control layouts. both change mid-session.
- phone pages are designed at phone size, not patched from the desktop layout by walking descendants. draft state lives outside the view, so rebuilding the layout on a size or input change keeps what the player typed or picked.
- TV: ui around 1.25 to 1.5x bigger, important things about 5% in from every edge, fewer things per screen with more drill-down pages.
- touch targets at least 44x44 px at phone scale, with an 8 px gap between them.
- full gamepad navigation: selection starts on the main action, stays inside the open menu, B closes it, and the selection highlight is themed. see [accessibility.md](accessibility.md).
- input prompts change with the active input ("E" on keyboard, the platform glyph on gamepad, a button on touch).
- color is never the only signal (rarity also gets an icon or shape). text size, background transparency and reduced motion settings are honored.

## menus and modals

- open and close every menu through one menu stack ([artifacts/menu-stack.luau](artifacts/menu-stack.luau)). it gives each a DisplayOrder above the last, and puts a scrim (a full-screen Active backing) behind modals so clicks never reach what is behind them.
- while any menu is open, gameplay buttons and core touch controls are hidden. the stack owns this, so closing one of two open menus keeps them hidden.
- hiding a control releases any action it was holding (e.g. block), so nothing stays stuck on.
- a menu opening can blur the world (Lighting BlurEffect) and widen FOV a little, as the menu factor of the composed FOV (`roblox-gameplay` camera.md), never by reading back and restoring the live FieldOfView.
- destructive actions (sell, delete, reset) get a confirm or a hold-to-confirm (0.6 to 1s), and never sit where the main action usually is.

## code

- GuiButton.Activated for clicks, so mouse, touch and gamepad all work. Interactable = false to disable a button.
- layout objects and the theme module over hand-placed positions and hand-picked colors.
- state lives apart from the view: a ui module reads game state and renders it, it never owns gameplay data. every number on screen comes from server state (prices, currency, inventory).
- one theme module (colors, fonts, type scale, spacing, radius, stroke, motion, display orders, sounds) that every screen reads from, plus shared components (button, panel, modal, list item, tooltip, toast, progress bar). a new screen is mostly composed from existing components, and a theme change restyles the whole game in one place. a Color3, font or DisplayOrder literal outside the theme fails review: literal DisplayOrders turn into a layering arms race.
- one screen per module, composed from shared components. a screen module past about 500 lines is split, and no single ui module requires every screen and inits them all.
- one ui framework per project (plain instances with a small component helper, or Fusion / React-luau / Vide), picked at planning and kept. one building style too (built in code, or authored templates cloned by code), and one styling path: the Luau theme module, or StyleSheets generated from it.
- a new tween on an element cancels or replaces the old one, so spam clicking never leaves ui half open.
- ui logic (filters, sorting, can-afford checks, selection order) is tested through its public functions.
- edits that wait on the server are optimistic: show the change at once, track it by request id, and reconcile with the server's save revision so a stale snapshot never undoes a confirmed edit. one prediction mechanism per project.
- listeners skip updates whose changed keys they do not use. hidden pages freeze their data version and catch up when shown.
- a data change creates zero new gui instances. reuse and update existing ones, and measure it.

## done

done = screenshots in the Device Emulator on phone, tablet, desktop and console, of every screen in every state, taken over real gameplay in the real lighting, plus:
- a pass using only a gamepad and one using only touch
- one pass at the largest player text size and one with reduced motion on
- a grayscale screenshot where every state is still distinguishable
- the worst case on one screen (every queue full, a warning firing, chat and player list open, phone viewport, largest text): the overlap audit's summary line clean, and its screenshot

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/theme.luau](artifacts/theme.luau): the token module every screen reads from, with reduced-motion-aware tween info
- [artifacts/theme-styles.luau](artifacts/theme-styles.luau): mirrors the theme into engine StyleSheet tokens and base rules, for studio's style editor and per-device style queries
- [artifacts/responsive.luau](artifacts/responsive.luau): root UIScale per screen, display size, input type, portrait, and the player's background transparency setting
- [artifacts/menu-stack.luau](artifacts/menu-stack.luau): menu and modal stack with display orders, scrim, gamepad selection trapping, back button and hidden gameplay controls
- [artifacts/button.luau](artifacts/button.luau): themed button with every state, press pop, sound and tween cancelling
- [artifacts/core-gui.luau](artifacts/core-gui.luau): SetCore and GetCore with bounded retries, core gui toggles and notifications
- [artifacts/prediction.luau](artifacts/prediction.luau): optimistic edits with request ids, save revision, expiry and reset
- [artifacts/loading-screen.luau](artifacts/loading-screen.luau): loading screen with a watchdog armed before any yield, an easing bar, two-wave preload, iris close and a latched done signal
- [artifacts/prompt-arbiter.luau](artifacts/prompt-arbiter.luau): one owner for the instruction banner and pointer, with a priority list, quiet gap, expiring claims and menu blocking
- [artifacts/notification-queue.luau](artifacts/notification-queue.luau): the one notification spot: merge by key with counts, priority order, stale info dropped, critical pre-empts, waits while a menu is open
- [artifacts/ui-overlap-audit.luau](artifacts/ui-overlap-audit.luau): execute_luau client snippet: overlapping panels, panels in the center keep-clear box, panels off screen, as one summary line
- [artifacts/wheel-spin.luau](artifacts/wheel-spin.luau): three-beat wheel spin of a stored result, skippable, announced exactly once
