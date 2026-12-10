--!strict
-- TagComponents: binds one component per tagged instance and unbinds it when the instance is untagged,
-- destroyed or streamed out. stream in re-binds through the same added signal, so client code needs no
-- separate streaming path. works on server and client.
--
-- usage:
--   TagComponents.Bind("Door", {
--       Root = workspace, -- only instances under this root are bound (skips templates in storage)
--       Bind = function(door: Instance, cleanup: TagComponents.Cleanup)
--           local model = door :: Model
--           cleanup.Connect(model:GetAttributeChangedSignal("Open"), function() ... end)
--           cleanup.Add(function() ... end) -- runs on unbind
--       end,
--   })

local CollectionService = game:GetService("CollectionService")

export type Cleanup = {
	Add: (fn: () -> ()) -> (),
	Connect: (signal: RBXScriptSignal, handler: (...any) -> ()) -> (),
}

export type Options = {
	Root: Instance?,
	Bind: (instance: Instance, cleanup: Cleanup) -> (),
}

type Binding = { tasks: { () -> () } }

local TagComponents = {}

local function runCleanup(binding: Binding)
	-- last in, first out, so later setup that depends on earlier setup is torn down first
	for index = #binding.tasks, 1, -1 do
		local ok, err = pcall(binding.tasks[index] :: (...any) -> ...any)
		if not ok then
			warn("[TagComponents] cleanup failed:", err)
		end
	end
	table.clear(binding.tasks)
end

-- Bind starts the system for one tag and returns a function that stops it and unbinds everything.
function TagComponents.Bind(tag: string, options: Options): () -> ()
	local bindings: { [Instance]: Binding } = {}

	local function unbind(instance: Instance)
		local binding = bindings[instance]
		if binding then
			bindings[instance] = nil
			runCleanup(binding)
		end
	end

	local function bind(instance: Instance)
		if bindings[instance] then
			return -- already bound: added signal and GetTagged can both report the same instance
		end
		if options.Root and not instance:IsDescendantOf(options.Root) then
			return
		end

		local binding: Binding = { tasks = {} }
		bindings[instance] = binding
		local cleanup: Cleanup = {
			Add = function(fn)
				table.insert(binding.tasks, fn)
			end,
			Connect = function(signal, handler)
				local connection = signal:Connect(handler)
				table.insert(binding.tasks, function()
					connection:Disconnect()
				end)
			end,
		}

		-- a component that yields or errors must not block the other instances
		task.spawn(function()
			local ok, err = pcall(options.Bind :: (...any) -> ...any, instance, cleanup)
			if not ok then
				warn(`[TagComponents] {tag} failed to bind {instance:GetFullName()}: {err}`)
			end
			if not ok and bindings[instance] == binding then
				unbind(instance)
			elseif bindings[instance] ~= binding then
				-- unbound while Bind was yielding: tear down whatever it made afterwards
				runCleanup(binding)
			end
		end)
	end

	-- connect first, then sweep, so nothing tagged between the two is missed
	local addedConnection = CollectionService:GetInstanceAddedSignal(tag):Connect(bind)
	local removedConnection = CollectionService:GetInstanceRemovedSignal(tag):Connect(unbind)
	for _, instance in CollectionService:GetTagged(tag) do
		bind(instance)
	end

	return function()
		addedConnection:Disconnect()
		removedConnection:Disconnect()
		for instance in bindings do
			unbind(instance)
		end
	end
end

return TagComponents
