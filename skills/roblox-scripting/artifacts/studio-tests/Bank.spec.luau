--!strict
-- Bank.spec: Studio spec for a hypothetical Bank module, run by TestRunner.luau.
-- tests go through the public functions only, with known literal expected values.
-- save as ServerScriptService.Tests.Bank.spec and swap Bank for your module.

local TestRunner = require("./TestRunner")
local Bank = require("../Bank") :: any

return function(t: TestRunner.Context)
	t.test("deposit adds to the balance", function()
		local account = Bank.NewAccount(50)
		Bank.Deposit(account, 100)
		t.equal(Bank.GetBalance(account), 150)
	end)

	t.test("twenty purchases in one frame charge once", function()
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
		t.equal(Bank.GetBalance(account), 0, "balance")
		t.equal(Bank.CountOwned(account, "Sword"), 1, "swords owned")
	end)

	t.test("bad deposit amounts are refused with a reason and change nothing", function()
		local badAmounts: { any } = { -5, 0, 0 / 0, math.huge, -math.huge, "100", true, {}, Vector3.one }
		for _, amount in badAmounts do
			local account = Bank.NewAccount(50)
			local ok, reason = Bank.Deposit(account, amount)
			t.equal(ok, false, `ok for {amount}`)
			t.equal(type(reason), "string", `reason for {amount}`)
			t.equal(Bank.GetBalance(account), 50, `balance after {amount}`)
		end
	end)

	t.test("nil deposit is refused", function()
		local account = Bank.NewAccount(50)
		t.equal(Bank.Deposit(account, nil), false)
		t.equal(Bank.GetBalance(account), 50)
	end)
end
