--!strict
-- DefinitionAudit: checks authored config rows at boot. every referenced asset exists, every kind has a runtime handler,
-- every kind has its required fields. prints one warning per problem and one summary line.
-- run it in Start with task.defer, and expose Run to an admin command so it can be re-run after edits.
--
-- usage:
--   DefinitionAudit.Run({
--       Name = "Items",
--       Rows = ItemsConfig,                   -- { [id]: { Kind = "Weapon", Model = "IronSword", ... } }
--       AssetFolder = ReplicatedStorage.Assets.Items,
--       Handlers = ItemHandlers,              -- { [kind]: handler }
--       RequiredFields = { Weapon = { "Damage", "Model" } },
--   })

export type Options = {
	Name: string,
	Rows: { [string]: { [string]: any } },
	AssetFolder: Instance?,
	Handlers: { [string]: any }?,
	RequiredFields: { [string]: { string } }?,
}

local DefinitionAudit = {}

function DefinitionAudit.Run(options: Options): number
	local count = 0
	local function report(message: string)
		count += 1
		warn(string.format("[DefinitionAudit:%s] %s", options.Name, message))
	end

	for id, row in options.Rows do
		local model = row.Model
		if options.AssetFolder and type(model) == "string" and not options.AssetFolder:FindFirstChild(model, true) then
			report(string.format("%q references missing asset %q", id, model))
		end

		local kind = row.Kind
		if type(kind) == "string" then
			if options.Handlers and not options.Handlers[kind] then
				report(string.format("%q kind %q has no handler", id, kind))
			end
			local required = options.RequiredFields and options.RequiredFields[kind]
			if required then
				for _, field in required do
					if row[field] == nil then
						report(string.format("%q (%s) is missing %s", id, kind, field))
					end
				end
			end
		end
	end

	print(string.format("[DefinitionAudit:%s] %d problem(s)", options.Name, count))
	return count
end

return DefinitionAudit
