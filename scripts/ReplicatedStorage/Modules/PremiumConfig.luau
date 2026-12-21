--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- PREMIUM CONFIG V2
--==================================================
-- Единая конфигурация Premium Shop
-- Game Pass
-- Developer Products
-- Бонусы продажи
-- Дополнительная вместимость
-- Настройки оформления
--==================================================

-- CRAZY_NEIGHBOR_PREMIUM_11_5
-- CRAZY_NEIGHBOR_PREMIUM_11_6
-- CRAZY_PRODUCTS_SHOP_11_8
-- CRAZY_NEIGHBOR_PREMIUM_11_9_1

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = {}

--==================================================
-- ВЕРСИЯ КОНФИГУРАЦИИ
--==================================================

Config.Version = 2

--==================================================
-- ОСНОВНЫЕ НАСТРОЙКИ
--==================================================

Config.Settings = {

	-- Максимальный суммарный бонус продажи
	MaxSaleBonusPercent = 40,

	-- Максимальная вместимость с пропуском
	MaxPremiumCapacity = 4,

	-- Дополнительный слот доступен
	-- только после полной прокачки рюкзака
	RequireMaxCapacity = true,

	-- Защита от частых нажатий
	PurchaseCooldown = 1,

	-- Количество попыток получения информации
	ProductInfoAttempts = 3,

	-- Длительность уведомления о покупке
	PurchaseNotificationDuration = 3.5,

	-- Анимации карточек магазина
	CardAnimations = true,

	-- Трёхмерные модели товаров
	Enable3DPreview = true,

	-- Отображение информационных сообщений
	DebugInStudio = true,

}

--==================================================
-- ДОСТУПНОСТЬ ПОКУПОК
--==================================================

-- В Studio разрешаем проверять кнопки покупок.
-- В опубликованной игре Developer Products
-- доступны через наш магазин только при
-- PremiumProductsLive == true.

function Config.AreProductsAvailable()

	if RunService:IsStudio() then
		return true
	end

	return ReplicatedStorage:GetAttribute(
		"PremiumProductsLive"
	) == true

end

-- Отдельный переключатель кнопок Game Pass.
-- Не отменяет уже купленные пропуски.

function Config.ArePassPurchasesAvailable()

	if RunService:IsStudio() then
		return true
	end

	return ReplicatedStorage:GetAttribute(
		"PremiumPassesLive"
	) == true

end

--==================================================
-- ПОСТОЯННЫЕ GAME PASS
--==================================================

Config.Passes = {

	--==================================================
	-- VIP THIEF
	--==================================================

	VIP = {

		Id = 2129499409,

		Name = "VIP THIEF",

		Subtitle = "СТАНЬ VIP-ВОРОМ",

		Description =
			"Золотой гараж, корона, VIP-титул и +15% к продаже добычи.",

		Color = Color3.fromRGB(
			255,
			195,
			40
		),

		SecondaryColor = Color3.fromRGB(
			255,
			128,
			25
		),

		Symbol = "VIP",

		Badge = "ПРЕМИУМ",

		Bonus = 0.15,

		BonusPercent = 15,

		Enabled = true,

		ModelName = "VIP",

		OwnedAction = "GarageStyle",

		OwnedText = "НАСТРОИТЬ ГАРАЖ",

		Benefits = {

			"+15% к продаже добычи",

			"Золотая корона",

			"Золотой гараж",

			"Уникальный VIP-титул",

			"Золотое оформление баланса",

		},

	},

	--==================================================
	-- EXTRA MONEY
	--==================================================

	ExtraMoney = {

		Id = 2132357286,

		Name = "EXTRA MONEY",

		Subtitle = "БОЛЬШЕ ДЕНЕГ",

		Description =
			"Получай на 25% больше денег при каждой продаже добычи.",

		Color = Color3.fromRGB(
			70,
			239,
			140
		),

		SecondaryColor = Color3.fromRGB(
			20,
			162,
			98
		),

		Symbol = "+25%",

		Badge = "НАВСЕГДА",

		Bonus = 0.25,

		BonusPercent = 25,

		Enabled = true,

		ModelName = "ExtraMoney",

		OwnedAction = "None",

		OwnedText = "КУПЛЕНО",

		Benefits = {

			"+25% к продаже добычи",

			"Работает вместе с VIP",

			"До +40% суммарного бонуса",

		},

	},

	--==================================================
	-- BIG BACKPACK
	--==================================================

	BigBackpack = {

		Id = 2131451423,

		Name = "BIG BACKPACK",

		Subtitle = "БОЛЬШОЙ РЮКЗАК",

		Description =
			"Дополнительный четвёртый слот после полной прокачки рюкзака.",

		Color = Color3.fromRGB(
			77,
			199,
			255
		),

		SecondaryColor = Color3.fromRGB(
			61,
			105,
			243
		),

		Symbol = "+1",

		Badge = "4 СЛОТА",

		ExtraSlots = 1,

		Enabled = true,

		ModelName = "BigBackpack",

		OwnedAction = "None",

		OwnedText = "КУПЛЕНО",

		Benefits = {

			"Дополнительный слот добычи",

			"До четырёх предметов одновременно",

			"Требуется максимальный уровень рюкзака",

		},

	},

	--==================================================
	-- RAINBOW TRAIL
	--==================================================

	RainbowTrail = {

		Id = 2128881359,

		Name = "RAINBOW TRAIL",

		Subtitle = "РАДУЖНЫЙ СЛЕД",

		Description =
			"Оставляй за собой красивый переливающийся след. Можно отключить.",

		Color = Color3.fromRGB(
			221,
			111,
			255
		),

		SecondaryColor = Color3.fromRGB(
			113,
			68,
			255
		),

		Symbol = "RGB",

		Badge = "ЭФФЕКТ",

		Enabled = true,

		ModelName = "RainbowTrail",

		OwnedAction = "ToggleRainbow",

		OwnedText = "УПРАВЛЕНИЕ",

		Benefits = {

			"Радужный след персонажа",

			"Переливающиеся цвета",

			"Возможность включения и отключения",

		},

	},

	--==================================================
	-- CUSTOM GARAGE
	--==================================================

	CustomGarage = {

		Id = 2129499410,

		Name = "CUSTOM GARAGE",

		Subtitle = "СВОЙ СТИЛЬ",

		Description =
			"Выбирай цвета и эксклюзивное оформление своего гаража.",

		Color = Color3.fromRGB(
			255,
			105,
			182
		),

		SecondaryColor = Color3.fromRGB(
			188,
			51,
			149
		),

		Symbol = "HOME",

		Badge = "КОСМЕТИКА",

		Enabled = true,

		ModelName = "CustomGarage",

		OwnedAction = "GarageStyle",

		OwnedText = "НАСТРОИТЬ ГАРАЖ",

		Benefits = {

			"Дополнительные стили гаража",

			"Неоновое оформление",

			"Сохранение выбранного дизайна",

			"Возможность менять оформление",

		},

	},

}

--==================================================
-- DEVELOPER PRODUCTS
--==================================================

-- ВАЖНО:
-- Данные ниже используются магазином для показа.
-- Награды выдаются только серверным PurchaseService.
-- Клиент не определяет количество выдаваемых денег.

Config.Products = {

	--==================================================
	-- SMALL CASH
	--==================================================

	SmallCash = {

		Id = 3749077298,

		Name = "SMALL CASH",

		Subtitle = "МАЛЕНЬКАЯ ПАЧКА",

		Description = "Получи $500 игровых денег.",

		Color = Color3.fromRGB(
			86,
			230,
			132
		),

		SecondaryColor = Color3.fromRGB(
			27,
			159,
			94
		),

		Symbol = "$500",

		Badge = "ВАЛЮТА",

		Money = 500,

		Enabled = false,

		ModelName = "SmallCash",

		RewardType = "Money",

		RewardText = "$500",

	},

	--==================================================
	-- MEDIUM CASH
	--==================================================

	MediumCash = {

		Id = 3749077431,

		Name = "MEDIUM CASH",

		Subtitle = "СРЕДНЯЯ ПАЧКА",

		Description = "Получи $3 500 игровых денег.",

		Color = Color3.fromRGB(
			64,
			212,
			255
		),

		SecondaryColor = Color3.fromRGB(
			44,
			125,
			255
		),

		Symbol = "$3.5K",

		Badge = "ВАЛЮТА",

		Money = 3500,

		Enabled = false,

		ModelName = "MediumCash",

		RewardType = "Money",

		RewardText = "$3 500",

	},

	--==================================================
	-- BIG CASH
	--==================================================

	BigCash = {

		Id = 3749077553,

		Name = "BIG CASH",

		Subtitle = "БОЛЬШАЯ ПАЧКА",

		Description = "Получи $12 000 игровых денег.",

		Color = Color3.fromRGB(
			255,
			207,
			62
		),

		SecondaryColor = Color3.fromRGB(
			255,
			135,
			32
		),

		Symbol = "$12K",

		Badge = "ВАЛЮТА",

		Money = 12000,

		Enabled = false,

		ModelName = "BigCash",

		RewardType = "Money",

		RewardText = "$12 000",

	},

	--==================================================
	-- TROLL PACK
	--==================================================

	TrollPack = {

		Id = 3749077708,

		Name = "TROLL PACK",

		Subtitle = "НАБОР ТРОЛЛЯ",

		Description =
			"5 бананов, 2 будильника и 1 энергетик.",

		Color = Color3.fromRGB(
			255,
			174,
			63
		),

		SecondaryColor = Color3.fromRGB(
			234,
			81,
			58
		),

		Symbol = "x8",

		Badge = "НАБОР",

		Gadgets = {

			Banana = 5,

			Alarm = 2,

			EnergyDrink = 1,

		},

		Enabled = false,

		ModelName = "TrollPack",

		RewardType = "Gadgets",

		RewardText = "8 ГАДЖЕТОВ",

	},

}

--==================================================
-- КАТЕГОРИИ МАГАЗИНА
--==================================================

Config.Categories = {

	{

		Name = "ГЛАВНАЯ",

		Items = {

			"VIP",

			"RainbowTrail",

			"TrollPack",

			"ExtraMoney",

			"BigBackpack",

			"CustomGarage",

		},

	},

	{

		Name = "ПРОПУСКИ",

		Items = {

			"VIP",

			"ExtraMoney",

			"BigBackpack",

			"RainbowTrail",

			"CustomGarage",

		},

	},

	{

		Name = "ДЕНЬГИ",

		Items = {

			"SmallCash",

			"MediumCash",

			"BigCash",

		},

	},

	{

		Name = "НАБОРЫ",

		Items = {

			"TrollPack",

		},

	},

	{

		Name = "СТИЛЬ",

		Items = {

			"RainbowTrail",

			"CustomGarage",

			"VIP",

		},

	},

}

--==================================================
-- БЫСТРЫЙ ПОИСК ТОВАРОВ ПО ID
--==================================================

local passLookup = {}

local productLookup = {}

local passCount = 0

local productCount = 0

--==================================================
-- ПРОВЕРКА GAME PASS
--==================================================

for key, item in pairs(Config.Passes) do

	assert(
		type(item.Id) == "number"
			and item.Id > 0
			and item.Id % 1 == 0,
		"[PremiumConfig V2] Некорректный Pass ID: "
			.. key
	)

	assert(
		not passLookup[item.Id],
		"[PremiumConfig V2] Повторяющийся Pass ID: "
			.. tostring(item.Id)
	)

	assert(
		type(item.Name) == "string",
		"[PremiumConfig V2] Отсутствует название: "
			.. key
	)

	passLookup[item.Id] = key

	passCount += 1

end

--==================================================
-- ПРОВЕРКА DEVELOPER PRODUCTS
--==================================================

for key, item in pairs(Config.Products) do

	assert(
		type(item.Id) == "number"
			and item.Id > 0
			and item.Id % 1 == 0,
		"[PremiumConfig V2] Некорректный Product ID: "
			.. key
	)

	assert(
		not productLookup[item.Id],
		"[PremiumConfig V2] Повторяющийся Product ID: "
			.. tostring(item.Id)
	)

	assert(
		type(item.Name) == "string",
		"[PremiumConfig V2] Отсутствует название: "
			.. key
	)

	assert(
		not Config.Passes[key],
		"[PremiumConfig V2] Повторяющийся ключ: "
			.. key
	)

	productLookup[item.Id] = key

	productCount += 1

end

--==================================================
-- ПОЛУЧЕНИЕ ТОВАРА ПО КЛЮЧУ
--==================================================

function Config.GetItem(key)

	if Config.Passes[key] then

		return Config.Passes[key], "Pass"

	end

	if Config.Products[key] then

		return Config.Products[key], "Product"

	end

	return nil, nil

end

--==================================================
-- ПОЛУЧЕНИЕ GAME PASS ПО ID
--==================================================

function Config.GetPassById(id)

	local key = passLookup[id]

	if not key then

		return nil, nil

	end

	return key, Config.Passes[key]

end

--==================================================
-- ПОЛУЧЕНИЕ DEVELOPER PRODUCT ПО ID
--==================================================

function Config.GetProductById(id)

	local key = productLookup[id]

	if not key then

		return nil, nil

	end

	return key, Config.Products[key]

end

--==================================================
-- ПОЛУЧЕНИЕ КАТЕГОРИИ
--==================================================

function Config.GetCategory(name)

	for index, category in ipairs(Config.Categories) do

		if category.Name == name then

			return category, index

		end

	end

	return nil, nil

end

--==================================================
-- ПРОВЕРКА КАТЕГОРИЙ
--==================================================

for _, category in ipairs(Config.Categories) do

	assert(
		type(category.Name) == "string",
		"[PremiumConfig V2] Ошибка названия категории"
	)

	local usedKeys = {}

	for _, key in ipairs(category.Items) do

		local item = Config.GetItem(key)

		assert(
			item,
			"[PremiumConfig V2] Товар не найден: "
				.. tostring(key)
		)

		assert(
			not usedKeys[key],
			"[PremiumConfig V2] Повтор товара в категории: "
				.. tostring(key)
		)

		usedKeys[key] = true

	end

end

--==================================================
-- ПРОВЕРКА ДОСТУПНОСТИ ПОКУПКИ
--==================================================

function Config.CanPromptPurchase(key)

	local item, kind = Config.GetItem(key)

	if not item then
		return false
	end

	if kind == "Product" then

		return Config.AreProductsAvailable()
			and item.Enabled == true

	end

	if kind == "Pass" then

		return Config.ArePassPurchasesAvailable()
			and item.Enabled == true

	end

	return false

end

--==================================================
-- ПРОВЕРКА ВЛАДЕНИЯ ПРОПУСКОМ
--==================================================

-- Сервер читает атрибуты, устанавливаемые
-- серверным PremiumManager.
-- Клиент использует эту функцию только для UI.

function Config.HasPass(player, key)

	if not Config.Passes[key] then
		return false
	end

	if typeof(player) ~= "Instance" then
		return false
	end

	if not player:IsA("Player") then
		return false
	end

	return player:GetAttribute(
		"Premium_" .. key
	) == true

end

--==================================================
-- РАСЧЁТ ПРОЦЕНТА БОНУСА ПРОДАЖИ
--==================================================

function Config.CalculateSalePercent(
	hasVIP,
	hasExtraMoney
)

	local percent = 0

	if hasVIP == true then

		percent += Config.Passes.VIP.BonusPercent

	end

	if hasExtraMoney == true then

		percent += Config.Passes.ExtraMoney.BonusPercent

	end

	return math.clamp(

		percent,

		0,

		Config.Settings.MaxSaleBonusPercent

	)

end

--==================================================
-- ПОЛУЧЕНИЕ ПРОЦЕНТА ИГРОКА
--==================================================

function Config.GetSalePercent(player)

	local hasVIP = Config.HasPass(
		player,
		"VIP"
	)

	local hasExtraMoney = Config.HasPass(
		player,
		"ExtraMoney"
	)

	return Config.CalculateSalePercent(

		hasVIP,

		hasExtraMoney

	)

end

--==================================================
-- ТОЧНЫЙ РАСЧЁТ СТОИМОСТИ ПРОДАЖИ
--==================================================

function Config.CalculateSaleAmount(
	basePrice,
	percent
)

	assert(
		type(basePrice) == "number"
			and basePrice >= 0
			and basePrice <= 1_000_000_000_000
			and basePrice % 1 == 0,
		"[PremiumConfig V2] Неверная базовая цена"
	)

	assert(
		type(percent) == "number"
			and percent % 1 == 0,
		"[PremiumConfig V2] Неверный процент"
	)

	percent = math.clamp(

		percent,

		0,

		Config.Settings.MaxSaleBonusPercent

	)

	-- Один раз округляем бонус
	-- от полной стоимости всей добычи.

	local bonus = math.floor(

		(basePrice * percent + 50) / 100

	)

	local total = basePrice + bonus

	return total, bonus, percent

end

--==================================================
-- ПОЛНЫЙ РАСЧЁТ ПРОДАЖИ ИГРОКА
--==================================================

function Config.CalculateSale(
	player,
	basePrice
)

	local percent = Config.GetSalePercent(
		player
	)

	return Config.CalculateSaleAmount(

		basePrice,

		percent

	)

end

--==================================================
-- РАСЧЁТ ВМЕСТИМОСТИ РЮКЗАКА
--==================================================

function Config.CalculateCapacity(

	normalCapacity,

	capacityLevel,

	maxCapacityLevel,

	hasBigBackpack

)

	assert(
		type(normalCapacity) == "number"
			and normalCapacity >= 1
			and normalCapacity % 1 == 0,
		"[PremiumConfig V2] Ошибка вместимости"
	)

	assert(
		type(capacityLevel) == "number"
			and capacityLevel >= 0
			and capacityLevel % 1 == 0,
		"[PremiumConfig V2] Ошибка уровня рюкзака"
	)

	assert(
		type(maxCapacityLevel) == "number"
			and maxCapacityLevel >= 1
			and maxCapacityLevel % 1 == 0,
		"[PremiumConfig V2] Ошибка максимального уровня"
	)

	local capacity = normalCapacity

	if hasBigBackpack == true then

		local canAddSlot =
			not Config.Settings.RequireMaxCapacity
			or capacityLevel >= maxCapacityLevel

		if canAddSlot then

			capacity += Config.Passes.BigBackpack.ExtraSlots

		end

	end

	return math.clamp(

		capacity,

		1,

		Config.Settings.MaxPremiumCapacity

	)

end

--==================================================
-- ПОЛУЧЕНИЕ ВМЕСТИМОСТИ ИГРОКА
--==================================================

function Config.GetMaxCarry(

	player,

	normalCapacity,

	capacityLevel,

	maxCapacityLevel

)

	local hasBigBackpack = Config.HasPass(

		player,

		"BigBackpack"

	)

	return Config.CalculateCapacity(

		normalCapacity,

		capacityLevel,

		maxCapacityLevel,

		hasBigBackpack

	)

end

--==================================================
-- ПРОВЕРКА ДОСТУПА К НАСТРОЙКАМ ГАРАЖА
--==================================================

function Config.CanCustomizeGarage(player)

	return Config.HasPass(player, "VIP")
		or Config.HasPass(player, "CustomGarage")

end

--==================================================
-- ДЕЙСТВИЕ КУПЛЕННОГО ПРОПУСКА
--==================================================

function Config.GetOwnedAction(key)

	local item = Config.Passes[key]

	if not item then
		return "None"
	end

	return item.OwnedAction or "None"

end

--==================================================
-- ОБНОВЛЕНИЕ ДОСТУПНОСТИ ПРОДУКТОВ
--==================================================

local function refreshProducts()

	local productsAvailable =
		Config.AreProductsAvailable()

	for _, product in pairs(Config.Products) do

		product.Enabled = productsAvailable

	end

end

refreshProducts()

ReplicatedStorage:GetAttributeChangedSignal(
	"PremiumProductsLive"
):Connect(refreshProducts)

--==================================================
-- ИНФОРМАЦИЯ О КОНФИГУРАЦИИ
--==================================================

Config.PassCount = passCount

Config.ProductCount = productCount

if RunService:IsStudio()
	and Config.Settings.DebugInStudio then

	print("==========================================")

	print("✅ PREMIUM CONFIG V2 ЗАГРУЖЕН")

	print(
		"✅ Game Pass:",
		Config.PassCount
	)

	print(
		"✅ Developer Products:",
		Config.ProductCount
	)

	print(
		"✅ Категории:",
		#Config.Categories
	)

	print(
		"✅ Максимальный бонус:",
		Config.Settings.MaxSaleBonusPercent,
		"%"
	)

	print(
		"✅ Максимальная вместимость:",
		Config.Settings.MaxPremiumCapacity
	)

	print(
		"✅ Тестовые кнопки продуктов:",
		Config.AreProductsAvailable()
	)

	print(
		"✅ Тестовые кнопки пропусков:",
		Config.ArePassPurchasesAvailable()
	)

	print("==========================================")

end

return Config