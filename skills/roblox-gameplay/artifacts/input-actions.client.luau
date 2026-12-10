--!strict
-- InputActions (client ModuleScript): builds one InputContext of Bool actions from a table, one binding per device,
-- and rebinds keyboard and gamepad keys at runtime. actions are named by intent (Dash, Interact), never by key.
-- the server never sees keys: handlers fire an intent remote and the server validates it.
-- this is the classic client-owned setup. under the server authority model, contexts live under the Player instead.
--
-- usage:
--   local play = InputActions.Build("PlayContext", 2000, {
--       { Name = "Dash", Keyboard = Enum.KeyCode.Q, Gamepad = Enum.KeyCode.ButtonB, TouchButton = hud.DashButton },
--   })
--   play.Actions.Dash.Pressed:Connect(function()
--       if UserInputService:GetFocusedTextBox() then return end
--       DashRemote:FireServer()
--   end)
--   play.Context.Enabled = false                     -- while a menu or cutscene owns input
--   InputActions.Rebind(play, "Dash", "Keyboard", Enum.KeyCode.F)
--   local saved = InputActions.Export(play)          -- { Dash = { Keyboard = "F" } }, persisted by the platform skill
--   InputActions.Import(play, saved)                 -- on join, before gameplay starts

local UserInputService = game:GetService("UserInputService")

export type Device = "Keyboard" | "Gamepad"

export type ActionSpec = {
	Name: string,
	Keyboard: Enum.KeyCode?,
	Gamepad: Enum.KeyCode?,
	TouchButton: GuiButton?,
}

export type Built = {
	Context: InputContext,
	Actions: { [string]: InputAction },
	Bindings: { [string]: { [string]: InputBinding } }, -- action name -> device -> binding
}

-- keys Roblox or the player's menus already own. rebinding onto them silently breaks the action.
local RESERVED: { [Enum.KeyCode]: true } = {
	[Enum.KeyCode.Escape] = true,
	[Enum.KeyCode.F9] = true,
	[Enum.KeyCode.F11] = true,
	[Enum.KeyCode.F12] = true,
	[Enum.KeyCode.Print] = true,
	[Enum.KeyCode.Slash] = true,
	[Enum.KeyCode.Tab] = true,
	[Enum.KeyCode.ButtonStart] = true,
	[Enum.KeyCode.ButtonSelect] = true,
}

local InputActions = {}

local function newBinding(action: InputAction, name: string): InputBinding
	local binding = Instance.new("InputBinding")
	binding.Name = name
	binding.Parent = action
	return binding
end

-- priority: higher runs first. sink: a higher context swallows keys it binds, so a menu context
-- at 3000 with Sink on stops the play context at 2000 from also firing on the same key.
function InputActions.Build(name: string, priority: number, specs: { ActionSpec }, sink: boolean?): Built
	local context = Instance.new("InputContext")
	context.Name = name
	context.Priority = priority
	context.Sink = if sink == nil then true else sink

	local built: Built = { Context = context, Actions = {}, Bindings = {} }
	for _, spec in specs do
		local action = Instance.new("InputAction")
		action.Name = spec.Name
		action.Type = Enum.InputActionType.Bool
		action.Parent = context

		local bindings: { [string]: InputBinding } = {}
		if spec.Keyboard then
			bindings.Keyboard = newBinding(action, "Keyboard")
			bindings.Keyboard.KeyCode = spec.Keyboard
		end
		if spec.Gamepad then
			bindings.Gamepad = newBinding(action, "Gamepad")
			bindings.Gamepad.KeyCode = spec.Gamepad
		end
		if spec.TouchButton then
			newBinding(action, "Touch").UIButton = spec.TouchButton
		end

		built.Actions[spec.Name] = action
		built.Bindings[spec.Name] = bindings
	end

	context.Parent = script
	return built
end

-- moves an action to a new key. if another action in the context already uses it, the two swap,
-- so a rebind never leaves two actions on one key or one action with none.
function InputActions.Rebind(built: Built, actionName: string, device: Device, key: Enum.KeyCode): (boolean, string?)
	if RESERVED[key] then
		return false, "reserved"
	end
	local target = built.Bindings[actionName] and built.Bindings[actionName][device]
	if not target then
		return false, "no binding"
	end
	for otherName, bindings in built.Bindings do
		local other = bindings[device]
		if otherName ~= actionName and other and other.KeyCode == key then
			other.KeyCode = target.KeyCode
		end
	end
	target.KeyCode = key
	return true, nil
end

-- waits for the next key or button press on that device and rebinds to it. Escape cancels.
function InputActions.Capture(built: Built, actionName: string, device: Device, done: (boolean, string?) -> ())
	local connection: RBXScriptConnection
	connection = UserInputService.InputBegan:Connect(function(input)
		local isKeyboard = input.UserInputType == Enum.UserInputType.Keyboard
		local isGamepad = input.UserInputType.Name:sub(1, 7) == "Gamepad"
		if (device == "Keyboard" and not isKeyboard) or (device == "Gamepad" and not isGamepad) then
			return
		end
		connection:Disconnect()
		if input.KeyCode == Enum.KeyCode.Escape then
			done(false, "cancelled")
		else
			done(InputActions.Rebind(built, actionName, device, input.KeyCode))
		end
	end)
end

-- key names only, so the table is plain data that saves and loads safely.
function InputActions.Export(built: Built): { [string]: { [string]: string } }
	local out = {}
	for actionName, bindings in built.Bindings do
		local row = {}
		for device, binding in bindings do
			row[device] = binding.KeyCode.Name
		end
		out[actionName] = row
	end
	return out
end

-- ignores unknown actions and key names, so a stale save never breaks controls.
function InputActions.Import(built: Built, saved: { [string]: { [string]: string } })
	for actionName, row in saved do
		for device, keyName in row do
			local key = Enum.KeyCode:FromName(keyName)
			if key and (device == "Keyboard" or device == "Gamepad") then
				InputActions.Rebind(built, actionName, device, key)
			end
		end
	end
end

return InputActions
