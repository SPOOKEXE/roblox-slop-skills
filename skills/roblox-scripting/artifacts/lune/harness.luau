--!strict
-- Lune test harness: runs pure Luau modules (rules, validators, state machines) outside Studio, with a fake clock.
-- run from the repo root: lune run lune/tests/<name>.test.luau
-- modules that touch instances belong in Studio tests. keep rules pure so they can be tested here.

local fs = require("@lune/fs")
local luau = require("@lune/luau")

local Harness = {}

-- fake time: task.delay jobs and workspace:GetServerTimeNow() run on Harness.Advance, never on a real clock
local now = 0
local jobs: { { At: number, Fn: (...any) -> (), Args: { n: number, [number]: any } } } = {}

local fakeTask = {
	delay = function(seconds: number, fn: (...any) -> (), ...: any)
		table.insert(jobs, { At = now + seconds, Fn = fn, Args = table.pack(...) })
	end,
}
fakeTask.defer = function(fn: (...any) -> (), ...: any)
	fakeTask.delay(0, fn, ...)
end

local fakeWorkspace = {
	GetServerTimeNow = function()
		return now
	end,
}

function Harness.Advance(seconds: number)
	local deadline = now + seconds
	while true do
		table.sort(jobs, function(a, b)
			return a.At < b.At
		end)
		local job = jobs[1]
		if not job or job.At > deadline then
			break
		end
		table.remove(jobs, 1)
		now = job.At
		job.Fn(table.unpack(job.Args, 1, job.Args.n))
	end
	now = deadline
end

function Harness.Now(): number
	return now
end

-- loads a module file with a stubbed environment. `requires` maps names used in require(...) calls to loaded tables.
-- inside the module, write requires as require(script.Parent.Name) or require(script.Parent:WaitForChild("Name")).
function Harness.Load(path: string, requires: { [string]: any }?): any
	local parent = setmetatable({
		WaitForChild = function(_, name: string)
			return assert((requires or {})[name], "missing require " .. name)
		end,
	}, {
		__index = function(_, name: string)
			return assert((requires or {})[name], "missing require " .. name)
		end,
	})
	local env = setmetatable({
		script = { Parent = parent },
		require = function(value: any)
			return value
		end,
		task = fakeTask,
		workspace = fakeWorkspace,
	}, { __index = _G })
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

-- tiny test runner with known-literal expectations
local passed, failed = 0, 0

function Harness.Test(name: string, fn: () -> ())
	local ok, err = pcall(fn :: () -> any)
	if ok then
		passed += 1
	else
		failed += 1
		print("FAIL " .. name .. ": " .. tostring(err))
	end
end

function Harness.Equal(actual: any, expected: any, label: string?)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label or "value", tostring(expected), tostring(actual)), 2)
	end
end

function Harness.Finish()
	print(string.format("%d passed, %d failed", passed, failed))
	if failed > 0 then
		error("tests failed")
	end
end

return Harness
