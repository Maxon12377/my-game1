--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- PROGRESS MANAGER V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_13
-- Серверная система прогрессии:
--   опыт и уровни
--   ранги
--   перерождения
--   коллекция предметов
--==================================================
-- Данные хранятся в ServerStorage.PlayerData
-- в папке Progress и сохраняются DataManager.
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")

--==================================================
-- МОДУЛИ
--==================================================

local Modules = RS:WaitForChild("Modules")

local ProgressConfig = require(
	Modules:WaitForChild("ProgressConfig")
)

local LootConfig = require(
	Modules:WaitForChild("LootConfig")
)

local Upgrades = require(
	Modules:WaitForChild("UpgradesConfig")
)

--==================================================
-- ОБЪЕКТЫ
--==================================================

local PlayerData = SS:WaitForChild("PlayerData")

local Remotes = RS:WaitForChild("Remotes")

local Toast = Remotes:WaitForChild("ToastNotification")

local function getRemote(name)

	local remote = Remotes:FindFirstChild(name)

	if not remote then

		remote = Instance.new("RemoteEvent")

		remote.Name = name

		remote.Parent = Remotes

	end

	assert(
		remote:IsA("RemoteEvent"),
		name .. " должен быть RemoteEvent"
	)

	return remote

end

local ProgressSync = getRemote("ProgressSync")

local RequestRebirth = getRemote("RequestRebirth")

-- Событие успешной продажи

local lootSoldEvent = SSS:FindFirstChild("LootSold")

if not lootSoldEvent then

	lootSoldEvent = Instance.new("BindableEvent")

	lootSoldEvent.Name = "LootSold"

	lootSoldEvent.Parent = SSS

end

assert(
	lootSoldEvent:IsA("BindableEvent"),
	"LootSold должен быть BindableEvent"
)

--==================================================
-- НАСТРОЙКИ
--==================================================

local MAX_MONEY = 1_000_000_000_000

local lastRebirth = {}

local lastCanRebirth = {}

--==================================================
-- ПОЛУЧЕНИЕ ДАННЫХ
--==================================================

local function getFolder(player)

	if player:GetAttribute("DataLoaded") ~= true then

		return nil

	end

	return PlayerData:FindFirstChild(
		tostring(player.UserId)
	)

end

local function getProgress(folder)

	return folder:FindFirstChild("Progress")

end

local function showToast(player, message, kind)

	if player.Parent ~= Players then

		return

	end

	Toast:FireClient(player, message, kind or "Info")

end

--==================================================
-- АТРИБУТЫ И СИНХРОНИЗАЦИЯ
--==================================================

local function getCollectionIds(progress)

	local ids = {}

	local collection = progress:FindFirstChild(
		"Collection"
	)

	if collection then

		for _, child in ipairs(
			collection:GetChildren()
			) do

			if child:IsA("BoolValue") and child.Value then

				table.insert(ids, child.Name)

			end

		end

	end

	return ids

end

local function getCollectionTotal()

	local total = 0

	for _ in pairs(LootConfig.Items) do

		total += 1

	end

	return total

end

local function push(player)

	local folder = getFolder(player)

	if not folder then

		return

	end

	local progress = getProgress(folder)

	if not progress then

		return

	end

	local level = progress:FindFirstChild("Level")

	local xp = progress:FindFirstChild("XP")

	local rebirths = progress:FindFirstChild(
		"Rebirths"
	)

	if not level or not xp or not rebirths then

		return

	end

	local needed = ProgressConfig.XPForLevel(
		level.Value
	)

	local rank = ProgressConfig.GetRank(level.Value)

	local rebirthPercent =
		ProgressConfig.GetRebirthPercent(
			rebirths.Value
		)

	local canRebirth =

		level.Value
		>= ProgressConfig.Rebirth.RequiredLevel

		and folder.Money.Value
		>= ProgressConfig.Rebirth.RequiredMoney

	-- Атрибуты для HUD и LootManager

	player:SetAttribute("Level", level.Value)

	player:SetAttribute("XP", xp.Value)

	player:SetAttribute("XPNeeded", needed)

	player:SetAttribute("RankName", rank.Name)

	player:SetAttribute("Rebirths", rebirths.Value)

	player:SetAttribute(

		"RebirthSalePercent",

		rebirthPercent

	)

	player:SetAttribute("CanRebirth", canRebirth)

	lastCanRebirth[player] = canRebirth

	ProgressSync:FireClient(player, {

		Level = level.Value,

		XP = xp.Value,

		XPNeeded = needed,

		Rebirths = rebirths.Value,

		RebirthPercent = rebirthPercent,

		CanRebirth = canRebirth,

		RankName = rank.Name,

		Collection = getCollectionIds(progress),

		CollectionTotal = getCollectionTotal(),

	})

end

--==================================================
-- НАЧИСЛЕНИЕ ОПЫТА И УРОВНЕЙ
--==================================================

local function grantXP(player, folder, progress, amount)

	if amount <= 0 then

		return 0

	end

	local level = progress:FindFirstChild("Level")

	local xp = progress:FindFirstChild("XP")

	if not level or not xp then

		return 0

	end

	xp.Value += amount

	local levelsGained = 0

	local moneyReward = 0

	while level.Value < ProgressConfig.MaxLevel do

		local needed = ProgressConfig.XPForLevel(
			level.Value
		)

		if needed <= 0 or xp.Value < needed then

			break

		end

		xp.Value -= needed

		level.Value += 1

		levelsGained += 1

		moneyReward += ProgressConfig.LevelReward(
			level.Value
		)

	end

	-- Максимальный уровень: опыт больше не копится

	if level.Value >= ProgressConfig.MaxLevel then

		xp.Value = 0

	end

	if levelsGained > 0 then

		-- Награда за уровни (с учётом максимума)

		if folder.Money.Value + moneyReward
			<= MAX_MONEY then

			folder.Money.Value += moneyReward

		else

			folder.Money.Value = MAX_MONEY

		end

		local rank = ProgressConfig.GetRank(
			level.Value
		)

		showToast(

			player,

			"НОВЫЙ УРОВЕНЬ "

				.. level.Value

				.. "! РАНГ: "

				.. string.upper(rank.Name)

				.. "  +$"

				.. moneyReward,

			"Success"

		)

	end

	return levelsGained

end

--==================================================
-- КОЛЛЕКЦИЯ ПРЕДМЕТОВ
--==================================================

local function registerCollection(player, progress, soldIds)

	local collection = progress:FindFirstChild(
		"Collection"
	)

	if not collection then

		collection = Instance.new("Folder")

		collection.Name = "Collection"

		collection.Parent = progress

	end

	local added = false

	for _, id in ipairs(soldIds) do

		local item = LootConfig.GetItem(id)

		if item and not collection:FindFirstChild(id) then

			local value = Instance.new("BoolValue")

			value.Name = id

			value.Value = true

			value.Parent = collection

			added = true

			showToast(

				player,

				"НОВЫЙ ПРЕДМЕТ КОЛЛЕКЦИИ: "

					.. string.upper(item.Name),

				"Info"

			)

		end

	end

	return added

end

--==================================================
-- ОБРАБОТКА ПРОДАЖИ
--==================================================

if lootSoldEvent then

	lootSoldEvent.Event:Connect(function(

		player,
		soldIds,
		soldCount,
		basePrice,
		total

	)

		if typeof(player) ~= "Instance"
			or not player:IsA("Player") then

			return

		end

		local folder = getFolder(player)

		if not folder then

			return

		end

		local progress = getProgress(folder)

		if not progress then

			return

		end

		-- Опыт по редкости проданных предметов

		local xpGain = 0

		local cleanIds = {}

		if type(soldIds) == "table" then

			for _, id in ipairs(soldIds) do

				if type(id) == "string" then

					table.insert(cleanIds, id)

					local item = LootConfig.GetItem(id)

					if item then

						xpGain += ProgressConfig
							.XPByRarity[item.Rarity]

							or 0

					end

				end

			end

		end

		if xpGain > 0 then

			grantXP(player, folder, progress, xpGain)

		end

		registerCollection(
			player,
			progress,
			cleanIds
		)

		push(player)

	end)

end

--==================================================
-- ПЕРЕРОЖДЕНИЕ
--==================================================

RequestRebirth.OnServerEvent:Connect(function(player)

	local now = os.clock()

	if now - (lastRebirth[player] or -math.huge)
		< ProgressConfig.Rebirth.Cooldown then

		return

	end

	lastRebirth[player] = now

	local folder = getFolder(player)

	if not folder then

		showToast(player, "Профиль не загружен", "Error")

		return

	end

	local progress = getProgress(folder)

	if not progress then

		return

	end

	local level = progress:FindFirstChild("Level")

	local rebirths = progress:FindFirstChild(
		"Rebirths"
	)

	local xp = progress:FindFirstChild("XP")

	if not level or not rebirths or not xp then

		return

	end

	-- Проверка требований на сервере

	if level.Value
		< ProgressConfig.Rebirth.RequiredLevel then

		showToast(

			player,

			"Нужен уровень "

				.. ProgressConfig.Rebirth.RequiredLevel,

			"Error"

		)

		return

	end

	if folder.Money.Value
		< ProgressConfig.Rebirth.RequiredMoney then

		showToast(

			player,

			"Нужно $"

				.. ProgressConfig.Rebirth.RequiredMoney,

			"Error"

		)

		return

	end

	-- Сброс: уровень, опыт, деньги, улучшения.
	-- Гаджеты, донат, коллекция, достижения,
	-- статистика и титулы сохраняются.

	folder.Money.Value = 0

	local defaults = Upgrades.GetDefaultLevels()

	for id, defaultLevel in pairs(defaults) do

		local value = folder.UpgradeLevels:FindFirstChild(
			id
		)

		if value then

			value.Value = defaultLevel

		end

	end

	level.Value = 1

	xp.Value = 0

	rebirths.Value += 1

	local percent = ProgressConfig.GetRebirthPercent(
		rebirths.Value
	)

	showToast(

		player,

		"ПЕРЕРОЖДЕНИЕ №"

			.. rebirths.Value

			.. "! БОНУС К ПРОДАЖЕ: +"

			.. percent

			.. "%",

		"Success"

	)

	push(player)

end)

--==================================================
-- ЗАПРОС СОСТОЯНИЯ ОТ КЛИЕНТА
--==================================================

ProgressSync.OnServerEvent:Connect(function(player)

	push(player)

end)

--==================================================
-- НАСТРОЙКА ИГРОКА
--==================================================

local function setupPlayer(player)

	task.spawn(function()

		while player.Parent == Players
			and player:GetAttribute("DataLoaded") ~= true do

			task.wait(0.25)

		end

		if player.Parent ~= Players then

			return

		end

		local folder = getFolder(player)

		if not folder then

			return

		end

		push(player)

		-- Кнопка перерождения загорается
		-- при пересечении порога денег

		local money = folder:FindFirstChild("Money")

		if money then

			money.Changed:Connect(function()

				local progress = getProgress(folder)

				if not progress then

					return

				end

				local level = progress:FindFirstChild(
					"Level"
				)

				local can = level

					and level.Value

					>= ProgressConfig

					.Rebirth

					.RequiredLevel

					and money.Value

					>= ProgressConfig

					.Rebirth

					.RequiredMoney

				if can ~= lastCanRebirth[player] then

					push(player)

				end

			end)

		end

	end)

end

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)

	lastRebirth[player] = nil

	lastCanRebirth[player] = nil

end)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

--==================================================
-- ЗАПУСК
--==================================================

print("==========================================")

print("✅ PROGRESS MANAGER ЗАПУЩЕН")

print("✅ Максимальный уровень:", ProgressConfig.MaxLevel)

print("✅ Перерождение: уровень "
	.. ProgressConfig.Rebirth.RequiredLevel
	.. " + $"
	.. ProgressConfig.Rebirth.RequiredMoney)

print("✅ Бонус за перерождение: +"
	.. ProgressConfig.Rebirth.BonusPercentPerRebirth
	.. "%")

print("✅ Коллекция:", getCollectionTotal(), "предметов")

print("==========================================")
