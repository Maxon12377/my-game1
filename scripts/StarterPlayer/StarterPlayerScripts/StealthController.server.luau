--==================================================
-- CRAZY NEIGHBOR
-- STEALTH CONTROLLER V1
-- Приседание, камера, интерфейс и управление
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local Remotes = RS:WaitForChild("Remotes")

local HideToggle = Remotes:WaitForChild("HideToggle")

local CrouchToggle = Remotes:WaitForChild("CrouchToggle")

--==================================================
-- НАСТРОЙКИ
--==================================================

local COLORS = {

	Background = Color3.fromRGB(19, 25, 40),

	Panel = Color3.fromRGB(31, 43, 62),

	Crouch = Color3.fromRGB(72, 205, 255),

	Hidden = Color3.fromRGB(69, 245, 148),

	White = Color3.fromRGB(255, 255, 255),

	Secondary = Color3.fromRGB(185, 204, 224),

}

local lastCrouch = 0

local lastExit = 0

local hiddenSince = 0

local currentHumanoid = nil

local normalCameraOffset = Vector3.zero

local cameraTween = nil

local animationRecords = {}

--==================================================
-- СОЗДАНИЕ ИНТЕРФЕЙСА
--==================================================

local function create(className, parent, properties)

	local object = Instance.new(className)

	for key, value in pairs(properties or {}) do

		object[key] = value

	end

	object.Parent = parent

	return object

end

local function corner(object, radius)

	return create("UICorner", object, {

		CornerRadius = UDim.new(0, radius),

	})

end

local function stroke(object, color, thickness)

	return create("UIStroke", object, {

		Color = color,

		Thickness = thickness,

		Transparency = 0.1,

		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,

	})

end

local function label(parent, content, position, size, fontSize)

	return create("TextLabel", parent, {

		Position = position,

		Size = size,

		BackgroundTransparency = 1,

		Text = content,

		Font = Enum.Font.GothamBold,

		TextSize = fontSize,

		TextColor3 = COLORS.White,

		TextWrapped = true,

	})

end

local function tween(object, duration, properties)

	local animation = TweenService:Create(

		object,

		TweenInfo.new(

			duration,

			Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	)

	animation:Play()

	return animation

end

local old = playerGui:FindFirstChild("StealthInterface")

if old then

	old:Destroy()

end

local screen = create("ScreenGui", playerGui, {

	Name = "StealthInterface",

	DisplayOrder = 26,

	ResetOnSpawn = false,

	IgnoreGuiInset = false,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

--==================================================
-- ИНДИКАТОР ТИХОЙ ХОДЬБЫ
--==================================================

local crouchPanel = create("Frame", screen, {

	Name = "CrouchPanel",

	AnchorPoint = Vector2.new(0, 1),

	Position = UDim2.new(0, 20, 1, -25),

	Size = UDim2.fromOffset(230, 76),

	BackgroundColor3 = COLORS.Background,

	BackgroundTransparency = 0.08,

	BorderSizePixel = 0,

	Visible = false,

})

corner(crouchPanel, 15)

stroke(crouchPanel, COLORS.Crouch, 2)

local crouchScale = create("UIScale", crouchPanel, {

	Scale = 1,

})

local crouchTitle = label(

	crouchPanel,

	"ТИХАЯ ХОДЬБА",

	UDim2.fromOffset(12, 7),

	UDim2.fromOffset(206, 24),

	17

)

crouchTitle.Font = Enum.Font.GothamBlack

crouchTitle.TextColor3 = COLORS.Crouch

local crouchText = label(

	crouchPanel,

	"Борис хуже слышит тебя",

	UDim2.fromOffset(10, 31),

	UDim2.fromOffset(210, 20),

	13

)

crouchText.TextColor3 = COLORS.Secondary

local noiseBackground = create("Frame", crouchPanel, {

	Position = UDim2.fromOffset(15, 58),

	Size = UDim2.fromOffset(200, 7),

	BackgroundColor3 = COLORS.Panel,

	BorderSizePixel = 0,

})

corner(noiseBackground, 5)

local noiseBar = create("Frame", noiseBackground, {

	Size = UDim2.fromScale(0.1, 1),

	BackgroundColor3 = COLORS.Crouch,

	BorderSizePixel = 0,

})

corner(noiseBar, 5)

--==================================================
-- ИНТЕРФЕЙС УКРЫТИЯ
--==================================================

local hiddenOverlay = create("Frame", screen, {

	Name = "HidingOverlay",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(8, 28, 27),

	BackgroundTransparency = 1,

	BorderSizePixel = 0,

	Visible = false,

	Active = false,

})

local hiddenPanel = create("Frame", screen, {

	Name = "HiddenPanel",

	AnchorPoint = Vector2.new(0.5, 0.5),

	Position = UDim2.fromScale(0.5, 0.69),

	Size = UDim2.fromOffset(370, 145),

	BackgroundColor3 = COLORS.Background,

	BackgroundTransparency = 0.04,

	BorderSizePixel = 0,

	Visible = false,

})

corner(hiddenPanel, 19)

stroke(hiddenPanel, COLORS.Hidden, 2)

local hiddenScale = create("UIScale", hiddenPanel, {

	Scale = 1,

})

local hiddenTitle = label(

	hiddenPanel,

	"ТЫ В УКРЫТИИ",

	UDim2.fromOffset(10, 10),

	UDim2.new(1, -20, 0, 30),

	23

)

hiddenTitle.Font = Enum.Font.GothamBlack

hiddenTitle.TextColor3 = COLORS.Hidden

local hiddenDescription = label(

	hiddenPanel,

	"Борис тебя не видит",

	UDim2.fromOffset(10, 42),

	UDim2.new(1, -20, 0, 28),

	15

)

hiddenDescription.TextColor3 = COLORS.Secondary

local exitButton = create("TextButton", hiddenPanel, {

	Name = "ExitButton",

	Position = UDim2.fromOffset(20, 82),

	Size = UDim2.new(1, -40, 0, 46),

	BackgroundColor3 = Color3.fromRGB(46, 185, 118),

	BorderSizePixel = 0,

	Text = "[ E ]  ВЫЙТИ ИЗ УКРЫТИЯ",

	TextColor3 = COLORS.White,

	TextSize = 17,

	Font = Enum.Font.GothamBlack,

	AutoButtonColor = true,

})

corner(exitButton, 12)

stroke(

	exitButton,

	Color3.fromRGB(108, 255, 171),

	1.5

)

--==================================================
-- МОБИЛЬНАЯ КНОПКА ПРИСЕДАНИЯ
--==================================================

local mobileButton = create("TextButton", screen, {

	Name = "MobileCrouch",

	AnchorPoint = Vector2.new(1, 1),

	Position = UDim2.new(1, -28, 1, -190),

	Size = UDim2.fromOffset(78, 78),

	BackgroundColor3 = COLORS.Background,

	BackgroundTransparency = 0.12,

	BorderSizePixel = 0,

	Text = "ПРИСЕСТЬ",

	TextColor3 = COLORS.White,

	Font = Enum.Font.GothamBlack,

	TextSize = 12,

	TextWrapped = true,

	Visible = UIS.TouchEnabled,

})

corner(mobileButton, 40)

local mobileStroke = stroke(

	mobileButton,

	COLORS.Crouch,

	2

)

--==================================================
-- ПРОВЕРКА СОСТОЯНИЙ
--==================================================

local function isHidden()

	return player:GetAttribute("IsHidden") == true

end

local function isCrouching()

	return player:GetAttribute("IsCrouching") == true

end

local function requestCrouch()

	local now = os.clock()

	if now - lastCrouch < 0.25 then
		return
	end

	if isHidden() then
		return
	end

	if player:GetAttribute("IsCaught") then
		return
	end

	if player:GetAttribute("IsSlipped") then
		return
	end

	lastCrouch = now

	CrouchToggle:FireServer()

end

local function requestExit()

	if not isHidden() then
		return
	end

	local now = os.clock()

	if now - hiddenSince < 0.55 then
		return
	end

	if now - lastExit < 0.45 then
		return
	end

	lastExit = now

	HideToggle:FireServer()

end

mobileButton.Activated:Connect(requestCrouch)

exitButton.Activated:Connect(requestExit)

--==================================================
-- КАМЕРА
--==================================================

local function updateCamera()

	if not currentHumanoid or not currentHumanoid.Parent then
		return
	end

	if cameraTween then

		cameraTween:Cancel()

	end

	local offset = normalCameraOffset

	if isCrouching() and not isHidden() then

		offset += Vector3.new(0, -0.85, 0)

	end

	cameraTween = tween(

		currentHumanoid,

		0.25,

		{CameraOffset = offset}

	)

end

--==================================================
-- АДАПТАЦИЯ ИНТЕРФЕЙСА
--==================================================

local function updateLayout()

	local camera = workspace.CurrentCamera

	if not camera then
		return
	end

	local size = camera.ViewportSize

	local scale = math.clamp(

		math.min(

			size.X / 750,

			size.Y / 580

		),

		0.62,

		1

	)

	crouchScale.Scale = scale

	hiddenScale.Scale = math.min(

		1,

		(size.X - 24) / 370,

		math.max(0.55, size.Y / 500)

	)

	if UIS.TouchEnabled then

		crouchPanel.AnchorPoint = Vector2.new(0, 0)

		crouchPanel.Position = UDim2.new(
			0, 12, 0, 52
		)

		hiddenPanel.Position = UDim2.fromScale(
			0.5, 0.53
		)

		local buttonSize = math.clamp(
			size.Y * 0.16,
			58,
			78
		)

		mobileButton.Size = UDim2.fromOffset(
			buttonSize,
			buttonSize
		)

		mobileButton.Position = UDim2.new(

			1,

			-22,

			1,

			-math.clamp(size.Y * 0.38, 145, 210)

		)

		exitButton.Text = "ВЫЙТИ ИЗ УКРЫТИЯ"

	else

		if size.X < 900 then

			crouchPanel.Position = UDim2.new(
				0, 15, 1, -150
			)

		else

			crouchPanel.Position = UDim2.new(
				0, 20, 1, -25
			)

		end

	end

end

local cameraConnection

local function bindCamera()

	if cameraConnection then

		cameraConnection:Disconnect()

	end

	local camera = workspace.CurrentCamera

	if camera then

		cameraConnection = camera:GetPropertyChangedSignal(
			"ViewportSize"
		):Connect(updateLayout)

	end

	updateLayout()

end

workspace:GetPropertyChangedSignal(
	"CurrentCamera"
):Connect(bindCamera)

bindCamera()

--==================================================
-- ОБНОВЛЕНИЕ СОСТОЯНИЯ
--==================================================

local hideNames = {

	Bush = "Куст",

	Box = "Коробка",

	Wardrobe = "Шкаф",

}

local wasHidden = false

local overlayVersion = 0

local function updateState()

	local hidden = isHidden()

	local crouching = isCrouching()

	crouchPanel.Visible = crouching and not hidden

	mobileButton.Visible = UIS.TouchEnabled and not hidden

	if crouching then

		mobileButton.Text = "ВСТАТЬ"

		mobileButton.BackgroundColor3 =
			Color3.fromRGB(28, 109, 148)

		mobileStroke.Color = COLORS.Crouch

	else

		mobileButton.Text = "ПРИСЕСТЬ"

		mobileButton.BackgroundColor3 = COLORS.Background

		mobileStroke.Color = COLORS.Crouch

	end

	if hidden and not wasHidden then

		hiddenSince = os.clock()

	end

	wasHidden = hidden

	overlayVersion += 1

	local version = overlayVersion

	if hidden then

		local kind = player:GetAttribute("HidingType")

		local name = hideNames[kind] or "Укрытие"

		hiddenDescription.Text =
			name .. " • Борис тебя не видит"

		hiddenOverlay.Visible = true

		hiddenPanel.Visible = true

		tween(

			hiddenOverlay,

			0.35,

			{BackgroundTransparency = 0.76}

		)

	else

		hiddenPanel.Visible = false

		tween(

			hiddenOverlay,

			0.25,

			{BackgroundTransparency = 1}

		)

		task.delay(0.3, function()

			if overlayVersion == version and not isHidden() then

				hiddenOverlay.Visible = false

			end

		end)

	end

	updateCamera()

end

player:GetAttributeChangedSignal(
	"IsCrouching"
):Connect(updateState)

player:GetAttributeChangedSignal(
	"IsHidden"
):Connect(updateState)

player:GetAttributeChangedSignal(
	"HidingType"
):Connect(updateState)

--==================================================
-- УПРАВЛЕНИЕ КЛАВИАТУРОЙ
--==================================================

UIS.InputBegan:Connect(function(input, processed)

	if UIS:GetFocusedTextBox() then
		return
	end

	if processed then
		return
	end

	if input.KeyCode == Enum.KeyCode.C
		or input.KeyCode == Enum.KeyCode.ButtonL3 then

		requestCrouch()

	end

end)

-- Высокий приоритет только при выходе из укрытия.

CAS:BindActionAtPriority(

	"CrazyNeighborExitHiding",

	function(_, inputState)

		if not isHidden() then

			return Enum.ContextActionResult.Pass

		end

		if UIS:GetFocusedTextBox() then

			return Enum.ContextActionResult.Pass

		end

		if inputState == Enum.UserInputState.Begin then

			requestExit()

		end

		return Enum.ContextActionResult.Sink

	end,

	false,

	3000,

	Enum.KeyCode.E,

	Enum.KeyCode.ButtonX

)

--==================================================
-- КАМЕРА ПЕРСОНАЖА
--==================================================

local function setupLocalCharacter(character)

	local humanoid = character:WaitForChild(
		"Humanoid",
		10
	)

	if not humanoid then
		return
	end

	if player.Character ~= character then
		return
	end

	currentHumanoid = humanoid

	normalCameraOffset = humanoid.CameraOffset

	updateCamera()

end

player.CharacterAdded:Connect(setupLocalCharacter)

player.CharacterRemoving:Connect(function()

	if cameraTween then

		cameraTween:Cancel()

	end

	currentHumanoid = nil

end)

if player.Character then

	task.spawn(setupLocalCharacter, player.Character)

end

--==================================================
-- ПРОЦЕДУРНАЯ АНИМАЦИЯ R6 И R15
-- Каждый клиент отображает приседание всех игроков.
--==================================================

local function setupAnimation(targetPlayer, character)

	local humanoid = character:WaitForChild(
		"Humanoid",
		10
	)

	local root = character:WaitForChild(
		"HumanoidRootPart",
		10
	)

	if not humanoid or not root then
		return
	end

	task.wait(0.35)

	if targetPlayer.Character ~= character then
		return
	end

	local record = {

		Character = character,

		Root = root,

		Humanoid = humanoid,

		Alpha = 0,

		Joints = {},

	}

	local allowedJoints = {

		Root = true,

		RootJoint = true,

		Waist = true,

		LeftHip = true,

		RightHip = true,

		LeftKnee = true,

		RightKnee = true,

		["Left Hip"] = true,

		["Right Hip"] = true,

		Neck = true,

	}

	for _, joint in ipairs(character:GetDescendants()) do

		if joint:IsA("Motor6D")
			and allowedJoints[joint.Name] then

			table.insert(record.Joints, {

				Joint = joint,

				Name = joint.Name,

				Original = joint.C0,

			})

		end

	end

	animationRecords[targetPlayer] = record

end

local function resetPose(record)

	for _, entry in ipairs(record.Joints) do

		if entry.Joint.Parent then

			entry.Joint.C0 = entry.Original

		end

	end

end

local function setupAnimationPlayer(targetPlayer)

	targetPlayer.CharacterAdded:Connect(function(character)

		task.spawn(
			setupAnimation,
			targetPlayer,
			character
		)

	end)

	targetPlayer.CharacterRemoving:Connect(function()

		local record = animationRecords[targetPlayer]

		if record then

			resetPose(record)

		end

		animationRecords[targetPlayer] = nil

	end)

	if targetPlayer.Character then

		task.spawn(
			setupAnimation,
			targetPlayer,
			targetPlayer.Character
		)

	end

end

Players.PlayerAdded:Connect(setupAnimationPlayer)

Players.PlayerRemoving:Connect(function(targetPlayer)

	animationRecords[targetPlayer] = nil

end)

for _, targetPlayer in ipairs(Players:GetPlayers()) do

	setupAnimationPlayer(targetPlayer)

end

--==================================================
-- ПОЗА ПРИСЕДАНИЯ
--==================================================

local function getPose(name, alpha, isR15)

	local angle = math.rad

	if isR15 then

		if name == "Root" then

			return CFrame.new(0, -0.54 * alpha, 0)

		elseif name == "Waist" then

			return CFrame.Angles(
				angle(-17 * alpha),
				0,
				0
			)

		elseif name == "LeftHip"
			or name == "RightHip" then

			return CFrame.Angles(
				angle(32 * alpha),
				0,
				0
			)

		elseif name == "LeftKnee"
			or name == "RightKnee" then

			return CFrame.Angles(
				angle(-53 * alpha),
				0,
				0
			)

		elseif name == "Neck" then

			return CFrame.Angles(
				angle(10 * alpha),
				0,
				0
			)

		end

	else

		if name == "RootJoint" then

			return CFrame.new(
				0,
				0,
				0.5 * alpha
			) * CFrame.Angles(
				angle(-16 * alpha),
				0,
				0
			)

		elseif name == "Left Hip" then

			return CFrame.Angles(
				0,
				0,
				angle(-25 * alpha)
			)

		elseif name == "Right Hip" then

			return CFrame.Angles(
				0,
				0,
				angle(25 * alpha)
			)

		elseif name == "Neck" then

			return CFrame.Angles(
				angle(10 * alpha),
				0,
				0
			)

		end

	end

	return CFrame.new()

end

RunService.PreSimulation:Connect(function(dt)

	local camera = workspace.CurrentCamera

	if not camera then
		return
	end

	for targetPlayer, record in pairs(animationRecords) do

		if not record.Character.Parent
			or not record.Root.Parent then

			continue

		end

		local distance = (
			camera.CFrame.Position - record.Root.Position
		).Magnitude

		local active = targetPlayer:GetAttribute(
			"IsCrouching"
		) == true

		if targetPlayer:GetAttribute("IsHidden")
			or targetPlayer:GetAttribute("IsCaught")
			or targetPlayer:GetAttribute("IsSlipped")
			or record.Humanoid.Health <= 0
			or distance > 120 then

			active = false

		end

		local targetAlpha = active and 1 or 0

		if targetAlpha == 0 and record.Alpha == 0 then
			continue
		end

		record.Alpha += (
			targetAlpha - record.Alpha
		) * math.min(dt * 13, 1)

		if math.abs(record.Alpha - targetAlpha) < 0.005 then

			record.Alpha = targetAlpha

		end

		local isR15 = record.Humanoid.RigType
			== Enum.HumanoidRigType.R15

		for _, entry in ipairs(record.Joints) do

			local joint = entry.Joint

			if not joint.Parent then
				continue
			end

			if record.Alpha == 0 then

				joint.C0 = entry.Original

			else

				joint.C0 = entry.Original
					* getPose(
						entry.Name,
						record.Alpha,
						isR15
					)

			end

		end

	end

end)

--==================================================
-- ВИЗУАЛЬНЫЙ УРОВЕНЬ ШУМА
--==================================================

task.spawn(function()

	while screen.Parent do

		task.wait(0.15)

		if not isCrouching() or isHidden() then
			continue
		end

		local character = player.Character

		local root = character
			and character:FindFirstChild("HumanoidRootPart")

		if not root then
			continue
		end

		local velocity = root.AssemblyLinearVelocity

		local speed = Vector2.new(
			velocity.X,
			velocity.Z
		).Magnitude

		local weight = player:GetAttribute(
			"CarriedWeight"
		) or 0

		local hearing = 0

		if speed > 2 then

			hearing = math.clamp(
				4 + weight * 0.65,
				4,
				12
			)

		end

		local fraction = math.clamp(
			hearing / 45,
			0.015,
			1
		)

		tween(

			noiseBar,

			0.16,

			{Size = UDim2.fromScale(fraction, 1)}

		)

		if hearing == 0 then

			crouchText.Text = "Ты стоишь бесшумно"

		else

			crouchText.Text = "Шум шагов: ~"
				.. math.ceil(hearing)
				.. " студ."

		end

	end

end)

updateState()

print("==========================================")
print("[StealthController] Скрытность готова")
print("[StealthController] C — приседание")
print("[StealthController] E — укрытие")
print("==========================================")