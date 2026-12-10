--!strict
-- server Script: developer product receipts, granted exactly once, confirmed only after the grant is saved.
-- needs the PlayerData module (session-locked, see player-data.luau). the session lock is what makes this safe
-- when roblox runs the same receipt on two servers at once: only the server holding the lock has data to grant into.
-- grants change the saved record and nothing else, so the receipt id and the reward land in the same save.
-- handlers live in ProductRegistry (product-registry.luau); each owning service registers its own.

local AnalyticsService = game:GetService("AnalyticsService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerData = require(ServerScriptService:WaitForChild("PlayerData"))
local Registry = require(ServerScriptService:WaitForChild("ProductRegistry"))

type Receipt = {
	PurchaseId: string,
	PlayerId: number,
	ProductId: number,
	CurrencySpent: number,
	PlaceIdWherePurchased: number,
}

local LOAD_WAIT = 15 -- a purchase made from the store page can arrive while the player is still loading
local SAVE_WAIT = 20

-- examples. in a real game each service registers its own products, with ids from one shared config,
-- and a ci test asserts Registry.Missing(config ids) is empty.
Registry.Register(1000001, {
	sku = "Cash1000",
	grant = function(data: { [string]: any })
		data.Cash += 1000
	end,
})
Registry.Register(1000002, {
	sku = "StarterPack",
	grant = function(data: { [string]: any })
		data.Cash += 250
		if data.OwnedItems["starter_sword"] then
			data.Cash += 500 -- already owned (store-page buy, second prompt): compensate, never refuse forever
		else
			data.OwnedItems["starter_sword"] = true
		end
	end,
})

local function processReceipt(receipt: Receipt): Enum.ProductPurchaseDecision
	local product = Registry.Get(receipt.ProductId)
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

	-- validate before recording: a refused grant leaves the receipt open and the record untouched
	if product.validate and not table.find(data.ProcessedReceipts, receipt.PurchaseId) then
		local valid, reason = product.validate(data)
		if not valid then
			warn(`[Receipts] {receipt.ProductId} refused for {receipt.PlayerId}: {reason}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end

	local isNew = PlayerData.RecordReceipt(data, receipt.PurchaseId)
	if isNew then
		local ok, err = pcall(function()
			product.grant(data)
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
