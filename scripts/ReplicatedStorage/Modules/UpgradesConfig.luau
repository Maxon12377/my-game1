-- Конфигурация улучшений

local Config = {}

Config.PurchaseCooldown = 0.75
Config.ButtonDistance = 10

Config.SpeedPerLevel = 2
Config.StrengthPerLevel = 1

Config.DoorInteractionDistance = 10
Config.DoorOpenTime = 4

Config.Upgrades = {

	Speed = {

		DisplayName = "Кроссовки",

		Description = "Увеличивают скорость бега",

		DefaultLevel = 0,
		MaxLevel = 10,

		Prices = {
			50,
			120,
			250,
			500,
			900,
			1500,
			2500,
			4000,
			6500,
			10000,
		},

		Color = Color3.fromRGB(0,200,255),

	},

	Strength = {

		DisplayName = "Сила",

		Description = "Уменьшает штраф от веса",

		DefaultLevel = 0,
		MaxLevel = 10,

		Prices = {
			40,
			100,
			220,
			450,
			800,
			1400,
			2300,
			3500,
			5500,
			8500,
		},

		Color = Color3.fromRGB(255,115,50),

	},

	Capacity = {

		DisplayName = "Рюкзак",

		Description = "Позволяет носить больше предметов",

		DefaultLevel = 1,
		MaxLevel = 3,

		Prices = {
			350,
			2000,
		},

		Color = Color3.fromRGB(185,90,255),

	},

	Lockpick = {

		DisplayName = "Отмычка",

		Description = "Открывает новые помещения",

		DefaultLevel = 0,
		MaxLevel = 3,

		Prices = {
			100,
			500,
			2000,
		},

		Color = Color3.fromRGB(255,210,45),

	},

}

-- Проверяем цены

for id, upgrade in pairs(Config.Upgrades) do

	assert(
		#upgrade.Prices == upgrade.MaxLevel - upgrade.DefaultLevel,
		"Ошибка количества цен: " .. id
	)

	for _, price in ipairs(upgrade.Prices) do
		assert(price > 0 and price % 1 == 0)
	end

end

-- Получение улучшения

function Config.GetUpgrade(id)

	return Config.Upgrades[id]

end

-- Начальные уровни

function Config.GetDefaultLevels()

	local levels = {}

	for id, upgrade in pairs(Config.Upgrades) do

		levels[id] = upgrade.DefaultLevel

	end

	return levels

end

-- Цена следующего уровня

function Config.GetNextPrice(id, level)

	local upgrade = Config.Upgrades[id]

	if not upgrade then
		return nil
	end

	if type(level) ~= "number" or level % 1 ~= 0 then
		return nil
	end

	if level >= upgrade.MaxLevel then
		return nil
	end

	if level < upgrade.DefaultLevel then
		return nil
	end

	local index = level - upgrade.DefaultLevel + 1

	return upgrade.Prices[index]

end

-- Проверка максимального уровня

function Config.IsMaxLevel(id, level)

	local upgrade = Config.Upgrades[id]

	if not upgrade then
		return true
	end

	return level >= upgrade.MaxLevel

end

-- Вместимость рюкзака

function Config.GetMaxCarry(level)

	return math.clamp(
		math.floor(level),
		1,
		Config.Upgrades.Capacity.MaxLevel
	)

end

-- Бонус скорости

function Config.GetSpeedBonus(level)

	return math.clamp(
		math.floor(level),
		0,
		Config.Upgrades.Speed.MaxLevel
	) * Config.SpeedPerLevel

end

-- Бонус силы

function Config.GetStrengthBonus(level)

	return math.clamp(
		math.floor(level),
		0,
		Config.Upgrades.Strength.MaxLevel
	) * Config.StrengthPerLevel

end

-- Проверка отмычки

function Config.CanUnlock(level, requiredLevel)

	return level >= requiredLevel

end

return Config