--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- PROGRESS CONFIG
--==================================================
-- CRAZY_NEIGHBOR_STAGE_13
-- Уровни и опыт
-- Ранги
-- Перерождения
--==================================================

local Config = {}

Config.Version = 1

--==================================================
-- ОПЫТ
--==================================================
-- Опыт начисляется только за успешно
-- проданные предметы (событие LootSold).

Config.XPByRarity = {

	Common = 5,

	Uncommon = 10,

	Rare = 25,

	Epic = 50,

	Legendary = 100,

	Mythic = 250,

}

--==================================================
-- УРОВНИ
--==================================================

Config.MaxLevel = 100

-- Сколько опыта нужно для перехода
-- с уровня level на level + 1

function Config.XPForLevel(level)

	if level >= Config.MaxLevel then

		return 0

	end

	return 40

		+ 12 * (level - 1)

		+ (level - 1) ^ 2

end

-- Денежная награда за новый уровень

function Config.LevelReward(level)

	return 25 * level

end

--==================================================
-- РАНГИ
--==================================================

Config.Ranks = {

	{ Level = 1, Name = "Мелкий воришка" },

	{ Level = 5, Name = "Похититель покрышек" },

	{ Level = 10, Name = "Гаражный бандит" },

	{ Level = 20, Name = "Профессиональный вор" },

	{ Level = 35, Name = "Гроза района" },

	{ Level = 50, Name = "Мастер ограблений" },

	{ Level = 75, Name = "Кошмар Бориса" },

	{ Level = 100, Name = "Легендарный похититель унитазов" },

}

function Config.GetRank(level)

	local current = Config.Ranks[1]

	for _, rank in ipairs(Config.Ranks) do

		if level >= rank.Level then

			current = rank

		end

	end

	return current

end

--==================================================
-- ПЕРЕРОЖДЕНИЕ
--==================================================
-- Сбрасываются: уровень, опыт, деньги,
-- обычные улучшения.
-- Сохраняется: гаджеты, донат, коллекция,
-- достижения, титулы, статистика, награды.

Config.Rebirth = {

	RequiredLevel = 30,

	RequiredMoney = 50_000,

	-- Постоянный бонус к продаже
	-- за каждое перерождение
	BonusPercentPerRebirth = 10,

	-- Защита от повторных нажатий (секунды)
	Cooldown = 3,

}

function Config.GetRebirthPercent(rebirths)

	return rebirths

		* Config.Rebirth.BonusPercentPerRebirth

end

return Config
