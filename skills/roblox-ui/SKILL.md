---
name: roblox-ui
description: Design and build Roblox user interfaces that fit the game's theme and feel good to use. Use when making any HUD, menu, shop, inventory, prompt or other Roblox UI, from figma or html mockup to Luau code.
---

# roblox-ui

ui is part of the game's look and feel, not a layer slapped on top. it fits the theme, is polished, and is fun to use. ui code follows `roblox-scripting`. engine facts are in `roblox-engine`.

## theme first

the ui style comes from the **style brief**. a zombie apocalypse game gets stencil and hand-written fonts, taped paper, worn metal, radio static on transitions. a cute simulator gets round chunky shapes, bright colors and bouncy motion. a sci-fi game gets thin lines, glow and scan effects.

if the ui could be dropped into any other game unchanged, it is too generic. pick one memorable thing (a signature frame, a font, a transition) and keep the rest quiet and consistent.

## mockup first

1. design screens as mockups in figma (through a figma mcp when available) or as html/css pages rendered to screenshots. iterating there is much faster than in studio.
2. the mockup goes through `roblox-verify` and `roblox-critic` (theme, states, hierarchy) before any roblox ui is built.
3. the approved mockup is the reference image for the side-by-side check of the finished roblox ui.
4. port it into roblox:
   - design tokens (colors, fonts, text sizes, spacing, radius) -> the theme module
   - auto layout / flexbox -> UIListLayout, UIGridLayout, UIPadding, AutomaticSize
   - constraints / percentages -> Scale + AnchorPoint
   - frames, borders and textures -> images exported at 2x with SliceCenter (9-slice)
   - icons -> exported png, uploaded as images
5. use a converter plugin when one fits the project, otherwise rebuild by hand from the mockup with the shared components.

## layout and hierarchy

- depth layers: hud (always there, minimal), world-space ui (nameplates, prompts, markers on things in the world), menus (full attention when open). each layer has its own ScreenGui and DisplayOrder.
- one focal point: each screen has one most important thing, and it is the biggest, brightest or most central thing on it.
- leading lines: arrows, highlights, one pulse (never a loop) on the next thing to press. layout flows toward the main action.
- the hud shows only what the player needs right now. things needed only sometimes (health when full, ammo when not shooting) fade out and come back when they matter.
- the center of the screen stays clear for the action. important info sits near the edges, in the same spots every time.
- in-world (diegetic) ui where the theme suits it: ammo count on the gun, health on the character, signs and screens inside the map. strong for horror and immersive games.
- rhythm: one spacing scale (4/8/16/24/32 px or the scale equivalent) and a few component sizes, repeated everywhere.
- clusters of mixed size: a clear mix of large and small elements, never a page of equal cards.
- thumb zones on phone: main actions in the bottom corners, nothing important under the jump button or the top bar.

## states

a main screen arrives with all its states designed: default, hover, pressed, selected, disabled, empty, loading, error, first-time and "not enough currency". plus its toasts, confirmations and tooltips. blank states are unfinished work.

## typography and copy

- one or two font families per game, chosen for the theme, set through FontFace so weight and style are controlled.
- a small fixed set of text sizes (title, heading, body, small) in the theme module, used everywhere.
- readable at phone size: TextScaled always paired with a UITextSizeConstraint min/max, or fixed sizes driven by UIScale.
- text over the game world gets a UIStroke, shadow or backing panel so it reads over bright and dark scenes.
- copy is short and says what happens. a button says "Buy 50 Coins", not "OK". the same action keeps the same name everywhere (button "Equip" -> toast "Equipped").

## feel and juice

- every press answers within 0.1s: scale pop (tween a UIScale), color shift and a sound.
- screens open and close with a short eased transition (0.15 to 0.3s), never popping in.
- rewards are celebrated: counting-up numbers, particles, a sound sting. the bigger the reward, the bigger the moment.
- motion answers the player's actions. idle loops stay rare and cheap.
- one accent color only for interactable and important things. everything else stays calm.
- errors and "not allowed" say why and what to do, using the server's reason strings.

## cross-platform and accessibility

- size and position with Scale plus AnchorPoint, UIAspectRatioConstraint to keep shapes, or Offset plus a UIScale driven by screen size. never offset only.
- ScreenGui.ScreenInsets = CoreUISafeInsets for anything interactive, so nothing sits under the top bar or a notch.
- console: bigger ui (around 1.5x) since players sit far away. full gamepad navigation with a clear selection highlight and a sensible up/down/left/right order.
- input prompts change with the active input (show "E" on keyboard, "X" on gamepad, a button on touch).
- color is never the only signal (rarity also gets an icon or label). a reduced motion / reduced camera shake option exists.

## menus and modals

- full-screen modals sit on a full-screen Active backing frame, so clicks never reach what is behind them, and modal ScreenGuis have a DisplayOrder above every menu.
- any open menu hides gameplay buttons and core touch controls. this is reference-counted: closing one of two open menus keeps them hidden.
- hiding a control releases any action it was holding (e.g. block), so nothing stays stuck on.
- phone pages are designed at phone size, not patched from the desktop layout by walking descendants. draft state lives outside the view, so rebuilding the layout when the input type changes keeps what the player typed or picked.

## code

- GuiButton.Activated for clicks, so mouse, touch and gamepad all work.
- layout objects and the theme module over hand-placed positions and hand-picked colors.
- state lives apart from the view: a ui module reads game state and renders it, it never owns gameplay data. every number on screen comes from server state (prices, currency, inventory).
- one theme module (colors, fonts, text sizes, corner radius, stroke, spacing, sounds) that every screen reads from, plus shared components (button, panel, modal, list item, tooltip, toast, progress bar). a new screen is mostly composed from existing components, and a theme change restyles the whole game in one place.
- one ui framework per project (plain instances with a small component helper, or Fusion / React-luau / Vide), picked at planning and kept.
- a new tween on an element cancels or replaces the old one, so spam clicking never leaves ui half open.
- ui logic (filters, sorting, can-afford checks, selection order) is tested through its public functions.
- edits that wait on the server are optimistic: show the change at once, track it by request id, and reconcile with the server's save revision so a stale snapshot never undoes a confirmed edit. one prediction mechanism per project.
- listeners skip updates whose changed keys they do not use. hidden pages freeze their data version and catch up when shown.
- a data change creates zero new gui instances. reuse and update existing ones, and measure it.

## done

done = screenshots in the Device Emulator on phone, tablet, desktop and console, of every screen in every state, taken over real gameplay in the real lighting, plus a full pass using only a gamepad and one using only touch.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/theme.luau](artifacts/theme.luau): the theme module every screen reads from
- [artifacts/button.luau](artifacts/button.luau): themed button with every state, press pop, sound and tween cancelling
- [artifacts/prediction.luau](artifacts/prediction.luau): optimistic edits with request ids, save revision, expiry and reset
