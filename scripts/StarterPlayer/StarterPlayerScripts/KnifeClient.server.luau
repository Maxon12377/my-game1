local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local knifeFolder = ReplicatedStorage:WaitForChild("KnifeSystem")
local attackEvent = knifeFolder:WaitForChild("AttackEvent")
local hitEffectEvent = knifeFolder:WaitForChild("HitEffectEvent")

local LMB_RANGE = 6.8
local RMB_RANGE = 5.8
local LMB_CD = 0.42
local RMB_CD = 0.90

local nextSwingTime = 0
local defaultGrip = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0)

-- Создаём минималистичный прицел по центру экрана (как в CS)
local function createCrosshair()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CSCrosshairGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local center = Instance.new("Frame")
	center.Name = "Crosshair"
	center.Size = UDim2.new(0, 20, 0, 20)
	center.Position = UDim2.new(0.5, -10, 0.5, -10)
	center.BackgroundTransparency = 1
	center.Parent = gui

	local color = Color3.fromRGB(80, 255, 110)

	local function makeLine(size, pos)
		local f = Instance.new("Frame")
		f.Size = size
		f.Position = pos
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Parent = center
		return f
	end

	makeLine(UDim2.new(0, 2, 0, 6), UDim2.new(0.5, -1, 0, 0))   -- Верх
	makeLine(UDim2.new(0, 2, 0, 6), UDim2.new(0.5, -1, 1, -6))  -- Низ
	makeLine(UDim2.new(0, 6, 0, 2), UDim2.new(0, 0, 0.5, -1))   -- Лево
	makeLine(UDim2.new(0, 6, 0, 2), UDim2.new(1, -6, 0.5, -1))  -- Право

	return center
end

local crosshair = createCrosshair()

-- Анимация взмаха ножом в руке
local function playSwingVisual(tool, attackType)
	if not tool or not tool:IsA("Tool") then return end

	-- Звук свиста воздуха
	local swingSound = Instance.new("Sound")
	swingSound.SoundId = "rbxassetid://12222216" -- Классический свист клинка Roblox
	swingSound.Volume = 0.6
	swingSound.PlaybackSpeed = (attackType == "RMB") and 0.85 or 1.25
	swingSound.Parent = tool:FindFirstChild("Handle") or Workspace
	swingSound:Play()
	game:GetService("Debris"):AddItem(swingSound, 1)

	-- Плавный поворот Grip при ударе
	local targetGrip
	if attackType == "LMB" then
		targetGrip = defaultGrip * CFrame.Angles(math.rad(45), math.rad(-35), math.rad(20))
	else
		targetGrip = defaultGrip * CFrame.new(0, -0.45, 0) * CFrame.Angles(math.rad(65), 0, 0)
	end

	tool.Grip = targetGrip
	task.delay(0.16, function()
		if tool and tool.Parent then
			tool.Grip = defaultGrip
		end
	end)
end

-- Поиск цели точным объёмным лучом (Spherecast) из центра камеры
local function performAttack(attackType)
	local now = os.clock()
	if now < nextSwingTime then return end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not hum or hum.Health <= 0 or not tool then return end

	nextSwingTime = now + ((attackType == "RMB") and RMB_CD or LMB_CD)
	playSwingVisual(tool, attackType)

	local range = (attackType == "RMB") and RMB_RANGE or LMB_RANGE
	local origin = camera.CFrame.Position
	local direction = camera.CFrame.LookVector * range

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = {char}

	-- Spherecast радиусом 0.85 студа ловит точное попадание в хитбокс без погрешности
	local result = Workspace:Spherecast(origin, 0.85, direction, rayParams)
	if result and result.Instance then
		local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
		if hitModel and hitModel:FindFirstChildOfClass("Humanoid") then
			attackEvent:FireServer(attackType, hitModel, result.Position)
		end
	end
end

-- Обработка нажатий ЛКМ и ПКМ (а также тапа на телефоне)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		performAttack("LMB")
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		performAttack("RMB")
	end
end)

-- Визуальный и звуковой отклик при попадании по врагу
hitEffectEvent.OnClientEvent:Connect(function(hitPos, isHeavyOrBackstab)
	-- Звук удара ножом
	local hitSound = Instance.new("Sound")
	hitSound.SoundId = "rbxassetid://220834000" -- Чёткий звук попадания
	hitSound.Volume = 0.85
	hitSound.PlaybackSpeed = isHeavyOrBackstab and 0.9 or 1.15
	hitSound.Parent = Workspace
	hitSound:Play()
	game:GetService("Debris"):AddItem(hitSound, 1.5)

	-- Микро-вспышка на прицеле (краснеет при попадании)
	for _, line in ipairs(crosshair:GetChildren()) do
		if line:IsA("Frame") then
			line.BackgroundColor3 = Color3.fromRGB(255, 55, 55)
		end
	end
	task.delay(0.15, function()
		for _, line in ipairs(crosshair:GetChildren()) do
			if line:IsA("Frame") then
				line.BackgroundColor3 = Color3.fromRGB(80, 255, 110)
			end
		end
	end)

	-- Небольшая вспышка частиц в точке удара
	local sparkPart = Instance.new("Part")
	sparkPart.Size = Vector3.new(0.2, 0.2, 0.2)
	sparkPart.Position = hitPos
	sparkPart.Anchored = true
	sparkPart.CanCollide = false
	sparkPart.Transparency = 1
	sparkPart.Parent = Workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 50, 50))
	emitter.Size = NumberSequence.new(0.25, 0)
	emitter.Lifetime = NumberRange.new(0.15, 0.3)
	emitter.Speed = NumberRange.new(6, 14)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = sparkPart
	emitter:Emit(12)

	game:GetService("Debris"):AddItem(sparkPart, 0.6)
end)
