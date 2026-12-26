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
Config.UPGRADE_COST = { 15, 12, 8, 5 }

Config.RARITIES = {
	{ name = "Обычное", color = Color3.fromRGB(200, 200, 200) },
	{ name = "Необычное", color = Color3.fromRGB(100, 220, 100) },
	{ name = "Редкое", color = Color3.fromRGB(80, 170, 255) },
	{ name = "Мифическое", color = Color3.fromRGB(255, 180, 40) },
	{ name = "Божественное", color = Color3.fromRGB(255, 50, 75) },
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
	-- после питомца в той же картинке могло остаться 3D окошко
	local old = image:FindFirstChild("Pet3D")
	if old then old:Destroy() end
	if egg.secret then
		image.Image = "rbxassetid://" .. string.format("%.0f", Config.ATLAS_RED)
		image.ImageRectSize = Vector2.new(256, 256)
		image.ImageRectOffset = egg.offset
	elseif Config.FULL_SHEET then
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

-- ===== ЭКОНОМИКА =====
-- за сколько монет игра выкупает яйцо (порядок как в списке яиц)
-- цена следующего яйца всегда меньше, чем стоят яйца, потраченные на апгрейд,
-- поэтому заработать на "апгрейд и продажа" нельзя
local prices = {
	1, 1, 1, 1, 1, 2, 2, 3,
	5, 6, 7, 9, 11, 14, 17, 22,
	50, 60, 75, 90, 110, 140, 180, 240,
	500, 650, 850, 1100, 1600, 2400, 3500, 8000,
}
for i, egg in ipairs(Config.EGGS) do
	egg.price = prices[i]
end

-- ===== 10 БОЖЕСТВЕННЫХ (КРАСНЫХ) ЯИЦ =====
Config.ATLAS_RED = 128200214218510 -- загрузи eggs_red.png и впиши сюда ID картинки
Config.RED_WEIGHT = 1 -- вес каждого: больше число = чаще падают
Config.TEST_RED = false -- true: только в Studio выдаёт все красные яйца и питомцев, прогресс не сохраняется

for i, name in ipairs({ "Пламенное", "Чешуйчатое", "Павлинье", "Грозовое", "Рубиновое",
	"Пучинное", "Вулканическое", "Ангельское", "Демоническое", "Императорское" }) do
	Config.EGGS[32 + i] = {
		id = 32 + i,
		name = name,
		weight = Config.RED_WEIGHT,
		rarity = Config.RARITIES[5],
		secret = true, -- только за тапы: не апгрейд, не рулетка, не сундук, не выкуп
		price = 100000, -- подсказка цены для аукциона
		offset = Vector2.new((i - 1) % 4 * 256, (i - 1) // 4 * 256),
	}
	Config.TOTAL_WEIGHT += Config.RED_WEIGHT
end

-- улучшение "удача": +0.25% к шансу яйца за каждый уровень
Config.LUCK_BONUS = 0.25
Config.LUCK_COSTS = { 1000, 3000, 8000, 20000, 50000 }

-- сколько монет в сутки можно получить, продавая яйца самой игре
-- (на аукцион это ограничение не действует)
Config.DAILY_SELL_LIMIT = 1500

-- плюшки магазина: временные бусты и сундук
Config.BOOSTS = {
	{ id = "double", name = "🍀 Двойная удача", info = "Яйца падают в 2 раза чаще", cost = 400, time = 300 },
	{ id = "magnet", name = "🧲 Магнит редких", info = "Редкие и мифические x3", cost = 600, time = 300 },
	{ id = "auto", name = "🤖 Автотапер", info = "Тапает сам, 4 раза в секунду", cost = 300, time = 300 },
}
-- сундук сразу даёт яйцо не ниже необычного (стоит дороже, чем в среднем окупается)
Config.CHEST_COST = 300

-- аукцион
Config.TAX = 0.10 -- комиссия с продажи, эти монеты исчезают из игры
Config.MAX_PRICE = 1000000
Config.DURATIONS = { 300, 1800, 7200 } -- 5 минут, 30 минут, 2 часа
Config.MAX_LOTS = 3 -- своих лотов одновременно
Config.MAX_BIDS = 3 -- торгов, в которых участвуешь, одновременно
Config.SNIPE_TIME = 10 -- ставка в конце продлевает торги до стольких секунд

-- ===== РУЛЕТКА =====
Config.ROULETTE_RATE = 0.9 -- меньше 1, чтобы на рулетке нельзя было зарабатывать
Config.ROULETTE_MAX = 0.75 -- самый большой шанс

-- шанс от 0 до 1; ставить можно только на яйцо дороже своего
function Config.rouletteChance(betId, targetId, count)
	local bet, target = Config.EGGS[betId], Config.EGGS[targetId]
	if bet.secret or target.secret or target.price <= bet.price then return 0 end
	return math.min(Config.ROULETTE_MAX, bet.price * count / target.price * Config.ROULETTE_RATE)
end

-- сколько яиц имеет смысл положить: больше шанс уже не поднимут
function Config.rouletteMaxCount(betId, targetId)
	return math.ceil(Config.ROULETTE_MAX * Config.EGGS[targetId].price / (Config.EGGS[betId].price * Config.ROULETTE_RATE))
end

-- ===== ЕЖЕДНЕВНЫЕ НАГРАДЫ И ЗАДАНИЯ (сутки по UTC) =====
Config.DAILY_REWARDS = { 40, 60, 80, 100, 130, 160, 250 } -- дни серии, после 7-го по кругу
Config.DAILY_CHEST_DAY = 7 -- в этот день ещё и яйцо не ниже необычного
Config.DAILY_REWARD_TAPS = 100 -- столько тапов нужно, чтобы забрать награду дня

Config.TASKS = {
	{ id = "tap1", name = "Сделай 500 тапов", stat = "taps", goal = 500, reward = 40 },
	{ id = "tap2", name = "Сделай 2500 тапов", stat = "taps", goal = 2500, reward = 100 },
	{ id = "drop", name = "Выбей 15 яиц", stat = "drops", goal = 15, reward = 70 },
	{ id = "spin", name = "Крутани улучшитель 3 раза", stat = "spins", goal = 3, reward = 50 },
}
Config.ALL_TASKS_BONUS = 80 -- за все задания сразу

-- ===== УРОВЕНЬ ЗА ТАПЫ =====
-- с уровня L на L+1 нужно 200 * L тапов: 200, 400, 600...
Config.MAX_LEVEL = 100

-- сколько всего тапов нужно для уровня
function Config.levelStart(level)
	return 100 * level * (level - 1)
end

function Config.levelOf(taps)
	return math.min(Config.MAX_LEVEL, math.floor((1 + math.sqrt(1 + taps / 25)) / 2))
end

-- монеты за получение уровня: 20, 30, 40...
function Config.levelReward(level)
	return 10 * level
end

function Config.minBid(lot)
	if not lot.bidderId then
		return lot.price
	end
	return lot.price + math.max(1, math.ceil(lot.price * 0.05))
end

return Config