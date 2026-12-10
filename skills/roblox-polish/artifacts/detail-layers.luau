--!strict
-- DetailLayers (client ModuleScript): switch each small-detail layer on or off for this player.
-- used for screenshots that prove each layer helps, and for low-end graphics settings.
-- tag instances with "DetailLayer:<Name>" (e.g. "DetailLayer:Particles" on a ParticleEmitter or its parent model).
-- motion layers driven by scripts read DetailLayers.IsEnabled(name) instead.

local CollectionService = game:GetService("CollectionService")

local LAYERS = { "Particles", "Lights", "Decals", "SmallProps", "Motion" }

local DetailLayers = {}

local enabled: { [string]: boolean } = {}

local function applyTo(instance: Instance, on: boolean)
	if instance:IsA("ParticleEmitter") then
		instance.Enabled = on
	elseif instance:IsA("Beam") then
		instance.Enabled = on
	elseif instance:IsA("Trail") then
		instance.Enabled = on
	elseif instance:IsA("Light") then
		instance.Enabled = on
	elseif instance:IsA("Decal") then
		-- remember the authored transparency once, so turning the layer back on restores it
		if instance:GetAttribute("DetailBaseTransparency") == nil then
			instance:SetAttribute("DetailBaseTransparency", instance.Transparency)
		end
		instance.Transparency = if on then instance:GetAttribute("DetailBaseTransparency") :: number else 1
	elseif instance:IsA("BasePart") then
		instance.LocalTransparencyModifier = if on then 0 else 1
	end
end

local function apply(tagged: Instance, on: boolean)
	applyTo(tagged, on)
	for _, descendant in tagged:GetDescendants() do
		applyTo(descendant, on)
	end
end

function DetailLayers.IsEnabled(layer: string): boolean
	return enabled[layer] ~= false
end

function DetailLayers.Set(layer: string, on: boolean)
	enabled[layer] = on
	for _, tagged in CollectionService:GetTagged("DetailLayer:" .. layer) do
		apply(tagged, on)
	end
end

function DetailLayers.Start()
	for _, layer in LAYERS do
		local tag = "DetailLayer:" .. layer
		-- instances streaming in later get the current setting
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(tagged)
			apply(tagged, DetailLayers.IsEnabled(layer))
		end)
		DetailLayers.Set(layer, DetailLayers.IsEnabled(layer))
	end
end

return DetailLayers
