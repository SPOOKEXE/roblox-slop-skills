--!strict
-- RewardGrant (pure ModuleScript, no roblox services): spend and grant a multi-part reward in one block,
-- with anything that cannot land saved to the record's unclaimed mailbox instead of lost.
-- used by receipts, daily claims, spins, packs, quests: every place a reward is paid out.
--   local sinks = { Item = InventorySink, Currency = WalletSink } -- adapters over the owner modules
--   local result = RewardGrant.Apply(data, sinks, "daily:20431", parts, spend)
--   if result == "CannotAfford" then return end
-- before a prompt for a pack: if not RewardGrant.AllFit(data, sinks, parts) then show "make room first" end
-- the mailbox is claimed from ui with RewardGrant.Claim(data, sinks, mailId).
-- rules: no yields anywhere in here, so nothing else edits the record between the check and the grant.

export type Data = { [string]: any }

export type Part = {
	kind: string, -- which sink handles it: "Item", "Currency", "Boost"
	id: string, -- config id of the item or currency
	amount: number,
}

-- a sink wraps the owner module of one kind (inventory, wallet). fits must not mutate.
-- fits answers for a batch of parts of its kind together, so 3 items into 2 free slots is false.
export type Sink = {
	fits: (data: Data, parts: { Part }) -> boolean,
	apply: (data: Data, part: Part) -> (),
}

-- what the reward costs (a spin, a daily claim, currency). check must not mutate.
export type Spend = {
	check: (data: Data) -> boolean,
	apply: (data: Data) -> (),
}

export type Mail = {
	id: string, -- unique per reward instance (purchase id, "daily:<day>", "quest:<id>"), dedupes re-delivery
	at: number, -- os.time() when mailed, for sorting
	parts: { Part },
}

export type Result = "Granted" | "Mailed" | "CannotAfford" | "Duplicate"

local RewardGrant = {}

local function mailbox(data: Data): { Mail }
	if data.Mailbox == nil then
		data.Mailbox = {}
	end
	return data.Mailbox
end

local function findMail(data: Data, mailId: string): number?
	for i, mail in mailbox(data) do
		if mail.id == mailId then
			return i
		end
	end
	return nil
end

-- every part has a sink. checked before any mutation so a bad config errors with the record untouched.
local function validate(sinks: { [string]: Sink }, parts: { Part })
	for _, part in parts do
		assert(sinks[part.kind] ~= nil, `no sink for reward kind {part.kind}`)
		assert(part.amount > 0 and part.amount < math.huge, `bad amount for {part.id}`) -- also rejects nan
	end
end

-- true when every part would land right now. use before opening a purchase prompt for a pack.
function RewardGrant.AllFit(data: Data, sinks: { [string]: Sink }, parts: { Part }): boolean
	validate(sinks, parts)
	local byKind: { [string]: { Part } } = {}
	for _, part in parts do
		byKind[part.kind] = byKind[part.kind] or {}
		table.insert(byKind[part.kind], part)
	end
	for kind, batch in byKind do
		if not sinks[kind].fits(data, batch) then
			return false
		end
	end
	return true
end

-- applies each part that fits, one at a time so capacity is counted as parts land. returns the rest.
local function landEach(data: Data, sinks: { [string]: Sink }, parts: { Part }): { Part }
	local leftover: { Part } = {}
	for _, part in parts do
		local sink = sinks[part.kind]
		if sink.fits(data, { part }) then
			sink.apply(data, part)
		else
			table.insert(leftover, part)
		end
	end
	return leftover
end

-- spends (if given) and grants every part in one block. parts that do not fit go to one mail entry.
-- rewardId names the mail entry and catches a repeat while it is still in the mailbox ("Duplicate").
-- it does not remember fully granted rewards: callers dedupe those (receipt ids, lastClaimDay) before calling.
function RewardGrant.Apply(data: Data, sinks: { [string]: Sink }, rewardId: string, parts: { Part }, spend: Spend?): Result
	validate(sinks, parts)
	if findMail(data, rewardId) then
		return "Duplicate"
	end
	if spend and not spend.check(data) then
		return "CannotAfford"
	end

	-- from here on nothing can fail: spend, then each part lands or is mailed.
	if spend then
		spend.apply(data)
	end
	local leftover = landEach(data, sinks, parts)
	if #leftover == 0 then
		return "Granted"
	end
	table.insert(mailbox(data), { id = rewardId, at = os.time(), parts = leftover })
	return "Mailed"
end

-- claims what fits from one mail entry. the rest stays in the mailbox. returns true when the entry is emptied.
function RewardGrant.Claim(data: Data, sinks: { [string]: Sink }, mailId: string): boolean
	local index = findMail(data, mailId)
	if not index then
		return false
	end
	local mail = mailbox(data)[index]
	validate(sinks, mail.parts)
	local left = landEach(data, sinks, mail.parts)
	if #left == 0 then
		table.remove(mailbox(data), index)
		return true
	end
	mail.parts = left
	return false
end

return RewardGrant
