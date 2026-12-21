--==================================================
-- CRAZY NEIGHBOR
-- BASE MANAGER
-- Серверная система личных гаражей
--==================================================

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local Map = workspace:WaitForChild("Map")
local BasesFolder = Map:WaitForChild("PlayerBases")

--==================================================
-- НАСТРОЙКИ
--==================================================

local MAX_BASES = 6

local PLAYER_COLLISION_GROUP = "NeighborPlayers"

local DEBUG = true

--==================================================
-- СЕРВЕРНЫЕ ТАБЛИЦЫ
--==================================================

local bases = {}

local playerBases = {}

local baseOwners = {}

local connections = {}

local processing = {}

--==================================================
-- ОТЛАДКА
--==================================================

local function debugPrint(...)

	if DEBUG then
		print("[BaseManager]", ...)
	end

end

--==================================================
-- ОТКЛЮЧЕНИЕ СТОЛКНОВЕНИЙ МЕЖДУ ИГРОКАМИ
--==================================================

if not PhysicsService:IsCollisionGroupRegistered(
	PLAYER_COLLISION_GROUP
	) then

	PhysicsService:RegisterCollisionGroup(
		PLAYER_COLLISION_GROUP
	)

end

PhysicsService:CollisionGroupSetCollidable(
	PLAYER_COLLISION_GROUP,
	PLAYER_COLLISION_GROUP,
	false
)

-- Все части персонажа получают группу игроков

local function setupCharacterCollision(character)

	local function applyCollision(object)

		if object:IsA("BasePart") then

			object.CollisionGroup = PLAYER_COLLISION_GROUP

		end

	end

	for _, object in ipairs(character:GetDescendants()) do

		applyCollision(object)

	end

	-- Для аксессуаров, которые загрузятся позднее

	return character.DescendantAdded:Connect(applyCollision)

end

--==================================================
-- ПОИСК ВЫВЕСКИ
--==================================================

local function getBaseSign(base)

	local structure = base:FindFirstChild("GarageStructure")

	if not structure then
		return nil
	end

	return structure:FindFirstChild("BaseSign")

end

--==================================================
-- ИЗМЕНЕНИЕ ТЕКСТА НА ГАРАЖЕ
--==================================================

local function setSignText(base, text)

	local sign = getBaseSign(base)

	if not sign then
		return
	end

	local surface = sign:FindFirstChild("SignGui")

	if not surface then
		return
	end

	local label = surface:FindFirstChildWhichIsA("TextLabel")

	if not label then
		return
	end

	label.Text = text

	label.TextScaled = true

	label.Font = Enum.Font.GothamBlack

	label.TextColor3 = Color3.fromRGB(255, 255, 255)

	label.TextStrokeTransparency = 0.35

end

--==================================================
-- УДАЛЕНИЕ АВАТАРА ПРЕДЫДУЩЕГО ВЛАДЕЛЬЦА
--==================================================

local function removeOwnerDisplay(base)

	local sign = getBaseSign(base)

	if not sign then
		return
	end

	local existing = sign:FindFirstChild("OwnerDisplay")

	if existing then
		existing:Destroy()
	end

end

--==================================================
-- СОЗДАНИЕ АВАТАРА НАД ГАРАЖОМ
--==================================================

local function createOwnerDisplay(base, player)

	local sign = getBaseSign(base)

	if not sign then
		return
	end

	removeOwnerDisplay(base)

	local display = Instance.new("BillboardGui")

	display.Name = "OwnerDisplay"

	display.Adornee = sign

	display.Size = UDim2.fromOffset(100, 110)

	display.StudsOffsetWorldSpace = Vector3.new(0, 7, 0)

	display.AlwaysOnTop = false

	display.MaxDistance = 105

	display.LightInfluence = 0

	display.Parent = sign

	-- Круглая рамка аватара

	local frame = Instance.new("Frame")

	frame.Name = "AvatarFrame"

	frame.AnchorPoint = Vector2.new(0.5, 0.5)

	frame.Position = UDim2.fromScale(0.5, 0.39)

	frame.Size = UDim2.fromOffset(68, 68)

	frame.BackgroundColor3 = sign.Color

	frame.BorderSizePixel = 0

	frame.Parent = display

	local corner = Instance.new("UICorner")

	corner.CornerRadius = UDim.new(1, 0)

	corner.Parent = frame

	local stroke = Instance.new("UIStroke")

	stroke.Color = Color3.fromRGB(255, 255, 255)

	stroke.Thickness = 3

	stroke.Parent = frame

	-- Аватар

	local avatar = Instance.new("ImageLabel")

	avatar.Name = "Avatar"

	avatar.Size = UDim2.fromScale(1, 1)

	avatar.BackgroundTransparency = 1

	avatar.ScaleType = Enum.ScaleType.Crop

	avatar.Parent = frame

	local avatarCorner = Instance.new("UICorner")

	avatarCorner.CornerRadius = UDim.new(1, 0)

	avatarCorner.Parent = avatar

	-- Имя владельца

	local ownerName = Instance.new("TextLabel")

	ownerName.Name = "OwnerName"

	ownerName.AnchorPoint = Vector2.new(0.5, 0)

	ownerName.Position = UDim2.fromScale(0.5, 0.74)

	ownerName.Size = UDim2.fromOffset(170, 25)

	ownerName.BackgroundTransparency = 1

	ownerName.Text = player.DisplayName

	ownerName.TextScaled = true

	ownerName.Font = Enum.Font.GothamBlack

	ownerName.TextColor3 = Color3.fromRGB(255, 255, 255)

	ownerName.TextStrokeTransparency = 0.1

	ownerName.Parent = display

	-- Загружаем изображение асинхронно,
	-- чтобы не задерживать появление игрока

	task.spawn(function()

		for attempt = 1, 3 do

			if baseOwners[base] ~= player then
				return
			end

			if not avatar.Parent then
				return
			end

			local success, image, ready = pcall(function()

				return Players:GetUserThumbnailAsync(
					player.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size180x180
				)

			end)

			if success and ready and avatar.Parent then

				avatar.Image = image

				return

			end

			task.wait(2)

		end

	end)

end

--==================================================
-- СБРОС ГАРАЖА
--==================================================

local function resetBase(base)

	base:SetAttribute("OwnerUserId", 0)

	base:SetAttribute("OwnerName", "")

	base:SetAttribute("Occupied", false)

	local spawn = base:FindFirstChild("SpawnLocation")

	if spawn then

		spawn.Enabled = false

		spawn.Duration = 0

	end

	local sell = base:FindFirstChild("SellZone")

	if sell then

		sell:SetAttribute("OwnerUserId", 0)

		sell.Transparency = 0.75

		local gui = sell:FindFirstChild("BillboardGui")

		if gui then
			gui.Enabled = false
		end

		local light = sell:FindFirstChildWhichIsA("PointLight")

		if light then
			light.Enabled = false
		end

	end

	local shop = base:FindFirstChild("GadgetShop")

	if shop then

		shop:SetAttribute("OwnerUserId", 0)

		shop.Transparency = 0.75

		local gui = shop:FindFirstChild("BillboardGui")

		if gui then
			gui.Enabled = false
		end

	end

	local buttons = base:FindFirstChild("UpgradeButtons")

	if buttons then

		for _, button in ipairs(buttons:GetChildren()) do

			if button:IsA("BasePart") then

				button:SetAttribute("OwnerUserId", 0)

				button.Transparency = 0.75

				local gui = button:FindFirstChild("BillboardGui")

				if gui then
					gui.Enabled = false
				end

			end

		end

	end

	removeOwnerDisplay(base)

	setSignText(base, "AVAILABLE")

end

--==================================================
-- АКТИВАЦИЯ ГАРАЖА
--==================================================

local function activateBase(base, player)

	base:SetAttribute("OwnerUserId", player.UserId)

	base:SetAttribute("OwnerName", player.Name)

	base:SetAttribute("Occupied", true)

	local spawn = base:FindFirstChild("SpawnLocation")

	if spawn then

		spawn.Enabled = true

		spawn.Neutral = true

		spawn.Duration = 0

	end

	local sell = base:FindFirstChild("SellZone")

	if sell then

		sell:SetAttribute("OwnerUserId", player.UserId)

		sell.Transparency = 0.35

		local gui = sell:FindFirstChild("BillboardGui")

		if gui then
			gui.Enabled = true
		end

		local light = sell:FindFirstChildWhichIsA("PointLight")

		if light then
			light.Enabled = true
		end

	end

	local shop = base:FindFirstChild("GadgetShop")

	if shop then

		shop:SetAttribute("OwnerUserId", player.UserId)

		shop.Transparency = 0.15

		local gui = shop:FindFirstChild("BillboardGui")

		if gui then
			gui.Enabled = true
		end

	end

	local buttons = base:FindFirstChild("UpgradeButtons")

	if buttons then

		for _, button in ipairs(buttons:GetChildren()) do

			if button:IsA("BasePart") then

				button:SetAttribute("OwnerUserId", player.UserId)

				button.Transparency = 0

				local gui = button:FindFirstChild("BillboardGui")

				if gui then
					gui.Enabled = true
				end

			end

		end

	end

	setSignText(
		base,
		string.upper(player.Name)
	)

	createOwnerDisplay(base, player)

end

--==================================================
-- ПОДГОТОВКА ВСЕХ ГАРАЖЕЙ
--==================================================

for index = 1, MAX_BASES do

	local base = BasesFolder:WaitForChild(
		"Base_" .. index,
		10
	)

	assert(
		base and base:IsA("Model"),
		"Не найдена база Base_" .. index
	)

	local spawn = base:FindFirstChild("SpawnLocation")

	assert(
		spawn and spawn:IsA("SpawnLocation"),
		"Отсутствует SpawnLocation в " .. base.Name
	)

	assert(
		base:FindFirstChild("SellZone"),
		"Отсутствует SellZone в " .. base.Name
	)

	base:SetAttribute("BaseIndex", index)

	resetBase(base)

	table.insert(bases, base)

end

--==================================================
-- ПОИСК СВОБОДНОГО ГАРАЖА
--==================================================

local function findFreeBase()

	for _, base in ipairs(bases) do

		if not baseOwners[base] then

			return base

		end

	end

	return nil

end

--==================================================
-- ТЕЛЕПОРТАЦИЯ НА СВОЮ БАЗУ
--==================================================

local function teleportToBase(player, character)

	local base = playerBases[player]

	if not base then
		return
	end

	local spawn = base:FindFirstChild("SpawnLocation")

	if not spawn then
		return
	end

	local root = character:WaitForChild(
		"HumanoidRootPart",
		10
	)

	local humanoid = character:WaitForChild(
		"Humanoid",
		10
	)

	if not root or not humanoid then
		return
	end

	if player.Character ~= character then
		return
	end

	if playerBases[player] ~= base then
		return
	end

	if humanoid.Health <= 0 then
		return
	end

	-- Телепортируем игрока лицом к дому Соседа

	local position = spawn.Position
		+ Vector3.new(0, 3.5, 0)

	local lookAt = Vector3.new(
		0,
		position.Y,
		-50
	)

	root.AssemblyLinearVelocity = Vector3.zero

	root.AssemblyAngularVelocity = Vector3.zero

	character:PivotTo(
		CFrame.lookAt(position, lookAt)
	)

end

--==================================================
-- ОБРАБОТКА ПОЯВЛЕНИЯ ПЕРСОНАЖА
--==================================================

local function onCharacterAdded(player, character)

	local playerConnections = connections[player]

	if not playerConnections then
		return
	end

	-- Отключаем старую подписку

	if playerConnections.Collision then

		playerConnections.Collision:Disconnect()

	end

	playerConnections.Collision =
		setupCharacterCollision(character)

	task.defer(
		teleportToBase,
		player,
		character
	)

end

--==================================================
-- ВЫДАЧА ГАРАЖА
--==================================================

local function assignBase(player)

	if playerBases[player] or processing[player] then
		return
	end

	if player.Parent ~= Players then
		return
	end

	processing[player] = true

	local base = findFreeBase()

	if not base then

		processing[player] = nil

		player:Kick(
			"Все гаражи заняты. Попробуйте другой сервер."
		)

		return

	end

	-- Резервируем базу до любых асинхронных операций

	playerBases[player] = base

	baseOwners[base] = player

	local index = base:GetAttribute("BaseIndex")

	player:SetAttribute("BaseName", base.Name)

	player:SetAttribute("BaseIndex", index)

	player:SetAttribute("HasBase", true)

	-- Назначаем постоянную точку возрождения

	player.RespawnLocation = base.SpawnLocation

	activateBase(base, player)

	connections[player] = {}

	connections[player].CharacterAdded =
		player.CharacterAdded:Connect(function(character)

			onCharacterAdded(player, character)

		end)

	if player.Character then

		onCharacterAdded(player, player.Character)

	end

	processing[player] = nil

	debugPrint(
		"✅ Игроку",
		player.Name,
		"выдан гараж",
		base.Name
	)

end

--==================================================
-- ОСВОБОЖДЕНИЕ ГАРАЖА
--==================================================

local function releaseBase(player)

	local base = playerBases[player]

	processing[player] = nil

	local playerConnections = connections[player]

	if playerConnections then

		for _, connection in pairs(playerConnections) do

			connection:Disconnect()

		end

		connections[player] = nil

	end

	if not base then
		return
	end

	if baseOwners[base] ~= player then
		return
	end

	playerBases[player] = nil

	baseOwners[base] = nil

	player.RespawnLocation = nil

	player:SetAttribute("HasBase", false)

	player:SetAttribute("BaseIndex", nil)

	player:SetAttribute("BaseName", nil)

	resetBase(base)

	debugPrint(
		"✅ Освобождён гараж",
		base.Name
	)

end

--==================================================
-- ПОДКЛЮЧЕНИЕ СОБЫТИЙ
--==================================================

Players.PlayerAdded:Connect(assignBase)

Players.PlayerRemoving:Connect(releaseBase)

-- Подстраховка для уже подключённых игроков

for _, player in ipairs(Players:GetPlayers()) do

	assignBase(player)

end

debugPrint("✅ Система личных гаражей запущена!")

debugPrint("✅ Количество гаражей:", #bases)

debugPrint("✅ Столкновения между игроками отключены!")