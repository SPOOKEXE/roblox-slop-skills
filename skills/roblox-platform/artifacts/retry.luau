--!strict
-- Retry (shared server ModuleScript): wraps one yielding platform call (data store, memory store, badge, http)
-- in pcall with capped exponential backoff, jitter, a give-up limit, and an optional data store budget wait.
--   local ok, value, err = Retry.Call("load " .. key, function()
--       return store:GetAsync(key)
--   end, { budget = Enum.DataStoreRequestType.GetAsync })
-- never wrap a call that grants something unless the grant is idempotent: a failed write may still have landed.

local DataStoreService = game:GetService("DataStoreService")

export type Options = {
	attempts: number?, -- total tries, default 5
	baseDelay: number?, -- seconds before the 2nd try, doubles each time, default 1
	maxDelay: number?, -- cap per wait, default 16
	budget: Enum.DataStoreRequestType?, -- wait for this server budget before each try
	budgetWait: number?, -- max seconds to wait for budget, default 10
}

local Retry = {}

Retry.debug = false

-- data store errors start with a numeric code ("104: Cannot store ..."). these will fail the same way every time.
local PERMANENT_CODES: { [number]: true } = {
	[101] = true, -- empty key
	[102] = true, -- key over 50 chars
	[103] = true, -- value type not allowed
	[104] = true, -- value does not serialize
	[105] = true, -- value over 4 MB
	[106] = true, -- bad ordered store bounds or page size
	[107] = true,
	[403] = true, -- studio api access off
	[509] = true, -- writes blocked on personal servers
}

local PERMANENT_TEXT = { "not allowed", "Unauthorized", "Studio", "too large", "ItemValueSizeTooLarge", "InvalidRequest" }

-- true when retrying cannot help, so callers stop at once instead of burning budget.
function Retry.IsPermanent(err: string): boolean
	local code = tonumber(string.match(err, "^(%d+):"))
	if code and PERMANENT_CODES[code] then
		return true
	end
	for _, needle in PERMANENT_TEXT do
		if string.find(err, needle, 1, true) then
			return true
		end
	end
	return false
end

local function waitForBudget(requestType: Enum.DataStoreRequestType, maxWait: number)
	local deadline = os.clock() + maxWait
	while DataStoreService:GetRequestBudgetForRequestType(requestType) <= 0 and os.clock() < deadline do
		task.wait(0.5)
	end
end

-- returns (true, value, nil) on success, (false, nil, lastError) after the last try or a permanent error.
function Retry.Call<T>(label: string, fn: () -> T, options: Options?): (boolean, T?, string?)
	local opts: Options = options or {}
	local attempts = opts.attempts or 5
	local delay = opts.baseDelay or 1
	local maxDelay = opts.maxDelay or 16
	local lastError = "no attempts made"

	for attempt = 1, attempts do
		if opts.budget then
			waitForBudget(opts.budget, opts.budgetWait or 10)
		end
		local ok, result = pcall(fn)
		if ok then
			return true, result, nil
		end
		lastError = tostring(result)
		if Retry.IsPermanent(lastError) then
			warn(`[Retry] {label} failed permanently: {lastError}`)
			return false, nil, lastError
		end
		if attempt < attempts then
			local waitTime = math.min(delay, maxDelay) * (0.75 + math.random() * 0.5)
			if Retry.debug then
				print(`[Retry] {label} try {attempt} failed, waiting {string.format("%.1f", waitTime)}s: {lastError}`)
			end
			task.wait(waitTime)
			delay *= 2
		end
	end

	warn(`[Retry] {label} gave up after {attempts} tries: {lastError}`)
	return false, nil, lastError
end

return Retry
