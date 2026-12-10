---
name: roblox-ui
description: Roblox game UI and UX. Use when designing, building, porting from a figma or html mockup, or reviewing any HUD, menu, shop, inventory, prompt, notification, loading screen or world-space label, when UI overlaps, clutters, or breaks on phone, gamepad or TV, or when making the game icon, thumbnails or pass icons.
---

# roblox-ui

the one home for game ui and ux: design principles for games and the roblox build. ui is part of the game's look and feel. it fits the theme, reads at a glance mid-action, holds its shape on every device, and is fun to use.

ui code follows `roblox-scripting`. engine facts are in `roblox-engine`. ui particles and interaction juice effects (hover glints, click bursts, reward confetti) are in `roblox-vfx` (its ui-effects.md). input bindings and guidance marker logic are in `roblox-gameplay`. scoring is in `roblox-critic`.

## side files

this file is the bar every piece of ui meets. the side files hold the numbers and the how:
- [design.md](design.md): hierarchy, grid and spacing, type, color, motion, states, hud data display, tokens, prototyping and critique. read before designing or reviewing any screen.
- [screen-space.md](screen-space.md): the **screen map** (zones, owners, slot limits, the center keep-clear box), warnings, tooltips, the notification queue, overlap checks, hud patterns from references. read before placing any hud element, banner, toast, warning or tooltip, and when a screenshot looks cluttered.
- [layout.md](layout.md): UDim2, anchors, scale strategies, per-device layout, safe areas, list, flex and grid layouts, StyleSheets, appearance objects, world-space ui (billboards, custom prompts, edge arrows, viewport previews). read before building any layout in studio.
- [accessibility.md](accessibility.md): player text size, transparency and reduced motion settings, contrast, touch, gamepad navigation, input prompts, localization. read before building a screen's input and text, and before calling it done.
- [flows.md](flows.md): loading and join, the instruction look, prompt arbitration, shop and inventory, paid items and season pass, reveals, wheel spins, reward feeds. read before building any of those flows, a tutorial prompt or a join popup.
- [handoff.md](handoff.md): what a mockup must specify, figma structure, generated mockups, the design-to-roblox property map, asset export, port order. read when making a mockup that will be ported, and when porting one.
- [pitfalls.md](pitfalls.md): known roblox ui bugs with fixes, plus StarterGui, PlayerGui and SetCore. read when ui breaks on one device, after a respawn or under input, when hiding or replacing roblox's own ui, and in every ui code review.
- [store-page.md](store-page.md): game icon, thumbnails, logo, and pass and product icons and names. read before making or reviewing store art.

## order of work

a new screen or flow takes every step. one element added to an existing screen starts at step 2 and skips 3 and 4: it takes a zone, uses existing components and tokens, and still meets "done".

1. a reference image, game or named asset from the user is expanded into a **reference sheet** (`roblox-plan` references.md): frame shapes, type, color tokens, button style, motion. done when the sheet is written.
2. write the screen's one job in a sentence, and give every element a zone on the **screen map** ([screen-space.md](screen-space.md)). done when each element has a zone and an owner, and nothing but the action sits in the center keep-clear box.
3. grey box the flow at the phone frame, then the desktop frame: shapes, real copy, every state on the states list below. color waits. done when a fresh viewer (the user, or a fresh agent given only the screenshot) names the screen's job and its main action within five seconds, and that action takes 3 presses or fewer.
4. style the screens in figma (through a figma mcp when available) or as html/css rendered to screenshots, at both frames. iterating there is much faster than in studio. done when the mockup has passed `roblox-verify` and `roblox-critic` (theme, states, hierarchy).
5. port it with [handoff.md](handoff.md): tokens into the theme module, shared components, then screens composed from them. done when every screen and state in the mockup exists in roblox.
6. check the roblox ui side by side with the approved mockup, same resolution and state, then meet "done" below.

## theme first

the ui style comes from the **style brief**. a zombie apocalypse game gets stencil and hand-written fonts, taped paper, worn metal, radio static on transitions. a cute simulator gets round chunky shapes, bright colors and bouncy motion. a sci-fi game gets thin lines, glow and scan lines.

if the ui could be dropped into any other game unchanged, it is too generic. pick one signature element (a frame, a font, a transition) and keep everything else quiet and consistent. the generic tells: grey rounded panels with the default font, a gradient on every surface, emoji as icons, several accent colors.

## the screen

- one job per screen and one focal point that does it: the biggest, brightest or most central thing. one primary button per view.
- depth layers, each its own ScreenGui with a DisplayOrder from the theme: hud (always there, minimal), world-space ui (nameplates, prompts, markers), menus (full attention), modals, toasts.
- every hud element sits in its zone of the screen map: what decides the win top center, peripheral status at the edges in the same spot every time, the center clear for the action. each zone has one owner and a slot limit; a full zone queues or collapses. notices from every system go through the one notification queue, so one meaning shows once, in one place ([screen-space.md](screen-space.md)).
- the hud shows only what the player needs now. health when full, ammo when not armed and shop currency outside the shop fade out and come back when they matter.
- in-world (diegetic) ui where the theme suits it: ammo on the gun, health on the character, screens inside the map. strong for horror and immersive games.
- rhythm: spacing from the theme's 4 px scale, gaps between groups at least twice the gaps inside them, and a few component sizes repeated everywhere.
- clusters of mixed size: one featured item among smaller ones, in place of a page of equal cards.

## states

a main screen arrives with all its states designed: default, hover, selected (gamepad), pressed, disabled with its reason, empty, loading, error, first-time, success and "not enough currency". plus its toasts, confirmations and tooltips. a blank state is unfinished work. per-element states, response times and feedback: [design.md](design.md).

### context-scoped ui

controls and panels that belong to a place or a moment (start wave at home, sell at the shop, vote during intermission) show only there. they watch the zone or phase (`roblox-gameplay` zones and context), and the server refuses the action anywhere else. a button that shows everywhere and fails outside its place reads as a bug.

## type and copy

- fonts and sizes come from the theme: one family (a second at most for display text and numbers) set through FontFace, sizes from one type scale. body at least 14 px on a phone and about 24 px on a TV.
- body text is a fixed TextSize token under a root UIScale, so the player's text size setting works. TextScaled is for short display text that must fit a box, always with a UITextSizeConstraint ([accessibility.md](accessibility.md)).
- counters, timers and prices use even-width digits. text over the game world gets a UIStroke or a backing panel.
- copy is short and says what happens: "Buy 50 Coins", not "OK". one name per action, one number format game-wide ([design.md](design.md)).

## feel and motion

- every press answers within 0.1s: a UIScale pop (0.94 in about 0.08s), a color shift and a sound.
- motion answers events: a press, a reward, a change of state. screens ease in and out (opens 0.2 to 0.3s, closes a little faster). idle ui is still; the one exception is a single pulse or wiggle on the next thing to press.
- rewards are celebrated in proportion to their size: a counting-up number, a sound sting, particles from `roblox-vfx`.
- one accent color, only on interactable and important things. everything else stays calm.
- durations, easing, stagger and direction: [design.md](design.md). every tween reads its time and easing from the theme, which drops motion when the player turns on reduced motion.

## every device

- pick one scale strategy per panel (scale + aspect lock, offset + root UIScale, or layout-driven). offset-only sizing with no UIScale above it fits one screen ([layout.md](layout.md)).
- ScreenGui.ScreenInsets = CoreUISafeInsets for anything interactive or important. None is for non-interactive backgrounds and scrims.
- GuiService.ViewportDisplaySize (Small, Medium, Large) picks the layout. UserInputService.PreferredInput picks prompts and control layouts. both change mid-session, so layouts rebuild on change and draft state lives outside the view.
- phone pages are designed at phone size. TV: ui 1.25 to 1.5x bigger, important things about 5% in from every edge, fewer things per screen with more drill-down pages.
- touch: targets at least 44x44 px at phone scale with 8 px between them. the thumbstick (bottom left) and jump button (bottom right) zones belong to roblox; main actions sit near the jump button in thumb reach.
- gamepad: every screen works with a gamepad alone. selection starts on the main action, stays inside the open menu, B closes it. input prompts show the active input's glyph.
- color is never the only signal, and the player's text size, background transparency and reduced motion settings are honored ([accessibility.md](accessibility.md)).

## menus and modals

- open and close every menu through one menu stack ([artifacts/menu-stack.luau](artifacts/menu-stack.luau)). it gives each a DisplayOrder above the last, and puts a scrim (a full-screen input-sinking backing) behind modals so clicks stop there.
- every menu closes three ways: a close button, B on a gamepad, and a tap on the scrim (`CloseOnScrim`, off for menus with a draft to lose). Esc opens roblox's own menu and is not ours to bind.
- while any menu is open, gameplay buttons and core touch controls are hidden. the stack owns this, so closing one of two open menus keeps them hidden.
- hiding a control releases any action it was holding (e.g. block), so nothing stays stuck on.
- a menu opening can blur the world (Lighting BlurEffect) and widen FOV a little, as the menu factor of the composed FOV (`roblox-gameplay` camera.md). the live FieldOfView is composed from factors, never read back and restored.
- destructive actions (sell, delete, reset) get a confirm or a hold-to-confirm (0.6 to 1s), placed away from where the main action usually sits.

## code

- GuiButton.Activated for clicks, so mouse, touch and gamepad all work. Interactable = false to disable a button.
- layout objects and the theme module over hand-placed positions and hand-picked colors.
- state lives apart from the view: a ui module reads game state and renders it, it never owns gameplay data. every number on screen comes from server state (prices, currency, inventory).
- one theme module (colors, fonts, type scale, spacing, radius, stroke, motion, display orders, sounds) that every screen reads from, plus shared components (button, panel, modal, list item, tooltip, toast, progress bar). a new screen is mostly composed from existing components, and a theme change restyles the whole game in one place. a Color3, font or DisplayOrder literal outside the theme fails review: literal DisplayOrders turn into a layering arms race.
- one screen per module, composed from shared components. a screen module past about 500 lines is split, and each screen is required by what opens it, not by one module that requires and inits them all.
- one ui framework per project (plain instances with a small component helper, or Fusion / React-luau / Vide), picked at planning and kept. one building style too (built in code, or authored templates cloned by code), and one styling path: the Luau theme module, or StyleSheets generated from it.
- a new tween on an element cancels or replaces the old one, so spam clicking never leaves ui half open.
- a hidden screen is `Visible = false` or `ScreenGui.Enabled = false` once its fade ends. ui faded to transparency 1 still takes input.
- listeners skip updates whose changed keys they do not use. a closed screen does no work: hidden pages freeze their data version and catch up when shown.
- ui logic (filters, sorting, can-afford checks, selection order) is tested through its public functions.
- edits that wait on the server are optimistic: show the change at once, track it by request id, and reconcile with the server's save revision so a stale snapshot never undoes a confirmed edit ([artifacts/prediction.luau](artifacts/prediction.luau)). one prediction mechanism per project.
- a data change creates zero new gui instances. reuse and update existing ones, and measure it.

## done

done = this evidence, collected per `roblox-verify`:
- screenshots in the Device Emulator on a small phone, a tablet, desktop and a TV, of every screen in every state on the states list, taken over real gameplay in the real lighting.
- each screen side by side with its approved mockup at the same resolution and state, every difference fixed or the mockup updated.
- a pass with only a gamepad and one with only touch: every action reachable, selection stays inside the open menu, B closes it.
- one pass at the largest player text size (nothing clips or overlaps), one with reduced motion on (no slides, everything still readable), one muted (nothing important missed), and a grayscale screenshot where every state is still distinguishable.
- the worst case on one screen (every queue full, a warning firing, chat and player list open, phone viewport, largest text): the overlap audit's summary line clean, and its screenshot.
- a respawn, and a switch of input and viewport size mid-flow: open menus, drafts and hud state survive.
- a data update measured at zero new gui instances.
- a search of the ui code that finds no Color3, font or DisplayOrder literal outside the theme.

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
