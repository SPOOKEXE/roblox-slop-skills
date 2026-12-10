--!strict
-- SystemLoader: requires every ModuleScript in a folder, then calls Init on all of them, then defers every Start.
-- systems never require each other directly. each Init receives its siblings by name, so a test can pass fakes instead.
-- once every Start has begun, each loaded folder gets the attribute Started = true, so playtest checks can wait for it.
--
-- usage (one Script per side):
--   local SystemLoader = require(ReplicatedStorage.SystemLoader)
--   SystemLoader.Load(ServerStorage.Systems)
--   SystemLoader.Run()
--
-- a system looks like:
--   function System.Init(siblings) Inventory = siblings.Inventory end
--   function System.Start() ... end

type System = {
	Init: ((siblings: { [string]: any }) -> ())?,
	Start: (() -> ())?,
}

local SystemLoader = {}

local loaded: { [string]: System } = {}
local order: { string } = {}
local folders: { Instance } = {}

function SystemLoader.Load(folder: Instance)
	table.insert(folders, folder)
	for _, child in folder:GetChildren() do
		if child:IsA("ModuleScript") then
			if loaded[child.Name] then
				error(string.format("duplicate system %q in %s", child.Name, folder:GetFullName()))
			end
			loaded[child.Name] = require(child) :: any
			table.insert(order, child.Name)
		end
	end
end

function SystemLoader.Run()
	for _, name in order do
		local system = loaded[name]
		if system.Init then
			local siblings: { [string]: any } = {}
			for otherName, other in loaded do
				if otherName ~= name then
					siblings[otherName] = other
				end
			end
			system.Init(siblings)
		end
	end
	for _, name in order do
		local start = loaded[name].Start
		if start then
			task.defer(start)
		end
	end
	task.defer(function()
		for _, folder in folders do
			folder:SetAttribute("Started", true)
		end
	end)
end

return SystemLoader
