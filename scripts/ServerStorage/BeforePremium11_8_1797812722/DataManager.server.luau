-- CRAZY_NEIGHBOR_PREMIUM_11_6
-- DATA MANAGER
-- Серверное сохранение данных игроков

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

-- Модули

local Modules = ReplicatedStorage:WaitForChild("Modules")

local Upgrades = require(Modules:WaitForChild("UpgradesConfig"))
local Gadgets = require(Modules:WaitForChild("GadgetsConfig"))

-- Проверяем также конфигурацию лута

require(Modules:WaitForChild("LootConfig"))

-- Настройки

local AUTOSAVE = 60
local LOCK_TIME = 180

local MAX_MONEY = 1_000_000_000_000
local MAX_STOLEN = 1_000_000_000

local STORE_NAME

if RunService:IsStudio() then
	STORE_NAME = "CrazyNeighbor_Studio_v1"
else
	STORE_NAME = "CrazyNeighbor_Production_v1"
end

local Store = DataStoreService:GetDataStore(STORE_NAME)

local DataFolder = ServerStorage:WaitForChild("PlayerData")

local profiles = {}
local loading = {}

local closing = false
local deadline = math.huge

-- Создание начальных данных

local function defaultData()

	return {

		Version = 1,

		Money = 0,

		TotalStolen = 0,

		UpgradeLevels = Upgrades.GetDefaultLevels(),

		GadgetsInventory = Gadgets.GetDefaultInventory(),

		GarageStyle = "Auto",

		CreatedAt = os.time(),


		LastSave = 0,

	}

end

-- Проверка числа

local function validNumber(value, minimum, maximum)

	return type(value) == "number"
		and value == value
		and value % 1 == 0
		and value >= minimum
		and value <= maximum

end

-- Проверка сохранённых данных

local function validateData(data)

	if type(data) ~= "table" then
		return false
	end

	-- Совместимость со старыми профилями.

	if data.GarageStyle == nil then

		data.GarageStyle = "Auto"

	end

	if type(data.GarageStyle) ~= "string"
		or #data.GarageStyle > 32 then

		data.GarageStyle = "Auto"

	end

	if data.Version ~= 1 then

		return false
	end

	if not validNumber(data.Money, 0, MAX_MONEY) then
		return false
	end

	if not validNumber(data.TotalStolen, 0, MAX_STOLEN) then
		return false
	end

	if type(data.UpgradeLevels) ~= "table" then
		return false
	end

	if type(data.GadgetsInventory) ~= "table" then
		return false
	end

	for id, config in pairs(Upgrades.Upgrades) do

		local level = data.UpgradeLevels[id]

		if level == nil then

			data.UpgradeLevels[id] = config.DefaultLevel

		elseif not validNumber(
			level,
			config.DefaultLevel,
			config.MaxLevel
			) then

			return false

		end

	end

	for id, config in pairs(Gadgets.Gadgets) do

		local amount = data.GadgetsInventory[id]

		if amount == nil then

			data.GadgetsInventory[id] = config.DefaultAmount

		elseif not validNumber(
			amount,
			0,
			config.MaxInventory
			) then

			return false

		end

	end

	if data.Session ~= nil then

		if type(data.Session) ~= "table" then
			return false
		end

		if type(data.Session.Token) ~= "string" then
			return false
		end

		if not validNumber(
			data.Session.ExpiresAt,
			0,
			10_000_000_000
			) then
			return false
		end

	end

	return true

end

-- Создание IntValue

local function createValue(parent, name, value)

	local obj = Instance.new("IntValue")

	obj.Name = name
	obj.Value = value
	obj.Parent = parent

	return obj

end

-- Создание папки

local function createFolder(parent, name)

	local folder = Instance.new("Folder")

	folder.Name = name
	folder.Parent = parent

	return folder

end

-- Загрузка данных с блокировкой сессии

local function loadData(player, token)

	local key = "Player_" .. player.UserId

	for attempt = 1, 5 do

		if closing or player.Parent ~= Players then
			return nil
		end

		local reason = nil

		local success, result = pcall(function()

			return Store:UpdateAsync(key, function(oldData)

				reason = nil

				local data = oldData

				if data == nil then
					data = defaultData()
				end

				if not validateData(data) then

					reason = "Повреждённый профиль"

					return nil

				end

				local session = data.Session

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
			"[DataManager] Ошибка загрузки",
			player.Name,
			attempt,
			reason or result
		)

		if attempt < 5 then

			task.wait(attempt * 2)

		end

	end

	return nil

end

-- Создание серверного профиля

local function createDataFolder(player, data)

	local folder = Instance.new("Folder")

	folder.Name = tostring(player.UserId)

	folder:SetAttribute(

		"GarageStyle",

		data.GarageStyle or "Auto"

	)


	createValue(folder, "Money", data.Money)

	createValue(folder, "TotalStolen", data.TotalStolen)

	local levels = createFolder(folder, "UpgradeLevels")

	local inventory = createFolder(folder, "GadgetsInventory")

	for id in pairs(Upgrades.Upgrades) do

		createValue(levels, id, data.UpgradeLevels[id])

	end

	for id in pairs(Gadgets.Gadgets) do

		createValue(inventory, id, data.GadgetsInventory[id])

	end

	folder.Parent = DataFolder

	return folder

end

-- Таблица лидеров

local function createLeaderstats(player, folder)

	local stats = createFolder(player, "leaderstats")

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

-- Получение текущих данных

local function getSnapshot(profile)

	local folder = profile.Folder

	local data = {

		Version = 1,

		Money = folder.Money.Value,

		GarageStyle = folder:GetAttribute(
			"GarageStyle"
		) or "Auto",


		TotalStolen = folder.TotalStolen.Value,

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

	assert(validateData(data), "Ошибка проверки данных")

	return data

end

-- Запись данных

local function writeData(player, profile, release)

	local key = "Player_" .. player.UserId

	local snapshot = getSnapshot(profile)

	for attempt = 1, 4 do

		if os.clock() >= deadline then
			break
		end

		local lostSession = false

		local success, result = pcall(function()

			return Store:UpdateAsync(key, function(oldData)

				lostSession = false

				-- Чужие данные не перезаписываем

				if type(oldData) ~= "table"
					or type(oldData.Session) ~= "table"
					or oldData.Session.Token ~= profile.Token then

					lostSession = true

					return nil

				end

				oldData.Money = snapshot.Money

				oldData.GarageStyle =
					snapshot.GarageStyle


				oldData.TotalStolen = snapshot.TotalStolen

				oldData.LastSave = os.time()

				for id, level in pairs(snapshot.UpgradeLevels) do

					oldData.UpgradeLevels[id] = level

				end

				for id, amount in pairs(snapshot.GadgetsInventory) do

					oldData.GadgetsInventory[id] = amount

				end

				if release then

					-- Освобождаем профиль при выходе

					oldData.Session = nil

				else

					-- Продлеваем блокировку

					oldData.Session = {

						Token = profile.Token,

						ExpiresAt = os.time() + LOCK_TIME,

					}

				end

				return oldData

			end)

		end)

		if success and result then

			if not release then

				profile.LockExpiresAt =
					result.Session.ExpiresAt

			end

			print(
				"✅ Данные сохранены:",
				player.Name
			)

			return true

		end

		if success and lostSession then

			profile.Lost = true

			player:SetAttribute("DataLoaded", false)

			if player.Parent == Players then

				player:Kick(
					"Сессия изменилась. Перезайдите в игру."
				)

			end

			return false

		end

		warn(
			"[DataManager] Ошибка сохранения:",
			player.Name,
			result
		)

		if attempt < 4 then

			task.wait(attempt * 2)

		end

	end

	return false

end

-- Блокировка одновременных сохранений

local function saveData(player, profile, release)

	if profile.Lost then
		return false
	end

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

		warn("[DataManager]", result)

		return false

	end

	return result

end

-- Выход игрока

local function removePlayer(player)

	local profile = profiles[player]

	if not profile or profile.Closing then
		return
	end

	profile.Closing = true

	player:SetAttribute("DataLoaded", false)

	if not profile.Lost then

		local saved = saveData(player, profile, true)

		if not saved then

			warn(
				"[DataManager] Финальное сохранение не подтверждено:",
				player.Name
			)

		end

	end

	profile.Folder:Destroy()

	profiles[player] = nil

end

-- Подключение игрока

local function addPlayer(player)

	if profiles[player] or loading[player] then
		return
	end

	if closing then
		return
	end

	loading[player] = true

	-- Атрибуты игрового состояния

	player:SetAttribute("DataLoaded", false)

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

	local folder = createDataFolder(player, data)

	local profile = {

		Folder = folder,

		Token = token,

		Saving = false,

		Closing = false,

		Lost = false,

		LockExpiresAt = data.Session.ExpiresAt,

		NextSave = os.clock() + AUTOSAVE
			+ math.random(0, 5),

	}

	profiles[player] = profile

	loading[player] = nil

	-- Игрок мог выйти во время загрузки

	if player.Parent ~= Players or closing then

		removePlayer(player)

		return

	end

	createLeaderstats(player, folder)

	player:SetAttribute("DataLoaded", true)

	print("✅ Игрок загружен:", player.Name)

	print("💰 Деньги:", data.Money)

end

-- Подключение событий

Players.PlayerAdded:Connect(addPlayer)

Players.PlayerRemoving:Connect(removePlayer)

-- Автосохранение

task.spawn(function()

	while not closing do

		task.wait(1)

		for player, profile in pairs(profiles) do

			if profile.Closing or profile.Lost then
				continue
			end

			-- Защита от истечения блокировки

			if os.time() >= profile.LockExpiresAt - 15 then

				player:SetAttribute("DataLoaded", false)

				if player.Parent == Players then

					player:Kick(
						"Потеряно соединение с хранилищем данных."
					)

				end

				task.spawn(removePlayer, player)

				continue

			end

			if os.clock() >= profile.NextSave
				and not profile.Saving then

				profile.NextSave = os.clock() + AUTOSAVE

				task.spawn(function()

					local saved = saveData(
						player,
						profile,
						false
					)

					if not saved then

						profile.NextSave = os.clock() + 10

					end

				end)

			end

		end

	end

end)

-- Сохранение при закрытии сервера

game:BindToClose(function()

	closing = true

	deadline = os.clock() + 26

	for player in pairs(profiles) do

		task.spawn(removePlayer, player)

	end

	while next(profiles) or next(loading) do

		if os.clock() >= deadline then

			warn("Истекло время сохранения")

			break

		end

		task.wait(0.1)

	end

end)

-- Обработка уже подключённых игроков

for _, player in ipairs(Players:GetPlayers()) do

	task.spawn(addPlayer, player)

end

print("✅ DataManager запущен!")

print("✅ Конфигурации загружены!")

print("✅ Хранилище:", STORE_NAME)