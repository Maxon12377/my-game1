-- Конфигурация предметов

local LootConfig = {}

-- Основные параметры

LootConfig.BaseWalkSpeed = 16
LootConfig.MinimumWalkSpeed = 8
LootConfig.DefaultMaxCarry = 1
LootConfig.DefaultRespawnTime = 20
LootConfig.PickupDistance = 8
LootConfig.ServerPickupDistance = 10
LootConfig.DropCooldown = 0.5
LootConfig.PromptActionText = "Украсть"

LootConfig.CarrySpacing = 2.5
LootConfig.CarryHeight = 3.5

-- Редкости

LootConfig.Rarities = {

	Common = {
		DisplayName = "Обычный",
		Color = Color3.fromRGB(200,200,200),
		HoldDuration = 0.3,
	},

	Uncommon = {
		DisplayName = "Необычный",
		Color = Color3.fromRGB(80,255,100),
		HoldDuration = 0.5,
	},

	Rare = {
		DisplayName = "Редкий",
		Color = Color3.fromRGB(50,150,255),
		HoldDuration = 0.7,
	},

	Epic = {
		DisplayName = "Эпический",
		Color = Color3.fromRGB(180,70,255),
		HoldDuration = 0.9,
	},

	Legendary = {
		DisplayName = "Легендарный",
		Color = Color3.fromRGB(255,190,30),
		HoldDuration = 1.2,
	},

	Mythic = {
		DisplayName = "Мифический",
		Color = Color3.fromRGB(255,80,220),
		HoldDuration = 1.6,
	},

}

-- Зоны

LootConfig.Zones = {

	Yard = {
		DisplayName = "Двор",
		RequiredLockpickLevel = 0,
		DefaultRespawnTime = 12,
	},

	Garage = {
		DisplayName = "Гараж",
		RequiredLockpickLevel = 1,
		DefaultRespawnTime = 20,
	},

	Floor1 = {
		DisplayName = "Первый этаж",
		RequiredLockpickLevel = 2,
		DefaultRespawnTime = 30,
	},

	Floor2 = {
		DisplayName = "Второй этаж",
		RequiredLockpickLevel = 3,
		DefaultRespawnTime = 50,
	},

	Basement = {
		DisplayName = "Подвал",
		RequiredLockpickLevel = 3,
		DefaultRespawnTime = 60,
	},

}

-- Все предметы

LootConfig.Items = {

	-- ДВОР

	OldTire = {
		Name = "Старая покрышка",
		Price = 10,
		WeightSlowdown = 1,
		Rarity = "Common",
		ModelName = "OldTire",
		Zone = "Yard",
		SpawnWeight = 45,
	},

	GardenGnome = {
		Name = "Садовый гном",
		Price = 20,
		WeightSlowdown = 2,
		Rarity = "Uncommon",
		ModelName = "GardenGnome",
		Zone = "Yard",
		SpawnWeight = 25,
	},

	WateringCan = {
		Name = "Лейка",
		Price = 15,
		WeightSlowdown = 1,
		Rarity = "Common",
		ModelName = "WateringCan",
		Zone = "Yard",
		SpawnWeight = 30,
	},

	-- ГАРАЖ

	Toaster = {
		Name = "Тостер",
		Price = 45,
		WeightSlowdown = 2,
		Rarity = "Uncommon",
		ModelName = "Toaster",
		Zone = "Garage",
		SpawnWeight = 35,
	},

	Fan = {
		Name = "Вентилятор",
		Price = 60,
		WeightSlowdown = 3,
		Rarity = "Uncommon",
		ModelName = "Fan",
		Zone = "Garage",
		SpawnWeight = 30,
	},

	Microwave = {
		Name = "Микроволновка",
		Price = 95,
		WeightSlowdown = 4,
		Rarity = "Rare",
		ModelName = "Microwave",
		Zone = "Garage",
		SpawnWeight = 15,
	},

	GasCan = {
		Name = "Канистра",
		Price = 80,
		WeightSlowdown = 3,
		Rarity = "Rare",
		ModelName = "GasCan",
		Zone = "Garage",
		SpawnWeight = 20,
	},

	-- ПЕРВЫЙ ЭТАЖ

	OldTV = {
		Name = "Старый телевизор",
		Price = 160,
		WeightSlowdown = 6,
		Rarity = "Rare",
		ModelName = "OldTV",
		Zone = "Floor1",
		SpawnWeight = 45,
	},

	ElectricGuitar = {
		Name = "Электрогитара",
		Price = 210,
		WeightSlowdown = 4,
		Rarity = "Epic",
		ModelName = "ElectricGuitar",
		Zone = "Floor1",
		SpawnWeight = 35,
	},

	CoffeeMachine = {
		Name = "Кофемашина",
		Price = 250,
		WeightSlowdown = 5,
		Rarity = "Epic",
		ModelName = "CoffeeMachine",
		Zone = "Floor1",
		SpawnWeight = 20,
	},

	-- ВТОРОЙ ЭТАЖ

	GamingPC = {
		Name = "Игровой ПК",
		Price = 550,
		WeightSlowdown = 7,
		Rarity = "Epic",
		ModelName = "GamingPC",
		Zone = "Floor2",
		SpawnWeight = 60,
	},

	GoldenToilet = {
		Name = "Золотой унитаз",
		Price = 1000,
		WeightSlowdown = 9,
		Rarity = "Legendary",
		ModelName = "GoldenToilet",
		Zone = "Floor2",
		SpawnWeight = 25,
	},

	SecretSuitcase = {
		Name = "Секретный чемодан",
		Price = 1500,
		WeightSlowdown = 6,
		Rarity = "Legendary",
		ModelName = "SecretSuitcase",
		Zone = "Floor2",
		SpawnWeight = 15,
	},

	-- СЕКРЕТНЫЙ ПОДВАЛ (ЭТАП 14)

	AntiqueSafe = {
		Name = "Старинный сейф",
		Price = 2500,
		WeightSlowdown = 7,
		Rarity = "Epic",
		ModelName = "AntiqueSafe",
		Zone = "Basement",
		SpawnWeight = 30,
	},

	GoldSuitcase = {
		Name = "Чемодан с золотом",
		Price = 3500,
		WeightSlowdown = 6,
		Rarity = "Epic",
		ModelName = "GoldSuitcase",
		Zone = "Basement",
		SpawnWeight = 26,
	},

	DiamondBoris = {
		Name = "Алмазная статуя Бориса",
		Price = 5000,
		WeightSlowdown = 8,
		Rarity = "Legendary",
		ModelName = "DiamondBoris",
		Zone = "Basement",
		SpawnWeight = 20,
	},

	RocketEngine = {
		Name = "Ракетный двигатель",
		Price = 7500,
		WeightSlowdown = 10,
		Rarity = "Legendary",
		ModelName = "RocketEngine",
		Zone = "Basement",
		SpawnWeight = 16,
	},

	DiamondToilet = {
		Name = "Алмазный унитаз",
		Price = 10000,
		WeightSlowdown = 9,
		Rarity = "Legendary",
		ModelName = "DiamondToilet",
		Zone = "Basement",
		SpawnWeight = 12,
	},

	MoonCrystal = {
		Name = "Лунный кристалл",
		Price = 12000,
		WeightSlowdown = 4,
		Rarity = "Mythic",
		ModelName = "MoonCrystal",
		Zone = "Basement",
		SpawnWeight = 14,
		NightOnly = true,
	},

}

-- Генератор случайных предметов

local random = Random.new()

local pools = {}
local weights = {}

for id, item in pairs(LootConfig.Items) do

	assert(LootConfig.Zones[item.Zone], "Неизвестная зона")
	assert(LootConfig.Rarities[item.Rarity], "Неизвестная редкость")
	assert(item.SpawnWeight > 0, "Некорректный вес спавна")

	pools[item.Zone] = pools[item.Zone] or {}
	weights[item.Zone] = weights[item.Zone] or 0

	table.insert(pools[item.Zone], id)

	weights[item.Zone] += item.SpawnWeight

end

function LootConfig.GetItem(id)

	return LootConfig.Items[id]

end

function LootConfig.GetRarity(id)

	return LootConfig.Rarities[id]

end

function LootConfig.GetItemsByZone(zone)

	return table.clone(pools[zone] or {})

end

function LootConfig.GetRandomItem(zone)

	local pool = pools[zone]

	if not pool then
		return nil, nil
	end

	local roll = random:NextNumber(0, weights[zone])

	local total = 0

	for _, id in ipairs(pool) do

		local item = LootConfig.Items[id]

		total += item.SpawnWeight

		if roll < total then
			return id, item
		end

	end

	local id = pool[#pool]

	return id, LootConfig.Items[id]

end

-- Расчёт скорости персонажа

function LootConfig.CalculateWalkSpeed(
	speedLevel,
	strengthLevel,
	totalWeight,
	temporaryBonus
)

	local speed = LootConfig.BaseWalkSpeed
		+ speedLevel * 2
	- math.max(0, totalWeight - strengthLevel)
		+ (temporaryBonus or 0)

	return math.max(LootConfig.MinimumWalkSpeed, speed)

end

return LootConfig