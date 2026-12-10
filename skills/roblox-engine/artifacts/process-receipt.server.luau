--!strict
-- developer product purchases, granted exactly once.
-- PlayerData is your session-locked data module (e.g. a ProfileStore wrapper) with:
--   PlayerData.Get(player) -> data table, or nil while not loaded
--   PlayerData.SaveNow(player) -> boolean
-- data.ProcessedReceipts is a { [string]: true } map saved with the player. trim old entries if it grows large.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerData = require(ServerScriptService:WaitForChild("PlayerData")) :: any

local PRODUCT_HANDLERS: { [number]: (player: Player, data: any) -> () } = {
	[0] = function(player, data) -- replace 0 with the product id
		data.Coins += 50
	end,
}

MarketplaceService.ProcessReceipt = function(receipt: { [string]: any })
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- roblox retries when they rejoin
	end

	local data = PlayerData.Get(player)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if data.ProcessedReceipts[receipt.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already granted on an earlier try
	end

	local handler = PRODUCT_HANDLERS[receipt.ProductId]
	if not handler then
		warn("[Receipts] no handler for product", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local ok, err = pcall(function()
		handler(player, data)
		return true
	end)
	if not ok then
		warn("[Receipts] grant failed", receipt.ProductId, err)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	data.ProcessedReceipts[receipt.PurchaseId] = true

	-- only confirm once the grant is saved. if the save fails, roblox retries and the receipt check above stops a double grant.
	if not PlayerData.SaveNow(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end
