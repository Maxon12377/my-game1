--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- MAIN MENU V1
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local ProximityPromptService = game:GetService(
	"ProximityPromptService"
)

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

if player:GetAttribute("CrazyMenuCompleted") then
	return
end

player:SetAttribute("MainMenuOpen", true)

--==================================================
-- НАСТРОЙКИ
--==================================================

local COLORS = {

	Background = Color3.fromRGB(17, 23, 39),

	Panel = Color3.fromRGB(29, 39, 64),

	White = Color3.fromRGB(255, 255, 255),

	Secondary = Color3.fromRGB(193, 211, 239),

	Green = Color3.fromRGB(39, 196, 105),

	Blue = Color3.fromRGB(54, 133, 238),

	Purple = Color3.fromRGB(153, 77, 223),

	Yellow = Color3.fromRGB(255, 211, 55),

	Red = Color3.fromRGB(234, 72, 79),

}

local menuOpen = true

local starting = false

local hiddenInterfaces = {}

local controls = nil

local cameraConnection = nil

local previousPromptsEnabled = ProximityPromptService.Enabled

local startedAt = os.clock()

local menuScaleValue = 1

--==================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
--==================================================

local function create(className, parent, properties)

	local object = Instance.new(className)

	for key, value in pairs(properties or {}) do

		object[key] = value

	end

	object.Parent = parent

	return object

end

local function corner(parent, radius)

	return create("UICorner", parent, {

		CornerRadius = UDim.new(0, radius),

	})

end

local function stroke(parent, color, thickness)

	return create("UIStroke", parent, {

		Color = color,

		Thickness = thickness,

		Transparency = 0.08,

		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,

	})

end

local function tween(object, duration, properties, style)

	local t = TweenService:Create(

		object,

		TweenInfo.new(

			duration,

			style or Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	)

	t:Play()

	return t

end

local function text(
	parent,
	content,
	position,
	size,
	fontSize,
	color
)

	return create("TextLabel", parent, {

		Position = position,

		Size = size,

		BackgroundTransparency = 1,

		Text = content,

		Font = Enum.Font.GothamBlack,

		TextColor3 = color or COLORS.White,

		TextSize = fontSize,

		TextWrapped = true,

	})

end

--==================================================
-- ОТКЛЮЧЕНИЕ ИГРОВЫХ ИНТЕРФЕЙСОВ
--==================================================

local hiddenNames = {

	MainHUD = true,

	CrazyNeighborHUD = true,

	GadgetInterface = true,

	StealthInterface = true,

	ToastNotifications = true,

	CaughtScreen = true,

	PremiumShopInterface = true,

}

local function hideInterface(gui)

	if not menuOpen then
		return
	end

	if not gui:IsA("ScreenGui") then
		return
	end

	if not hiddenNames[gui.Name] then
		return
	end

	if hiddenInterfaces[gui] == nil then

		hiddenInterfaces[gui] = gui.Enabled

	end

	gui.Enabled = false

end

for _, gui in ipairs(playerGui:GetChildren()) do

	hideInterface(gui)

end

local guiConnection = playerGui.ChildAdded:Connect(
	function(gui)

		task.defer(hideInterface, gui)

	end
)

ProximityPromptService.Enabled = false

--==================================================
-- БЛОКИРОВКА УПРАВЛЕНИЯ
--==================================================

local function blockActions()

	return Enum.ContextActionResult.Sink

end

CAS:BindActionAtPriority(

	"CrazyMainMenuBlock",

	blockActions,

	false,

	5000,

	Enum.KeyCode.W,

	Enum.KeyCode.A,

	Enum.KeyCode.S,

	Enum.KeyCode.D,

	Enum.KeyCode.Space,

	Enum.KeyCode.C,

	Enum.KeyCode.G,

	Enum.KeyCode.E,

	Enum.KeyCode.One,

	Enum.KeyCode.Two,

	Enum.KeyCode.Three,

	Enum.KeyCode.Thumbstick1,

	Enum.KeyCode.ButtonA

)

task.spawn(function()

	local success, result = pcall(function()

		local scripts = player:WaitForChild(
			"PlayerScripts"
		)

		local module = scripts:WaitForChild(
			"PlayerModule",
			10
		)

		if not module then
			return nil
		end

		return require(module):GetControls()

	end)

	if success and result then

		controls = result

		if menuOpen then

			controls:Disable()

		end

	end

end)

--==================================================
-- СОЗДАНИЕ ЭКРАНА
--==================================================

local old = playerGui:FindFirstChild("CrazyMainMenu")

if old then

	old:Destroy()

end

local screen = create("ScreenGui", playerGui, {

	Name = "CrazyMainMenu",

	IgnoreGuiInset = true,

	ResetOnSpawn = false,

	DisplayOrder = 200,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

local background = create("Frame", screen, {

	Name = "Background",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(6, 11, 25),

	BorderSizePixel = 0,

})

create("UIGradient", background, {

	Rotation = 0,

	Transparency = NumberSequence.new({

		NumberSequenceKeypoint.new(0, 0.04),

		NumberSequenceKeypoint.new(0.35, 0.21),

		NumberSequenceKeypoint.new(0.65, 0.71),

		NumberSequenceKeypoint.new(1, 0.93),

	}),

})

local panel = create("Frame", screen, {

	Name = "MenuPanel",

	AnchorPoint = Vector2.new(0, 0.5),

	Position = UDim2.new(0.075, 0, 0.5, 0),

	Size = UDim2.fromOffset(500, 570),

	BackgroundTransparency = 1,

})

local panelScale = create("UIScale", panel, {

	Scale = 1,

})

--==================================================
-- НАЗВАНИЕ ИГРЫ
--==================================================

local titleGroup = create("Frame", panel, {

	Name = "TitleGroup",

	Position = UDim2.fromOffset(0, 0),

	Size = UDim2.fromOffset(500, 208),

	BackgroundTransparency = 1,

	Rotation = -3,

})

local crazy = text(

	titleGroup,

	"CRAZY",

	UDim2.fromOffset(0, 0),

	UDim2.fromOffset(475, 73),

	68,

	COLORS.Yellow

)

crazy.TextStrokeTransparency = 0

crazy.TextStrokeColor3 = Color3.fromRGB(35, 23, 15)

crazy.TextXAlignment = Enum.TextXAlignment.Left

local neighbor = text(

	titleGroup,

	"NEIGHBOR!",

	UDim2.fromOffset(0, 60),

	UDim2.fromOffset(485, 85),

	70,

	Color3.fromRGB(255, 91, 64)

)

neighbor.TextScaled = true

neighbor.TextStrokeTransparency = 0

neighbor.TextStrokeColor3 = Color3.fromRGB(35, 18, 25)

neighbor.TextXAlignment = Enum.TextXAlignment.Left

local subtitle = text(

	titleGroup,

	"& HIS TREASURES",

	UDim2.fromOffset(6, 144),

	UDim2.fromOffset(471, 44),

	35,

	COLORS.White

)

subtitle.TextStrokeTransparency = 0.15

subtitle.TextXAlignment = Enum.TextXAlignment.Left

local slogan = text(

	panel,

	"УКРАДИ ДОБЫЧУ. ОБХИТРИ БОРИСА!",

	UDim2.fromOffset(4, 199),

	UDim2.fromOffset(466, 35),

	17,

	COLORS.Secondary

)

slogan.TextXAlignment = Enum.TextXAlignment.Left

--==================================================
-- СОЗДАНИЕ КНОПОК
--==================================================

local function makeButton(
	parent,
	name,
	content,
	position,
	size,
	color
)

	local button = create("TextButton", parent, {

		Name = name,

		Position = position,

		Size = size,

		BackgroundColor3 = color,

		BorderSizePixel = 0,

		Text = content,

		TextColor3 = COLORS.White,

		TextSize = 24,

		Font = Enum.Font.GothamBlack,

		TextStrokeTransparency = 0.6,

		AutoButtonColor = false,

	})

	corner(button, 17)

	stroke(

		button,

		color:Lerp(Color3.new(1, 1, 1), 0.45),

		2.5

	)

	create("UIGradient", button, {

		Color = ColorSequence.new(

			Color3.new(1, 1, 1),

			Color3.fromRGB(195, 203, 225)

		),

		Rotation = 90,

	})

	local scale = create("UIScale", button, {

		Scale = 1,

	})

	button.MouseEnter:Connect(function()

		if UIS.TouchEnabled then
			return
		end

		tween(scale, 0.18, {Scale = 1.035})

	end)

	button.MouseLeave:Connect(function()

		tween(scale, 0.18, {Scale = 1})

	end)

	button.Activated:Connect(function()

		scale.Scale = 0.94

		tween(

			scale,

			0.3,

			{Scale = 1},

			Enum.EasingStyle.Back

		)

	end)

	return button

end

local playButton = makeButton(

	panel,

	"Play",

	"ИГРАТЬ",

	UDim2.fromOffset(0, 252),

	UDim2.fromOffset(395, 83),

	COLORS.Green

)

playButton.TextSize = 32

local tutorialButton = makeButton(

	panel,

	"Tutorial",

	"КАК ИГРАТЬ",

	UDim2.fromOffset(0, 350),

	UDim2.fromOffset(395, 68),

	COLORS.Blue

)

local settingsButton = makeButton(

	panel,

	"Settings",

	"НАСТРОЙКИ",

	UDim2.fromOffset(0, 433),

	UDim2.fromOffset(395, 68),

	COLORS.Purple

)

local versionText = text(

	panel,

	"CRAZY NEIGHBOR  •  EARLY ACCESS",

	UDim2.fromOffset(0, 515),

	UDim2.fromOffset(395, 31),

	13,

	Color3.fromRGB(162, 179, 208)

)

--==================================================
-- ВСПЛЫВАЮЩЕЕ ОКНО
--==================================================

local overlay = create("TextButton", screen, {

	Name = "ModalOverlay",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(4, 8, 17),

	BackgroundTransparency = 0.35,

	BorderSizePixel = 0,

	Text = "",

	Visible = false,

	AutoButtonColor = false,

	ZIndex = 5,

})

local modal = create("Frame", screen, {

	Name = "Modal",

	AnchorPoint = Vector2.new(0.5, 0.5),

	Position = UDim2.fromScale(0.5, 0.5),

	Size = UDim2.fromOffset(570, 480),

	BackgroundColor3 = COLORS.Background,

	BorderSizePixel = 0,

	Visible = false,

	Active = true,

	ZIndex = 6,

})

corner(modal, 22)

stroke(modal, Color3.fromRGB(97, 133, 205), 3)

local modalScale = create("UIScale", modal, {

	Scale = 1,

})

local modalTitle = text(

	modal,

	"КАК ИГРАТЬ",

	UDim2.fromOffset(24, 13),

	UDim2.fromOffset(460, 53),

	28,

	COLORS.White

)

modalTitle.TextXAlignment = Enum.TextXAlignment.Left

local closeButton = makeButton(

	modal,

	"Close",

	"X",

	UDim2.fromOffset(502, 14),

	UDim2.fromOffset(50, 50),

	COLORS.Red

)

local tutorial = create("Frame", modal, {

	Name = "Tutorial",

	Position = UDim2.fromOffset(20, 78),

	Size = UDim2.fromOffset(530, 380),

	BackgroundTransparency = 1,

})

local settings = create("Frame", modal, {

	Name = "Settings",

	Position = UDim2.fromOffset(20, 78),

	Size = UDim2.fromOffset(530, 380),

	BackgroundTransparency = 1,

	Visible = false,

})

--==================================================
-- ОБУЧЕНИЕ
--==================================================

local tutorialRows = {

	{

		"1",

		"ПРОНИКНИ НА УЧАСТОК",

		"Перейди дорогу и проберись во двор Бориса.",

		COLORS.Blue,

	},

	{

		"2",

		"УКРАДИ ПРЕДМЕТ",

		"Удерживай E возле добычи. Тяжёлые предметы замедляют.",

		COLORS.Yellow,

	},

	{

		"3",

		"НЕ ПОПАДИСЬ БОРИСУ",

		"C — тихая ходьба. E — спрятаться в укрытии.",

		COLORS.Red,

	},

	{

		"4",

		"ПРОДАЙ ДОБЫЧУ",

		"Вернись на свою зелёную площадку SELL.",

		COLORS.Green,

	},

	{

		"5",

		"УЛУЧШАЙ ПЕРСОНАЖА",

		"Покупай скорость, силу, рюкзак и отмычки.",

		COLORS.Purple,

	},

	{

		"6",

		"ИСПОЛЬЗУЙ ГАДЖЕТЫ",

		"1 — банан, 2 — будильник, 3 — энергетик, G — бросить.",

		Color3.fromRGB(255, 148, 53),

	},

}

for index, info in ipairs(tutorialRows) do

	local row = create("Frame", tutorial, {

		Position = UDim2.fromOffset(
			0,
			(index - 1) * 62
		),

		Size = UDim2.fromOffset(530, 56),

		BackgroundColor3 = COLORS.Panel,

		BorderSizePixel = 0,

	})

	corner(row, 12)

	local icon = create("Frame", row, {

		Position = UDim2.fromOffset(8, 8),

		Size = UDim2.fromOffset(40, 40),

		BackgroundColor3 = info[4],

		BorderSizePixel = 0,

	})

	corner(icon, 12)

	text(

		icon,

		info[1],

		UDim2.fromScale(0, 0),

		UDim2.fromScale(1, 1),

		21,

		COLORS.Background

	)

	local title = text(

		row,

		info[2],

		UDim2.fromOffset(60, 3),

		UDim2.fromOffset(458, 23),

		15,

		info[4]

	)

	title.TextXAlignment = Enum.TextXAlignment.Left

	local description = text(

		row,

		info[3],

		UDim2.fromOffset(60, 25),

		UDim2.fromOffset(459, 26),

		13,

		COLORS.Secondary

	)

	description.Font = Enum.Font.GothamBold

	description.TextXAlignment =
		Enum.TextXAlignment.Left

end

--==================================================
-- НАСТРОЙКИ
--==================================================

local function makeToggle(y, titleText, attribute)

	local row = create("Frame", settings, {

		Position = UDim2.fromOffset(0, y),

		Size = UDim2.fromOffset(530, 79),

		BackgroundColor3 = COLORS.Panel,

		BorderSizePixel = 0,

	})

	corner(row, 15)

	local title = text(

		row,

		titleText,

		UDim2.fromOffset(16, 0),

		UDim2.fromOffset(315, 79),

		19,

		COLORS.White

	)

	title.TextXAlignment = Enum.TextXAlignment.Left

	local button = makeButton(

		row,

		"Toggle",

		"ВКЛ",

		UDim2.fromOffset(378, 14),

		UDim2.fromOffset(135, 51),

		COLORS.Green

	)

	button.TextSize = 18

	local function refresh()

		local enabled = player:GetAttribute(
			attribute
		) ~= false

		button.Text = enabled and "ВКЛ" or "ВЫКЛ"

		button.BackgroundColor3 = enabled
			and COLORS.Green
			or COLORS.Red

	end

	button.Activated:Connect(function()

		local enabled = player:GetAttribute(
			attribute
		) ~= false

		player:SetAttribute(attribute, not enabled)

		refresh()

	end)

	refresh()

end

makeToggle(0, "Фоновая музыка", "MusicEnabled")

makeToggle(93, "Звуки интерфейса", "EffectsEnabled")

local function makeVolume(y, titleText, attribute, default)

	local row = create("Frame", settings, {

		Position = UDim2.fromOffset(0, y),

		Size = UDim2.fromOffset(530, 79),

		BackgroundColor3 = COLORS.Panel,

		BorderSizePixel = 0,

	})

	corner(row, 15)

	local title = text(

		row,

		titleText,

		UDim2.fromOffset(14, 0),

		UDim2.fromOffset(287, 79),

		17,

		COLORS.White

	)

	title.TextXAlignment = Enum.TextXAlignment.Left

	local minus = makeButton(

		row,

		"Minus",

		"−",

		UDim2.fromOffset(308, 15),

		UDim2.fromOffset(53, 49),

		COLORS.Blue

	)

	local plus = makeButton(

		row,

		"Plus",

		"+",

		UDim2.fromOffset(460, 15),

		UDim2.fromOffset(53, 49),

		COLORS.Blue

	)

	local valueLabel = text(

		row,

		"0%",

		UDim2.fromOffset(365, 15),

		UDim2.fromOffset(91, 49),

		19,

		COLORS.Yellow

	)

	local function change(delta)

		local value = player:GetAttribute(
			attribute
		)

		if typeof(value) ~= "number" then

			value = default

		end

		value = math.clamp(value + delta, 0, 1)

		player:SetAttribute(attribute, value)

		valueLabel.Text = tostring(
			math.round(value * 100)
		) .. "%"

	end

	minus.Activated:Connect(function()

		change(-0.1)

	end)

	plus.Activated:Connect(function()

		change(0.1)

	end)

	change(0)

end

makeVolume(186, "Громкость музыки", "MusicVolume", 0.4)

makeVolume(279, "Громкость звуков", "EffectsVolume", 0.65)

--==================================================
-- АДАПТАЦИЯ ЭКРАНА
--==================================================

local modalTargetScale = 1

local function updateLayout()

	local camera = workspace.CurrentCamera

	if not camera then
		return
	end

	local size = camera.ViewportSize

	menuScaleValue = math.clamp(

		math.min(

			(size.X - 30) / 570,

			(size.Y - 70) / 570,

			1

		),

		0.28,

		1

	)

	modalTargetScale = math.clamp(

		math.min(

			(size.X - 25) / 570,

			(size.Y - 60) / 480,

			1

		),

		0.28,

		1

	)

	panelScale.Scale = menuScaleValue

	modalScale.Scale = modalTargetScale

	if size.X < 650 and size.Y > size.X then

		panel.AnchorPoint = Vector2.new(0.5, 0.5)

		panel.Position = UDim2.fromScale(0.53, 0.5)

	else

		panel.AnchorPoint = Vector2.new(0, 0.5)

		panel.Position = UDim2.fromScale(0.075, 0.52)

	end

end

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

local currentCameraConnection =
	workspace:GetPropertyChangedSignal(
		"CurrentCamera"
	):Connect(bindCamera)

bindCamera()

--==================================================
-- ОТКРЫТИЕ ДОПОЛНИТЕЛЬНЫХ ОКОН
--==================================================

local function openModal(mode)

	if starting then
		return
	end

	overlay.Visible = true

	modal.Visible = true

	tutorial.Visible = mode == "Tutorial"

	settings.Visible = mode == "Settings"

	modalTitle.Text = mode == "Tutorial"
		and "КАК ИГРАТЬ"
		or "НАСТРОЙКИ"

	modalScale.Scale = modalTargetScale * 0.8

	tween(

		modalScale,

		0.3,

		{Scale = modalTargetScale},

		Enum.EasingStyle.Back

	)

end

local function closeModal()

	modal.Visible = false

	overlay.Visible = false

end

tutorialButton.Activated:Connect(function()

	openModal("Tutorial")

end)

settingsButton.Activated:Connect(function()

	openModal("Settings")

end)

closeButton.Activated:Connect(closeModal)

overlay.Activated:Connect(closeModal)

--==================================================
-- КИНЕМАТОГРАФИЧЕСКАЯ КАМЕРА
--==================================================

local originalFOV = workspace.CurrentCamera
	and workspace.CurrentCamera.FieldOfView
	or 70

-- Просим загрузить район дома при StreamingEnabled.

task.spawn(function()

	if workspace.StreamingEnabled then

		pcall(function()

			player:RequestStreamAroundAsync(

				Vector3.new(0, 12, -45),

				8

			)

		end)

	end

end)

RunService:BindToRenderStep(

	"CrazyMainMenuCamera",

	Enum.RenderPriority.Camera.Value + 10,

	function()

		if not menuOpen then
			return
		end

		local camera = workspace.CurrentCamera

		if not camera then
			return
		end

		camera.CameraType = Enum.CameraType.Scriptable

		camera.FieldOfView = 62

		local t = os.clock() - startedAt

		local position = Vector3.new(

			48 + math.sin(t * 0.11) * 18,

			22 + math.sin(t * 0.18) * 3,

			34 + math.cos(t * 0.11) * 8

		)

		local target = Vector3.new(

			-7 + math.sin(t * 0.09) * 6,

			10,

			-45

		)

		camera.CFrame = CFrame.lookAt(
			position,
			target
		)

		camera.Focus = CFrame.new(target)

		titleGroup.Rotation = -3
			+ math.sin(t * 1.1) * 1.1

	end

)

--==================================================
-- ПЕРЕХОД В ИГРУ
--==================================================

local fade = create("Frame", screen, {

	Name = "Fade",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(7, 10, 19),

	BackgroundTransparency = 1,

	BorderSizePixel = 0,

	Visible = false,

	ZIndex = 30,

})

local function startGame()

	if starting then
		return
	end

	if player:GetAttribute("DataLoaded") ~= true then

		playButton.Text = "ЗАГРУЗКА..."

		task.delay(1, function()

			if not starting then

				playButton.Text = "ИГРАТЬ"

			end

		end)

		return

	end

	local character = player.Character

	local humanoid = character
		and character:FindFirstChildOfClass("Humanoid")

	if not humanoid or humanoid.Health <= 0 then

		return

	end

	starting = true

	fade.Visible = true

	tween(

		fade,

		0.4,

		{BackgroundTransparency = 0}

	)

	task.wait(0.42)

	menuOpen = false

	player:SetAttribute("MainMenuOpen", false)

	player:SetAttribute("CrazyMenuCompleted", true)

	RunService:UnbindFromRenderStep(
		"CrazyMainMenuCamera"
	)

	CAS:UnbindAction("CrazyMainMenuBlock")

	guiConnection:Disconnect()

	currentCameraConnection:Disconnect()

	if cameraConnection then

		cameraConnection:Disconnect()

	end

	ProximityPromptService.Enabled = previousPromptsEnabled

	if controls then

		controls:Enable()

	end

	local camera = workspace.CurrentCamera

	if camera then

		camera.CameraType = Enum.CameraType.Custom

		camera.CameraSubject = humanoid

		camera.FieldOfView = originalFOV

	end

	for gui, enabled in pairs(hiddenInterfaces) do

		if gui.Parent then

			gui.Enabled = enabled

		end

	end

	table.clear(hiddenInterfaces)

	panel.Visible = false

	background.Visible = false

	closeModal()

	task.wait(0.15)

	tween(

		fade,

		0.55,

		{BackgroundTransparency = 1}

	)

	task.wait(0.6)

	screen:Destroy()

end

playButton.Activated:Connect(startGame)

--==================================================
-- АНИМАЦИЯ ПОЯВЛЕНИЯ
--==================================================

panelScale.Scale = menuScaleValue * 0.78

tween(

	panelScale,

	0.65,

	{Scale = menuScaleValue},

	Enum.EasingStyle.Back

)

print("[MainMenuController] Главное меню запущено")