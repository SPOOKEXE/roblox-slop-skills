# accessibility and input parity

about a quarter of people have some disability and over 5% of players have some color blindness. accessible ui is also better ui for everyone on a small phone in sunlight.

## player settings

the roblox settings menu has three ui preferences. honor all three, and listen with GetPropertyChangedSignal since they change mid-session.
- text size: GuiService.PreferredTextSize (Medium by default, then Large, Larger, Largest). the engine enlarges text by itself, except:
  - TextScaled text ignores it
  - UITextSizeConstraint MaxTextSize caps it

  so body text uses fixed TextSize tokens with TextWrapped and AutomaticSize Y on its container, and TextScaled is kept for short display text. TextService:GetTextBoundsAsync honors the setting, so measure with it.
- background transparency: GuiService.PreferredTransparency (1 by default, 0 means the player wants opaque panels). multiply each panel's authored BackgroundTransparency by it ([artifacts/responsive.luau](artifacts/responsive.luau) does this for tagged panels).
- reduced motion: GuiService.ReducedMotionEnabled. tween time 0, or swap slides for fades. drop camera shake, flashes, bounces and parallax. keep color and sound feedback. the theme's tween info does this ([artifacts/theme.luau](artifacts/theme.luau)).

in-game settings add what roblox lacks: music, sfx and ui volume, camera shake, hud scale (0.8 to 1.2 through the root UIScale), a colorblind-safe palette, subtitles.

## contrast and color

- meet the contrast ratios in [design.md](design.md) (color) over the brightest and darkest scenes in the game, not over a flat panel. ui over the world needs a backing panel or a stroke.
- take a grayscale screenshot. every state (selected, disabled, rarity, low health) must still be told apart, which means each has an icon, shape or label beside its color.

## never one sense alone

- every important sound has a visual cue: damage direction indicators, an icon for an offscreen alarm, a marker on footsteps where the game relies on them.
- voiced lines get captions with the speaker's name.
- haptics (HapticEffect, gamepad and phone) only ever add to a visual cue. use them sparingly, for impacts and "nope" moments like pressing a disabled button. a button's own feedback needs no code: GuiButton.PressHapticEffect and HoverHapticEffect take a HapticEffect.

## time and pressure

- toasts and hints stay for their reading time (the notification queue's rule, [screen-space.md](screen-space.md)). ones the player must act on stay until dismissed.
- timed choices (quick-time events, trade confirms) get generous windows or a setting. no menu closes itself while the player reads.
- hold-to-confirm as an alternative to rapid tapping.

## touch

- targets at least 44x44 px at phone scale (phone ui pixels are roughly points), 48 px or more for main actions, 8 px between targets. the icon can look smaller as long as the button around it is 44.
- main actions sit near the jump button in thumb reach. nothing frequent in the top middle of a tablet.
- no hover-only information. tooltips open on tap or long press.
- test on a real phone at arm's length: emulated resolutions hide tiny targets and soft text.

## gamepad

- every screen works with only a gamepad: stick or d-pad moves, A confirms, B goes back or closes, bumpers switch tabs. key actions take 3 presses or fewer, and frequent ones get a shortcut button (Y to equip) since moving selection costs a press per step.
- on open, GuiService:Select(menuRoot) selects the descendant with the lowest SelectionOrder. give the main action or the first item the lowest one.
- keep selection inside the open menu: menuRoot.SelectionGroup = true and SelectionBehaviorUp, Down, Left and Right = Stop. on close, return selection to the element that opened the menu.
- set NextSelectionUp, Down, Left and Right where the automatic guess fails (irregular grids, side panels).
- a themed selection highlight: PlayerGui.SelectionImageObject for the whole game, or SelectionImageObject per element, sized in Scale so it fits any element.
- selected state shows the hover visuals plus the highlight (SelectionGained and SelectionLost).
- navigation sounds (move tick, confirm, back) matter on console.
- PreferredInput MicroGamepad is a pad with no thumbstick (a TV remote): the same selection navigation with fewer buttons, so nothing may depend on a stick or on bumper shortcuts alone.
- test with studio's Controller Emulator and a real pad. the virtual cursor is a fallback, not a design.
- console: hide the chat window.

## input prompts

- prompts follow the active input: "E" on keyboard, the platform glyph on gamepad, a tappable button on touch, swapped the moment the input changes.
- for actions built on the Input Action System, an InputActionLabel does this with no code: point its InputAction at the action and it shows the bound key or glyph, and follows device switches and rebinds. an InputBinding's DisplayImage or DisplayName overrides the platform art with the game's own.
- custom prompt art reads UserInputService.PreferredInput, UserInputService:GetImageForKeyCode (Xbox or PlayStation art for the connected pad) and UserInputService:GetStringForKeyCode (the key on the player's keyboard layout, so an AZERTY player sees the right letter).
- binding actions to inputs lives in `roblox-gameplay` (input.md).

## text and localization

- leave 30 to 40% extra room for translated text. buttons use AutomaticSize X with a minimum width.
- words live in labels, where they can be translated and resized. a word baked into an image can do neither.
- AutoLocalize stays on, except on player names, chat and numbers that must not translate.
- typewriter text shows the whole line on a tap. reveal mechanics: [pitfalls.md](pitfalls.md) (text).
- player-written text shown to other players is filtered on the server first (see `roblox-platform`).

## checks before done

the accessibility passes (largest text size, reduced motion, grayscale, gamepad only, touch only, muted) are listed in "done" in SKILL.md, each with the evidence it leaves.
