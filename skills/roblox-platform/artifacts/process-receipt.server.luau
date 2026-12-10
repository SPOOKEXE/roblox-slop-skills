--!strict
-- server Script: developer product receipts, granted exactly once, confirmed only after the grant is saved.
-- needs the PlayerData module (session-locked, see player-data.luau). the session lock is what makes this safe
-- when roblox runs the same receipt on two servers at once: only the server holding the lock has data to grant into.
-- grants change the saved record and nothing else, so the receipt id and the reward land in the same save.

local AnalyticsService = game:GetService("AnalyticsService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))

type Receipt = {
	PurchaseId: string,
	PlayerId: number,
	ProductId: number,
	CurrencySpent: number,
	PlaceIdWherePurchased: number,
}

type Product = {
	sku: string, -- analytics item sku, stable forever
	grant: (data: { [string]: any }, player: Player) -> (),
}

local LOAD_WAIT = 15 -- a purchase made from the store page can arrive while the player is still loading
local SAVE_WAIT = 20

-- product id -> grant. replace the ids with your own; ids live in one shared config in a real game.
local PRODUCTS: { [number]: Product } = {
	[1000001] = {
		sku = "Cash1000",
		grant = function(data)
			data.Cash += 1000
		end,
	},
	[1000002] = {
		sku = "StarterPack",
		grant = function(data)
			data.Cash += 250
			data.OwnedItems["starter_sword"] = true
		end,
	},
}

local function processReceipt(receipt: Receipt): Enum.ProductPurchaseDecision
	local product = PRODUCTS[receipt.ProductId]
	if not product then
		warn(`[Receipts] no handler for product {receipt.ProductId}, leaving receipt {receipt.PurchaseId} open`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- retried when they next join any server
	end

	local data = PlayerData.WaitFor(player, LOAD_WAIT)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local isNew = PlayerData.RecordReceipt(data, receipt.PurchaseId)
	if isNew then
		local ok, err = pcall(function()
			product.grant(data, player)
		end)
		if not ok then
			-- the id is already in memory; remove it so a later retry grants instead of skipping
			local index = table.find(data.ProcessedReceipts, receipt.PurchaseId)
			if index then
				table.remove(data.ProcessedReceipts, index)
			end
			warn(`[Receipts] grant failed for {receipt.ProductId}: {err}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end

	local saved = PlayerData.SaveAndConfirm(player, function(savedData)
		return table.find(savedData.ProcessedReceipts, receipt.PurchaseId) ~= nil
	end, SAVE_WAIT)
	if not saved then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- the id stays recorded, so a retry will not grant twice
	end

	if isNew then
		pcall(function()
			AnalyticsService:LogEconomyEvent(
				player,
				Enum.AnalyticsEconomyFlowType.Source,
				"Cash",
				0, -- set to the currency amount the product adds, if any
				data.Cash,
				Enum.AnalyticsEconomyTransactionType.IAP.Name,
				product.sku
			)
		end)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- set exactly once, in one server Script. a second assignment anywhere silently replaces this one.
MarketplaceService.ProcessReceipt = processReceipt :: any
