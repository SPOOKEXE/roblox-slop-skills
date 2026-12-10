--!strict
-- PolicyGate (server ModuleScript): per-player PolicyService answers, cached for the session, with a closed
-- default when the call fails. the server checks the gate again inside every gated action; the client only
-- uses a copy to hide buttons.
--   PolicyGate.Start()
--   if not PolicyGate.Allows(player, "PaidRandomItems") then return "unavailable" end
-- copy shown to players says "not available", never why.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

export type Feature =
	"PaidRandomItems" -- loot boxes, gacha, paid spins: anything random bought with Robux or Robux-bought currency
	| "PaidItemTrading" -- trading items bought with Robux or Robux-bought currency
	| "Ads" -- immersive ads
	| "Subscriptions"
	| "CommerceProducts"
	| "ContentSharing" -- user-made text, images or audio other players can see

local FIELD: { [Feature]: string } = {
	PaidRandomItems = "ArePaidRandomItemsRestricted", -- inverted: true means blocked
	PaidItemTrading = "IsPaidItemTradingAllowed",
	Ads = "AreAdsAllowed",
	Subscriptions = "IsEligibleToPurchaseSubscription",
	CommerceProducts = "IsEligibleToPurchaseCommerceProduct",
	ContentSharing = "IsContentSharingAllowed",
}

local FEATURES: { Feature } = { "PaidRandomItems", "PaidItemTrading", "Ads", "Subscriptions", "CommerceProducts", "ContentSharing" }

local INVERTED: { [Feature]: boolean } = { PaidRandomItems = true }

local ATTEMPTS = 3

local cache: { [Player]: { [string]: any } } = {}

local PolicyGate = {}

local function fetch(player: Player): { [string]: any }?
	for attempt = 1, ATTEMPTS do
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and type(info) == "table" then
			return info
		end
		if player.Parent ~= Players then
			return nil
		end
		task.wait(attempt * 2)
	end
	return nil
end

-- yields on first use per player. unknown policy is treated as "not allowed".
function PolicyGate.Allows(player: Player, feature: Feature): boolean
	local info = cache[player] or fetch(player)
	if not info then
		return false
	end
	cache[player] = info
	local value = info[FIELD[feature]]
	if type(value) ~= "boolean" then
		return false
	end
	if INVERTED[feature] then
		return not value
	end
	return value
end

-- a plain table of allowed features, for sending to the client to hide ui.
function PolicyGate.Snapshot(player: Player): { [string]: boolean }
	local out = {}
	for _, feature in FEATURES do
		out[feature] = PolicyGate.Allows(player, feature :: Feature)
	end
	return out
end

function PolicyGate.Start()
	Players.PlayerAdded:Connect(function(player)
		PolicyGate.Allows(player, "Ads") -- warm the cache on join
	end)
	Players.PlayerRemoving:Connect(function(player)
		cache[player] = nil
	end)
end

return PolicyGate
