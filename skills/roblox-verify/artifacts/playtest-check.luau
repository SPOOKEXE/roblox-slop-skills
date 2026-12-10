--!strict
-- playtest check: paste into the studio mcp execute_luau during a playtest, once with datamodel_type Server
-- and once with Client. waits for systems to start, runs the named checks, reads this side's output log,
-- and returns one summary line plus the failures and log problems. edit CHECKS and IGNORE per piece.

local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SIDE = if RunService:IsServer() then "server" else "client"
local READY_TIMEOUT = 15

-- each check returns ok plus a detail string. keep them about observable state, not internals.
local CHECKS: { { Name: string, Run: () -> (boolean, string?) } } = {
	{
		Name = "every player has a character",
		Run = function()
			for _, player in Players:GetPlayers() do
				if not player.Character then
					return false, `{player.Name} has no character`
				end
			end
			return #Players:GetPlayers() > 0, `{#Players:GetPlayers()} players`
		end,
	},
	-- { Name = "door opens", Run = function() ... return door:GetAttribute("IsOpen") == true, "IsOpen" end },
}

-- output lines that are known noise in Studio. anything else that is a warning or error gets reported.
local IGNORE = {
	"^Infinite yield possible on 'Players%.[^']*:WaitForChild%(\"PlayerGui\"%)'",
}

-- the folder the system loader marks with Started = true
local function systemsFolder(): Instance?
	if RunService:IsServer() then
		return game:GetService("ServerStorage"):FindFirstChild("Systems")
	end
	local player = Players.LocalPlayer
	local scripts = player and player:FindFirstChild("PlayerScripts")
	return scripts and scripts:FindFirstChild("Systems", true)
end

local started = os.clock()
local folder = systemsFolder()
while folder and folder:GetAttribute("Started") ~= true and os.clock() - started < READY_TIMEOUT do
	task.wait(0.1)
end
local ready = folder == nil or folder:GetAttribute("Started") == true

local lines: { string } = {}
local passed = 0
for _, check in CHECKS do
	local ok, okResult, detail = pcall(check.Run)
	if ok and okResult then
		passed += 1
	else
		local reason = if ok then detail or "false" else tostring(okResult)
		table.insert(lines, `FAIL {check.Name}: {reason}`)
	end
end

local errors, warnings = 0, 0
for _, entry in LogService:GetLogHistory() do
	local message: string = entry.message
	local isError = entry.messageType == Enum.MessageType.MessageError
	local isWarning = entry.messageType == Enum.MessageType.MessageWarning
	if not (isError or isWarning) then
		continue
	end
	local ignored = false
	for _, pattern in IGNORE do
		if message:match(pattern) then
			ignored = true
			break
		end
	end
	if ignored then
		continue
	end
	if isError then
		errors += 1
	else
		warnings += 1
	end
	if #lines < 40 then
		table.insert(lines, `{if isError then "ERROR" else "WARN"} {message:sub(1, 300)}`)
	end
end

local summary = string.format(
	"[playtest %s] ready %s | checks %d/%d | errors %d | warnings %d",
	SIDE,
	if ready then "yes" else "NO",
	passed,
	#CHECKS,
	errors,
	warnings
)
print(summary)
table.insert(lines, 1, summary)
return table.concat(lines, "\n")
