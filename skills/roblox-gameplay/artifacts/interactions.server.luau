--!strict
-- Interactions (server ModuleScript): one entry point for every ProximityPrompt in the game.
-- give a prompt the attribute Interaction = "<handler name>" and register a handler with that name.
-- the server rechecks what the prompt UI cannot guarantee, because exploits can fire any prompt from anywhere:
--   alive character, distance, hold time, per-player cooldown, one use at a time per prompt, and the handler's CanUse.
--
-- usage:
--   Interactions.Register("OpenChest", {
--       Cooldown = 1,
--       CanUse = function(player, prompt) return prompt.Parent:GetAttribute("Opened") ~= true end,
--       Use = function(player, prompt) ... end, -- may yield. the prompt is locked until it returns.
--   })
--   Interactions.Start()

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

export type Handler = {
	Cooldown: number?,
	CanUse: ((player: Player, prompt: ProximityPrompt) -> boolean)?,
	Use: (player: Player, prompt: ProximityPrompt) -> (),
}

local DISTANCE_SLACK = 4 -- studs added to MaxActivationDistance for latency
local HOLD_SLACK = 0.15 -- seconds a hold may come up short for latency

local handlers: { [string]: Handler } = {}
local busy: { [ProximityPrompt]: true } = {}
local lastUse: { [Player]: { [ProximityPrompt]: number } } = {}
-- hold windows from the client's hold events. Ended stays nil while the button is still down.
type Hold = { Began: number, Ended: number? }
local holds: { [Player]: { [ProximityPrompt]: Hold } } = {}

local Interactions = {}

function Interactions.Register(name: string, handler: Handler)
	assert(handlers[name] == nil, `interaction {name} registered twice`)
	handlers[name] = handler
end

local function promptPosition(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	if parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	elseif parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Model") then
		return parent:GetPivot().Position
	end
	return nil
end

local function inReach(player: Player, prompt: ProximityPrompt): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local target = promptPosition(prompt)
	if not (humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") and target) then
		return false
	end
	return (root.Position - target).Magnitude <= prompt.MaxActivationDistance + DISTANCE_SLACK
end

local function onTriggered(prompt: ProximityPrompt, player: Player)
	local name = prompt:GetAttribute("Interaction")
	local handler = if typeof(name) == "string" then handlers[name] else nil
	if not handler or not prompt.Enabled or busy[prompt] then
		return
	end
	if not inReach(player, prompt) then
		return
	end

	local now = os.clock()
	if prompt.HoldDuration > 0 then
		-- a hold is consumed by one trigger, and must have lasted HoldDuration whichever event arrived first.
		local playerHolds = holds[player]
		local hold = playerHolds and playerHolds[prompt]
		if playerHolds then
			playerHolds[prompt] = nil
		end
		if not hold or (hold.Ended or now) - hold.Began < prompt.HoldDuration - HOLD_SLACK then
			return
		end
	end

	local uses = lastUse[player]
	if not uses then
		uses = {}
		lastUse[player] = uses
	end
	local playerUses = uses :: { [ProximityPrompt]: number }
	local last = playerUses[prompt]
	if last and now - last < (handler.Cooldown or 0.5) then
		return
	end
	if handler.CanUse and not handler.CanUse(player, prompt) then
		return
	end

	playerUses[prompt] = now
	busy[prompt] = true
	local ok, err = pcall(function()
		handler.Use(player, prompt)
	end)
	busy[prompt] = nil
	if not ok then
		warn(`interaction {name} failed for {player.Name}: {err}`)
	end
end

function Interactions.Start()
	ProximityPromptService.PromptTriggered:Connect(onTriggered)

	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, player)
		local playerHolds = holds[player] or {}
		playerHolds[prompt] = { Began = os.clock(), Ended = nil }
		holds[player] = playerHolds
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt, player)
		local hold = holds[player] and holds[player][prompt]
		if hold and not hold.Ended then
			hold.Ended = os.clock()
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
		holds[player] = nil
	end)
end

return Interactions
