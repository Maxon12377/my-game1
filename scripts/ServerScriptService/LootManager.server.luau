-- CRAZY_NEIGHBOR_PREMIUM_11_5
-- CRAZY_NEIGHBOR_STAGE_8_INSTALLED
-- CRAZY_NEIGHBOR_PREMIUM_11_9_3
--==================================================
-- CRAZY NEIGHBOR
-- LOOT MANAGER V3
--==================================================
-- Обновление 11.9.3:
-- - продажа считается через PremiumConfig.CalculateSale
-- - вместимость считается через PremiumConfig.GetMaxCarry
-- - серверное событие LootSold для заданий и опыта
-- - удалены дублирующиеся проверки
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

local LootConfig = require(
	Modules:WaitForChild("LootConfig")
)

local Upgrades = require(
	Modules:WaitForChild("UpgradesConfig")
)

--==================================================
-- ОБЪЕКТЫ
--==================================================

local Models = RS:WaitForChild("LootModels")

local SpawnFolder = workspace:WaitForChild("LootSpawns")

local ActiveLoot = workspace:WaitForChild("ActiveLoot")

local Bases = workspace
	:WaitForChild("Map")
	:WaitForChild("PlayerBases")

local PlayerData = SS:WaitForChild("PlayerData")

local Remotes = RS:WaitForChild("Remotes")

local DropRemote = Remotes:WaitForChild("DropLoot")

local SellNotification = Remotes:WaitForChild("SellNotification")

local UpdateHUD = Remotes:WaitForChild("UpdateHUD")

local Toast = Remotes:WaitForChild("ToastNotification")

--==================================================
-- НАСТРОЙКИ
--==================================================

local DROP_LIFETIME = 15

local SELL_COOLDOWN = 0.5

local PICKUP_COOLDOWN = 0.25

local MAX_MONEY = 1_000_000_000_000

local MAX_STOLEN = 1_000_000_000

-- Пока система отмычек ещё не установлена,
-- в Studio разрешаем тестировать все зоны.

local TEST_UNLOCK_ALL = false

--==================================================
-- СЕРВЕРНЫЕ ТАБЛИЦЫ
--==================================================

local spawns = {}

local inventories = {}

local lastDrop = {}

local lastSell = {}

local lastPickup = {}

local playerConnections = {}

--==================================================
-- СОБЫТИЕ ДЛЯ БУДУЩЕГО NEIGHBOR AI
--==================================================

local caughtEvent = SSS:FindFirstChild("PlayerCaught")

if not caughtEvent then

	caughtEvent = Instance.new("BindableEvent")

	caughtEvent.Name = "PlayerCaught"

	caughtEvent.Parent = SSS

end

assert(
	caughtEvent:IsA("BindableEvent"),
	"PlayerCaught должен быть BindableEvent"
)

--==================================================
-- СОБЫТИЕ УСПЕШНОЙ ПРОДАЖИ
--==================================================
-- Для будущих заданий, опыта и достижений.
-- Продажа подтверждается здесь, а не через Money.Changed.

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
-- ПОЛУЧЕНИЕ ДАННЫХ
--==================================================

local function getData(player)

	if player:GetAttribute("DataLoaded") ~= true then
		return nil
	end

	return PlayerData:FindFirstChild(
		tostring(player.UserId)
	)

end

local function getCharacter(player)

	local character = player.Character

	if not character then
		return
	end

	local root = character:FindFirstChild("HumanoidRootPart")

	local humanoid = character:FindFirstChildOfClass("Humanoid")

	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	return character, root, humanoid

end

--==================================================
-- ПРОВЕРКА ВИДИМОСТИ
--==================================================

local function hasVisibility(character, target)

	local head = character:FindFirstChild("Head")

	if not head then
		return false
	end

	local params = RaycastParams.new()

	params.FilterType = Enum.RaycastFilterType.Exclude

	params.FilterDescendantsInstances = {
		character,
		ActiveLoot,
		SpawnFolder,
	}

	local result = workspace:Raycast(
		head.Position,
		target - head.Position,
		params
	)

	return result == nil

end

--==================================================
-- ОБНОВЛЕНИЕ СКОРОСТИ И HUD
--==================================================

--==================================================
-- PREMIUM: СЕРВЕРНЫЕ БОНУСЫ
--==================================================

local PremiumConfig = require(
	Modules:WaitForChild("PremiumConfig")
)

-- Вместимость считает единый PremiumConfig V2:
-- четвёртый слот только после полной прокачки
-- рюкзака и только с пропуском Big Backpack.

local function getPremiumCarry(player, data)

	local capacityLevel =
		data.UpgradeLevels.Capacity.Value

	local normalCapacity =
		Upgrades.GetMaxCarry(capacityLevel)

	local capacityConfig =
		Upgrades.Upgrades.Capacity

	local maxLevel = 3

	if capacityConfig
		and capacityConfig.MaxLevel then

		maxLevel = capacityConfig.MaxLevel

	end

	return PremiumConfig.GetMaxCarry(
		player,
		normalCapacity,
		capacityLevel,
		maxLevel
	)

end

-- Бонус продажи считает единый PremiumConfig V2:
-- VIP +15%, ExtraMoney +25%, суммарно до 40%.

local function calculatePremiumSale(player, basePrice)

	local total, bonus, percent =
		PremiumConfig.CalculateSale(
			player,
			basePrice
		)

	-- Постоянный бонус перерождений (этап 13):
	-- +10% к продаже за каждое перерождение

	local rebirthPercent =
		player:GetAttribute(
			"RebirthSalePercent"
		) or 0

	if rebirthPercent > 0 then

		local rebirthBonus = math.floor(

			(basePrice * rebirthPercent + 50)

				/ 100

		)

		total += rebirthBonus

		bonus += rebirthBonus

		percent += rebirthPercent

	end

	return total, bonus, percent

end

local function refreshPlayer(player)

	local inventory = inventories[player]

	if not inventory then
		return
	end

	local data = getData(player)

	if not data then
		return
	end

	local weight = 0
	local basePrice = 0
	local hudItems = {}

	for _, record in ipairs(inventory) do

		weight += record.Item.WeightSlowdown

		basePrice += record.Item.Price

		table.insert(hudItems, {

			Id = record.Id,

			Name = record.Item.Name,

			Price = record.Item.Price,

			Weight = record.Item.WeightSlowdown,

			Rarity = record.Item.Rarity,

		})

	end

	local totalPrice, bonus, percent =
		calculatePremiumSale(player, basePrice)

	local maxCarry =
		getPremiumCarry(player, data)

	local levels = data.UpgradeLevels

	local speed = LootConfig.CalculateWalkSpeed(

		levels.Speed.Value,

		levels.Strength.Value,

		weight,

		player:GetAttribute(
			"TemporarySpeedBonus"
		) or 0

	)

	local crouching =
		player:GetAttribute("IsCrouching") == true

	local hidden =
		player:GetAttribute("IsHidden") == true

	local caught =
		player:GetAttribute("IsCaught") == true

	if crouching then

		speed = math.clamp(
			speed * 0.45,
			4,
			10
		)

	end

	if hidden or caught then
		speed = 0
	end

	player:SetAttribute(
		"CarryCount",
		#inventory
	)

	player:SetAttribute(
		"CarriedWeight",
		weight
	)

	player:SetAttribute(
		"CurrentWalkSpeed",
		speed
	)

	player:SetAttribute(
		"MaxCarry",
		maxCarry
	)

	player:SetAttribute(
		"CarryPrice",
		totalPrice
	)

	player:SetAttribute(
		"CarryBasePrice",
		basePrice
	)

	player:SetAttribute(
		"CarryPremiumBonus",
		bonus
	)

	player:SetAttribute(
		"PremiumSalePercent",
		percent
	)

	local _, _, humanoid =
		getCharacter(player)

	if humanoid then

		humanoid.WalkSpeed = speed

	end

	if player.Parent ~= Players then
		return
	end

	UpdateHUD:FireClient(player, {

		Money = data.Money.Value,

		Items = hudItems,

		BasePrice = basePrice,

		TotalPrice = totalPrice,

		PremiumBonus = bonus,

		PremiumPercent = percent,

		TotalWeight = weight,

		CarryCount = #inventory,

		MaxCarry = maxCarry,

		WalkSpeed = speed,

		IsCrouching = crouching,

		IsHidden = hidden,

	})

end

--==================================================
-- СОЗДАНИЕ НАДПИСЕЙ И РЕДКОСТИ
--==================================================

local function addVisuals(model, item)

	local rarity = LootConfig.Rarities[item.Rarity]

	local root = model.PrimaryPart

	local height = model:GetAttribute("ModelHeight") or 3

	local highlight = Instance.new("Highlight")

	highlight.Name = "RarityHighlight"

	highlight.Adornee = model

	highlight.FillColor = rarity.Color

	highlight.OutlineColor = rarity.Color

	highlight.FillTransparency = 0.87

	highlight.OutlineTransparency = 0.1

	highlight.DepthMode = Enum.HighlightDepthMode.Occluded

	highlight.Parent = model

	local gui = Instance.new("BillboardGui")

	gui.Name = "LootInfo"

	gui.Adornee = root

	gui.Size = UDim2.fromOffset(185, 66)

	gui.StudsOffsetWorldSpace =
		Vector3.new(0, height + 1.4, 0)

	gui.MaxDistance = 28

	gui.AlwaysOnTop = false

	gui.LightInfluence = 0

	gui.Parent = root

	local function label(name, text, y, size, color)

		local obj = Instance.new("TextLabel")

		obj.Name = name

		obj.Size = UDim2.fromOffset(185, size + 4)

		obj.Position = UDim2.fromOffset(0, y)

		obj.BackgroundTransparency = 1

		obj.Text = text

		obj.TextColor3 = color

		obj.TextSize = size

		obj.Font = Enum.Font.GothamBlack

		obj.TextStrokeTransparency = 0.12

		obj.Parent = gui

		return obj

	end

	label(
		"Rarity",
		rarity.DisplayName,
		0,
		13,
		rarity.Color
	)

	label(
		"ItemName",
		item.Name,
		17,
		16,
		Color3.fromRGB(255, 255, 255)
	)

	label(
		"Price",
		"$" .. item.Price,
		39,
		19,
		Color3.fromRGB(87, 255, 117)
	)

end

--==================================================
-- РАСПОЛОЖЕНИЕ ПРЕДМЕТОВ НАД ИГРОКОМ
--==================================================

local function repositionInventory(player)

	local inventory = inventories[player]

	local character, root = getCharacter(player)

	if not inventory or not character then
		return
	end

	local currentHeight = 3.5

	for _, record in ipairs(inventory) do

		local model = record.Model

		if not model or not model.PrimaryPart then
			continue
		end

		local primary = model.PrimaryPart

		local oldWeld = primary:FindFirstChild("CarryWeld")

		if oldWeld then
			oldWeld:Destroy()
		end

		primary.Anchored = true

		model:PivotTo(

			root.CFrame
				* CFrame.new(0, currentHeight, 0)

		)

		local weld = Instance.new("WeldConstraint")

		weld.Name = "CarryWeld"

		weld.Part0 = root

		weld.Part1 = primary

		weld.Parent = primary

		primary.Anchored = false

		local height = model:GetAttribute("ModelHeight") or 3

		currentHeight += height + 0.25

	end

end

--==================================================
-- ПРЕДВАРИТЕЛЬНОЕ ОБЪЯВЛЕНИЕ ФУНКЦИЙ
--==================================================

local spawnItem
local createPrompt
local dropInventory

--==================================================
-- УДАЛЕНИЕ МОДЕЛИ
--==================================================

local function removeModel(record)

	if record.Model then

		record.Model:Destroy()

		record.Model = nil

	end

	record.Owner = nil

	record.Position = nil

	record.Prompt = nil

end

--==================================================
-- ПРОВЕРКА ПОДБОРА
--==================================================

local function canPickup(player, record)

	if player:GetAttribute("IsSlipped") then
		return false
	end

	if record.State ~= "World"
		and record.State ~= "Dropped" then

		return false

	end

	if not record.Model or not record.Model.Parent then
		return false
	end

	if not record.Position then
		return false
	end

	if player:GetAttribute("IsCaught") == true then
		return false
	end

	if player:GetAttribute("IsHidden") == true then
		return false
	end

	local data = getData(player)

	local inventory = inventories[player]

	if not data or not inventory then
		return false
	end

	local character, root = getCharacter(player)

	if not root then
		return false
	end

	local distance = (
		root.Position - record.Position
	).Magnitude

	if distance > LootConfig.ServerPickupDistance then
		return false
	end

	local maxCarry = getPremiumCarry(player, data)

	if #inventory >= maxCarry then
		return false
	end

	-- Выпавшие предметы разрешаем подбирать
	-- независимо от уровня отмычки.

	if record.State == "World" and not TEST_UNLOCK_ALL then

		local zone = LootConfig.Zones[record.Item.Zone]

		if data.UpgradeLevels.Lockpick.Value
			< zone.RequiredLockpickLevel then

			return false

		end

	end

	local height = record.Model:GetAttribute("ModelHeight") or 2

	local target = record.Position
		+ Vector3.new(0, height * 0.5, 0)

	if not hasVisibility(character, target) then
		return false
	end

	return true

end

--==================================================
-- ПОДБОР ПРЕДМЕТА
--==================================================

local function pickup(player, record)

	if not canPickup(player, record) then
		return
	end

	local now = os.clock()

	if now - (lastPickup[player] or -math.huge)
		< PICKUP_COOLDOWN then

		return

	end

	lastPickup[player] = now

	local inventory = inventories[player]

	-- Сразу резервируем предмет.
	-- Два игрока не смогут получить его одновременно.

	record.State = "Carried"

	record.Generation += 1

	record.Owner = player

	record.Position = nil

	local model = record.Model

	local primary = model.PrimaryPart

	if record.Prompt then

		record.Prompt:Destroy()

		record.Prompt = nil

	end

	local attachment = primary:FindFirstChild("PromptPoint")

	if attachment then
		attachment:Destroy()
	end

	local info = primary:FindFirstChild("LootInfo")

	if info then
		info:Destroy()
	end

	local highlight = model:FindFirstChild("RarityHighlight")

	if highlight then
		highlight:Destroy()
	end

	-- Модель переносится вместе с персонажем

	model.Parent = player.Character

	table.insert(inventory, record)

	repositionInventory(player)

	refreshPlayer(player)

	print(
		"[LootManager]",
		player.Name,
		"подобрал",
		record.Item.Name
	)

end

--==================================================
-- СОЗДАНИЕ PROXIMITYPROMPT
--==================================================

createPrompt = function(record)

	local model = record.Model

	local root = model.PrimaryPart

	local rarity = LootConfig.Rarities[
	record.Item.Rarity
	]

	local height = model:GetAttribute("ModelHeight") or 2

	local attachment = Instance.new("Attachment")

	attachment.Name = "PromptPoint"

	attachment.Position = Vector3.new(
		0,
		height * 0.5,
		0
	)

	attachment.Parent = root

	local prompt = Instance.new("ProximityPrompt")

	prompt.Name = "StealPrompt"

	prompt.ActionText =
		record.State == "Dropped" and "Подобрать" or "Украсть"

	prompt.ObjectText = record.Item.Name
		.. " • $"
		.. record.Item.Price

	prompt.KeyboardKeyCode = Enum.KeyCode.E

	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX

	prompt.HoldDuration = rarity.HoldDuration

	prompt.MaxActivationDistance = LootConfig.PickupDistance

	prompt.RequiresLineOfSight = true

	prompt.Exclusivity =
		Enum.ProximityPromptExclusivity.OnePerButton

	prompt.Parent = attachment

	record.Prompt = prompt

	local holding = setmetatable({}, {__mode = "k"})

	prompt.PromptButtonHoldBegan:Connect(function(player)

		if record.Prompt ~= prompt then
			return
		end

		if canPickup(player, record) then

			holding[player] = os.clock()

		end

	end)

	prompt.PromptButtonHoldEnded:Connect(function(player)

		local started = holding[player]

		-- Небольшая задержка на порядок сетевых событий.

		task.delay(0.2, function()

			if holding[player] == started then
				holding[player] = nil
			end

		end)

	end)

	prompt.Triggered:Connect(function(player)

		if record.Prompt ~= prompt then
			return
		end

		local started = holding[player]

		holding[player] = nil

		if not started then
			return
		end

		local heldTime = os.clock() - started

		if heldTime < prompt.HoldDuration - 0.08 then
			return
		end

		if heldTime > prompt.HoldDuration + 3 then
			return
		end

		pickup(player, record)

	end)

end

--==================================================
-- СОЗДАНИЕ ПРЕДМЕТА НА КАРТЕ
--==================================================

spawnItem = function(record, keepSameItem)

	if record.State == "Carried" then
		return
	end

	if not record.Spawn.Parent then
		return
	end

	removeModel(record)

	local zone = record.Spawn:GetAttribute("Zone")

	local id
	local item

	if keepSameItem and record.Item then

		id = record.Id

		item = record.Item

	else

		id, item = LootConfig.GetRandomItem(zone)

	end

	-- Ночной предмет (ЭТАП 14): Лунный кристалл
	-- появляется только ночью — днём перебираем

	if item and item.NightOnly then

		local nightTries = 0

		while item
			and item.NightOnly
			and Lighting:GetAttribute("IsNight") ~= true
			and nightTries < 12 do

			id, item = LootConfig.GetRandomItem(zone)

			nightTries += 1

		end

		if item
			and item.NightOnly
			and Lighting:GetAttribute("IsNight") ~= true then

			id, item = nil, nil

		end

	end

	if not id or not item then

		warn("[LootManager] Нет предметов в зоне:", zone)

		return

	end

	local template = Models:FindFirstChild(item.ModelName)

	if not template or not template.PrimaryPart then

		warn(
			"[LootManager] Не найдена модель:",
			item.ModelName
		)

		return

	end

	local model = template:Clone()

	model.Name = id

	model.PrimaryPart.Anchored = true

	local position = record.Spawn.Position
		+ Vector3.new(0, 0.12, 0)

	model:PivotTo(

		CFrame.new(position)
			* CFrame.Angles(
				0,
				math.rad(math.random(-25, 25)),
				0
			)

	)

	model.Parent = ActiveLoot

	record.Generation += 1

	record.Id = id

	record.Item = item

	record.Model = model

	record.State = "World"

	record.Position = position

	record.Owner = nil

	addVisuals(model, item)

	createPrompt(record)

end

--==================================================
-- ВЫПАДЕНИЕ ПРЕДМЕТОВ НА ЗЕМЛЮ
--==================================================

dropInventory = function(player, dropAll)

	if dropAll and player:GetAttribute("IsHidden") then

		local release = SSS:FindFirstChild("ReleaseHiding")

		if release and release:IsA("BindableFunction") then

			local success, message = pcall(function()

				return release:Invoke(player)

			end)

			if not success then

				warn("[LootManager] Ошибка укрытия:", message)

			end

		end

	end


	local inventory = inventories[player]

	if not inventory or #inventory == 0 then
		return
	end

	local character = player.Character

	local root = character
		and character:FindFirstChild("HumanoidRootPart")

	local amount = dropAll and #inventory or 1

	for i = 1, amount do

		local record = table.remove(inventory)

		if not record then
			break
		end

		record.Owner = nil

		record.Generation += 1

		local model = record.Model

		if not root
			or not model
			or not model.Parent
			or not model.PrimaryPart then

			record.State = "Returning"

			spawnItem(record, true)

			continue

		end

		local primary = model.PrimaryPart

		local carryWeld = primary:FindFirstChild("CarryWeld")

		if carryWeld then
			carryWeld:Destroy()
		end

		primary.Anchored = true

		model.Parent = ActiveLoot

		-- Размещаем выпавшие предметы рядом друг с другом

		local offset = (i - (amount + 1) / 2) * 3.4

		local candidate = root.Position
			+ root.CFrame.RightVector * offset

		local params = RaycastParams.new()

		params.FilterType = Enum.RaycastFilterType.Exclude

		params.FilterDescendantsInstances = {
			character,
			ActiveLoot,
			SpawnFolder,
		}

		-- Не выбрасываем предмет сквозь стену

		local horizontal = candidate - root.Position

		if horizontal.Magnitude > 0.01 then

			local obstruction = workspace:Raycast(
				root.Position,
				horizontal,
				params
			)

			if obstruction then
				candidate = root.Position
			end

		end

		local result = workspace:Raycast(

			candidate + Vector3.new(0, 1, 0),

			Vector3.new(0, -12, 0),

			params

		)

		if not result then

			record.State = "Returning"

			spawnItem(record, true)

			continue

		end

		local position = result.Position
			+ Vector3.new(0, 0.12, 0)

		model:PivotTo(CFrame.new(position))

		record.State = "Dropped"

		record.Position = position

		addVisuals(model, record.Item)

		createPrompt(record)

		local generation = record.Generation

		-- Через 15 секунд возвращаем предмет,
		-- если его никто не успел подобрать.

		task.delay(DROP_LIFETIME, function()

			if record.Generation ~= generation then
				return
			end

			if record.State ~= "Dropped" then
				return
			end

			record.State = "Returning"

			spawnItem(record, true)

		end)

	end

	repositionInventory(player)

	refreshPlayer(player)

end

--==================================================
-- ПРОДАЖА ПРЕДМЕТОВ
--==================================================

local function sellInventory(player, base, sellZone)

	local inventory = inventories[player]

	if not inventory or #inventory == 0 then
		return
	end

	local data = getData(player)

	local _, root = getCharacter(player)

	if not data or not root then
		return
	end

	if player:GetAttribute("IsCaught") then
		return
	end

	if player:GetAttribute("IsHidden") then
		return
	end

	-- Проверяем личного владельца гаража

	if base:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end

	if player:GetAttribute("BaseName") ~= base.Name then
		return
	end

	-- SellZone повёрнут как горизонтальный цилиндр

	local delta = root.Position - sellZone.Position

	local horizontal = Vector3.new(
		delta.X,
		0,
		delta.Z
	).Magnitude

	local radius = sellZone.Size.Y / 2

	if horizontal > radius + 0.75 then
		return
	end

	if math.abs(delta.Y) > 6 then
		return
	end

	local now = os.clock()

	if now - (lastSell[player] or -math.huge)
		< SELL_COOLDOWN then

		return

	end

	local total = 0

	local soldIds = {}

	for _, record in ipairs(inventory) do

		if record.State ~= "Carried"
			or record.Owner ~= player then

			return

		end

		total += record.Item.Price

		table.insert(soldIds, record.Id)

	end

	local baseSalePrice = total

	local premiumBonus
	local premiumPercent

	total, premiumBonus, premiumPercent =
		calculatePremiumSale(
			player,
			baseSalePrice
		)

	if data.Money.Value + total > MAX_MONEY then

		return
	end

	if data.TotalStolen.Value + #inventory > MAX_STOLEN then
		return
	end

	lastSell[player] = now

	-- Убираем предметы из инвентаря до начисления денег.
	-- Повторно продать тот же предмет невозможно.

	inventories[player] = {}

	local soldCount = #inventory

	data.Money.Value += total

	data.TotalStolen.Value += soldCount

	for _, record in ipairs(inventory) do

		record.State = "Respawning"

		record.Generation += 1

		local generation = record.Generation

		removeModel(record)

		local respawnTime = record.Spawn:GetAttribute(
			"RespawnTime"
		)

		if type(respawnTime) ~= "number" then

			respawnTime = LootConfig.DefaultRespawnTime

		end

		respawnTime = math.clamp(respawnTime, 1, 3600)

		task.delay(respawnTime, function()

			if record.Generation ~= generation then
				return
			end

			if record.State ~= "Respawning" then
				return
			end

			spawnItem(record, false)

		end)

	end

	refreshPlayer(player)

	SellNotification:FireClient(
		player,
		total,
		soldCount,
		baseSalePrice,
		premiumBonus,
		premiumPercent
	)


	-- Подтверждённое серверное событие продажи.
	-- Передаётся в LootSold для заданий и опыта.

	lootSoldEvent:Fire(
		player,
		soldIds,
		soldCount,
		baseSalePrice,
		total
	)

	print(
		"[LootManager]",
		player.Name,
		"продал предметы на $" .. total
	)

end

--==================================================
-- ПОДКЛЮЧЕНИЕ ЗОН ПРОДАЖИ
--==================================================

for _, base in ipairs(Bases:GetChildren()) do

	local sell = base:FindFirstChild("SellZone")

	if sell and sell:IsA("BasePart") then

		sell.Touched:Connect(function(hit)

			local character = hit:FindFirstAncestorOfClass(
				"Model"
			)

			if not character then
				return
			end

			local player = Players:GetPlayerFromCharacter(
				character
			)

			if not player then
				return
			end

			sellInventory(player, base, sell)

		end)

	end

end

-- Подстраховка для случаев, когда Touched не сработал.
-- Проверяются только игроки с лутом.

task.spawn(function()

	while true do

		task.wait(0.3)

		for player, inventory in pairs(inventories) do

			if #inventory == 0 then
				continue
			end

			local baseName = player:GetAttribute("BaseName")

			if not baseName then
				continue
			end

			local base = Bases:FindFirstChild(baseName)

			local sell = base
				and base:FindFirstChild("SellZone")

			if sell then

				sellInventory(player, base, sell)

			end

		end

	end

end)

--==================================================
-- ДОБРОВОЛЬНЫЙ СБРОС ПРЕДМЕТА
--==================================================

DropRemote.OnServerEvent:Connect(function(player)

	local now = os.clock()

	if now - (lastDrop[player] or -math.huge)
		< LootConfig.DropCooldown then

		return

	end

	lastDrop[player] = now

	if not getData(player) then
		return
	end

	if not getCharacter(player) then
		return
	end

	if player:GetAttribute("IsCaught") then
		return
	end

	if player:GetAttribute("IsHidden") then
		return
	end

	-- Клиент не выбирает цену, модель или позицию.

	dropInventory(player, false)

end)

--==================================================
-- ПОИМКА СОСЕДОМ
--==================================================
-- Синхронная потеря лута перед телепортацией

local dropOnCatch = SSS:FindFirstChild("DropOnCatch")

if not dropOnCatch then

	dropOnCatch = Instance.new("BindableFunction")

	dropOnCatch.Name = "DropOnCatch"

	dropOnCatch.Parent = SSS

end

assert(
	dropOnCatch:IsA("BindableFunction"),
	"DropOnCatch должен быть BindableFunction"
)

dropOnCatch.OnInvoke = function(player)

	if typeof(player) ~= "Instance"
		or not player:IsA("Player") then

		return false

	end

	if not inventories[player] then
		return false
	end

	dropInventory(player, true)

	return true

end

caughtEvent.Event:Connect(function(player)

	if typeof(player) ~= "Instance"
		or not player:IsA("Player") then

		return

	end

	if not inventories[player] then
		return
	end

	dropInventory(player, true)

end)

--==================================================
-- НАСТРОЙКА ИГРОКА
--==================================================

local function setupPlayer(player)

	if inventories[player] then
		return
	end

	inventories[player] = {}

	local connections = {}

	playerConnections[player] = connections

	local function connect(signal, callback)

		local connection = signal:Connect(callback)

		table.insert(connections, connection)

	end

	-- Обновляем серверную вместимость, стоимость
	-- и скорость при изменении состояния.

	for _, attributeName in ipairs({

		"Premium_VIP",

		"Premium_ExtraMoney",

		"Premium_BigBackpack",

		"IsCrouching",

		"IsHidden",

		"IsCaught",

		}) do

		connect(

			player:GetAttributeChangedSignal(
				attributeName
			),

			function()

				refreshPlayer(player)

			end

		)

	end

	local function characterAdded(character)



		local humanoid = character:WaitForChild(
			"Humanoid",
			10
		)

		if not humanoid or not inventories[player] then
			return
		end

		connect(humanoid.Died, function()

			if player.Character == character then

				dropInventory(player, true)

			end

		end)

		refreshPlayer(player)

	end

	connect(player.CharacterAdded, characterAdded)

	connect(player.CharacterRemoving, function(character)

		if player.Character == character then

			dropInventory(player, true)

		end

	end)

	connect(
		player:GetAttributeChangedSignal("TemporarySpeedBonus"),
		function()

			refreshPlayer(player)

		end
	)

	if player.Character then

		task.spawn(characterAdded, player.Character)

	end

	-- Ожидаем завершения загрузки DataManager

	task.spawn(function()

		while player.Parent == Players
			and not player:GetAttribute("DataLoaded") do

			task.wait(0.25)

		end

		if player.Parent ~= Players then
			return
		end

		local data = getData(player)

		if not data then
			return
		end

		connect(data.Money.Changed, function()

			refreshPlayer(player)

		end)

		connect(data.UpgradeLevels.Speed.Changed, function()

			refreshPlayer(player)

		end)

		connect(data.UpgradeLevels.Strength.Changed, function()

			refreshPlayer(player)

		end)

		connect(data.UpgradeLevels.Capacity.Changed, function()

			refreshPlayer(player)

		end)

		refreshPlayer(player)

	end)

end

--==================================================
-- ВЫХОД ИГРОКА
--==================================================

local function cleanupPlayer(player)

	local inventory = inventories[player]

	if inventory then

		for _, record in ipairs(inventory) do

			record.State = "Returning"

			record.Owner = nil

			spawnItem(record, true)

		end

	end

	local connections = playerConnections[player]

	if connections then

		for _, connection in ipairs(connections) do

			connection:Disconnect()

		end

	end

	inventories[player] = nil

	playerConnections[player] = nil

	lastPickup[player] = nil

	lastSell[player] = nil

	lastDrop[player] = nil

end

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(cleanupPlayer)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

--==================================================
-- ИНИЦИАЛИЗАЦИЯ СПАВНОВ
--==================================================

local spawnedCount = 0

-- Регистрация точки спавна. Используется при запуске
-- и для новых точек этапа 14 (ChildAdded).

local function registerSpawnPoint(point)

	if not point:IsA("BasePart") then
		return
	end

	local zone = point:GetAttribute("Zone")

	if not LootConfig.Zones[zone] then

		warn(
			"[LootManager] Неизвестная зона:",
			point.Name
		)

		return

	end

	local record = {

		Spawn = point,

		State = "Starting",

		Generation = 0,

		Model = nil,

		Item = nil,

		Id = nil,

		Owner = nil,

		Position = nil,

		Prompt = nil,

	}

	spawns[point] = record

	spawnItem(record, false)

	if record.State == "World" then

		spawnedCount += 1

	end

end

-- Запуск по существующим точкам

for _, point in ipairs(SpawnFolder:GetChildren()) do

	registerSpawnPoint(point)

end

-- Новые точки (ЭТАП 14): подвал добавляет их
-- во время работы сервера

SpawnFolder.ChildAdded:Connect(function(child)

	task.defer(registerSpawnPoint, child)

end)

print("==========================================")

print("✅ LOOT MANAGER V3 ЗАПУЩЕН")

print("✅ Предметов на карте:", spawnedCount)

print("✅ Система кражи активирована")

print("✅ Система продажи активирована")

print("✅ Premium-бонусы: PremiumConfig V2")

print("✅ Событие продажи: LootSold")

print("✅ Возврат выпавшего лута: 15 секунд")

print("==========================================")