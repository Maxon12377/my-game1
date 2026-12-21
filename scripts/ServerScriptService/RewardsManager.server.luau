--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- REWARDS MANAGER V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_12
-- Серверная система наград:
--   ежедневные награды
--   награды за время игры
--   ежедневные задания
--   достижения и титулы
--==================================================
-- Прогресс хранится в ServerStorage.PlayerData
-- в папке Rewards и сохраняется DataManager.
-- Все награды выдаются только на сервере.
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Lighting = game:GetService("Lighting")

--==================================================
-- МОДУЛИ
--==================================================

local Modules = RS:WaitForChild("Modules")

local RewardsConfig = require(
	Modules:WaitForChild("RewardsConfig")
)

local Gadgets = require(
	Modules:WaitForChild("GadgetsConfig")
)

local LootConfig = require(
	Modules:WaitForChild("LootConfig")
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

local UpdateRewards = getRemote("UpdateRewards")

local ClaimReward = getRemote("ClaimReward")

local SelectTitle = getRemote("SelectTitle")

--==================================================
-- СЕРВЕРНЫЕ СОБЫТИЯ
--==================================================
-- Создаём при необходимости: другие скрипты
-- находят их через FindFirstChild.

local function getBindable(name)

	local event = SSS:FindFirstChild(name)

	if not event then

		event = Instance.new("BindableEvent")

		event.Name = name

		event.Parent = SSS

	end

	assert(
		event:IsA("BindableEvent"),
		name .. " должен быть BindableEvent"
	)

	return event

end

local lootSoldEvent = getBindable("LootSold")

local stunEvent = getBindable("StunNeighbor")

local hidEvent = getBindable("PlayerSuccessfullyHid")

--==================================================
-- НАСТРОЙКИ
--==================================================

local MAX_MONEY = 1_000_000_000_000

local TICK = RewardsConfig.Settings.PlaytimeTickSeconds

local CLAIM_COOLDOWN = RewardsConfig.Settings.ClaimCooldown

local lastClaim = {}

local playerConnections = {}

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

local function getRewards(folder)

	return folder:FindFirstChild("Rewards")

end

local function showToast(player, message, kind)

	if player.Parent ~= Players then

		return

	end

	Toast:FireClient(player, message, kind or "Info")

end

--==================================================
-- ЗНАЧЕНИЯ НАГРАД
--==================================================

local function readValue(rewards, name, fallback)

	local object = rewards:FindFirstChild(name)

	if object and object.Value ~= nil then

		return object.Value

	end

	return fallback

end

local function writeValue(rewards, name, value)

	local object = rewards:FindFirstChild(name)

	if object then

		object.Value = value

	end

end

local function questValue(rewards, index, part)

	return readValue(
		rewards,
		"Quest" .. index .. part,
		nil
	)

end

local function writeQuestValue(rewards, index, part, value)

	writeValue(
		rewards,
		"Quest" .. index .. part,
		value
	)

end

--==================================================
-- СУТКИ СЕРВЕРА
--==================================================

local function ensureDay(player, folder)

	local rewards = getRewards(folder)

	if not rewards then

		return nil

	end

	local day = RewardsConfig.GetDayIndex()

	-- Сброс времени игры в новые сутки

	if readValue(rewards, "PlaytimeDay", 0) ~= day then

		writeValue(rewards, "PlaytimeDay", day)

		writeValue(rewards, "PlaytimeToday", 0)

	end

	-- Новые задания в новые сутки

	if readValue(rewards, "QuestDay", 0) ~= day then

		writeValue(rewards, "QuestDay", day)

		local ids = RewardsConfig.GetDailyQuestIds(
			day,
			player.UserId
		)

		for index = 1, 3 do

			writeQuestValue(
				rewards, index, "Id", ids[index] or ""
			)

			writeQuestValue(
				rewards, index, "Progress", 0
			)

			writeQuestValue(
				rewards, index, "Claimed", false
			)

		end

	end

	return rewards

end

--==================================================
-- СОСТОЯНИЕ ДЛЯ КЛИЕНТА
--==================================================

local function buildState(player, folder)

	local rewards = getRewards(folder)

	if not rewards then

		return nil

	end

	local quests = {}

	for index = 1, 3 do

		table.insert(quests, {

			Id = questValue(rewards, index, "Id") or "",

			Progress = questValue(
				rewards, index, "Progress"
			) or 0,

			Claimed = questValue(
				rewards, index, "Claimed"
			) or false,

		})

	end

	local unlocked = {}

	local achievementFolder = rewards:FindFirstChild(
		"Achievements"
	)

	if achievementFolder then

		for _, child in ipairs(
			achievementFolder:GetChildren()
			) do

			if child:IsA("BoolValue") and child.Value then

				table.insert(unlocked, child.Name)

			end

		end

	end

	return {

		Day = RewardsConfig.GetDayIndex(),

		DayEndsAt = RewardsConfig.GetDayEndsAt(),

		DailyStreak = readValue(
			rewards, "DailyStreak", 0
		),

		DailyLastDay = readValue(
			rewards, "DailyLastDay", 0
		),

		PlaytimeToday = readValue(
			rewards, "PlaytimeToday", 0
		),

		PlaytimeMask = readValue(
			rewards, "PlaytimeMask", 0
		),

		PlaytimeTotal = readValue(
			rewards, "PlaytimeTotal", 0
		),

		Quests = quests,

		Achievements = unlocked,

		SelectedTitle = readValue(
			rewards, "SelectedTitle", ""
		),

		BorisSlips = readValue(
			rewards, "BorisSlips", 0
		),

		QuestsCompleted = readValue(
			rewards, "QuestsCompleted", 0
		),

		Money = folder.Money.Value,

		TotalStolen = folder.TotalStolen.Value,

	}

end

local function push(player)

	local folder = getFolder(player)

	if not folder then

		return

	end

	local state = buildState(player, folder)

	if state then

		UpdateRewards:FireClient(player, state)

	end

end

--==================================================
-- ВЫДАЧА НАГРАД
--==================================================
-- Атомарно: либо выдаётся полностью,
-- либо ничего не списывается и не начисляется.

local function grantReward(player, folder, reward)

	if reward.Type == "Money" then

		if folder.Money.Value + reward.Amount
			> MAX_MONEY then

			return false, "Достигнут максимум денег"

		end

		folder.Money.Value += reward.Amount

		return true

	end

	if reward.Type == "Gadgets" then

		local inventory = folder.GadgetsInventory

		-- Сначала проверяем все слоты

		for id, amount in pairs(reward.Gadgets) do

			local value = inventory:FindFirstChild(id)

			local config = Gadgets.Gadgets[id]

			if not value or not config then

				return false, "Ошибка награды"

			end

			if value.Value + amount
				> config.MaxInventory then

				return false,
					"Инвентарь гаджетов полон. "

					.. "Сначала продай добычу."

			end

		end

		-- Потом выдаём

		for id, amount in pairs(reward.Gadgets) do

			inventory[id].Value += amount

		end

		return true

	end

	return false, "Неизвестная награда"

end

--==================================================
-- ДОСТИЖЕНИЯ
--==================================================

local function isUnlocked(rewards, id)

	local folder = rewards:FindFirstChild(
		"Achievements"
	)

	if not folder then

		return false

	end

	local value = folder:FindFirstChild(id)

	return value ~= nil and value.Value == true

end

local function evaluateCondition(condition, folder, rewards)

	if condition.Type == "TotalStolen" then

		return folder.TotalStolen.Value
			>= condition.Value

	end

	if condition.Type == "Money" then

		return folder.Money.Value >= condition.Value

	end

	if condition.Type == "BorisSlips" then

		return readValue(rewards, "BorisSlips", 0)
			>= condition.Value

	end

	if condition.Type == "Playtime" then

		return readValue(rewards, "PlaytimeTotal", 0)
			>= condition.Value

	end

	if condition.Type == "Level" then

		local progress = folder:FindFirstChild(
			"Progress"
		)

		local level = progress
			and progress:FindFirstChild("Level")

		return level ~= nil
			and level.Value >= condition.Value

	end

	if condition.Type == "CollectionFull" then

		local progress = folder:FindFirstChild(
			"Progress"
		)

		local collection = progress
			and progress:FindFirstChild("Collection")

		local total = 0

		for _ in pairs(LootConfig.Items) do

			total += 1

		end

		local count = collection
			and #collection:GetChildren()
			or 0

		return total > 0 and count >= total

	end

	if condition.Type == "Flag" then

		local flag = rewards:FindFirstChild(
			condition.Value
		)

		return flag ~= nil and flag.Value == true

	end

	return false

end

local function unlockAchievement(player, rewards, id)

	if isUnlocked(rewards, id) then

		return false

	end

	local config = RewardsConfig.GetAchievement(id)

	if not config then

		return false

	end

	local folder = rewards:FindFirstChild(
		"Achievements"
	)

	if not folder then

		folder = Instance.new("Folder")

		folder.Name = "Achievements"

		folder.Parent = rewards

	end

	local value = Instance.new("BoolValue")

	value.Name = id

	value.Value = true

	value.Parent = folder

	showToast(
		player,
		"ДОСТИЖЕНИЕ: " .. config.Title,
		"Success"
	)

	return true

end

local function checkAchievements(player, folder)

	local rewards = getRewards(folder)

	if not rewards then

		return false

	end

	local changed = false

	for _, achievement in ipairs(
		RewardsConfig.Achievements
		) do

		if not isUnlocked(rewards, achievement.Id)
			and evaluateCondition(
				achievement.Condition,
				folder,
				rewards
			) then

			if unlockAchievement(
				player,
				rewards,
				achievement.Id
				) then

				changed = true

			end

		end

	end

	return changed

end

--==================================================
-- ПРОГРЕСС ЗАДАНИЙ
--==================================================

local function addQuestProgress(player, folder, eventName, payload)

	local rewards = ensureDay(player, folder)

	if not rewards then

		return false

	end

	local changed = false

	for index = 1, 3 do

		local claimed = questValue(
			rewards, index, "Claimed"
		)

		local id = questValue(rewards, index, "Id")

		if not claimed and type(id) == "string"
			and id ~= "" then

			local quest = RewardsConfig.GetQuest(id)

			if quest and quest.Event == eventName then

				local progress = questValue(
					rewards, index, "Progress"
				) or 0

				local add = 0

				if quest.Metric == "ItemCount" then

					add = payload.soldCount or 0

				elseif quest.Metric == "Money" then

					add = payload.total or 0

				elseif quest.Metric == "HasItem" then

					if payload.idSet
						and payload.idSet[quest.ItemId] then

						add = quest.Goal

					end

				elseif quest.Metric == "Owner" then

					if payload.owner == player then

						add = quest.Goal

					end

				elseif quest.Metric == "Count" then

					if payload.subject == player then

						add = 1

					end

				end

				if add > 0 then

					local newProgress = math.min(

						quest.Goal,

						progress + add

					)

					if newProgress ~= progress then

						writeQuestValue(
							rewards,
							index,
							"Progress",
							newProgress
						)

						changed = true

					end

				end

			end

		end

	end

	return changed

end

--==================================================
-- ПОЛУЧЕНИЕ ЕЖЕДНЕВНОЙ НАГРАДЫ
--==================================================

local function claimDaily(player, folder)

	local rewards = ensureDay(player, folder)

	if not rewards then

		showToast(player, "Профиль не загружен", "Error")

		return

	end

	local day = RewardsConfig.GetDayIndex()

	local streak = readValue(rewards, "DailyStreak", 0)

	local lastDay = readValue(rewards, "DailyLastDay", 0)

	local nextDay, alreadyClaimed =
		RewardsConfig.GetNextDaily(
			streak,
			lastDay,
			day
		)

	if alreadyClaimed or not nextDay then

		showToast(
			player,
			"Награда за сегодня уже получена",
			"Error"
		)

		return

	end

	local reward = RewardsConfig.GetDaily(nextDay)

	if not reward then

		return

	end

	local ok, err = grantReward(player, folder, reward)

	if not ok then

		showToast(player, err, "Error")

		return

	end

	writeValue(rewards, "DailyStreak", nextDay)

	writeValue(rewards, "DailyLastDay", day)

	showToast(
		player,
		"ЕЖЕДНЕВНАЯ НАГРАДА ДЕНЬ "
			.. nextDay
			.. ": "
			.. reward.Text,
		"Success"
	)

	checkAchievements(player, folder)

	push(player)

end

--==================================================
-- ПОЛУЧЕНИЕ НАГРАДЫ ЗА ВРЕМЯ ИГРЫ
--==================================================

local function claimPlaytime(player, folder, index)

	if type(index) ~= "number" then

		return

	end

	index = math.floor(index)

	local tier = RewardsConfig.GetPlaytimeTier(index)

	if not tier then

		return

	end

	local rewards = ensureDay(player, folder)

	if not rewards then

		showToast(player, "Профиль не загружен", "Error")

		return

	end

	local mask = readValue(rewards, "PlaytimeMask", 0)

	local bit = bit32.lshift(1, index - 1)

	if bit32.band(mask, bit) ~= 0 then

		showToast(
			player,
			"Эта награда уже получена сегодня",
			"Error"
		)

		return

	end

	local need = tier.Minutes * 60

	local played = readValue(rewards, "PlaytimeToday", 0)

	if played < need then

		local left = math.ceil((need - played) / 60)

		showToast(
			player,
			"Играй ещё " .. left .. " мин.",
			"Error"
		)

		return

	end

	local ok, err = grantReward(player, folder, tier)

	if not ok then

		showToast(player, err, "Error")

		return

	end

	writeValue(
		rewards,
		"PlaytimeMask",
		bit32.bor(mask, bit)
	)

	showToast(
		player,
		"НАГРАДА ЗА ВРЕМЯ (" .. tier.Minutes .. " мин): "
			.. tier.Text,
		"Success"
	)

	checkAchievements(player, folder)

	push(player)

end

--==================================================
-- ПОЛУЧЕНИЕ НАГРАДЫ ЗА ЗАДАНИЕ
--==================================================

local function claimQuest(player, folder, index)

	if type(index) ~= "number" then

		return

	end

	index = math.floor(index)

	if index < 1 or index > 3 then

		return

	end

	local rewards = ensureDay(player, folder)

	if not rewards then

		showToast(player, "Профиль не загружен", "Error")

		return

	end

	local id = questValue(rewards, index, "Id")

	if type(id) ~= "string" or id == "" then

		return

	end

	local quest = RewardsConfig.GetQuest(id)

	if not quest then

		return

	end

	if questValue(rewards, index, "Claimed") then

		showToast(
			player,
			"Награда за задание уже получена",
			"Error"
		)

		return

	end

	local progress = questValue(
		rewards, index, "Progress"
	) or 0

	if progress < quest.Goal then

		showToast(
			player,
			"Задание ещё не выполнено",
			"Error"
		)

		return

	end

	local ok, err = grantReward(player, folder, {

		Type = "Money",

		Amount = quest.Reward,

	})

	if not ok then

		showToast(player, err, "Error")

		return

	end

	writeQuestValue(rewards, index, "Claimed", true)

	writeValue(
		rewards,
		"QuestsCompleted",

		readValue(rewards, "QuestsCompleted", 0) + 1
	)

	showToast(
		player,
		"ЗАДАНИЕ ВЫПОЛНЕНО: +" .. quest.Reward .. "$",
		"Success"
	)

	checkAchievements(player, folder)

	push(player)

end

--==================================================
-- ТИТУЛ НАД ГОЛОВОЙ
--==================================================

local function updateTitleTag(player)

	local character = player.Character

	if not character then

		return

	end

	local head = character:FindFirstChild("Head")

	if not head then

		return

	end

	local old = head:FindFirstChild("RewardTitleTag")

	if old then

		old:Destroy()

	end

	local folder = getFolder(player)

	if not folder then

		return

	end

	local rewards = getRewards(folder)

	if not rewards then

		return

	end

	local titleId = readValue(rewards, "SelectedTitle", "")

	if titleId == "" then

		return

	end

	-- Титул скрывается при переносе добычи
	-- и во время укрытия (как VIP-титул).

	if (player:GetAttribute("CarryCount") or 0) > 0 then

		return

	end

	if player:GetAttribute("IsHidden") == true then

		return

	end

	local config = RewardsConfig.GetAchievement(titleId)

	if not config then

		return

	end

	local gui = Instance.new("BillboardGui")

	gui.Name = "RewardTitleTag"

	gui.Size = UDim2.fromOffset(200, 26)

	-- Выше обычного имени и VIP-титула

	gui.StudsOffset = Vector3.new(0, 3.7, 0)

	gui.MaxDistance = 70

	gui.AlwaysOnTop = false

	gui.Parent = head

	local label = Instance.new("TextLabel")

	label.Size = UDim2.fromScale(1, 1)

	label.BackgroundTransparency = 1

	label.Text = string.upper(config.Title)

	label.TextColor3 = config.Color

	label.TextStrokeColor3 = Color3.new(0, 0, 0)

	label.TextStrokeTransparency = 0.35

	label.TextSize = 14

	label.Font = Enum.Font.GothamBlack

	label.Parent = gui

end

local function setupTitleWatchers(player)

	local connections = playerConnections[player]

	if not connections then

		return

	end

	local function connect(signal, callback)

		local connection = signal:Connect(callback)

		table.insert(connections, connection)

	end

	connect(player.CharacterAdded, function()

		task.defer(updateTitleTag, player)

	end)

	connect(
		player:GetAttributeChangedSignal("CarryCount"),
		function()

			updateTitleTag(player)

		end
	)

	connect(
		player:GetAttributeChangedSignal("IsHidden"),
		function()

			updateTitleTag(player)

		end
	)

end

--==================================================
-- ОБРАБОТКА СОБЫТИЙ
--==================================================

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

	local idSet = {}

	if type(soldIds) == "table" then

		for _, id in ipairs(soldIds) do

			if type(id) == "string" then

				idSet[id] = true

			end

		end

	end

	-- Флаг для достижения "Легендарный похититель унитазов"

	if idSet["GoldenToilet"] then

		local rewards = getRewards(folder)

		if rewards then

			local flag = rewards:FindFirstChild(
				"GoldenToiletSold"
			)

			if flag then

				flag.Value = true

			end

		end

	end

	addQuestProgress(player, folder, "LootSold", {

		soldCount = tonumber(soldCount) or 0,

		total = tonumber(total) or 0,

		idSet = idSet,

	})

	-- Ночные задания (ЭТАП 14)

	if Lighting:GetAttribute("IsNight") == true then

		addQuestProgress(player, folder, "NightLootSold", {

			soldCount = tonumber(soldCount) or 0,

			total = tonumber(total) or 0,

			idSet = idSet,

		})

	end

	checkAchievements(player, folder)

	push(player)

end)

stunEvent.Event:Connect(function(duration, owner)

	if typeof(owner) ~= "Instance"
		or not owner:IsA("Player") then

		return

	end

	local folder = getFolder(owner)

	if not folder then

		return

	end

	local rewards = getRewards(folder)

	if rewards then

		writeValue(

			rewards,

			"BorisSlips",

			readValue(rewards, "BorisSlips", 0) + 1

		)

	end

	addQuestProgress(owner, folder, "StunNeighbor", {

		owner = owner,

	})

	-- Ночные задания (ЭТАП 14)

	if Lighting:GetAttribute("IsNight") == true then

		addQuestProgress(owner, folder, "NightStunNeighbor", {

			owner = owner,

		})

	end

	checkAchievements(owner, folder)

	push(owner)

end)

hidEvent.Event:Connect(function(player)

	if typeof(player) ~= "Instance"
		or not player:IsA("Player") then

		return

	end

	local folder = getFolder(player)

	if not folder then

		return

	end

	addQuestProgress(
		player,
		folder,
		"PlayerSuccessfullyHid",
		{ subject = player }
	)

	checkAchievements(player, folder)

	push(player)

end)

--==================================================
-- КОМАНДЫ КЛИЕНТА
--==================================================

local function onClaim(player, kind, index)

	if type(kind) ~= "string" then

		return

	end

	local now = os.clock()

	if now - (lastClaim[player] or -math.huge)
		< CLAIM_COOLDOWN then

		return

	end

	lastClaim[player] = now

	-- Клиент только запрашивает синхронизацию

	if kind == "Sync" then

		push(player)

		return

	end

	local folder = getFolder(player)

	if not folder then

		showToast(player, "Профиль не загружен", "Error")

		return

	end

	if kind == "Daily" then

		claimDaily(player, folder)

	elseif kind == "Playtime" then

		claimPlaytime(player, folder, index)

	elseif kind == "Quest" then

		claimQuest(player, folder, index)

	end

end

ClaimReward.OnServerEvent:Connect(onClaim)

--==================================================
-- ВЫБОР ТИТУЛА
--==================================================

SelectTitle.OnServerEvent:Connect(function(player, titleId)

	if type(titleId) ~= "string"
		or #titleId > RewardsConfig.Settings.MaxTitleLength then

		return

	end

	local now = os.clock()

	if now - (lastClaim[player] or -math.huge)
		< CLAIM_COOLDOWN then

		return

	end

	lastClaim[player] = now

	local folder = getFolder(player)

	if not folder then

		showToast(player, "Профиль не загружен", "Error")

		return

	end

	local rewards = getRewards(folder)

	if not rewards then

		return

	end

	-- Пустая строка сбрасывает выбранный титул

	if titleId == "" then

		writeValue(rewards, "SelectedTitle", "")

		updateTitleTag(player)

		push(player)

		return

	end

	local config = RewardsConfig.GetAchievement(titleId)

	if not config then

		return

	end

	if not isUnlocked(rewards, titleId) then

		showToast(
			player,
			"Сначала получи достижение",
			"Error"
		)

		return

	end

	writeValue(rewards, "SelectedTitle", titleId)

	updateTitleTag(player)

	showToast(
		player,
		"ТИТУЛ: " .. config.Title,
		"Success"
	)

	push(player)

end)

--==================================================
-- НАЧИСЛЕНИЕ ВРЕМЕНИ ИГРЫ
--==================================================

task.spawn(function()

	while true do

		task.wait(TICK)

		for _, player in ipairs(Players:GetPlayers()) do

			local folder = getFolder(player)

			if folder then

				ensureDay(player, folder)

				local rewards = getRewards(folder)

				if rewards then

					writeValue(

						rewards,

						"PlaytimeToday",

						readValue(
							rewards,
							"PlaytimeToday",
							0
						) + TICK

					)

					writeValue(

						rewards,

						"PlaytimeTotal",

						readValue(
							rewards,
							"PlaytimeTotal",
							0
						) + TICK

					)

					checkAchievements(player, folder)

					push(player)

				end

			end

		end

	end

end)

--==================================================
-- НАСТРОЙКА ИГРОКА
--==================================================

local function setupPlayer(player)

	if playerConnections[player] then

		return

	end

	playerConnections[player] = {}

	setupTitleWatchers(player)

	-- Ожидаем загрузку профиля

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

		ensureDay(player, folder)

		checkAchievements(player, folder)

		updateTitleTag(player)

		push(player)

	end)

end

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)

	local connections = playerConnections[player]

	if connections then

		for _, connection in ipairs(connections) do

			connection:Disconnect()

		end

	end

	playerConnections[player] = nil

	lastClaim[player] = nil

end)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

--==================================================
-- ЗАПУСК
--==================================================

print("==========================================")

print("✅ REWARDS MANAGER ЗАПУЩЕН")

print("✅ Ежедневные награды: 7 дней")

print("✅ Награды за время: 6 уровней")

print("✅ Задания в сутки:", #RewardsConfig.Quests)

print("✅ Достижений:", #RewardsConfig.Achievements)

print("✅ События: LootSold, StunNeighbor,")
print("   PlayerSuccessfullyHid")

print("==========================================")