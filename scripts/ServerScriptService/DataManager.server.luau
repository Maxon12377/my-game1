--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- DATA MANAGER V2
--==================================================
-- Сохранение прогресса
-- Блокировка сессий
-- Сохранение стиля гаража
-- Интеграция Developer Products
-- Восстановление покупок
--==================================================

-- CRAZY_NEIGHBOR_PREMIUM_11_6
-- CRAZY_NEIGHBOR_PRODUCTS_11_8

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

--==================================================
-- НАСТРОЙКИ
--==================================================

local AUTOSAVE = 60
local LOCK_TIME = 180

local MAX_MONEY = 1_000_000_000_000
local MAX_STOLEN = 1_000_000_000

local LOAD_ATTEMPTS = 5
local SAVE_ATTEMPTS = 4

local STORE_NAME

if RunService:IsStudio() then
	STORE_NAME = "CrazyNeighbor_Studio_v1"
else
	STORE_NAME = "CrazyNeighbor_Production_v1"
end

print("==========================================")
print("[DataManager V2] Запуск сервера данных...")
print("[DataManager V2] Хранилище:", STORE_NAME)
print("==========================================")

--==================================================
-- КОНФИГУРАЦИИ
--==================================================

local Modules = ReplicatedStorage:WaitForChild(
	"Modules",
	15
)

assert(
	Modules,
	"[DataManager V2] Не найдена папка Modules"
)

local function requireConfig(name)

	local object = Modules:WaitForChild(name, 15)

	assert(
		object and object:IsA("ModuleScript"),
		"[DataManager V2] Не найден модуль " .. name
	)

	return require(object)

end

local Upgrades = requireConfig("UpgradesConfig")
local Gadgets = requireConfig("GadgetsConfig")

requireConfig("LootConfig")

print("✅ [DataManager V2] Конфигурации загружены")

--==================================================
-- ПОДКЛЮЧЕНИЕ PURCHASE SERVICE
--==================================================

local purchaseModule = ServerScriptService:WaitForChild(
	"PurchaseService",
	15
)

assert(
	purchaseModule and purchaseModule:IsA("ModuleScript"),
	"[DataManager V2] PurchaseService должен быть ModuleScript!"
)

local PurchaseService = require(purchaseModule)

assert(
	type(PurchaseService) == "table",
	"[DataManager V2] PurchaseService вернул неверные данные"
)

for _, methodName in ipairs({
	"Validate",
	"Attach",
	"Snapshot",
	"Merge",
	"Saved",
	"Start",
	}) do

	assert(
		type(PurchaseService[methodName]) == "function",
		"[DataManager V2] Нет функции PurchaseService."
			.. methodName
	)

end

print("✅ [DataManager V2] PurchaseService подключён")

--==================================================
-- ХРАНИЛИЩЕ
--==================================================

local Store = DataStoreService:GetDataStore(STORE_NAME)

local DataFolder = ServerStorage:FindFirstChild(
	"PlayerData"
)

if not DataFolder then

	DataFolder = Instance.new("Folder")
	DataFolder.Name = "PlayerData"
	DataFolder.Parent = ServerStorage

end

assert(
	DataFolder:IsA("Folder"),
	"[DataManager V2] PlayerData должен быть Folder"
)

--==================================================
-- СЕРВЕРНЫЕ ПРОФИЛИ
--==================================================

local profiles = {}
local loading = {}

local closing = false
local deadline = math.huge

--==================================================
-- ПРОВЕРКА ЧИСЕЛ
--==================================================

local function validNumber(value, minimum, maximum)

	return type(value) == "number"
		and value == value
		and value % 1 == 0
		and value >= minimum
		and value <= maximum

end

--==================================================
-- СТИЛЬ ГАРАЖА
--==================================================

local function normalizeGarageStyle(style)

	if type(style) ~= "string" then
		return "Auto"
	end

	if #style < 1 or #style > 32 then
		return "Auto"
	end

	if not string.match(style, "^[%w_]+$") then
		return "Auto"
	end

	return style

end

--==================================================
-- НАЧАЛЬНЫЕ ДАННЫЕ
--==================================================

-- Структура прогресса (этап 13):
-- уровень, опыт, перерождения, коллекция

local function defaultProgress()

	return {

		Level = 1,

		XP = 0,

		Rebirths = 0,

		Collection = {},

	}

end

local function sanitizeProgress(progress)

	if type(progress) ~= "table" then

		return defaultProgress()

	end

	local clean = defaultProgress()

	local function readNumber(value, min, max, fallback)

		if type(value) == "number"
			and value == value then

			value = math.floor(value)

			if value < min then
				return min
			end

			if value > max then
				return max
			end

			return value

		end

		return fallback

	end

	clean.Level = readNumber(
		progress.Level, 1, 100, 1
	)

	clean.XP = readNumber(
		progress.XP, 0, 100000000, 0
	)

	clean.Rebirths = readNumber(
		progress.Rebirths, 0, 10000, 0
	)

	if type(progress.Collection) == "table" then

		local seen = {}

		for _, id in ipairs(progress.Collection) do

			if type(id) == "string"
				and #id <= 40
				and not seen[id]
				and #clean.Collection < 200 then

				seen[id] = true

				table.insert(clean.Collection, id)

			end

		end

	end

	return clean

end

-- Структура данных наград (этап 12)

local function defaultRewards()

	return {

		DailyStreak = 0,

		DailyLastDay = 0,

		PlaytimeDay = 0,

		PlaytimeMask = 0,

		PlaytimeToday = 0,

		PlaytimeTotal = 0,

		QuestDay = 0,

		QuestSlots = {

			{ Id = "", Progress = 0, Claimed = false },
			{ Id = "", Progress = 0, Claimed = false },
			{ Id = "", Progress = 0, Claimed = false },

		},

		Achievements = {},

		SelectedTitle = "",

		GoldenToiletSold = false,

		BorisSlips = 0,

		QuestsCompleted = 0,

	}

end

-- Миграция данных наград старых профилей

local function sanitizeRewards(rewards)

	if type(rewards) ~= "table" then

		return defaultRewards()

	end

	local clean = defaultRewards()

	local function readNumber(value, min, max, fallback)

		if type(value) == "number"
			and value == value then

			value = math.floor(value)

			if value < min then
				return min
			end

			if value > max then
				return max
			end

			return value

		end

		return fallback

	end

	clean.DailyStreak = readNumber(
		rewards.DailyStreak, 0, 7, 0
	)

	clean.DailyLastDay = readNumber(
		rewards.DailyLastDay, 0, 1000000, 0
	)

	clean.PlaytimeDay = readNumber(
		rewards.PlaytimeDay, 0, 1000000, 0
	)

	clean.PlaytimeMask = readNumber(
		rewards.PlaytimeMask, 0, 63, 0
	)

	clean.PlaytimeToday = readNumber(
		rewards.PlaytimeToday, 0, 86400, 0
	)

	clean.PlaytimeTotal = readNumber(
		rewards.PlaytimeTotal, 0, 100000000, 0
	)

	clean.QuestDay = readNumber(
		rewards.QuestDay, 0, 1000000, 0
	)

	clean.BorisSlips = readNumber(
		rewards.BorisSlips, 0, 100000000, 0
	)

	clean.QuestsCompleted = readNumber(
		rewards.QuestsCompleted, 0, 100000000, 0
	)

	if type(rewards.SelectedTitle) == "string"
		and #rewards.SelectedTitle <= 24 then

		clean.SelectedTitle = rewards.SelectedTitle

	end

	clean.GoldenToiletSold =
		rewards.GoldenToiletSold == true

	if type(rewards.QuestSlots) == "table" then

		for index = 1, 3 do

			local slot = rewards.QuestSlots[index]

			if type(slot) == "table" then

				if type(slot.Id) == "string"
					and #slot.Id <= 40 then

					clean.QuestSlots[index].Id =
						slot.Id

				end

				clean.QuestSlots[index].Progress =
					readNumber(
						slot.Progress,
						0,
						100000000,
						0
					)

				clean.QuestSlots[index].Claimed =
					slot.Claimed == true

			end

		end

	end

	if type(rewards.Achievements) == "table" then

		local seen = {}

		for _, id in ipairs(rewards.Achievements) do

			if type(id) == "string"
				and #id <= 40
				and not seen[id]
				and #clean.Achievements < 100 then

				seen[id] = true

				table.insert(clean.Achievements, id)

			end

		end

	end

	return clean

end

local function defaultData()

	return {

		Version = 1,

		Money = 0,

		TotalStolen = 0,

		UpgradeLevels = Upgrades.GetDefaultLevels(),

		GadgetsInventory = Gadgets.GetDefaultInventory(),

		GarageStyle = "Auto",

		Rewards = defaultRewards(),

		Progress = defaultProgress(),

		PurchaseData = {

			Receipts = {},

			Inbox = {},

			Reserve = {

				Money = 0,
				Banana = 0,
				Alarm = 0,
				EnergyDrink = 0,

			},

		},

		CreatedAt = os.time(),

		LastSave = 0,

	}

end

--==================================================
-- ПРОВЕРКА И МИГРАЦИЯ ДАННЫХ
--==================================================

local function validateData(data)

	if type(data) ~= "table" then
		return false, "Профиль не является таблицей"
	end

	if data.Version ~= 1 then
		return false, "Неизвестная версия профиля"
	end

	if not validNumber(data.Money, 0, MAX_MONEY) then
		return false, "Некорректное количество денег"
	end

	if not validNumber(
		data.TotalStolen,
		0,
		MAX_STOLEN
		) then

		return false, "Некорректная статистика"

	end

	if type(data.UpgradeLevels) ~= "table" then
		return false, "Повреждены улучшения"
	end

	if type(data.GadgetsInventory) ~= "table" then
		return false, "Повреждён инвентарь"
	end

	-- Проверка улучшений

	for id, config in pairs(Upgrades.Upgrades) do

		local level = data.UpgradeLevels[id]

		if level == nil then

			data.UpgradeLevels[id] = config.DefaultLevel

		elseif not validNumber(
			level,
			config.DefaultLevel,
			config.MaxLevel
			) then

			return false, "Ошибка уровня " .. id

		end

	end

	-- Проверка гаджетов

	for id, config in pairs(Gadgets.Gadgets) do

		local amount = data.GadgetsInventory[id]

		if amount == nil then

			data.GadgetsInventory[id] = config.DefaultAmount

		elseif not validNumber(
			amount,
			0,
			config.MaxInventory
			) then

			return false, "Ошибка количества " .. id

		end

	end

	-- Миграция старых гаражей

	data.GarageStyle = normalizeGarageStyle(
		data.GarageStyle
	)

	-- Миграция данных наград (этап 12)

	data.Rewards = sanitizeRewards(data.Rewards)

	-- Миграция прогресса (этап 13)

	data.Progress = sanitizeProgress(data.Progress)

	-- Проверка и миграция покупок

	if not PurchaseService.Validate(data) then

		return false, "Повреждены данные покупок"

	end

	-- Проверка блокировки сессии

	if data.Session ~= nil then

		if type(data.Session) ~= "table" then
			return false, "Ошибка сессии"
		end

		if type(data.Session.Token) ~= "string" then
			return false, "Ошибка токена сессии"
		end

		if not validNumber(
			data.Session.ExpiresAt,
			0,
			10_000_000_000
			) then

			return false, "Ошибка времени сессии"

		end

	end

	return true

end

--==================================================
-- СОЗДАНИЕ INTVALUE
--==================================================

local function createValue(parent, name, value)

	-- Поддерживаем числа, строки и булевы значения
	local className = "IntValue"

	if type(value) == "string" then

		className = "StringValue"

	elseif type(value) == "boolean" then

		className = "BoolValue"

	end

	local obj = Instance.new(className)

	obj.Name = name
	obj.Value = value
	obj.Parent = parent

	return obj

end

--==================================================
-- СОЗДАНИЕ ПАПКИ
--==================================================

local function createFolder(parent, name)

	local folder = Instance.new("Folder")

	folder.Name = name
	folder.Parent = parent

	return folder

end

--==================================================
-- ЗАГРУЗКА ДАННЫХ
--==================================================

local function loadData(player, token)

	local key = "Player_" .. player.UserId

	for attempt = 1, LOAD_ATTEMPTS do

		if closing or player.Parent ~= Players then
			return nil
		end

		local reason = nil

		local success, result = pcall(function()

			return Store:UpdateAsync(key, function(oldData)

				reason = nil

				local data = oldData

				-- Создаём начальный профиль только при
				-- полном отсутствии сохранённых данных.

				if data == nil then

					data = defaultData()

				end

				local valid, errorMessage = validateData(data)

				if not valid then

					reason = errorMessage

					return nil

				end

				local session = data.Session

				-- Запрещаем загрузку профиля,
				-- занятого другим сервером.

				if session
					and session.Token ~= token
					and session.ExpiresAt > os.time() then

					reason = "Профиль занят другим сервером"

					return nil

				end

				data.Session = {

					Token = token,

					ExpiresAt = os.time() + LOCK_TIME,

				}

				return data

			end)

		end)

		if success
			and result
			and result.Session
			and result.Session.Token == token then

			return result

		end

		warn(
			"[DataManager V2] Ошибка загрузки:",
			player.Name,
			"Попытка:",
			attempt,
			reason or result
		)

		if attempt < LOAD_ATTEMPTS then

			task.wait(attempt * 2)

		end

	end

	return nil

end

--==================================================
-- СОЗДАНИЕ СЕРВЕРНОГО ПРОФИЛЯ
--==================================================

local function createDataFolder(player, data)

	local folder = Instance.new("Folder")

	folder.Name = tostring(player.UserId)

	-- Выбранный стиль гаража

	folder:SetAttribute(
		"GarageStyle",
		data.GarageStyle or "Auto"
	)

	createValue(
		folder,
		"Money",
		data.Money
	)

	createValue(
		folder,
		"TotalStolen",
		data.TotalStolen
	)

	local levels = createFolder(
		folder,
		"UpgradeLevels"
	)

	local inventory = createFolder(
		folder,
		"GadgetsInventory"
	)

	for id in pairs(Upgrades.Upgrades) do

		createValue(
			levels,
			id,
			data.UpgradeLevels[id]
		)

	end

	for id in pairs(Gadgets.Gadgets) do

		createValue(
			inventory,
			id,
			data.GadgetsInventory[id]
		)

	end

	-- Данные наград (этап 12)

	local rewards = createFolder(folder, "Rewards")

	local rewardData = data.Rewards
		or defaultRewards()

	createValue(
		rewards, "DailyStreak", rewardData.DailyStreak
	)

	createValue(
		rewards, "DailyLastDay", rewardData.DailyLastDay
	)

	createValue(
		rewards, "PlaytimeDay", rewardData.PlaytimeDay
	)

	createValue(
		rewards, "PlaytimeMask", rewardData.PlaytimeMask
	)

	createValue(
		rewards, "PlaytimeToday", rewardData.PlaytimeToday
	)

	createValue(
		rewards, "PlaytimeTotal", rewardData.PlaytimeTotal
	)

	createValue(
		rewards, "QuestDay", rewardData.QuestDay
	)

	createValue(
		rewards, "SelectedTitle", rewardData.SelectedTitle
	)

	createValue(
		rewards,
		"GoldenToiletSold",
		rewardData.GoldenToiletSold
	)

	createValue(
		rewards, "BorisSlips", rewardData.BorisSlips
	)

	createValue(
		rewards, "QuestsCompleted", rewardData.QuestsCompleted
	)

	for index = 1, 3 do

		local slot = rewardData.QuestSlots[index]

		createValue(
			rewards,
			"Quest" .. index .. "Id",
			slot.Id
		)

		createValue(
			rewards,
			"Quest" .. index .. "Progress",
			slot.Progress
		)

		createValue(
			rewards,
			"Quest" .. index .. "Claimed",
			slot.Claimed
		)

	end

	local achievements = createFolder(
		rewards,
		"Achievements"
	)

	for _, id in ipairs(rewardData.Achievements) do

		createValue(achievements, id, true)

	end

	-- Прогресс: уровень, опыт, коллекция (этап 13)

	local progressData = data.Progress
		or defaultProgress()

	local progress = createFolder(folder, "Progress")

	createValue(
		progress, "Level", progressData.Level
	)

	createValue(
		progress, "XP", progressData.XP
	)

	createValue(
		progress, "Rebirths", progressData.Rebirths
	)

	local collection = createFolder(
		progress,
		"Collection"
	)

	for _, id in ipairs(progressData.Collection) do

		createValue(collection, id, true)

	end

	folder.Parent = DataFolder

	return folder

end

--==================================================
-- ТАБЛИЦА ЛИДЕРОВ
--==================================================

local function createLeaderstats(player, folder)

	local stats = createFolder(
		player,
		"leaderstats"
	)

	local money = createValue(
		stats,
		"Money",
		folder.Money.Value
	)

	local stolen = createValue(
		stats,
		"Stolen",
		folder.TotalStolen.Value
	)

	folder.Money.Changed:Connect(function(value)

		money.Value = value

	end)

	folder.TotalStolen.Changed:Connect(function(value)

		stolen.Value = value

	end)

end

--==================================================
-- СОЗДАНИЕ СНИМКА ПРОФИЛЯ
--==================================================

local function readProgress(folder)

	local progressFolder = folder:FindFirstChild(
		"Progress"
	)

	if not progressFolder then

		return defaultProgress()

	end

	local data = defaultProgress()

	local function readNumber(name, fallback)

		local obj = progressFolder:FindFirstChild(name)

		if obj and type(obj.Value) == "number" then

			return obj.Value

		end

		return fallback

	end

	data.Level = readNumber("Level", 1)
	data.XP = readNumber("XP", 0)
	data.Rebirths = readNumber("Rebirths", 0)

	local collection = progressFolder:FindFirstChild(
		"Collection"
	)

	if collection then

		for _, child in ipairs(
			collection:GetChildren()
			) do

			if child:IsA("BoolValue")
				and child.Value
				and #data.Collection < 200 then

				table.insert(
					data.Collection,
					child.Name
				)

			end

		end

	end

	return sanitizeProgress(data)

end

local function readRewards(folder)

	local rewardsFolder = folder:FindFirstChild(
		"Rewards"
	)

	if not rewardsFolder then

		return defaultRewards()

	end

	local data = defaultRewards()

	local function readNumber(name, fallback)

		local obj = rewardsFolder:FindFirstChild(name)

		if obj and type(obj.Value) == "number" then

			return obj.Value

		end

		return fallback

	end

	data.DailyStreak = readNumber("DailyStreak", 0)
	data.DailyLastDay = readNumber("DailyLastDay", 0)
	data.PlaytimeDay = readNumber("PlaytimeDay", 0)
	data.PlaytimeMask = readNumber("PlaytimeMask", 0)
	data.PlaytimeToday = readNumber("PlaytimeToday", 0)
	data.PlaytimeTotal = readNumber("PlaytimeTotal", 0)
	data.QuestDay = readNumber("QuestDay", 0)
	data.BorisSlips = readNumber("BorisSlips", 0)
	data.QuestsCompleted = readNumber("QuestsCompleted", 0)

	local title = rewardsFolder:FindFirstChild(
		"SelectedTitle"
	)

	if title and type(title.Value) == "string" then

		data.SelectedTitle = title.Value

	end

	local toiletFlag = rewardsFolder:FindFirstChild(
		"GoldenToiletSold"
	)

	if toiletFlag
		and type(toiletFlag.Value) == "boolean" then

		data.GoldenToiletSold = toiletFlag.Value

	end

	for index = 1, 3 do

		local idObj = rewardsFolder:FindFirstChild(
			"Quest" .. index .. "Id"
		)

		local progressObj = rewardsFolder:FindFirstChild(
			"Quest" .. index .. "Progress"
		)

		local claimedObj = rewardsFolder:FindFirstChild(
			"Quest" .. index .. "Claimed"
		)

		if idObj and type(idObj.Value) == "string" then

			data.QuestSlots[index].Id = idObj.Value

		end

		if progressObj
			and type(progressObj.Value) == "number" then

			data.QuestSlots[index].Progress =
				progressObj.Value

		end

		if claimedObj
			and type(claimedObj.Value) == "boolean" then

			data.QuestSlots[index].Claimed =
				claimedObj.Value

		end

	end

	local achievements = rewardsFolder:FindFirstChild(
		"Achievements"
	)

	if achievements then

		for _, child in ipairs(
			achievements:GetChildren()
			) do

			if child:IsA("BoolValue")
				and child.Value
				and #data.Achievements < 100 then

				table.insert(
					data.Achievements,
					child.Name
				)

			end

		end

	end

	return sanitizeRewards(data)

end

local function getSnapshot(profile)

	local folder = profile.Folder

	assert(
		folder and folder.Parent,
		"Папка профиля отсутствует"
	)

	local data = {

		Version = 1,

		Money = folder.Money.Value,

		TotalStolen = folder.TotalStolen.Value,

		GarageStyle = normalizeGarageStyle(
			folder:GetAttribute("GarageStyle")
		),

		Rewards = readRewards(folder),

		Progress = readProgress(folder),

		UpgradeLevels = {},

		GadgetsInventory = {},

	}

	for id in pairs(Upgrades.Upgrades) do

		data.UpgradeLevels[id] =
			folder.UpgradeLevels[id].Value

	end

	for id in pairs(Gadgets.Gadgets) do

		data.GadgetsInventory[id] =
			folder.GadgetsInventory[id].Value

	end

	local valid, errorMessage = validateData(data)

	assert(
		valid,
		errorMessage or "Ошибка проверки данных"
	)

	return data

end

--==================================================
-- ЗАПИСЬ ПРОФИЛЯ
--==================================================

local function writeData(player, profile, release)

	local key = "Player_" .. player.UserId

	-- Снимаем состояние баланса, предметов
	-- и покупок без ожиданий между снимками.

	local snapshot = getSnapshot(profile)

	local purchaseSnapshot = PurchaseService.Snapshot(
		profile
	)

	for attempt = 1, SAVE_ATTEMPTS do

		if os.clock() >= deadline then
			break
		end

		local lostSession = false

		local success, result = pcall(function()

			return Store:UpdateAsync(key, function(oldData)

				lostSession = false

				-- Не перезаписываем чужую сессию.

				if type(oldData) ~= "table"
					or type(oldData.Session) ~= "table"
					or oldData.Session.Token ~= profile.Token
					or type(oldData.Session.ExpiresAt) ~= "number"
					or oldData.Session.ExpiresAt <= os.time() then

					lostSession = true

					return nil

				end

				assert(
					oldData.Version == 1,
					"Неизвестная версия сохранения"
				)

				-- Покупки и игровой баланс записываются
				-- в рамках одного UpdateAsync.

				PurchaseService.Merge(
					oldData,
					purchaseSnapshot
				)

				oldData.Money = snapshot.Money

				oldData.TotalStolen = snapshot.TotalStolen

				oldData.GarageStyle = snapshot.GarageStyle

				oldData.Rewards = snapshot.Rewards

				oldData.Progress = snapshot.Progress

				oldData.LastSave = os.time()

				for id, level in pairs(
					snapshot.UpgradeLevels
					) do

					oldData.UpgradeLevels[id] = level

				end

				for id, amount in pairs(
					snapshot.GadgetsInventory
					) do

					oldData.GadgetsInventory[id] = amount

				end

				-- Освобождение или продление блокировки.

				if release then

					oldData.Session = nil

				else

					oldData.Session = {

						Token = profile.Token,

						ExpiresAt = os.time() + LOCK_TIME,

					}

				end

				return oldData

			end)

		end)

		if success and result then

			-- Удаляем обработанные чеки из памяти
			-- только после подтверждённой записи.

			PurchaseService.Saved(
				profile,
				purchaseSnapshot
			)

			if not release then

				profile.LockExpiresAt =
					result.Session.ExpiresAt

			end

			print(
				"✅ [DataManager V2] Данные сохранены:",
				player.Name,
				"Баланс:",
				snapshot.Money,
				"Гараж:",
				snapshot.GarageStyle
			)

			return true

		end

		-- Сессия потеряна или уже принадлежит
		-- другому серверу.

		if success and lostSession then

			profile.Lost = true

			player:SetAttribute(
				"DataLoaded",
				false
			)

			warn(
				"[DataManager V2] Потеряна сессия:",
				player.Name
			)

			if player.Parent == Players then

				player:Kick(
					"Сессия изменилась. Перезайдите в игру."
				)

			end

			return false

		end

		warn(
			"[DataManager V2] Ошибка сохранения:",
			player.Name,
			"Попытка:",
			attempt,
			result
		)

		if attempt < SAVE_ATTEMPTS then

			local remaining = deadline - os.clock()

			if remaining <= 0 then
				break
			end

			task.wait(
				math.min(attempt * 2, remaining)
			)

		end

	end

	return false

end

--==================================================
-- БЛОКИРОВКА ОДНОВРЕМЕННЫХ СОХРАНЕНИЙ
--==================================================

local function saveData(player, profile, release)

	if profile.Lost then
		return false
	end

	-- PurchaseService также использует Saving.
	-- Не запускаем запись одновременно с обработкой чека.

	if profile.Saving then

		if not release then
			return false
		end

		while profile.Saving do

			if os.clock() >= deadline then
				return false
			end

			task.wait(0.1)

		end

	end

	if profile.Lost then
		return false
	end

	if profiles[player] ~= profile then
		return false
	end

	if profile.Closing and not release then
		return false
	end

	profile.Saving = true

	local success, result = pcall(
		writeData,
		player,
		profile,
		release
	)

	profile.Saving = false

	if not success then

		warn(
			"[DataManager V2] Критическая ошибка записи:",
			player.Name,
			result
		)

		return false

	end

	return result

end

--==================================================
-- ВЫХОД ИГРОКА
--==================================================

local function removePlayer(player)

	local profile = profiles[player]

	if not profile or profile.Closing then
		return
	end

	profile.Closing = true

	player:SetAttribute(
		"DataLoaded",
		false
	)

	player:SetAttribute(
		"PurchasesReady",
		false
	)

	if not profile.Lost then

		local saved = saveData(
			player,
			profile,
			true
		)

		if not saved then

			warn(
				"[DataManager V2] Финальное сохранение не подтверждено:",
				player.Name
			)

		end

	end

	if profile.Folder then

		profile.Folder:Destroy()

	end

	profiles[player] = nil

	print(
		"[DataManager V2] Профиль закрыт:",
		player.Name
	)

end

--==================================================
-- ПОДКЛЮЧЕНИЕ ИГРОКА
--==================================================

local function addPlayer(player)

	if profiles[player] or loading[player] then
		return
	end

	if closing or player.Parent ~= Players then
		return
	end

	loading[player] = true

	-- Начальные атрибуты игрового состояния

	player:SetAttribute("DataLoaded", false)
	player:SetAttribute("PurchasesReady", false)

	player:SetAttribute("IsHidden", false)
	player:SetAttribute("IsCaught", false)

	player:SetAttribute("CarryCount", 0)
	player:SetAttribute("CarriedWeight", 0)

	player:SetAttribute("TemporarySpeedBonus", 0)

	local token = HttpService:GenerateGUID(false)

	local data = loadData(player, token)

	if not data then

		loading[player] = nil

		if player.Parent == Players then

			player:Kick(
				"Ошибка загрузки данных. Попробуйте позже."
			)

		end

		return

	end

	-- Не допускаем одновременное существование
	-- двух серверных папок одного пользователя.

	local existingFolder = DataFolder:FindFirstChild(
		tostring(player.UserId)
	)

	if existingFolder then

		warn(
			"[DataManager V2] Обнаружен второй профиль:",
			player.Name
		)

		loading[player] = nil

		if player.Parent == Players then

			player:Kick(
				"Предыдущая сессия ещё закрывается. Перезайдите позже."
			)

		end

		return

	end

	local folder = createDataFolder(
		player,
		data
	)

	local profile = {

		Folder = folder,

		Token = token,

		Saving = false,

		Closing = false,

		Lost = false,

		LockExpiresAt = data.Session.ExpiresAt,

		NextSave = os.clock()
			+ AUTOSAVE
			+ math.random(0, 5),

	}

	-- Подключение резерва и восстановление
	-- незавершённых покупок.

	local attached, attachError = xpcall(function()

		PurchaseService.Attach(
			player,
			profile,
			data
		)

	end, debug.traceback)

	if not attached then

		warn(
			"[DataManager V2] Ошибка подключения покупок:",
			player.Name,
			attachError
		)

		-- Не сохраняем частично загруженный профиль.
		-- Его блокировка истечёт автоматически.

		profile.Lost = true

		folder:Destroy()

		loading[player] = nil

		if player.Parent == Players then

			player:Kick(
				"Ошибка загрузки покупок. Попробуйте позже."
			)

		end

		return

	end

	-- Если восстановились покупки из очереди,
	-- выполняем ускоренное сохранение.

	if next(profile.AppliedPurchases) then

		profile.NextSave = os.clock() + 3

		print(
			"✅ [DataManager V2] Восстановлены покупки:",
			player.Name
		)

	end

	profiles[player] = profile

	loading[player] = nil

	-- Игрок мог выйти во время загрузки.

	if player.Parent ~= Players or closing then

		removePlayer(player)

		return

	end

	createLeaderstats(
		player,
		folder
	)

	player:SetAttribute(
		"PurchasesReady",
		true
	)

	player:SetAttribute(
		"DataLoaded",
		true
	)

	print("==========================================")

	print(
		"✅ [DataManager V2] Игрок загружен:",
		player.Name
	)

	print(
		"💰 Деньги:",
		folder.Money.Value
	)

	print(
		"📦 Украдено:",
		folder.TotalStolen.Value
	)

	print(
		"🏠 Стиль гаража:",
		folder:GetAttribute("GarageStyle")
	)

	print(
		"💎 Покупки подключены:",
		player:GetAttribute("PurchasesReady")
	)

	print(
		"🍌 Бананы:",
		folder.GadgetsInventory.Banana.Value
	)

	print(
		"⏰ Будильники:",
		folder.GadgetsInventory.Alarm.Value
	)

	print(
		"⚡ Энергетики:",
		folder.GadgetsInventory.EnergyDrink.Value
	)

	print("==========================================")

end

--==================================================
-- ЗАПУСК СИСТЕМЫ ПОКУПОК
--==================================================

PurchaseService.Start(
	profiles,
	Store,
	function()

		return closing

	end
)

print(
	"✅ [DataManager V2] Обработчик покупок запущен"
)

--==================================================
-- ПРОВЕРКА PRODUCTGRANTED
--==================================================

local remotes = ReplicatedStorage:WaitForChild(
	"Remotes",
	10
)

assert(
	remotes,
	"[DataManager V2] Не найдены Remotes"
)

local productGranted = remotes:FindFirstChild(
	"ProductGranted"
)

assert(
	productGranted
		and productGranted:IsA("RemoteEvent"),
	"[DataManager V2] ProductGranted не создан"
)

print(
	"✅ [DataManager V2] ProductGranted готов"
)

--==================================================
-- ПРОВЕРКА ТЕСТОВЫХ ПОКУПОК
--==================================================

if RunService:IsStudio() then

	local testReceipt = ServerScriptService:FindFirstChild(
		"TestPremiumReceipt"
	)

	assert(
		testReceipt
			and testReceipt:IsA("BindableFunction"),
		"[DataManager V2] TestPremiumReceipt не создан"
	)

	print(
		"✅ [DataManager V2] TestPremiumReceipt готов"
	)

end

--==================================================
-- ПОДКЛЮЧЕНИЕ СОБЫТИЙ
--==================================================

Players.PlayerAdded:Connect(addPlayer)

Players.PlayerRemoving:Connect(removePlayer)

--==================================================
-- АВТОСОХРАНЕНИЕ
--==================================================

task.spawn(function()

	while not closing do

		task.wait(1)

		if closing then
			break
		end

		for player, profile in pairs(profiles) do

			if profile.Closing or profile.Lost then
				continue
			end

			-- Защита от истечения блокировки
			-- при длительной недоступности DataStore.

			if os.time() >= profile.LockExpiresAt - 15 then

				player:SetAttribute(
					"DataLoaded",
					false
				)

				if player.Parent == Players then

					player:Kick(
						"Потеряно соединение с хранилищем данных."
					)

				end

				task.spawn(
					removePlayer,
					player
				)

				continue

			end

			-- Обычное или ускоренное сохранение.

			if os.clock() >= profile.NextSave
				and not profile.Saving then

				profile.NextSave = os.clock() + AUTOSAVE

				task.spawn(function()

					local saved = saveData(
						player,
						profile,
						false
					)

					if not saved
						and not profile.Closing
						and not profile.Lost then

						profile.NextSave =
							os.clock() + 10

					end

				end)

			end

		end

	end

end)

--==================================================
-- ЗАКРЫТИЕ СЕРВЕРА
--==================================================

game:BindToClose(function()

	closing = true

	deadline = os.clock() + 26

	print(
		"[DataManager V2] Закрытие сервера..."
	)

	local playersToSave = {}

	for player in pairs(profiles) do

		table.insert(
			playersToSave,
			player
		)

	end

	for _, player in ipairs(playersToSave) do

		task.spawn(
			removePlayer,
			player
		)

	end

	while next(profiles) or next(loading) do

		if os.clock() >= deadline then

			warn(
				"[DataManager V2] Истекло время сохранения"
			)

			break

		end

		task.wait(0.1)

	end

	if not next(profiles) and not next(loading) then

		print(
			"[DataManager V2] Закрытие профилей завершено"
		)

	end

end)

--==================================================
-- УЖЕ ПОДКЛЮЧЁННЫЕ ИГРОКИ
--==================================================

for _, player in ipairs(Players:GetPlayers()) do

	task.spawn(
		addPlayer,
		player
	)

end

--==================================================
-- ИНИЦИАЛИЗАЦИЯ ЗАВЕРШЕНА
--==================================================

print("==========================================")
print("✅ DATA MANAGER V2 ЗАПУЩЕН")
print("✅ Система сохранений подключена")
print("✅ Сохранение гаражей подключено")
print("✅ PurchaseService подключён")
print("✅ Developer Products подключены")
print("✅ Автосохранение:", AUTOSAVE, "секунд")
print("✅ Хранилище:", STORE_NAME)
print("==========================================")