-- ArtifactConfig (ModuleScript): ReplicatedStorage
-- Пассивные бонусы. Цены и значения можно менять: сервер и магазин читают эту таблицу.
local ArtifactConfig = {}

ArtifactConfig.List = {
	{ id = "vest", name = "Obsidian Vest", symbol = "🛡", description = "+25 max health", health = 25, coins = 2500, cash = 5 },
	{ id = "boots", name = "Sprint Boots", symbol = "👟", description = "+3 walk speed", speed = 3, coins = 2000, cash = 4 },
	{ id = "springs", name = "Jump Springs", symbol = "🌀", description = "Higher jumps", jump = 10, coins = 1500, cash = 3 },
}

ArtifactConfig.ById = {}
for _, artifact in ipairs(ArtifactConfig.List) do
	ArtifactConfig.ById[artifact.id] = artifact
end

return ArtifactConfig
