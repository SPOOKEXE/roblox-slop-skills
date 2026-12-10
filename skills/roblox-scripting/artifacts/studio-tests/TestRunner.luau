--!strict
-- TestRunner: runs every ModuleScript named "<Name>.spec" under a folder, inside a playtest.
-- each spec returns function(t: Context). tests may yield. each test gets its own cleanup list.
--
-- run with the studio mcp execute_luau (datamodel_type Server, or Client for client specs):
--   return require(game.ServerScriptService.Tests.TestRunner).Run(game.ServerScriptService.Tests)
-- optional filter runs only tests whose "<spec> > <test>" name contains it:
--   return require(...).Run(folder, "Bank")

export type Context = {
	test: (name: string, fn: () -> ()) -> (),
	equal: (actual: any, expected: any, label: string?) -> (),
	near: (actual: number, expected: number, tolerance: number, label: string?) -> (),
	throws: (fn: () -> (), label: string?) -> (),
	cleanup: (fn: () -> ()) -> (),
}

type Case = { Name: string, Fn: () -> () }

local TIMEOUT = 10

local TestRunner = {}

local function describe(value: any): string
	return if type(value) == "string" then string.format("%q", value) else tostring(value)
end

local function newContext(specName: string, cases: { Case }, cleanups: { () -> () }): Context
	return {
		test = function(name, fn)
			table.insert(cases, { Name = `{specName} > {name}`, Fn = fn })
		end,
		equal = function(actual, expected, label)
			if actual ~= expected then
				error(`{label or "value"}: expected {describe(expected)}, got {describe(actual)}`, 2)
			end
		end,
		near = function(actual, expected, tolerance, label)
			if math.abs(actual - expected) > tolerance then
				error(`{label or "value"}: expected {expected} +- {tolerance}, got {actual}`, 2)
			end
		end,
		throws = function(fn, label)
			if pcall(fn) then
				error(`{label or "call"}: expected an error`, 2)
			end
		end,
		cleanup = function(fn)
			table.insert(cleanups, fn)
		end,
	}
end

-- runs one test in its own thread so it can yield, with a timeout. returns an error string or nil.
local function runCase(case: Case): string?
	local done, failure = false, nil :: string?
	task.spawn(function()
		xpcall(case.Fn, function(err)
			failure = debug.traceback(tostring(err), 2)
		end)
		done = true
	end)
	local started = os.clock()
	while not done do
		if os.clock() - started > TIMEOUT then
			return `timed out after {TIMEOUT}s`
		end
		task.wait()
	end
	return failure
end

function TestRunner.Run(root: Instance, filter: string?): string
	local passed, failed = 0, 0
	local started = os.clock()

	for _, specModule in root:GetDescendants() do
		if not (specModule:IsA("ModuleScript") and specModule.Name:match("%.spec$")) then
			continue
		end

		local specName = specModule.Name:gsub("%.spec$", "")
		local cases: { Case } = {}
		local cleanups: { () -> () } = {}
		local ok, err = pcall(function()
			(require(specModule) :: any)(newContext(specName, cases, cleanups))
		end)
		if not ok then
			failed += 1
			warn(`[tests] FAIL {specName} (load): {err}`)
			continue
		end

		for _, case in cases do
			if filter and not case.Name:find(filter, 1, true) then
				continue
			end
			local failure = runCase(case)
			for index = #cleanups, 1, -1 do
				pcall(cleanups[index])
			end
			table.clear(cleanups)
			if failure then
				failed += 1
				warn(`[tests] FAIL {case.Name}: {failure}`)
			else
				passed += 1
			end
		end
	end

	local summary = string.format("TESTS passed=%d failed=%d (%.1fs)", passed, failed, os.clock() - started)
	print(summary)
	return summary
end

return TestRunner
