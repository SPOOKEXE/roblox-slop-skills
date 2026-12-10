--!strict
-- PlayerData (server ModuleScript): session-locked player saves on top of ProfileStore.
-- one owner for every player's durable record. other systems read through Get/WaitFor and mutate through
-- their own server functions, never by holding the profile.
--   PlayerData.Start()                      -- once, from the server loader
--   local data = PlayerData.WaitFor(player, 10)
--   PlayerData.SaveAndConfirm(player, function(saved) return saved.Cash >= 100 end, 15)
-- studio uses the mock store unless USE_LIVE_DATA_IN_STUDIO is set, so playtests never touch live saves.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local ProfileStore = require(ServerScriptService:WaitForChild("Packages"):WaitForChild("ProfileStore")) :: any
local Migrations = require((script.Parent :: Instance):WaitForChild("Migrations"))

local STORE_NAME = "PlayerData_v1" -- a new name is a full wipe. change only with a migration plan.
local USE_LIVE_DATA_IN_STUDIO = false

-- new records start here. every field the game reads must exist, so Reconcile can fill old records.
local TEMPLATE = {
	SchemaVersion = Migrations.CURRENT,
	Cash = 0,
	OwnedItems = {} :: { [string]: true },
	PlotUnlocks = {} :: { string }, -- config ids of bought tycoon buttons, rebuilt into instances on load
	ProcessedReceipts = {} :: { string }, -- newest last, trimmed to RECEIPT_HISTORY
	LastSeen = 0, -- os.time() at last save, for capped offline earnings
}

local RECEIPT_HISTORY = 100

local store = ProfileStore.New(STORE_NAME, TEMPLATE)
if RunService:IsStudio() and not USE_LIVE_DATA_IN_STUDIO then
	store = store.Mock
end

local profiles: { [Player]: any } = {}
local loadedEvent = Instance.new("BindableEvent")

local PlayerData = {}

-- fires (player, data) once a player's record is loaded, migrated and reconciled.
PlayerData.Loaded = loadedEvent.Event

local function onPlayerAdded(player: Player)
	local profile = store:StartSessionAsync(tostring(player.UserId), {
		Cancel = function()
			return player.Parent ~= Players -- stop waiting for the lock once they leave
		end,
	})
	if profile == nil then
		player:Kick("Your data could not be loaded. Please rejoin.")
		return
	end

	-- migrate before Reconcile, or Reconcile stamps the template's SchemaVersion onto old data and skips the steps
	if Migrations.Run(profile.Data) == "TooNew" then
		profile:EndSession()
		player:Kick("This server is out of date. Please rejoin.")
		return
	end

	profile:AddUserId(player.UserId) -- links the key to the user for right-to-be-forgotten requests
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick("Your data was opened on another server. Please rejoin.")
		end
	end)

	if player.Parent ~= Players then
		profile:EndSession() -- left while loading: release the lock now, not at the next autosave
		return
	end

	profiles[player] = profile
	loadedEvent:Fire(player, profile.Data)
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if profile then
		profile.Data.LastSeen = os.time()
		profile:EndSession() -- saves and releases the lock. ProfileStore also ends every session on shutdown.
	end
end

function PlayerData.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

-- the live data table, or nil while loading or after the session ended. do not cache it across yields.
function PlayerData.Get(player: Player): { [string]: any }?
	local profile = profiles[player]
	if profile and profile:IsActive() then
		return profile.Data
	end
	return nil
end

-- yields until the record is loaded, the player leaves, or timeout seconds pass.
function PlayerData.WaitFor(player: Player, timeout: number): { [string]: any }?
	local deadline = os.clock() + timeout
	while player.Parent == Players and os.clock() < deadline do
		local data = PlayerData.Get(player)
		if data then
			return data
		end
		task.wait(0.25)
	end
	return PlayerData.Get(player)
end

-- forces a save and waits until the last saved copy passes isSaved. used before confirming purchases.
function PlayerData.SaveAndConfirm(player: Player, isSaved: (saved: { [string]: any }) -> boolean, timeout: number): boolean
	local profile = profiles[player]
	if not (profile and profile:IsActive()) then
		return false
	end
	if profile.LastSavedData and isSaved(profile.LastSavedData) then
		return true
	end
	profile:Save()
	local deadline = os.clock() + timeout
	while os.clock() < deadline and profile:IsActive() do
		task.wait(0.5)
		if profile.LastSavedData and isSaved(profile.LastSavedData) then
			return true
		end
	end
	return false
end

-- records a receipt id in the ring. returns false when it was already recorded (a replayed receipt).
function PlayerData.RecordReceipt(data: { [string]: any }, purchaseId: string): boolean
	local receipts: { string } = data.ProcessedReceipts
	if table.find(receipts, purchaseId) then
		return false
	end
	table.insert(receipts, purchaseId)
	while #receipts > RECEIPT_HISTORY do
		table.remove(receipts, 1)
	end
	return true
end

return PlayerData
