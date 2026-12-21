-- CRAZY_PRODUCTS_SHOP_11_8
-- CRAZY_NEIGHBOR_PREMIUM_11_6
-- CRAZY_NEIGHBOR_PREMIUM_11_5
--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- PREMIUM CONFIG V1
--==================================================

local Config = {}

--==================================================
-- ПОСТОЯННЫЕ ПРОПУСКИ
--==================================================

Config.Passes = {

	VIP = {

		Id = 2129499409,

		Name = "VIP THIEF",

		Subtitle = "СТАНЬ VIP-ВОРОМ",

		Description = "Золотой гараж, корона, VIP-титул и +15% к продаже добычи.",

		Color = Color3.fromRGB(255, 195, 40),

		SecondaryColor = Color3.fromRGB(255, 128, 25),

		Symbol = "VIP",

		Badge = "ПРЕМИУМ",

		Bonus = 0.15,

		Enabled = true,

	},

	ExtraMoney = {

		Id = 2132357286,

		Name = "EXTRA MONEY",

		Subtitle = "БОЛЬШЕ ДЕНЕГ",

		Description = "Получай на 25% больше денег при каждой продаже добычи.",

		Color = Color3.fromRGB(70, 239, 140),

		SecondaryColor = Color3.fromRGB(20, 162, 98),

		Symbol = "+25%",

		Badge = "НАВСЕГДА",

		Bonus = 0.25,

		Enabled = true,

	},

	BigBackpack = {

		Id = 2131451423,

		Name = "BIG BACKPACK",

		Subtitle = "БОЛЬШОЙ РЮКЗАК",

		Description = "Дополнительный четвёртый слот после полной прокачки рюкзака.",

		Color = Color3.fromRGB(77, 199, 255),

		SecondaryColor = Color3.fromRGB(61, 105, 243),

		Symbol = "+1",

		Badge = "4 СЛОТА",

		ExtraSlots = 1,

		Enabled = true,

	},

	RainbowTrail = {

		Id = 2128881359,

		Name = "RAINBOW TRAIL",

		Subtitle = "РАДУЖНЫЙ СЛЕД",

		Description = "Оставляй за собой красивый переливающийся след. Можно отключить.",

		Color = Color3.fromRGB(221, 111, 255),

		SecondaryColor = Color3.fromRGB(113, 68, 255),

		Symbol = "RGB",

		Badge = "ЭФФЕКТ",

		Enabled = true,

	},

	CustomGarage = {

		Id = 2129499410,

		Name = "CUSTOM GARAGE",

		Subtitle = "СВОЙ СТИЛЬ",

		Description = "Выбирай цвета и эксклюзивное оформление своего гаража.",

		Color = Color3.fromRGB(255, 105, 182),

		SecondaryColor = Color3.fromRGB(188, 51, 149),

		Symbol = "HOME",

		Badge = "КОСМЕТИКА",

		Enabled = true,

	},

}

--==================================================
-- ПОВТОРНЫЕ ПОКУПКИ
--==================================================

Config.Products = {

	SmallCash = {

		Id = 3749077298,

		Name = "SMALL CASH",

		Subtitle = "МАЛЕНЬКАЯ ПАЧКА",

		Description = "Получи $500 игровых денег.",

		Color = Color3.fromRGB(86, 230, 132),

		SecondaryColor = Color3.fromRGB(27, 159, 94),

		Symbol = "$500",

		Badge = "ВАЛЮТА",

		Money = 500,

		Enabled = false,

	},

	MediumCash = {

		Id = 3749077431,

		Name = "MEDIUM CASH",

		Subtitle = "СРЕДНЯЯ ПАЧКА",

		Description = "Получи $3 500 игровых денег.",

		Color = Color3.fromRGB(64, 212, 255),

		SecondaryColor = Color3.fromRGB(44, 125, 255),

		Symbol = "$3.5K",

		Badge = "ВАЛЮТА",

		Money = 3500,

		Enabled = false,

	},

	BigCash = {

		Id = 3749077553,

		Name = "BIG CASH",

		Subtitle = "БОЛЬШАЯ ПАЧКА",

		Description = "Получи $12 000 игровых денег.",

		Color = Color3.fromRGB(255, 207, 62),

		SecondaryColor = Color3.fromRGB(255, 135, 32),

		Symbol = "$12K",

		Badge = "ВАЛЮТА",

		Money = 12000,

		Enabled = false,

	},

	TrollPack = {

		Id = 3749077708,

		Name = "TROLL PACK",

		Subtitle = "НАБОР ТРОЛЛЯ",

		Description = "5 бананов, 2 будильника и 1 энергетик.",

		Color = Color3.fromRGB(255, 174, 63),

		SecondaryColor = Color3.fromRGB(234, 81, 58),

		Symbol = "x8",

		Badge = "НАБОР",

		Gadgets = {

			Banana = 5,

			Alarm = 2,

			EnergyDrink = 1,

		},

		Enabled = false,

	},

}

--==================================================
-- ВКЛАДКИ МАГАЗИНА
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
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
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

function Config.GetPassById(id)

	for key, item in pairs(Config.Passes) do

		if item.Id == id then

			return key, item

		end

	end

	return nil, nil

end

function Config.GetProductById(id)

	for key, item in pairs(Config.Products) do

		if item.Id == id then

			return key, item

		end

	end

	return nil, nil

end

-- Developer Products.
-- До завершения тестирования разрешены только в Studio.

local productsAvailable =
	game:GetService("RunService"):IsStudio()
	or game:GetService("ReplicatedStorage"):GetAttribute(
		"PremiumProductsLive"
	) == true

for _, product in pairs(Config.Products) do

	product.Enabled = productsAvailable

end

return Config
