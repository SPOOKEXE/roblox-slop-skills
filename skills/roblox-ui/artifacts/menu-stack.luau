--!strict
-- MenuStack (client): opens and closes menus and modals as one stack, so the top menu owns input.
--   each open menu gets a DisplayOrder above the last. modals get a scrim that blocks clicks behind them.
--   gamepad selection starts inside the top menu and cannot leave it. ButtonB closes the top menu.
--   hud ScreenGuis and roblox's touch controls hide while anything is open, and come back when the stack empties.
--   closing returns gamepad selection to whatever had it before.
--
-- usage:
--   MenuStack.Init({ hudGui })
--   MenuStack.Open(shopGui, { Modal = true })
--   closeButton.Activated:Connect(MenuStack.Back)
--   MenuStack.OnBlockedChanged(function(blocked) if blocked then Combat.ReleaseHeldActions() end end)
-- each menu ScreenGui holds one GuiObject named "Root": the panel that slides in and holds selection.
-- make Root a CanvasGroup to also fade it.

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require((script.Parent :: Instance):WaitForChild("Theme"))

export type OpenOptions = {
	Modal: boolean?, -- scrim behind it, blocks everything below
	CloseOnScrim: boolean?, -- tapping the scrim closes it (default true)
	OnClosed: (() -> ())?,
}

type Entry = {
	Gui: ScreenGui,
	Root: GuiObject,
	Modal: boolean,
	CloseOnScrim: boolean,
	PreviousSelection: GuiObject?,
	OnClosed: (() -> ())?,
}

local BACK_ACTION = "MenuStackBack"
local SLIDE_OFFSET = UDim2.fromOffset(0, 24)
local LAYER_STEP = 10

local MenuStack = {}

local stack: { Entry } = {}
local hudGuis: { ScreenGui } = {}
local hudWasEnabled: { [ScreenGui]: boolean } = {}
local touchControlsWereEnabled = true
local homePositions: { [GuiObject]: UDim2 } = {}
local activeTweens: { [GuiObject]: { Tween } } = {}
local blockedListeners: { (blocked: boolean) -> () } = {}
local scrimGui: ScreenGui? = nil
local scrimButton: TextButton? = nil

local function playerGui(): PlayerGui
	return Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui
end

local function indexOf(gui: ScreenGui): number?
	for index, entry in stack do
		if entry.Gui == gui then
			return index
		end
	end
	return nil
end

local function cancelTweens(root: GuiObject)
	local tweens = activeTweens[root]
	if tweens then
		for _, tween in tweens do
			tween:Cancel()
		end
		activeTweens[root] = nil
	end
end

local function animate(root: GuiObject, opening: boolean, onDone: (() -> ())?)
	cancelTweens(root)
	local home = homePositions[root]
	local info = Theme.Tween(if opening then "Open" else "Close")
	local tweens: { Tween } = {}

	if opening then
		root.Position = home + SLIDE_OFFSET
	end
	table.insert(tweens, TweenService:Create(root, info, { Position = if opening then home else home + SLIDE_OFFSET }))
	if root:IsA("CanvasGroup") then
		if opening then
			root.GroupTransparency = 1
		end
		table.insert(tweens, TweenService:Create(root, info, { GroupTransparency = if opening then 0 else 1 }))
	end

	activeTweens[root] = tweens
	if onDone then
		tweens[1].Completed:Connect(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed then
				onDone()
			end
		end)
	end
	for _, tween in tweens do
		tween:Play()
	end
end

local function trapSelection(root: GuiObject)
	root.SelectionGroup = true
	root.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	root.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	root.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	root.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
end

local function selectTop()
	local top = stack[#stack]
	if top and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService:Select(top.Root)
	end
end

local function getScrim(): (ScreenGui, TextButton)
	if scrimGui and scrimButton then
		return scrimGui, scrimButton
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "MenuScrim"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None -- full screen, under the top bar too
	gui.Enabled = false

	-- a button so it swallows clicks and can close the modal on tap. never selectable by gamepad.
	local button = Instance.new("TextButton")
	button.Name = "Scrim"
	button.Text = ""
	button.AutoButtonColor = false
	button.Selectable = false
	button.Size = UDim2.fromScale(1, 1)
	button.BackgroundColor3 = Theme.Colors.Scrim
	button.BackgroundTransparency = 1
	button.Parent = gui
	button.Activated:Connect(function()
		local top = stack[#stack]
		if top and top.Modal and top.CloseOnScrim then
			MenuStack.Back()
		end
	end)

	gui.Parent = playerGui()
	scrimGui = gui
	scrimButton = button
	return gui, button
end

-- puts the scrim just under the topmost modal, or hides it when no modal is open
local function updateScrim()
	local gui, button = getScrim()
	for index = #stack, 1, -1 do
		local entry = stack[index]
		if entry.Modal then
			gui.DisplayOrder = entry.Gui.DisplayOrder - 1
			gui.Enabled = true
			TweenService:Create(button, Theme.Tween("Open"), { BackgroundTransparency = Theme.ScrimTransparency }):Play()
			return
		end
	end
	gui.Enabled = false
	button.BackgroundTransparency = 1
end

local function onBack(_: string, state: Enum.UserInputState, _: InputObject): Enum.ContextActionResult
	if state ~= Enum.UserInputState.Begin or #stack == 0 then
		return Enum.ContextActionResult.Pass
	end
	MenuStack.Back()
	return Enum.ContextActionResult.Sink
end

local function setBlocked(blocked: boolean)
	if blocked then
		for _, gui in hudGuis do
			hudWasEnabled[gui] = gui.Enabled
			gui.Enabled = false
		end
		touchControlsWereEnabled = GuiService.TouchControlsEnabled
		GuiService.TouchControlsEnabled = false
		ContextActionService:BindActionAtPriority(BACK_ACTION, onBack, false, Enum.ContextActionPriority.High.Value, Enum.KeyCode.ButtonB)
	else
		for _, gui in hudGuis do
			gui.Enabled = if hudWasEnabled[gui] == nil then true else hudWasEnabled[gui]
		end
		table.clear(hudWasEnabled)
		GuiService.TouchControlsEnabled = touchControlsWereEnabled
		ContextActionService:UnbindAction(BACK_ACTION)
	end
	for _, listener in blockedListeners do
		task.spawn(listener, blocked)
	end
end

-- hud ScreenGuis to hide while any menu is open
function MenuStack.Init(hud: { ScreenGui })
	hudGuis = hud
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if GuiService.SelectedObject == nil then
			selectTop()
		end
	end)
end

function MenuStack.Open(gui: ScreenGui, options: OpenOptions?)
	local opts: OpenOptions = options or {}
	if indexOf(gui) then
		return
	end
	local root = gui:FindFirstChild("Root")
	assert(root and root:IsA("GuiObject"), `{gui.Name} needs a GuiObject child named Root`)

	if not homePositions[root] then
		homePositions[root] = root.Position
	end
	trapSelection(root)

	local entry: Entry = {
		Gui = gui,
		Root = root,
		Modal = opts.Modal == true,
		CloseOnScrim = opts.CloseOnScrim ~= false,
		PreviousSelection = GuiService.SelectedObject,
		OnClosed = opts.OnClosed,
	}
	table.insert(stack, entry)
	gui.DisplayOrder = Theme.DisplayOrder.Menu + #stack * LAYER_STEP
	gui.Enabled = true

	if #stack == 1 then
		setBlocked(true)
	end
	updateScrim()
	animate(root, true, nil)
	selectTop()
end

function MenuStack.Close(gui: ScreenGui)
	local index = indexOf(gui)
	if not index then
		return
	end
	local entry = table.remove(stack, index) :: Entry
	local wasTop = index == #stack + 1

	animate(entry.Root, false, function()
		if not indexOf(gui) then
			gui.Enabled = false
		end
	end)
	updateScrim()

	if wasTop and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		local previous = entry.PreviousSelection
		if previous and previous:IsDescendantOf(game) and previous.Visible then
			GuiService.SelectedObject = previous
		else
			GuiService.SelectedObject = nil
			selectTop()
		end
	end
	if #stack == 0 then
		setBlocked(false)
	end
	if entry.OnClosed then
		task.spawn(entry.OnClosed)
	end
end

-- closes the top menu. wire every visible close or back button here.
function MenuStack.Back()
	local top = stack[#stack]
	if top then
		MenuStack.Close(top.Gui)
	end
end

function MenuStack.CloseAll()
	for index = #stack, 1, -1 do
		MenuStack.Close(stack[index].Gui)
	end
end

function MenuStack.IsOpen(gui: ScreenGui): boolean
	return indexOf(gui) ~= nil
end

function MenuStack.Top(): ScreenGui?
	local top = stack[#stack]
	return if top then top.Gui else nil
end

-- fires true when the first menu opens and false when the last closes.
-- gameplay uses it to release held actions (block, aim) so nothing stays stuck on under a menu.
function MenuStack.OnBlockedChanged(listener: (blocked: boolean) -> ())
	table.insert(blockedListeners, listener)
end

return MenuStack
