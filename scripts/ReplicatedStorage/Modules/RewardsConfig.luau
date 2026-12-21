--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- REWARDS CONFIG
--==================================================
-- CRAZY_NEIGHBOR_STAGE_12
-- Ежедневные награды
-- Награды за время игры
-- Ежедневные задания
-- Достижения и титулы
--==================================================

local Config = {}

Config.Version = 1

--==================================================
-- НАСТРОЙКИ
--==================================================

Config.Settings = {

	-- Сколько заданий выдаётся каждый день
	QuestsPerDay = 3,

	-- Защита от спама нажатий (секунды)
	ClaimCooldown = 0.5,

	-- Максимальная длина названия титула
	MaxTitleLength = 24,

	-- Как часто сервер начисляет время игры (секунды)
	PlaytimeTickSeconds = 60,

	-- Максимум сохранённых достижений
	MaxAchievements = 100,

}

--==================================================
-- ВРЕМЯ СЕРВЕРА
--==================================================
-- День = целое количество суток с эпохи UTC.
-- Клиентскому таймеру не доверяем.

function Config.GetDayIndex()

	return math.floor(os.time() / 86400)

end

-- Момент следующего суток (для обратного отсчёта)

function Config.GetDayEndsAt()

	return (Config.GetDayIndex() + 1) * 86400

end

--==================================================
-- ЕЖЕДНЕВНЫЕ НАГРАДЫ
--==================================================
-- Семь дней, затем цикл начинается заново.
-- Пропуск дня сбрасывает серию на день 1.

Config.Daily = {

	{
		Day = 1,
		Type = "Money",
		Amount = 100,
		Text = "$100",
	},

	{
		Day = 2,
		Type = "Gadgets",
		Gadgets = { Banana = 3 },
		Text = "3 банана",
	},

	{
		Day = 3,
		Type = "Money",
		Amount = 350,
		Text = "$350",
	},

	{
		Day = 4,
		Type = "Gadgets",
		Gadgets = { Alarm = 3 },
		Text = "3 будильника",
	},

	{
		Day = 5,
		Type = "Money",
		Amount = 750,
		Text = "$750",
	},

	{
		Day = 6,
		Type = "Gadgets",
		Gadgets = { EnergyDrink = 5 },
		Text = "5 энергетиков",
	},

	{
		Day = 7,
		Type = "Money",
		Amount = 2500,
		Text = "$2500",
		Special = true,
		SpecialText = "Уникальный эффект откроется позже",
	},

}

--==================================================
-- НАГРАДЫ ЗА ВРЕМЯ ИГРЫ
--==================================================
-- Сбрасываются каждый серверный сутки.
-- Время считается только на сервере.

Config.Playtime = {

	{
		Index = 1,
		Minutes = 5,
		Type = "Money",
		Amount = 100,
		Text = "$100",
	},

	{
		Index = 2,
		Minutes = 10,
		Type = "Gadgets",
		Gadgets = { Banana = 2 },
		Text = "2 банана",
	},

	{
		Index = 3,
		Minutes = 20,
		Type = "Money",
		Amount = 350,
		Text = "$350",
	},

	{
		Index = 4,
		Minutes = 30,
		Type = "Gadgets",
		Gadgets = { EnergyDrink = 3 },
		Text = "3 энергетика",
	},

	{
		Index = 5,
		Minutes = 45,
		Type = "Money",
		Amount = 750,
		Text = "$750",
	},

	{
		Index = 6,
		Minutes = 60,
		Type = "Money",
		Amount = 1500,
		Text = "$1500",
	},

}

--==================================================
-- ПУЛ ЕЖЕДНЕВНЫХ ЗАДАНИЙ
--==================================================
-- Каждый день игрок получает три случайных задания.
-- Прогресс идёт только от серверных событий:
--   LootSold          — продажа добычи
--   StunNeighbor      — оглушение Бориса бананом
--                       (второй аргумент — владелец)
--   PlayerSuccessfullyHid — успешное укрытие

Config.Quests = {

	{
		Id = "Sell5",
		Text = "Продать 5 предметов",
		ShortText = "ПРОДАТЬ 5 ПРЕДМЕТОВ",
		Reward = 150,
		Goal = 5,
		Event = "LootSold",
		Metric = "ItemCount",
	},

	{
		Id = "SlipBoris",
		Text = "Подскользнуть Бориса на банане",
		ShortText = "ПОДСКОЛЬЗНУТЬ БОРИСА",
		Reward = 100,
		Goal = 1,
		Event = "StunNeighbor",
		Metric = "Owner",
	},

	{
		Id = "SellTV",
		Text = "Украсть и продать телевизор",
		ShortText = "ПРОДАТЬ ТЕЛЕВИЗОР",
		Reward = 250,
		Goal = 1,
		Event = "LootSold",
		Metric = "HasItem",
		ItemId = "OldTV",
	},

	{
		Id = "Hide3",
		Text = "Спрятаться от Бориса 3 раза",
		ShortText = "СПРЯТАТЬСЯ 3 РАЗА",
		Reward = 200,
		Goal = 3,
		Event = "PlayerSuccessfullyHid",
		Metric = "Count",
	},

	{
		Id = "SellGoldenToilet",
		Text = "Украсть и продать золотой унитаз",
		ShortText = "ПРОДАТЬ ЗОЛОТОЙ УНИТАЗ",
		Reward = 750,
		Goal = 1,
		Event = "LootSold",
		Metric = "HasItem",
		ItemId = "GoldenToilet",
	},

	{
		Id = "Earn5000",
		Text = "Заработать $5000 на продаже",
		ShortText = "ЗАРАБОТАТЬ $5000",
		Reward = 1000,
		Goal = 5000,
		Event = "LootSold",
		Metric = "Money",
	},

	-- НОЧНЫЕ ЗАДАНИЯ (ЭТАП 14)

	{
		Id = "NightSell5",
		Text = "Продать 5 предметов ночью",
		ShortText = "ПРОДАТЬ 5 НОЧЬЮ",
		Reward = 350,
		Goal = 5,
		Event = "NightLootSold",
		Metric = "ItemCount",
	},

	{
		Id = "NightSlipBoris",
		Text = "Подскользнуть Бориса ночью",
		ShortText = "ПОДСКОЛЬЗНУТЬ НОЧЬЮ",
		Reward = 250,
		Goal = 1,
		Event = "NightStunNeighbor",
		Metric = "Owner",
	},

}

--==================================================
-- ДОСТИЖЕНИЯ И ТИТУЛЫ
--==================================================
-- Condition.Type:
--   TotalStolen — всего продано предметов
--   Money       — текущий баланс
--   BorisSlips  — скользнул Борис
--   Playtime    — суммарное время игры (секунды)
--   Flag        -- флаг в профиле (например,
--                  GoldenToiletSold)

Config.Achievements = {

	{
		Id = "NoviceThief",
		Title = "Начинающий вор",
		Text = "Продать 1 предмет",
		Color = Color3.fromRGB(178, 192, 222),
		Condition = { Type = "TotalStolen", Value = 1 },
	},

	{
		Id = "TireSnatcher",
		Title = "Похититель покрышек",
		Text = "Продать 10 предметов",
		Color = Color3.fromRGB(120, 220, 160),
		Condition = { Type = "TotalStolen", Value = 10 },
	},

	{
		Id = "BananaTerrorist",
		Title = "Банановый террорист",
		Text = "20 раз подложить Борису банан",
		Color = Color3.fromRGB(255, 213, 67),
		Condition = { Type = "BorisSlips", Value = 20 },
	},

	{
		Id = "DistrictMenace",
		Title = "Гроза района",
		Text = "Продать 50 предметов",
		Color = Color3.fromRGB(255, 149, 59),
		Condition = { Type = "TotalStolen", Value = 50 },
	},

	{
		Id = "NightRaider",
		Title = "Ночной грабитель",
		Text = "Провести в игре 5 часов",
		Color = Color3.fromRGB(74, 197, 255),
		Condition = { Type = "Playtime", Value = 18000 },
	},

	{
		Id = "BorisNightmare",
		Title = "Кошмар Бориса",
		Text = "100 раз подложить Борису банан",
		Color = Color3.fromRGB(201, 112, 255),
		Condition = { Type = "BorisSlips", Value = 100 },
	},

	{
		Id = "Millioner",
		Title = "Миллионер",
		Text = "Накопить $1 000 000",
		Color = Color3.fromRGB(255, 201, 49),
		Condition = { Type = "Money", Value = 1000000 },
	},

	{
		Id = "LegendaryToilet",
		Title = "Легендарный похититель унитазов",
		Text = "Продать золотой унитаз",
		Color = Color3.fromRGB(255, 104, 196),
		Condition = { Type = "Flag", Value = "GoldenToiletSold" },
	},

	{
		Id = "Collector",
		Title = "Коллекционер",
		Text = "Собрать всю коллекцию предметов",
		Color = Color3.fromRGB(65, 244, 142),
		Condition = { Type = "CollectionFull" },
	},

}

--==================================================
-- ПОИСК ПО КЛЮЧУ
--==================================================

function Config.GetDaily(day)

	return Config.Daily[day]

end

function Config.GetPlaytimeTier(index)

	return Config.Playtime[index]

end

function Config.GetQuest(id)

	for _, quest in ipairs(Config.Quests) do

		if quest.Id == id then

			return quest

		end

	end

	return nil

end

function Config.GetAchievement(id)

	for _, achievement in ipairs(Config.Achievements) do

		if achievement.Id == id then

			return achievement

		end

	end

	return nil

end

--==================================================
-- СЛЕДУЮЩАЯ ЕЖЕДНЕВНАЯ НАГРАДА
--==================================================
-- Возвращает номер дня награды и флаг того,
-- что награда за сегодня уже получена.
-- Пропуск дня сбрасывает серию на день 1.
-- После седьмого дня цикл начинается заново.

function Config.GetNextDaily(streak, lastDay, today)

	if lastDay >= today then

		return nil, true

	end

	local dayNumber

	if lastDay == today - 1 and streak > 0 then

		dayNumber = (streak % 7) + 1

	else

		dayNumber = 1

	end

	return dayNumber, false

end

-- Случайные три задания дня
-- (детерминировано по seed — одинаково
--  при повторном вызове в те же сутки)

function Config.GetDailyQuestIds(dayIndex, seed)

	local ids = {}

	local pool = {}

	for _, quest in ipairs(Config.Quests) do

		table.insert(pool, quest.Id)

	end

	local random = Random.new(dayIndex * 7919 + seed)

	for _ = 1, math.min(

		Config.Settings.QuestsPerDay,

		#pool

		) do

		local pick = random:NextInteger(1, #pool)

		table.insert(ids, pool[pick])

		table.remove(pool, pick)

	end

	return ids

end

return Config