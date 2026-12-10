--!strict
-- tests for a hypothetical Bank module, through its public functions only, with known literal expected values.
-- run during a playtest with the studio mcp (execute_luau, datamodel_type Server), or from your test runner.
-- swap Bank for your module. the harness is tiny on purpose so it runs anywhere.

local ServerScriptService = game:GetService("ServerScriptService")
local Bank = require(ServerScriptService:WaitForChild("Bank")) :: any

local passed, failed = 0, 0

local function test(name: string, fn: () -> ())
	local ok, err = pcall(function()
		fn()
		return true
	end)
	if ok then
		passed += 1
	else
		failed += 1
		warn("FAIL", name, err)
	end
end

local function expectEqual(actual: any, expected: any, label: string?)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label or "value", tostring(expected), tostring(actual)), 2)
	end
end

test("deposit adds to the balance", function()
	local account = Bank.NewAccount(50)
	Bank.Deposit(account, 100)
	expectEqual(Bank.GetBalance(account), 150)
end)

test("twenty purchases in one frame charge once", function()
	local account = Bank.NewAccount(100)
	local finished = 0
	for _ = 1, 20 do
		task.spawn(function()
			Bank.Purchase(account, "Sword", 100)
			finished += 1
		end)
	end
	while finished < 20 do
		task.wait()
	end
	expectEqual(Bank.GetBalance(account), 0, "balance")
	expectEqual(Bank.CountOwned(account, "Sword"), 1, "swords owned")
end)

test("bad deposit amounts are rejected with a reason", function()
	local badAmounts: {any} = { -5, 0, 0 / 0, math.huge, -math.huge, "100", true, {} }
	for _, amount in badAmounts do
		local account = Bank.NewAccount(50)
		local ok, reason = Bank.Deposit(account, amount)
		expectEqual(ok, false, "ok for " .. tostring(amount))
		assert(type(reason) == "string", "missing reason for " .. tostring(amount))
		expectEqual(Bank.GetBalance(account), 50, "balance after " .. tostring(amount))
	end
end)

test("nil deposit is rejected", function()
	local account = Bank.NewAccount(50)
	local ok = Bank.Deposit(account, nil)
	expectEqual(ok, false)
	expectEqual(Bank.GetBalance(account), 50)
end)

print(string.format("tests: %d passed, %d failed", passed, failed))
