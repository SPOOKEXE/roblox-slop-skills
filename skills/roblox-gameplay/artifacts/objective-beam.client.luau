--!strict
-- ObjectiveBeam (client ModuleScript): a world-space beam from the player's feet to the current objective.
-- the resolver returns the target (from server-approved state such as attributes, never from UI text).
-- it re-resolves twice a second, not every frame, hides near the target or when the player turns it off,
-- and rebuilds on respawn. a screen-edge arrow for off-screen targets belongs to the UI skill.
--
-- usage:
--   ObjectiveBeam.Start(function(): BasePart?
--       local id = TycoonUnlocks.Next(ITEMS, owned, rebirths)
--       return id and plot.Buttons:FindFirstChild(id) :: BasePart?
--   end)
--   ObjectiveBeam.Stop()   -- cutscene, combat, objective done

local Players = game:GetService("Players")

local RESOLVE_EVERY = 0.5 -- seconds between target searches
local HIDE_WITHIN = 8 -- studs. at the target, the beam is clutter.
local COLOR = Color3.fromRGB(255, 210, 60)
local SETTING = "GuidanceEnabled" -- player attribute set by the settings menu

export type Resolver = () -> BasePart?

local player = Players.LocalPlayer
local running = false
local beam: Beam? = nil
local fromAttachment: Attachment? = nil
local toAttachment: Attachment? = nil

local ObjectiveBeam = {}

local function clear()
	for _, item in { beam, fromAttachment, toAttachment } :: { Instance? } do
		if item then
			item:Destroy()
		end
	end
	beam, fromAttachment, toAttachment = nil, nil, nil
end

local function build(root: BasePart)
	clear()
	local from = Instance.new("Attachment")
	from.Position = Vector3.new(0, -2.5, 0) -- feet, so the beam reads as a path on the ground
	from.Parent = root

	local to = Instance.new("Attachment")
	to.Parent = workspace.Terrain -- terrain attachments sit in world space

	local newBeam = Instance.new("Beam")
	newBeam.Attachment0 = from
	newBeam.Attachment1 = to
	newBeam.Color = ColorSequence.new(COLOR)
	newBeam.Transparency = NumberSequence.new(0.2, 0.6)
	newBeam.Width0, newBeam.Width1 = 0.6, 0.6
	newBeam.FaceCamera = true
	newBeam.TextureSpeed = 1
	newBeam.Enabled = false
	newBeam.Parent = root

	beam, fromAttachment, toAttachment = newBeam, from, to
end

function ObjectiveBeam.Start(resolve: Resolver)
	if running then
		return
	end
	running = true
	task.spawn(function()
		while running do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				if not beam or beam.Parent ~= root then
					build(root)
				end
				local target = resolve()
				local show = target ~= nil
					and player:GetAttribute(SETTING) ~= false
					and (target.Position - root.Position).Magnitude > HIDE_WITHIN
				if target and toAttachment then
					toAttachment.WorldPosition = target.Position
				end
				if beam then
					beam.Enabled = show
				end
			end
			task.wait(RESOLVE_EVERY)
		end
		clear()
	end)
end

function ObjectiveBeam.Stop()
	running = false
	clear()
end

return ObjectiveBeam
