--==================================================
-- CRAZY NEIGHBOR
-- ЛИЧНЫЙ УКАЗАТЕЛЬ БАЗЫ
--==================================================

local Players = game:GetService("Players")

local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local bases = workspace
	:WaitForChild("Map")
	:WaitForChild("PlayerBases")

--==================================================
-- НАСТРОЙКИ
--==================================================

local HIDE_DISTANCE = 17

local UPDATE_INTERVAL = 0.2

local GREEN = Color3.fromRGB(72, 255, 127)

local WHITE = Color3.fromRGB(255, 255, 255)

--==================================================
-- ПЕРЕМЕННЫЕ
--==================================================

local currentIndicator = nil

local currentBase = nil

local currentSpawn = nil

local distanceLabel = nil

local arrowTween = nil

--==================================================
-- УДАЛЕНИЕ СТАРОГО ИНДИКАТОРА
--==================================================

local function removeIndicator()

	if arrowTween then

		arrowTween:Cancel()

		arrowTween = nil

	end

	if currentIndicator then

		currentIndicator:Destroy()

		currentIndicator = nil

	end

	currentBase = nil

	currentSpawn = nil

	distanceLabel = nil

end

--==================================================
-- СОЗДАНИЕ УКАЗАТЕЛЯ
--==================================================

local function createIndicator(base, spawn)

	removeIndicator()

	currentBase = base

	currentSpawn = spawn

	local gui = Instance.new("BillboardGui")

	gui.Name = "PersonalBaseIndicator"

	gui.Adornee = spawn

	gui.Size = UDim2.fromOffset(180, 105)

	gui.StudsOffsetWorldSpace = Vector3.new(0, 29, 0)

	gui.AlwaysOnTop = true

	gui.LightInfluence = 0

	gui.MaxDistance = 500

	gui.ResetOnSpawn = false

	gui.Enabled = false

	gui.Parent = playerGui

	currentIndicator = gui

	-- Основная тёмная панель

	local frame = Instance.new("Frame")

	frame.Name = "Main"

	frame.AnchorPoint = Vector2.new(0.5, 0)

	frame.Position = UDim2.fromScale(0.5, 0.02)

	frame.Size = UDim2.fromOffset(145, 56)

	frame.BackgroundColor3 = Color3.fromRGB(23, 39, 35)

	frame.BackgroundTransparency = 0.12

	frame.BorderSizePixel = 0

	frame.Parent = gui

	local corner = Instance.new("UICorner")

	corner.CornerRadius = UDim.new(0, 13)

	corner.Parent = frame

	local stroke = Instance.new("UIStroke")

	stroke.Color = GREEN

	stroke.Thickness = 2.5

	stroke.Transparency = 0.1

	stroke.Parent = frame

	-- Название

	local title = Instance.new("TextLabel")

	title.Name = "Title"

	title.Size = UDim2.fromOffset(145, 28)

	title.Position = UDim2.fromOffset(0, 3)

	title.BackgroundTransparency = 1

	title.Text = "YOUR BASE"

	title.TextColor3 = GREEN

	title.TextSize = 20

	title.Font = Enum.Font.GothamBlack

	title.TextStrokeTransparency = 0.75

	title.Parent = frame

	-- Расстояние

	local distance = Instance.new("TextLabel")

	distance.Name = "Distance"

	distance.Size = UDim2.fromOffset(145, 22)

	distance.Position = UDim2.fromOffset(0, 29)

	distance.BackgroundTransparency = 1

	distance.Text = "0 studs"

	distance.TextColor3 = WHITE

	distance.TextSize = 15

	distance.Font = Enum.Font.GothamBold

	distance.Parent = frame

	distanceLabel = distance

	-- Зелёная стрелка

	local arrow = Instance.new("TextLabel")

	arrow.Name = "Arrow"

	arrow.AnchorPoint = Vector2.new(0.5, 0)

	arrow.Position = UDim2.fromScale(0.5, 0.53)

	arrow.Size = UDim2.fromOffset(65, 40)

	arrow.BackgroundTransparency = 1

	arrow.Text = "▼"

	arrow.TextColor3 = GREEN

	arrow.TextSize = 34

	arrow.Font = Enum.Font.GothamBlack

	arrow.TextStrokeColor3 = Color3.fromRGB(17, 66, 39)

	arrow.TextStrokeTransparency = 0.1

	arrow.Parent = gui

	-- Плавное движение стрелки

	arrowTween = TweenService:Create(

		arrow,

		TweenInfo.new(
			0.65,
			Enum.EasingStyle.Sine,
			Enum.EasingDirection.InOut,
			-1,
			true
		),

		{
			Position = UDim2.fromScale(0.5, 0.62)
		}

	)

	arrowTween:Play()

end

--==================================================
-- ПОИСК СВОЕЙ БАЗЫ
--==================================================

local function refreshBase()

	local baseName = player:GetAttribute("BaseName")

	if not baseName then

		removeIndicator()

		return

	end

	local base = bases:FindFirstChild(baseName)

	if not base then

		removeIndicator()

		return

	end

	local spawn = base:FindFirstChild("SpawnLocation")

	if not spawn then

		removeIndicator()

		return

	end

	if currentBase == base
		and currentSpawn == spawn
		and currentIndicator then

		return

	end

	createIndicator(base, spawn)

end

--==================================================
-- ОБНОВЛЕНИЕ РАССТОЯНИЯ
--==================================================

local function updateDistance()

	if not currentIndicator or not currentSpawn then
		return
	end

	local character = player.Character

	if not character then

		currentIndicator.Enabled = false

		return

	end

	local root = character:FindFirstChild("HumanoidRootPart")

	if not root then

		currentIndicator.Enabled = false

		return

	end

	local distance = (
		root.Position - currentSpawn.Position
	).Magnitude

	-- Убираем указатель, когда игрок уже на базе

	if distance < HIDE_DISTANCE then

		currentIndicator.Enabled = false

		return

	end

	currentIndicator.Enabled = true

	if distanceLabel then

		distanceLabel.Text =
			tostring(math.floor(distance + 0.5))
			.. " studs"

	end

end

--==================================================
-- ЗАПУСК
--==================================================

player:GetAttributeChangedSignal("BaseName"):Connect(
	refreshBase
)

refreshBase()

-- Обновление 5 раз в секунду вместо каждого кадра

task.spawn(function()

	while player.Parent do

		if not currentSpawn
			or not currentSpawn:IsDescendantOf(workspace) then

			refreshBase()

		end

		updateDistance()

		task.wait(UPDATE_INTERVAL)

	end

	removeIndicator()

end)