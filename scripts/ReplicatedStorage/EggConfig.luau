-- ModuleScript с именем EggConfig -> ReplicatedStorage
local Config = {}

-- true  = загружена одна картинка со всеми 32 яйцами на чёрном фоне
-- false = загружены две прозрачные половины eggs_roblox_1 и eggs_roblox_2
Config.FULL_SHEET = false

Config.ATLAS_1 = 102554997397926 -- eggs_roblox_1.png
Config.ATLAS_2 = 90344045066979 -- eggs_roblox_2.png

Config.DROP_CHANCE = 2 -- шанс в процентах, что тап даст яйцо

-- сколько одинаковых яиц нужно на апгрейд в следующее
-- (по рядам: обычные, необычные, редкие, мифические)
Config.UPGRADE_COST = { 10, 15, 20, 25 }

Config.RARITIES = {
	{ name = "Обычное", color = Color3.fromRGB(200, 200, 200) },
	{ name = "Необычное", color = Color3.fromRGB(100, 220, 100) },
	{ name = "Редкое", color = Color3.fromRGB(80, 170, 255) },
	{ name = "Мифическое", color = Color3.fromRGB(255, 180, 40) },
}

-- порядок как на спрайт-листе: слева направо, сверху вниз
-- weight из 10 000 000: чем меньше, тем реже
local list = {
	{ "Меловое", 2000000 }, { "Кремовое", 1700000 }, { "Крапчатое", 1400000 }, { "Мятное", 1200000 },
	{ "Пыльно-синее", 1000000 }, { "Терракотовое", 750000 }, { "Деревянное", 550000 }, { "Алюминиевое", 400000 },

	{ "Аварийное", 250000 }, { "Карбоновое", 190000 }, { "Камуфляжное", 150000 }, { "Тай-дай", 110000 },
	{ "Клетчатое", 80000 }, { "Комиксовое", 55000 }, { "Джинсовое", 40000 }, { "Фарфоровое", 25000 },

	{ "Медное", 25000 }, { "Хромовое", 19000 }, { "Нефритовое", 15000 }, { "Янтарное", 11000 },
	{ "Ледяное", 8000 }, { "Магмовое", 6000 }, { "Замшелое", 4000 }, { "Жемчужное", 2000 },

	{ "Кибернеоновое", 3500 }, { "Аметистовое", 2500 }, { "Токсичное", 1700 }, { "Королевское", 1100 },
	{ "Затмение", 600 }, { "Солнечное", 350 }, { "Галактическое", 200 }, { "Голографическое", 50 },
}

Config.EGGS = {}
Config.TOTAL_WEIGHT = 0
for i, info in ipairs(list) do
	local column = (i - 1) % 8
	local row = math.floor((i - 1) / 8)
	Config.EGGS[i] = {
		id = i,
		name = info[1],
		weight = info[2],
		rarity = Config.RARITIES[row + 1],
		cost = Config.UPGRADE_COST[row + 1],
		atlas = column < 4 and 1 or 2,
		offset = Vector2.new((column % 4) * 256, row * 256),
	}
	Config.TOTAL_WEIGHT += info[2]
end

function Config.apply(image, id)
	local egg = Config.EGGS[id]
	if Config.FULL_SHEET then
		-- Roblox уменьшает лист 2048x1024 до 1024x512, поэтому клетка 128
		local column = (id - 1) % 8
		local row = math.floor((id - 1) / 8)
		image.Image = "rbxassetid://" .. string.format("%.0f", Config.ATLAS_1)
		image.ImageRectSize = Vector2.new(128, 128)
		image.ImageRectOffset = Vector2.new(column * 128, row * 128)
	else
		local atlas = egg.atlas == 1 and Config.ATLAS_1 or Config.ATLAS_2
		image.Image = "rbxassetid://" .. string.format("%.0f", atlas)
		image.ImageRectSize = Vector2.new(256, 256)
		image.ImageRectOffset = egg.offset
	end
end

return Config