--!strict
-- render and physics audit: paste into the studio mcp execute_luau in edit mode after a content pass, before
-- measuring frame rate. counts the scene settings that cost frame time for nothing and lists the first offenders
-- with full names. it reads settings only; frame time still comes from a playtest (perf-snapshot.luau).
--   instancing: MeshParts sharing a Name but using different MeshIds (likely duplicate imports, no batching)
--   shadow:     CastShadow on invisible parts or on parts smaller than SMALL_PART on every axis
--   collision:  non-colliding MeshParts on any CollisionFidelity other than Box
--   bothoff:    CanCollide off but CanTouch on (fine for touch zones, otherwise turn CanTouch off too)
--   precise:    MeshParts with RenderFidelity Precise
--   overdraw:   semi-transparent parts (0 < Transparency < 1)
--   unanchored: unanchored parts outside any Humanoid model
--   bigmodel:   Models with more than MAX_MODEL_PARTS parts
--   animsaves:  Animation Editor save folders left in the place (replicated with every clone)
-- also counts decals and textures, particle emitters and shadow-casting lights, which batch poorly or cost per frame.

local SMALL_PART = 2 -- studs; parts this small on every axis rarely need a shadow
local MAX_MODEL_PARTS = 500
local MAX_LISTED = 25
local ROOTS: { Instance } = { workspace, game:GetService("ReplicatedStorage"), game:GetService("ServerStorage") }

local problems: { string } = {}
local counts = {
	instancing = 0,
	shadow = 0,
	collision = 0,
	bothoff = 0,
	precise = 0,
	overdraw = 0,
	unanchored = 0,
	bigmodel = 0,
	animsaves = 0,
}
local info = { decals = 0, emitters = 0, shadowLights = 0, meshIds = 0 }

local function report(kind: string, text: string)
	counts[kind] += 1
	if #problems < MAX_LISTED then
		table.insert(problems, `{kind}: {text}`)
	end
end

local function inHumanoidModel(inst: Instance): boolean
	local model = inst:FindFirstAncestorWhichIsA("Model")
	while model do
		if model:FindFirstChildWhichIsA("Humanoid") then
			return true
		end
		model = model:FindFirstAncestorWhichIsA("Model")
	end
	return false
end

local idsByName: { [string]: { [string]: boolean } } = {}
local allIds: { [string]: boolean } = {}

for _, root in ROOTS do
	local inWorkspace = root == workspace
	for _, inst in root:GetDescendants() do
		if inst.Name == "AnimSaves" then
			report("animsaves", inst:GetFullName())
		end
		if not inWorkspace then
			continue
		end
		if inst:IsA("BasePart") then
			local size = inst.Size
			local small = size.X < SMALL_PART and size.Y < SMALL_PART and size.Z < SMALL_PART
			if inst.CastShadow and (inst.Transparency >= 1 or small) then
				report("shadow", inst:GetFullName())
			end
			if not inst.CanCollide and inst.CanTouch then
				report("bothoff", inst:GetFullName())
			end
			if inst.Transparency > 0 and inst.Transparency < 1 then
				report("overdraw", inst:GetFullName())
			end
			if not inst.Anchored and not inHumanoidModel(inst) then
				report("unanchored", inst:GetFullName())
			end
			if inst:IsA("MeshPart") then
				local ids = idsByName[inst.Name]
				if not ids then
					ids = {}
					idsByName[inst.Name] = ids
				end
				ids[inst.MeshId] = true
				allIds[inst.MeshId] = true
				if not inst.CanCollide and inst.CollisionFidelity ~= Enum.CollisionFidelity.Box then
					report("collision", `{inst:GetFullName()} ({inst.CollisionFidelity.Name})`)
				end
				if inst.RenderFidelity == Enum.RenderFidelity.Precise then
					report("precise", inst:GetFullName())
				end
			end
		elseif inst:IsA("Model") then
			local parts = 0
			for _, d in inst:GetDescendants() do
				if d:IsA("BasePart") then
					parts += 1
				end
			end
			if parts > MAX_MODEL_PARTS then
				report("bigmodel", `{inst:GetFullName()} ({parts} parts)`)
			end
		elseif inst:IsA("Decal") then -- Texture is a Decal subclass
			info.decals += 1
		elseif inst:IsA("ParticleEmitter") then
			info.emitters += 1
		elseif inst:IsA("Light") and inst.Shadows and inst.Enabled then
			info.shadowLights += 1
		end
	end
end

for name, ids in idsByName do
	local n = 0
	for _ in ids do
		n += 1
	end
	if n > 1 then
		report("instancing", `{name} uses {n} different MeshIds`)
	end
end
for _ in allIds do
	info.meshIds += 1
end

local summary = string.format(
	"RENDER instancing=%d shadow=%d collision=%d bothoff=%d precise=%d overdraw=%d unanchored=%d bigmodel=%d animsaves=%d"
		.. " | meshIds=%d decals=%d emitters=%d shadowLights=%d",
	counts.instancing,
	counts.shadow,
	counts.collision,
	counts.bothoff,
	counts.precise,
	counts.overdraw,
	counts.unanchored,
	counts.bigmodel,
	counts.animsaves,
	info.meshIds,
	info.decals,
	info.emitters,
	info.shadowLights
)
return summary .. (if #problems > 0 then "\n" .. table.concat(problems, "\n") else "")
