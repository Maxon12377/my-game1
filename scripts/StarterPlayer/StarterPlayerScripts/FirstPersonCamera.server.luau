local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local TOGGLE_KEY = Enum.KeyCode.LeftAlt -- Клавиша для освобождения/блокировки мышки (Alt)

local isCursorUnlocked = false

-- 1. Создаём аккуратную, ненавязчивую подсказку в правом нижнем углу экрана
local function createHintUI()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CursorHintGui"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local badge = Instance.new("Frame")
	badge.Name = "HintBadge"
	badge.Size = UDim2.new(0, 175, 0, 28)
	badge.Position = UDim2.new(1, -187, 1, -40)
	badge.BackgroundColor3 = Color3.fromRGB(20, 22, 26)
	badge.BackgroundTransparency = 0.45
	badge.BorderSizePixel = 0
	badge.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = badge

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Transparency = 0.85
	stroke.Thickness = 1
	stroke.Parent = badge

	local label = Instance.new("TextLabel")
	label.Name = "HintText"
	label.Size = UDim2.new(1, -12, 1, 0)
	label.Position = UDim2.new(0, 6, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = "[Alt] — Курсор мыши"
	label.TextColor3 = Color3.fromRGB(235, 238, 245)
	label.TextTransparency = 0.15
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.Parent = badge

	return label, badge
end

local hintLabel, hintBadge = createHintUI()

-- 2. Применение режима камеры (1-е лицо по умолчанию или свободный курсор для меню)
local function applyCameraState()
	if isCursorUnlocked then
		-- Освобождаем курсор мышки (удобно для нажатия кнопок меню, магазина или настроек)
		player.CameraMode = Enum.CameraMode.Classic
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true

		hintLabel.Text = "[Alt] — Вернуться в бой"
		hintBadge.BackgroundColor3 = Color3.fromRGB(45, 110, 65)
	else
		-- Жёсткое первое лицо с заблокированным прицелом по центру экрана
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false

		hintLabel.Text = "[Alt] — Курсор мыши"
		hintBadge.BackgroundColor3 = Color3.fromRGB(20, 22, 26)
	end
end

-- 3. Делаем руки и нож видимыми от первого лица (как в CS 1.6)
RunService.RenderStepped:Connect(function()
	if isCursorUnlocked then return end

	local char = player.Character
	if not char then return end

	-- Показываем правую и левую руку персонажа от первого лица
	for _, partName in ipairs({"Right Arm", "Left Arm", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperArm", "LeftLowerArm", "LeftHand"}) do
		local armPart = char:FindFirstChild(partName)
		if armPart and armPart:IsA("BasePart") then
			armPart.LocalTransparencyModifier = 0
		end
	end

	-- Показываем сам нож в руке от первого лица
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		for _, desc in ipairs(tool:GetDescendants()) do
			if desc:IsA("BasePart") then
				desc.LocalTransparencyModifier = 0
			end
		end
	end
end)

-- 4. Переключение по нажатию LeftAlt (и поддержка повторного нажатия)
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if input.KeyCode == TOGGLE_KEY then
		isCursorUnlocked = not isCursorUnlocked
		applyCameraState()
	end
end)

-- 5. При каждом новом спавне автоматически возвращаем вид от 1-го лица
player.CharacterAdded:Connect(function()
	isCursorUnlocked = false
	task.wait(0.05)
	applyCameraState()
end)

-- Включаем сразу при входе в игру
applyCameraState()
