# ui pitfalls and core gui

known roblox ui bugs, each written as the symptom or the bad pattern, then its fix. check these when ui "looks fine on my screen" and breaks elsewhere, and in every ui code review.

## scaling

- converting Offset to Scale by dividing by the screen size: Scale compounds through every parent, so values collapse toward zero (0.004 × 0.05 × 0.5). rebuild with a root UIScale instead.
- nested Scale everywhere: four 0.8 frames leave the leaf at 41%. flatten the tree, use AutomaticSize and layouts.
- a Scale-sized panel with no UIAspectRatioConstraint stretches into a strip on ultrawide and a stub on portrait.
- magic Position values (0.137, 0.862): anchor to an edge with 0, 0.5 or 1 plus an Offset margin.
- a phone layout made by walking descendants and stripping constraints: build a phone layout instead.
- UDim2 helpers that rebuild with `UDim2.fromScale` silently drop Offset. UDim2 math keeps both parts: use `+`, `-` and `:Lerp`.
- testing only at 1920x1080. check the Device Emulator's smallest phone, a tablet, ultrawide and a TV every time.

## layout

- the square-cell UIAspectRatioConstraint placed on the ScrollingFrame instead of inside the UIGridLayout: the whole list goes square, not the cells.
- hand-set CanvasSize: use AutomaticCanvasSize and CanvasSize 0.
- tweening Position or Size of an item under a UIListLayout: the layout overrides it. tween a UIScale on the item, or an inner child.
- a UISizeConstraint or UIAspectRatioConstraint on a list item silently overrides the layout's sizing.
- Size on an AutomaticSize element is the minimum, not the size. a big Size means it never shrinks.
- ClipsDescendants is ignored when the frame or any ancestor has a non-zero Rotation. set StarterGui.ClipsDescendantsSupportsRotation = true so rotated descendants clip. a clipping frame that is itself rotated, or rounded with a UICorner, still clips as a plain rectangle: a CanvasGroup clips to both.

## text

- TextScaled on every label: each label picks its own size, so a list looks uneven, and the player's text size setting is ignored. use TextSize tokens and keep TextScaled for short display text.
- TextScaled with no UITextSizeConstraint: tiny on phones, huge on TVs. MinTextSize never below 9.
- UITextSizeConstraint MaxTextSize also caps the player's preferred text size. keep the max generous.
- typewriter effects: string.sub on rich text breaks tags mid-reveal, and a `task.wait(0.01)` per glyph is really one glyph per frame, faster on high refresh displays. set the full text once and animate MaxVisibleGraphemes = rate x elapsed time.
- a TextBox that wipes what the player typed when they tap it again: ClearTextOnFocus is on by default. turn it off for anything edited more than once (a name, a search, a code).
- legacy TextStrokeTransparency and TextStrokeColor3: use a UIStroke (Contextual) on the label, which can be themed and tweened.
- words baked into images cannot be translated or resized.

## rendering and cost

- CanvasGroup costs a texture per group:
  - past the client's memory cap it renders blank, which shows first on low-end phones
  - resizing re-rasterises it every frame, so animate GroupTransparency or a UIScale, never Size
  - it always clips, and flattens only with ZIndexBehavior Sibling
  - never wrap the whole hud in one
- BorderSizePixel borders: use UIStroke.
- a data change that creates new gui instances: update existing ones. pool list items and world billboards.
- per-frame loops for ui that only changes on events: update on the event.
- endless decorative tweens (pulsing glows, spinning icons, rainbow text) cost frames on every device. motion answers events ([design.md](design.md), motion).
- a RenderStepped loop that calls `CollectionService:GetTagged` and walks ancestors every frame. keep one scheduler over a tracked set, maintained by `GetInstanceAddedSignal` and `GetInstanceRemovedSignal`, paused while hidden, reduced motion respected.
- markers updated round-robin, one per frame: N markers each animate at 1/N rate. update the visible ones every frame, or fewer markers.
- polling loops (a shop refreshing every 0.25s even while closed, a readiness check with no limit). update on events, and give every wait a bound.
- unloaded images on first open: preload with ContentProvider:PreloadAsync during loading.

## lifecycle

- ResetOnSpawn is true by default, so the ui and its state are destroyed on every respawn. persistent screens set it to false.
- a ScreenGui inside a Folder in StarterGui resets on spawn even with ResetOnSpawn false. keep ScreenGuis as direct children of StarterGui, or build them from a client script.
- with Players.CharacterAutoLoads off, StarterGui contents only copy after LoadCharacterAsync. build ui from a client script instead.
- StarterGui is a template. runtime code reads and changes Players.LocalPlayer.PlayerGui.
- authoritative state never lives in gui instances or attributes on them.
- WaitForChild chains down deep paths break on any rename. build from code and keep references, or wait once for the root.

## input

- MouseButton1Click misses gamepad and some touch cases. use Activated.
- disabling a button with Active = false only stops Activated. Interactable = false blocks presses and hover too, and sets GuiState to NonInteractable, which StyleSheets can style.
- AutoButtonColor true fights custom hover and press states. turn it off on themed buttons.
- a modal without a full-screen input-sinking backing lets clicks fall through to the world (ClickDetectors, DragDetectors) and to buttons behind it. the backing is a button or an Active frame; GuiObject.InputSink (None, Activate, All) is the finer control, where All also stops hover reaching what is behind.
- a panel faded to transparency 1 still takes input while it is visible. set Visible = false (or ScreenGui.Enabled = false) when the fade ends.
- buttons in a BillboardGui or SurfaceGui parented to a part get no input. put the gui under PlayerGui with Adornee set.
- hand-written drag code with InputBegan and InputChanged: use a UIDragDetector (sliders, draggable inventory items) with BoundingUI to keep it inside its panel.
- tap-anywhere minigames (tap to fill a meter, tap to hit) count taps on other ui as misses. check `GetGuiObjectsAtPosition` first and ignore taps that land on a button or panel.
- hit testing: PlayerGui:GetGuiObjectsAtPosition(x, y) returns objects top-most first. its coordinates are after the gui inset, so offset raw input positions by GuiService:GetGuiInset() when they include the top bar.

## core gui and StarterGui functions

- StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.X, false) hides roblox's own ui that the game replaces: PlayerList, Health, Backpack, Chat, EmotesMenu, SelfView, Captures, AvatarSwitcher, ExperienceShop. call it from a client script at start. hide only what the game replaces: All also takes the chat and player list players expect.
- SetCore and GetCore error until roblox's core scripts register each key. wrap them in pcall and retry a bounded number of times ([artifacts/core-gui.luau](artifacts/core-gui.luau)), never an unbounded loop.
- useful SetCore keys:
  - SendNotification: Title, Text, Icon, Duration, Button1, Button2 and a BindableFunction Callback
  - ResetButtonCallback: false disables reset, or pass a BindableEvent to run your own reset flow
  - TopbarEnabled false: hides all core ui, but the top bar area still eats clicks
  - BadgesNotificationsActive, PointsNotificationsActive, AvatarContextMenuEnabled
  - PromptSendFriendRequest, PromptBlockPlayer
- game events use the game's own themed toast. core notifications look generic and sit bottom right.
- system chat messages: TextChannel:DisplaySystemMessage. SetCore ChatMakeSystemMessage only works with deprecated legacy chat.
- GuiService.TouchControlsEnabled = false hides the thumbstick and jump button for menus and cutscenes. one owner (the menu stack) sets it, so two systems never fight over it.
- GuiService.MenuOpened and MenuClosed fire when the roblox menu opens. pause single-player timers there.
