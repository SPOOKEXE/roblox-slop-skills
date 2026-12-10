--!strict
-- CoreGui (client): safe wrappers for StarterGui's core ui calls.
-- SetCore and GetCore error until roblox's core scripts register each key, so calls retry with pcall
-- a bounded number of times instead of failing at startup or looping forever. both yield while retrying.
--
-- usage:
--   CoreGui.SetEnabled({ Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health }, false) -- the game replaces them
--   task.spawn(CoreGui.SetCore, "ResetButtonCallback", false)
--   CoreGui.Notify({ Title = "Friend joined", Text = "Sam is here", Buttons = { "Join", "Later" } }, function(choice) ... end)
-- game events use the game's own themed toasts. Notify suits roblox-style prompts like friend activity.

local StarterGui = game:GetService("StarterGui")

local Config = {
	Attempts = 20,
	RetryDelay = 0.25, -- 20 × 0.25s: gives the core scripts about 5s to load
}

export type Notification = {
	Title: string,
	Text: string,
	Icon: string?,
	Duration: number?,
	Buttons: { string }?, -- at most two
}

local CoreGui = {}
CoreGui.Config = Config

-- returns true once the call succeeds, false after the last attempt
function CoreGui.SetCore(key: string, value: any): boolean
	local lastError: any = nil
	for attempt = 1, Config.Attempts do
		local ok, err = pcall(function()
			StarterGui:SetCore(key, value)
		end)
		if ok then
			return true
		end
		lastError = err
		if attempt < Config.Attempts then
			task.wait(Config.RetryDelay)
		end
	end
	warn(`[CoreGui] SetCore {key} failed after {Config.Attempts} attempts: {lastError}`)
	return false
end

-- returns (true, value) once the key is registered, (false, nil) after the last attempt
function CoreGui.GetCore(key: string): (boolean, any)
	for attempt = 1, Config.Attempts do
		local ok, value = pcall(function()
			return StarterGui:GetCore(key)
		end)
		if ok then
			return true, value
		end
		if attempt < Config.Attempts then
			task.wait(Config.RetryDelay)
		end
	end
	return false, nil
end

-- SetCoreGuiEnabled needs no retry. call it early from a client script.
function CoreGui.SetEnabled(types: { Enum.CoreGuiType }, enabled: boolean)
	for _, coreGuiType in types do
		StarterGui:SetCoreGuiEnabled(coreGuiType, enabled)
	end
end

-- roblox's bottom-right notification. onChoice gets the text of the button the player pressed.
function CoreGui.Notify(notification: Notification, onChoice: ((choice: string) -> ())?): boolean
	local config: { [string]: any } = {
		Title = notification.Title,
		Text = notification.Text,
		Duration = notification.Duration or 5,
	}
	if notification.Icon then
		config.Icon = notification.Icon
	end
	local buttons = notification.Buttons
	if buttons then
		config.Button1 = buttons[1]
		config.Button2 = buttons[2]
	end
	if onChoice and buttons then
		local callback = Instance.new("BindableFunction")
		callback.OnInvoke = function(choice: string)
			callback:Destroy()
			onChoice(choice)
		end
		config.Callback = callback
	end
	return CoreGui.SetCore("SendNotification", config)
end

return CoreGui
