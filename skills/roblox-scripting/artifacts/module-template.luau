--!strict
-- ModuleName: one line on the module's one job.
-- public: DoMainThing, Init, Start. everything else is private.

local Config = {
	Debug = false, -- prints major branches
	Profile = false, -- wraps expensive paths in MicroProfiler labels
}

export type Thing = {
	Id: string,
}

local Module = {}
Module.Config = Config

local function log(...: any)
	if Config.Debug then
		print("[ModuleName]", ...)
	end
end

local function profileBegin(label: string)
	if Config.Profile then
		debug.profilebegin(label)
	end
end

local function profileEnd()
	if Config.Profile then
		debug.profileend()
	end
end

-- returns ok plus a reason string on failure, so callers and ui can say why
function Module.DoMainThing(thing: Thing): (boolean, string?)
	profileBegin("ModuleName.DoMainThing")

	local ok, reason = true, nil
	if thing.Id == "" then
		ok, reason = false, "MissingId"
	end
	log("DoMainThing", thing.Id, ok, reason)

	profileEnd()
	return ok, reason
end

function Module.Init(_siblings: { [string]: any })
	-- create state. resolve each sibling once into a typed local (Wallet = siblings.Wallet :: Types.WalletApi),
	-- never by string later. a missing sibling errors at boot. no cross-module calls yet.
end

function Module.Start()
	-- connect events and start loops. every module has finished Init by now.
end

return Module
