--!strict
-- ProductRegistry (pure ModuleScript, no roblox services): developer product id -> grant handler.
-- each owning service registers its own products at require time; ProcessReceipt only dispatches.
--   Registry.Register(1000001, { sku = "Cash1000", grant = function(data) Wallet.Add(data, "Cash", 1000, "IAP") end })
--   Registry.Retire(1000009, { sku = "OldPack", grant = function(data) Wallet.Add(data, "Cash", 500, "IAP") end }) -- compensation
--   local product = Registry.Get(receipt.ProductId) -- nil: return NotProcessedYet and warn
-- coverage test (lune or a studio spec), run in ci:
--   assert(#Registry.Missing(ProductConfig.ids()) == 0)
--   assert(#Registry.Unconfigured(ProductConfig.ids()) == 0)
-- what a receipt buys comes from the product id here, or from a purchase record saved before the prompt.
-- never from server memory: the receipt can arrive on another server, after a rejoin or after a crash.

export type Data = { [string]: any }

-- validate must not mutate. grant runs only after validate passed, in the same block with no yield.
export type Product = {
	sku: string, -- analytics item sku, stable forever
	validate: ((data: Data) -> (boolean, string?))?, -- a needed service is not ready: false keeps the receipt open to retry
	grant: (data: Data) -> (),
}

type Entry = Product & { retired: boolean }

local Registry = {}

local entries: { [number]: Entry } = {}

local function add(productId: number, product: Product, retired: boolean)
	assert(entries[productId] == nil, `product {productId} registered twice`)
	entries[productId] = {
		sku = product.sku,
		validate = product.validate,
		grant = product.grant,
		retired = retired,
	}
end

-- a live product. registering the same id twice errors, so two services cannot both claim it.
function Registry.Register(productId: number, product: Product)
	add(productId, product, false)
end

-- a product no longer sold. keep the old grant or a compensation forever: unresolved receipts still arrive.
function Registry.Retire(productId: number, compensation: Product)
	add(productId, compensation, true)
end

function Registry.Get(productId: number): Product?
	return entries[productId]
end

function Registry.IsRetired(productId: number): boolean
	local entry = entries[productId]
	return entry ~= nil and entry.retired
end

-- configured ids with no handler. each one is a receipt stuck on NotProcessedYet forever.
function Registry.Missing(configuredIds: { number }): { number }
	local missing = {}
	for _, id in configuredIds do
		if entries[id] == nil then
			table.insert(missing, id)
		end
	end
	return missing
end

-- live handlers whose id is not in the config: a typo, or a product deleted without Retire.
function Registry.Unconfigured(configuredIds: { number }): { number }
	local configured: { [number]: boolean } = {}
	for _, id in configuredIds do
		configured[id] = true
	end
	local extra = {}
	for id, entry in entries do
		if not entry.retired and not configured[id] then
			table.insert(extra, id)
		end
	end
	return extra
end

return Registry
