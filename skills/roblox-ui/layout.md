# roblox ui layout

how to build layouts that hold their shape on every screen. bugs and their fixes are in [pitfalls.md](pitfalls.md).

## the UDim2 model

- AbsoluteSize = Scale × the parent's AbsoluteSize + Offset. Scale is relative to the parent, not the screen.
- Scale for containers that should follow the screen. Offset for atoms that should keep a fixed size (icons, strokes, padding), multiplied by a root UIScale.
- raw Offset with no UIScale above it is a layout for one screen only: right on the dev monitor, tiny on a TV, cut off on a phone.
- the helper classes do the rest, so sizes need no per-device math: UIAspectRatioConstraint (keeps a shape), UISizeConstraint (min and max size), UITextSizeConstraint (min and max text), UIScale (one multiplier per tree), UIPadding, and the layouts (UIListLayout, UIGridLayout, UIFlexItem, AutomaticSize).
- AnchorPoint and Position Scale use 0, 0.5 or 1, plus an Offset for the margin. anchor to the corner or edge the element belongs to: a bottom-right button is AnchorPoint (1, 1) at Position (1, -16, 1, -16).
- name design dimensions as constants (PANEL_WIDTH = 420 at the 1920x1080 reference) instead of magic Scale numbers.
- keep trees shallow. Scale compounds through nesting: four nested 0.8 frames leave the leaf at 41%.

## pick one scale strategy per panel

1. scale + aspect lock: the root frame is sized in Scale with a UIAspectRatioConstraint (AspectType FitWithinMaxSize) so it keeps its shape on ultrawide and portrait. children fill it in Scale. good for full-screen menus with art.
2. offset + root UIScale: design in pixels at the reference size, one UIScale on the root set from the viewport ([artifacts/responsive.luau](artifacts/responsive.luau)). crisp strokes and consistent spacing. the default for most screens.
3. layout-driven: UIListLayout and flex with AutomaticSize, containers hug their content. best for lists, toolbars and text-heavy panels.

different screens can use different strategies. inside one panel use one, so numbers mean one thing.
- UISizeConstraint clamps: MinSize keeps phone buttons tappable, MaxSize stops a 4K TV getting a wall-sized shop.
- a UISizeConstraint or UIAspectRatioConstraint on an item overrides its parent layout's sizing.

## per device

- GuiService.ViewportDisplaySize: Small (phones, tablets, handhelds), Medium (laptops, monitors), Large (TVs). use it to pick a layout. IsTenFootInterface is true on every console whatever the screen or input, so it is not a layout signal.
- UserInputService.PreferredInput (KeyboardAndMouse, Gamepad, Touch, MicroGamepad) picks prompts and control layouts. MicroGamepad is a pad with no thumbstick, such as a TV remote: d-pad navigation and a confirm button, so every action must be reachable by selection alone.
- both change mid-session (a tablet gets a bluetooth pad, a window resizes). listen with GetPropertyChangedSignal and rebuild layouts, keeping draft state outside the view.
- UIScale per screen = the fit of the viewport to that screen's reference frame, times a boost on Large displays (1.25 to 1.5, players sit 2.5 to 3 m away), times the player's hud scale setting (0.8 to 1.2), clamped.
- small screens collapse: secondary buttons move into a menu button, side panels become full-screen pages, tab bars become a scrolling row. TVs show fewer things per screen and drill down instead.
- portrait: decide at planning (StarterGui.ScreenOrientation). if supported, it gets a stacked layout, not a squeezed landscape one.

## safe areas and reserved zones

- ScreenGui.ScreenInsets, set on every ScreenGui:
  - CoreUISafeInsets (default): anything interactive or important. clear of notches and the top bar.
  - DeviceSafeInsets: full-bleed art that may sit beside the top bar but not under a notch.
  - TopbarSafeInsets: items living in the top bar row, between roblox's buttons. GuiService.TopbarInset gives that rect.
  - None: only non-interactive backgrounds, vignettes and scrims.
- set ScreenInsets explicitly. IgnoreGuiInset and SafeAreaCompatibility FullscreenExtension are legacy paths for old ui.
- touch: the thumbstick zone (bottom left) and jump button zone (bottom right) belong to roblox. place custom action buttons relative to the jump button (find "JumpButton" in PlayerGui and wait for IsLoaded), so they stay in thumb reach on both phones and tablets. a button 40% down from the top is reachable on a phone and out of reach on a tablet.
- design the hud with the chat window and player list open, to see what they cover.
- the on-screen keyboard covers the lower half of a phone. a TextBox sits in the top half, or its panel moves up while UserInputService.OnScreenKeyboardVisible is true.
- TVs may crop edges: keep important ui about 5% in from each edge.

## layouts

- UIListLayout for stacks. Padding is the gap between items, UIPadding is the space around them. SortOrder LayoutOrder with gaps (10, 20, 30) so items can be inserted later. negate LayoutOrder to reverse.
- flex on UIListLayout:
  - HorizontalFlex or VerticalFlex Fill shares the space equally (tab bars with any number of tabs). SpaceBetween, SpaceAround and SpaceEvenly distribute it.
  - ItemLineAlignment Stretch evens out items of different heights. Wraps makes chip rows wrap.
  - a UIFlexItem on one child (FlexMode Fill, Grow, Shrink or Custom with GrowRatio and ShrinkRatio) makes "label | slider fills | value" rows.
  - flex costs a little more on resize and add/remove. use it with a purpose.
- UIGridLayout for uniform tiles (inventory, shop). for square cells, parent a UIAspectRatioConstraint to the UIGridLayout itself, not to the ScrollingFrame. CellSize in Scale of the parent width (0.23 for 4 columns with 0.02 CellPadding) or in Offset under the root UIScale.
- UIPageLayout for carousels and paged tabs with swipe and gamepad support.
- text frames that hold names or variable copy widen with the text past a set length (e.g. 12 characters), up to a cap, then wrap. a fixed box either truncates long names or leaves short ones floating.
- player names show Player.DisplayName, laid out for 20 wide characters with TextTruncate AtEnd as the last resort. where identity matters (trade, gift, report) the @Name sits beside it.
- AutomaticSize: Size becomes the minimum. pair TextWrapped labels with AutomaticSize Y so paragraphs grow with translated or bigger text. AutomaticSize respects AnchorPoint, so a (1, 0) anchored label grows leftward.
- ScrollingFrame: AutomaticCanvasSize on the scroll axis, CanvasSize 0, ScrollingDirection on that one axis, a themed ScrollBarImageColor3, ScrollBarThickness 6 to 8 px, UIPadding inside so the first and last items do not touch the edge, content starting top left.
- ZIndexBehavior Sibling, set explicitly on every ScreenGui built in code. order siblings with LayoutOrder and ZIndex, and whole layers with ScreenGui.DisplayOrder.

## StyleSheets

- roblox has CSS-like styling: a StyleSheet of StyleRules, linked to a ScreenGui by a StyleLink (one sheet per tree). tokens are attributes on a token StyleSheet, referenced as "$Name". themes are sheets that derive the tokens through StyleDerive and can be swapped.
- selectors:
  - class: "TextButton"
  - tag: ".ButtonPrimary"
  - name: "#ShopFrame"
  - child and descendant: ".Menu > TextButton", ".Menu >> TextButton"
  - state: "TextButton:Hover" (GuiState Idle, Hover, Press, NonInteractable)
  - modifier: "Frame.Card::UICorner"
- built-in queries need no StyleQuery instance: @ViewportDisplaySizeSmall, Medium and Large, @PreferredInputTouch, Gamepad and KeyboardAndMouse, @PreferredTextSizeMedium, Large, Larger and Largest, @ReducedMotionEnabledTrue and False. a StyleQuery child with MinSize, MaxSize or AspectRatioRange makes a container query, matched as "@QueryName".
- a property set on the instance itself beats the rule. code that writes a styled property (a tween on BackgroundColor3) takes it out of the sheet's hands, so a styled property is animated through the sheet or not styled.
- rules carry transitions: StyleRule:SetPropertyTransition(property, TweenInfo or "$Token") tweens every change to that property's styled value, which covers hover and press states with no code. transitions run once (no repeat, no reverse); sequenced motion stays in TweenService.
- pick one styling path at planning. the Luau theme module works with any framework and is easy to test. StyleSheets are editable in studio's Style Editor and switch per device without code. using both: generate the sheet from the theme module ([artifacts/theme-styles.luau](artifacts/theme-styles.luau)) so values have one source.

## appearance

- UIStroke for every border and text outline, with BorderSizePixel at 0. ApplyStrokeMode Border on frames, Contextual on text. BorderStrokePosition Inner, Center or Outer matches the mockup's inside, center or outside stroke. StrokeSizingMode ScaledSize when the stroke should grow with the element. the position, sizing and offset properties arrived with the Improved UIStrokes beta: check they exist in the target build before relying on them.
- UICorner radius from tokens. UDim.new(0.5, 0) makes pills and circles.
- UIShadow for shadows with no image: BlurRadius, Offset and Spread, following the parent's UICorner and Rotation. Mode Text shadows a label's glyphs, Inset = true draws an inner shadow, and several UIShadows stack by ZIndex.
- UIGradient for fills and fades. a Transparency sequence fades list edges. Type picks the shape: Linear, Radial and Elliptical (vignettes, glows and spotlights with no image), Conical (sweeps).
- radial meter with no image assets: one circle (UICorner 0.5) with a UIGradient of Type Conical whose Transparency steps from 0 to 1 at the fill fraction. Rotation sets where the sweep starts. keep the step between 0.001 and 0.999 and show a plain full or empty circle outside that. a smaller circle on top turns the pie into a ring.
- 9-slice: ImageLabel ScaleType Slice, SliceCenter in image pixels, SliceScale to match the root UIScale. export frames at 2x.
- sprite sheets: ImageRectOffset and ImageRectSize per icon or frame, 2 px transparent gutters between cells so neighbours never bleed in. ResampleMode Pixelated for pixel art.
- CanvasGroup only to fade or tint one static panel as a whole (GroupTransparency, GroupColor3). see [pitfalls.md](pitfalls.md) for its costs.
- preload menu images with ContentProvider:PreloadAsync during loading, so the first open is never blank.
- a menu backdrop can blur the world with a Lighting BlurEffect (it does not blur ui), plus a dim scrim. watch its cost on phones.
- player portraits need no upload and no yield: an ImageLabel with `rbxthumb://type=AvatarHeadShot&id=<UserId>&w=150&h=150` (sizes 48, 60, 100, 150, 180, 352, 420).

## world-space ui

- BillboardGui faces the camera: nameplates, enemy health, markers. Size in Scale is studs (shrinks with distance), in Offset it is fixed pixels (always readable). set MaxDistance to cull, LightInfluence 0 so night does not darken it, AlwaysOnTop only for markers that must show through walls.
- SurfaceGui on parts: signs, screens, diegetic counters. SizingMode PixelsPerStud around 50 keeps text crisp.
- buttons in a BillboardGui or SurfaceGui only get input when the gui lives under PlayerGui with Adornee set to the part.
- world ui is a budget. pool billboards and cull by distance instead of keeping hundreds alive.
- a themed ProximityPrompt: Style = Custom turns off roblox's prompt, and a client script draws its own on ProximityPromptService.PromptShown and removes it on PromptHidden. the prompt is a BillboardGui under PlayerGui adorned to the prompt's parent, showing ActionText, ObjectText and the key for the input type PromptShown passes. hold progress fills over HoldDuration between PromptButtonHoldBegan and PromptButtonHoldEnded. on touch the prompt is a button that calls prompt:InputHoldBegin() and InputHoldEnd(). the server-side checks stay as they are (`roblox-gameplay` interaction.md).
- off-screen target arrows: Camera:WorldToViewportPoint gives the target in full-viewport pixels plus whether it is on screen, so the arrow lives in a ScreenGui with ScreenInsets None. on screen, the marker sits on the target. off screen, the point is clamped to a rect inset from the safe area and the arrow rotates toward it. a target behind the camera (negative depth) is mirrored through the screen centre first, or the arrow points the wrong way. show the distance, and keep arrows out of the center keep-clear box.

## 3d previews in ui

- a ViewportFrame draws models inside a panel (the selected shop item, season rewards, a character preview). it renders no shadows and no post-processing, and Neon and Glass at their lowest quality, so tune the preview inside the frame, not in the world. an animated rig goes in a WorldModel inside the frame, created when shown and destroyed when hidden.
- one camera per frame, framed from the model's bounding box so every item fills the same share of the tile.
- viewports are for the selected item and a few hero rewards. a grid of a hundred items uses pre-rendered icons, with one viewport on the detail card.
