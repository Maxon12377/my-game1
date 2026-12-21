--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- UPGRADE MANAGER V1.0
-- Серверная система улучшений
--==================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

--==================================================
-- ЗАГРУЗКА СИСТЕМ
--==================================================

local Modules = ReplicatedStorage:WaitForChild("Modules")

local UpgradesConfig = require(
	Modules:WaitForChild("UpgradesConfig")
)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local BuyUpgrade = Remotes:WaitForChild("BuyUpgrade")

local ToastNotification = Remotes:WaitForChild(
	"ToastNotification"
)

local PlayerData = ServerStorage:WaitForChild("PlayerData")

local Map = workspace:WaitForChild("Map")

local PlayerBases = Map:WaitForChild("PlayerBases")

--==================================================
-- НАСТРОЙКИ
--==================================================

local PURCHASE_COOLDOWN =
	UpgradesConfig.PurchaseCooldown or 0.75

local MAX_DISTANCE =
	UpgradesConfig.ButtonDistance or 10

local CHECK_INTERVAL = 0.12

local MAX_LEVEL_COLOR = Color3.fromRGB(
	255, 215, 65
)

local BUTTON_NAMES = {

	Speed = "SPEED",

	Strength = "STRENGTH",

	Capacity = "BACKPACK",

	Lockpick = "LOCKPICK",

}

local RUSSIAN_NAMES = {

	Speed = "Скорость",

	Strength = "Сила",

	Capacity = "Рюкзак",

	Lockpick = "Отмычка",

}

--==================================================
-- СЕРВЕРНЫЕ ТАБЛИЦЫ
--==================================================

local lastPurchase = {}

local lastRemoteRequest = {}

local standingButtons = {}

local buttonRecords = {}

local baseRecords = {}

local playerConnections = {}

--==================================================
-- УВЕДОМЛЕНИЯ
--==================================================

local function notify(player, message, notificationType)

	if not player then
		return
	end

	if player.Parent ~= Players then
		return
	end

	ToastNotification:FireClient(

		player,

		message,

		notificationType or "Info"

	)

end

--==================================================
-- ФОРМАТИРОВАНИЕ ДЕНЕГ
--==================================================

local function formatMoney(amount)

	local text = tostring(math.floor(amount))

	local formatted = text

	while true do

		local result, count = string.gsub(
			formatted,
			"^(-?%d+)(%d%d%d)",
			"%1,%2"
		)

		formatted = result

		if count == 0 then
			break
		end

	end

	return "$" .. formatted

end

--==================================================
-- ПОЛУЧЕНИЕ ПРОФИЛЯ
--==================================================

local function getData(player)

	if not player then
		return nil
	end

	if player.Parent ~= Players then
		return nil
	end

	if player:GetAttribute("DataLoaded") ~= true then
		return nil
	end

	local data = PlayerData:FindFirstChild(

		tostring(player.UserId)

	)

	if not data then
		return nil
	end

	if not data:FindFirstChild("Money") then
		return nil
	end

	if not data:FindFirstChild("UpgradeLevels") then
		return nil
	end

	return data

end

--==================================================
-- ПОЛУЧЕНИЕ ЛИЧНОЙ БАЗЫ
--==================================================

local function getPlayerBase(player)

	local baseName = player:GetAttribute("BaseName")

	if typeof(baseName) ~= "string" then
		return nil
	end

	local base = PlayerBases:FindFirstChild(baseName)

	if not base then
		return nil
	end

	if base:GetAttribute("OwnerUserId") ~= player.UserId then
		return nil
	end

	return base

end

--==================================================
-- ПРОВЕРКА ПЕРСОНАЖА
--==================================================

local function getCharacterInfo(player)

	local character = player.Character

	if not character then
		return nil
	end

	local humanoid = character:FindFirstChildOfClass(
		"Humanoid"
	)

	local root = character:FindFirstChild(
		"HumanoidRootPart"
	)

	if not humanoid or not root then
		return nil
	end

	if humanoid.Health <= 0 then
		return nil
	end

	if player:GetAttribute("IsCaught") == true then
		return nil
	end

	if player:GetAttribute("IsHidden") == true then
		return nil
	end

	return character, humanoid, root

end

--==================================================
-- ПРОВЕРКА НАХОЖДЕНИЯ НА КНОПКЕ
--==================================================

local function isOnButton(player, button, extraRadius)

	local _, humanoid, root = getCharacterInfo(player)

	if not root or not humanoid then
		return false
	end

	if not button or not button.Parent then
		return false
	end

	local difference = root.Position - button.Position

	if difference.Magnitude > MAX_DISTANCE then
		return false
	end

	local horizontalDistance = Vector2.new(

		difference.X,

		difference.Z

	).Magnitude

	local diameter = math.max(

		button.Size.X,

		button.Size.Y,

		button.Size.Z

	)

	local radius = diameter / 2

	if horizontalDistance > radius + (extraRadius or 0.5) then
		return false
	end

	if difference.Y < 0 then
		return false
	end

	local maxHeight = math.clamp(

		humanoid.HipHeight + root.Size.Y / 2 + 2.4,

		4.5,

		7

	)

	if difference.Y > maxHeight then
		return false
	end

	return true

end

--==================================================
-- ОБНОВЛЕНИЕ НАДПИСИ КНОПКИ
--==================================================

local function refreshButton(record)

	local button = record.Button

	local base = record.Base

	local upgradeId = record.UpgradeId

	local label = record.Label

	local gui = record.Gui

	if not button.Parent then
		return
	end

	local ownerId = base:GetAttribute("OwnerUserId")

	local owner = nil

	if typeof(ownerId) == "number" then

		owner = Players:GetPlayerByUserId(ownerId)

	end

	if not owner then

		gui.Enabled = false

		button.Color = record.OriginalColor

		button.Material = record.OriginalMaterial

		return

	end

	local data = getData(owner)

	if not data then

		gui.Enabled = false

		return

	end

	local config = UpgradesConfig.GetUpgrade(upgradeId)

	if not config then
		return
	end

	local levelValue = data.UpgradeLevels:FindFirstChild(
		upgradeId
	)

	if not levelValue then
		return
	end

	local currentLevel = levelValue.Value

	local maxLevel = config.MaxLevel

	local price = UpgradesConfig.GetNextPrice(

		upgradeId,

		currentLevel

	)

	local displayName = BUTTON_NAMES[upgradeId]
		or upgradeId

	gui.Enabled = true

	gui.AlwaysOnTop = false

	gui.MaxDistance = 65

	gui.Size = UDim2.fromOffset(155, 85)

	gui.StudsOffsetWorldSpace = Vector3.new(
		0, 3.4, 0
	)

	gui.StudsOffset = Vector3.new(0, 0, 0)

	label.Size = UDim2.fromScale(1, 1)

	label.Position = UDim2.fromScale(0, 0)

	label.AnchorPoint = Vector2.new(0, 0)

	label.BackgroundTransparency = 1

	label.Font = Enum.Font.GothamBlack

	label.TextScaled = true

	label.TextWrapped = true

	label.RichText = false

	label.TextStrokeTransparency = 0.15

	label.TextStrokeColor3 = Color3.fromRGB(
		15, 15, 25
	)

	button:SetAttribute("CurrentLevel", currentLevel)

	button:SetAttribute("MaxLevel", maxLevel)

	button:SetAttribute("NextPrice", price or 0)

	if currentLevel >= maxLevel then

		label.Text = string.format(

			"%s\nLV. %d/%d\nMAX LEVEL",

			displayName,

			currentLevel,

			maxLevel

		)

		label.TextColor3 = MAX_LEVEL_COLOR

		button.Color = MAX_LEVEL_COLOR

		button.Material = Enum.Material.Neon

		button:SetAttribute("IsMaxLevel", true)

	else

		label.Text = string.format(

			"%s\nLV. %d/%d\n%s",

			displayName,

			currentLevel,

			maxLevel,

			price and formatMoney(price) or "---"

		)

		label.TextColor3 = Color3.fromRGB(
			255, 255, 255
		)

		button.Color = record.OriginalColor

		button.Material = record.OriginalMaterial

		button:SetAttribute("IsMaxLevel", false)

	end

end

--==================================================
-- ОБНОВЛЕНИЕ ВСЕХ КНОПОК БАЗЫ
--==================================================

local function refreshBase(base)

	local records = baseRecords[base]

	if not records then
		return
	end

	for _, record in pairs(records) do

		refreshButton(record)

	end

end

--==================================================
-- АНИМАЦИЯ ПОКУПКИ
--==================================================

local function playPurchaseEffect(record)

	local button = record.Button

	if not button.Parent then
		return
	end

	local oldEffect = button:FindFirstChild(
		"PurchaseHighlight"
	)

	if oldEffect then

		oldEffect:Destroy()

	end

	local highlight = Instance.new("Highlight")

	highlight.Name = "PurchaseHighlight"

	highlight.Adornee = button

	highlight.FillColor = Color3.fromRGB(
		65, 255, 115
	)

	highlight.OutlineColor = Color3.fromRGB(
		215, 255, 225
	)

	highlight.FillTransparency = 0.1

	highlight.OutlineTransparency = 0

	highlight.DepthMode =
		Enum.HighlightDepthMode.Occluded

	highlight.Parent = button

	local fadeTween = TweenService:Create(

		highlight,

		TweenInfo.new(

			0.65,

			Enum.EasingStyle.Quad,

			Enum.EasingDirection.Out

		),

		{

			FillTransparency = 1,

			OutlineTransparency = 1,

		}

	)

	fadeTween:Play()

	task.delay(0.75, function()

		if highlight.Parent then

			highlight:Destroy()

		end

	end)

	-- Световая вспышка

	local light = Instance.new("PointLight")

	light.Name = "UpgradeFlash"

	light.Color = Color3.fromRGB(
		70, 255, 130
	)

	light.Brightness = 3

	light.Range = 10

	light.Shadows = false

	light.Parent = button

	local lightTween = TweenService:Create(

		light,

		TweenInfo.new(0.55),

		{

			Brightness = 0,

			Range = 0,

		}

	)

	lightTween:Play()

	task.delay(0.65, function()

		if light.Parent then

			light:Destroy()

		end

	end)

	-- Анимация надписи

	local gui = record.Gui

	gui.Size = UDim2.fromOffset(180, 100)

	local guiTween = TweenService:Create(

		gui,

		TweenInfo.new(

			0.45,

			Enum.EasingStyle.Back,

			Enum.EasingDirection.Out

		),

		{

			Size = UDim2.fromOffset(155, 85)

		}

	)

	guiTween:Play()

end

--==================================================
-- ПОКУПКА УЛУЧШЕНИЯ
--==================================================

local function purchaseUpgrade(player, upgradeId, record)

	if typeof(upgradeId) ~= "string" then
		return
	end

	if #upgradeId > 30 then
		return
	end

	local config = UpgradesConfig.GetUpgrade(upgradeId)

	if not config then
		return
	end

	local data = getData(player)

	if not data then
		return
	end

	local base = getPlayerBase(player)

	if not base then
		return
	end

	if not record then
		return
	end

	if record.Base ~= base then
		return
	end

	if record.UpgradeId ~= upgradeId then
		return
	end

	local button = record.Button

	if not button or not button.Parent then
		return
	end

	if button:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end

	if not isOnButton(player, button, 0.5) then
		return
	end

	local now = os.clock()

	local previousPurchase = lastPurchase[player]

	if previousPurchase then

		if now - previousPurchase < PURCHASE_COOLDOWN then
			return
		end

	end

	lastPurchase[player] = now

	local levelValue = data.UpgradeLevels:FindFirstChild(
		upgradeId
	)

	if not levelValue then
		return
	end

	local moneyValue = data:FindFirstChild("Money")

	if not moneyValue then
		return
	end

	local currentLevel = levelValue.Value

	if currentLevel < config.DefaultLevel then
		return
	end

	local upgradeName = RUSSIAN_NAMES[upgradeId]
		or upgradeId

	-- Максимальный уровень

	if currentLevel >= config.MaxLevel then

		notify(

			player,

			upgradeName .. ": максимальный уровень!",

			"Max"

		)

		return

	end

	-- Цена вычисляется только сервером

	local price = UpgradesConfig.GetNextPrice(

		upgradeId,

		currentLevel

	)

	if typeof(price) ~= "number" then
		return
	end

	if price <= 0 or price ~= math.floor(price) then
		return
	end

	-- Проверка денег

	if moneyValue.Value < price then

		local missingMoney = price - moneyValue.Value

		notify(

			player,

			"Недостаточно денег! Нужно ещё "
				.. formatMoney(missingMoney),

			"Error"

		)

		return

	end

	-- ВАЖНО:
	-- Между проверкой и покупкой нет task.wait()
	-- Клиент не управляет стоимостью или уровнем

	moneyValue.Value -= price

	levelValue.Value += 1

	local newLevel = levelValue.Value

	refreshButton(record)

	playPurchaseEffect(record)

	-- Уведомление

	if upgradeId == "Speed" then

		notify(

			player,

			"Скорость улучшена! Уровень "
				.. newLevel
				.. "  |  -"
				.. formatMoney(price),

			"Success"

		)

	elseif upgradeId == "Strength" then

		notify(

			player,

			"Сила улучшена! Уровень "
				.. newLevel
				.. "  |  -"
				.. formatMoney(price),

			"Success"

		)

	elseif upgradeId == "Capacity" then

		local maxCarry = UpgradesConfig.GetMaxCarry(
			newLevel
		)

		notify(

			player,

			"Теперь можно нести "
				.. maxCarry
				.. " предмета!  |  -"
				.. formatMoney(price),

			"Success"

		)

	elseif upgradeId == "Lockpick" then

		notify(

			player,

			"Отмычка улучшена! Уровень "
				.. newLevel
				.. "  |  -"
				.. formatMoney(price),

			"Success"

		)

	end

	print(

		"[UpgradeManager]",

		player.Name,

		"купил",

		upgradeId,

		"Уровень:",

		newLevel,

		"Цена:",

		price

	)

end

--==================================================
-- НАСТУПЛЕНИЕ НА КНОПКУ
--==================================================

local function tryEnterButton(player, record)

	if not player or not record then
		return
	end

	if record.Base:GetAttribute("OwnerUserId")
		~= player.UserId then
		return
	end

	if not getData(player) then
		return
	end

	if not isOnButton(player, record.Button, 0.5) then
		return
	end

	-- Пока игрок не сошёл с кнопки,
	-- повторная покупка невозможна

	if standingButtons[player] then
		return
	end

	standingButtons[player] = record

	purchaseUpgrade(

		player,

		record.UpgradeId,

		record

	)

end

--==================================================
-- РЕГИСТРАЦИЯ КНОПКИ
--==================================================

local function registerButton(base, button)

	if not button:IsA("BasePart") then
		return
	end

	local upgradeId = button:GetAttribute("UpgradeId")
		or button.Name

	local config = UpgradesConfig.GetUpgrade(upgradeId)

	if not config then
		return
	end

	local gui = button:FindFirstChildWhichIsA(
		"BillboardGui"
	)

	if not gui then

		gui = Instance.new("BillboardGui")

		gui.Name = "BillboardGui"

		gui.Adornee = button

		gui.Parent = button

	end

	local label = gui:FindFirstChild("Label")

	if not label then

		label = gui:FindFirstChildWhichIsA(
			"TextLabel"
		)

	end

	if not label then

		label = Instance.new("TextLabel")

		label.Name = "Label"

		label.Parent = gui

	end

	local record = {

		Button = button,

		Base = base,

		UpgradeId = upgradeId,

		Gui = gui,

		Label = label,

		OriginalColor = button.Color,

		OriginalMaterial = button.Material,

	}

	buttonRecords[button] = record

	baseRecords[base][upgradeId] = record

	button.CanTouch = true

	button.Touched:Connect(function(hit)

		if not hit or not hit.Parent then
			return
		end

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

		tryEnterButton(player, record)

	end)

	refreshButton(record)

end

--==================================================
-- РЕГИСТРАЦИЯ БАЗЫ
--==================================================

local function registerBase(base)

	if not base:IsA("Model") then
		return
	end

	local folder = base:FindFirstChild(
		"UpgradeButtons"
	)

	if not folder then

		warn(

			"[UpgradeManager] Нет UpgradeButtons:",

			base.Name

		)

		return

	end

	baseRecords[base] = {}

	for _, button in ipairs(folder:GetChildren()) do

		registerButton(base, button)

	end

	base:GetAttributeChangedSignal(
		"OwnerUserId"
	):Connect(function()

		task.defer(function()

			refreshBase(base)

		end)

	end)

end

--==================================================
-- СИНХРОНИЗАЦИЯ УРОВНЕЙ ИГРОКА
--==================================================

local function setupPlayer(player)

	if playerConnections[player] then
		return
	end

	local connections = {}

	playerConnections[player] = connections

	local boundData = nil

	local function connectData()

		local data = getData(player)

		if not data then
			return
		end

		if boundData ~= data then

			boundData = data

			for upgradeId in pairs(BUTTON_NAMES) do

				local levelValue =
					data.UpgradeLevels:FindFirstChild(
						upgradeId
					)

				if levelValue then

					local id = upgradeId

					local connection =
						levelValue.Changed:Connect(function()

							local base = getPlayerBase(player)

							if not base then
								return
							end

							local records = baseRecords[base]

							if records and records[id] then

								refreshButton(records[id])

							end

						end)

					table.insert(connections, connection)

				end

			end

		end

		local base = getPlayerBase(player)

		if base then

			refreshBase(base)

		end

	end

	table.insert(

		connections,

		player:GetAttributeChangedSignal(
			"DataLoaded"
		):Connect(connectData)

	)

	table.insert(

		connections,

		player:GetAttributeChangedSignal(
			"BaseName"
		):Connect(function()

			task.defer(connectData)

		end)

	)

	table.insert(

		connections,

		player.CharacterAdded:Connect(function()

			standingButtons[player] = nil

		end)

	)

	task.defer(connectData)

end

--==================================================
-- ЗАПРОС С КЛИЕНТА
--==================================================

BuyUpgrade.OnServerEvent:Connect(function(player, upgradeId)

	local now = os.clock()

	local previous = lastRemoteRequest[player]

	if previous and now - previous < 0.25 then
		return
	end

	lastRemoteRequest[player] = now

	if typeof(upgradeId) ~= "string" then
		return
	end

	if #upgradeId > 30 then
		return
	end

	local base = getPlayerBase(player)

	if not base then
		return
	end

	local records = baseRecords[base]

	if not records then
		return
	end

	local record = records[upgradeId]

	if not record then
		return
	end

	-- Даже при вызове RemoteEvent необходимо
	-- физически находиться на собственной кнопке

	tryEnterButton(player, record)

end)

--==================================================
-- ИНИЦИАЛИЗАЦИЯ
--==================================================

for _, base in ipairs(PlayerBases:GetChildren()) do

	registerBase(base)

end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

--==================================================
-- ОЧИСТКА ПОСЛЕ ВЫХОДА
--==================================================

Players.PlayerRemoving:Connect(function(player)

	lastPurchase[player] = nil

	lastRemoteRequest[player] = nil

	standingButtons[player] = nil

	local connections = playerConnections[player]

	if connections then

		for _, connection in ipairs(connections) do

			connection:Disconnect()

		end

	end

	playerConnections[player] = nil

end)

--==================================================
-- РЕЗЕРВНАЯ ПРОВЕРКА КНОПОК
-- Если Touched не сработал или игрок сошёл
--==================================================

task.spawn(function()

	while true do

		task.wait(CHECK_INTERVAL)

		for _, player in ipairs(Players:GetPlayers()) do

			local currentRecord = standingButtons[player]

			if currentRecord then

				if not isOnButton(

					player,

					currentRecord.Button,

					1.1

					) then

					standingButtons[player] = nil

				end

			end

			if not standingButtons[player] then

				local base = getPlayerBase(player)

				if base and getData(player) then

					local records = baseRecords[base]

					if records then

						for _, record in pairs(records) do

							if isOnButton(

								player,

								record.Button,

								0.5

								) then

								tryEnterButton(player, record)

								break

							end

						end

					end

				end

			end

		end

	end

end)

--==================================================
-- СТАРТ
--==================================================

print("==========================================")

print("[UpgradeManager] Система улучшений запущена")

print("[UpgradeManager] Кнопки зарегистрированы")

print("[UpgradeManager] Серверные проверки активны")

print("==========================================")