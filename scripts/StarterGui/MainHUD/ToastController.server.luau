--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- TOAST CONTROLLER V1.0
-- Красивые игровые уведомления
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local ToastNotification = Remotes:WaitForChild(
	"ToastNotification"
)

--==================================================
-- НАСТРОЙКИ
--==================================================

local DISPLAY_TIME = 3.2

local MAX_NOTIFICATIONS = 3

local TOAST_HEIGHT = 82

local TOAST_GAP = 10

--==================================================
-- ЦВЕТОВЫЕ ТЕМЫ
--==================================================

local Themes = {

	Success = {

		Color = Color3.fromRGB(65, 240, 130),

		Background = Color3.fromRGB(20, 48, 37),

		Title = "УСПЕШНО!",

		Icon = "✓",

	},

	Error = {

		Color = Color3.fromRGB(255, 85, 90),

		Background = Color3.fromRGB(54, 25, 32),

		Title = "НЕ ПОЛУЧИЛОСЬ",

		Icon = "!",

	},

	Max = {

		Color = Color3.fromRGB(255, 207, 65),

		Background = Color3.fromRGB(53, 43, 22),

		Title = "МАКСИМАЛЬНЫЙ УРОВЕНЬ",

		Icon = "★",

	},

	Info = {

		Color = Color3.fromRGB(80, 185, 255),

		Background = Color3.fromRGB(22, 38, 57),

		Title = "ИНФОРМАЦИЯ",

		Icon = "i",

	},

	Warning = {

		Color = Color3.fromRGB(255, 155, 55),

		Background = Color3.fromRGB(57, 37, 22),

		Title = "ВНИМАНИЕ!",

		Icon = "!",

	},

}

--==================================================
-- СОЗДАНИЕ GUI
--==================================================

local oldGui = playerGui:FindFirstChild(
	"ToastNotifications"
)

if oldGui then

	oldGui:Destroy()

end

local screenGui = Instance.new("ScreenGui")

screenGui.Name = "ToastNotifications"

screenGui.ResetOnSpawn = false

screenGui.IgnoreGuiInset = false

screenGui.DisplayOrder = 60

screenGui.ZIndexBehavior =
	Enum.ZIndexBehavior.Sibling

screenGui.Parent = playerGui

local container = Instance.new("Frame")

container.Name = "NotificationContainer"

container.AnchorPoint = Vector2.new(0.5, 0)

container.Position = UDim2.new(0.5, 0, 0, 18)

container.Size = UDim2.new(0.9, 0, 0, 300)

container.BackgroundTransparency = 1

container.BorderSizePixel = 0

container.Parent = screenGui

local sizeConstraint = Instance.new("UISizeConstraint")

sizeConstraint.MaxSize = Vector2.new(440, 300)

sizeConstraint.MinSize = Vector2.new(0, 0)

sizeConstraint.Parent = container

--==================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
--==================================================

local activeToasts = {}

local function addCorner(object, radius)

	local corner = Instance.new("UICorner")

	corner.CornerRadius = UDim.new(0, radius)

	corner.Parent = object

	return corner

end

local function addStroke(object, color, thickness)

	local stroke = Instance.new("UIStroke")

	stroke.Color = color

	stroke.Thickness = thickness

	stroke.Transparency = 0.15

	stroke.ApplyStrokeMode =
		Enum.ApplyStrokeMode.Border

	stroke.Parent = object

	return stroke

end

local function tween(object, duration, properties, style)

	local animation = TweenService:Create(

		object,

		TweenInfo.new(

			duration,

			style or Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	)

	animation:Play()

	return animation

end

--==================================================
-- РАСПОЛОЖЕНИЕ УВЕДОМЛЕНИЙ
--==================================================

local function updatePositions()

	for index, record in ipairs(activeToasts) do

		if record.Frame.Parent then

			local y = (index - 1)
				* (TOAST_HEIGHT + TOAST_GAP)

			tween(

				record.Frame,

				0.3,

				{

					Position = UDim2.new(
						0.5, 0, 0, y
					)

				}

			)

		end

	end

end

--==================================================
-- УДАЛЕНИЕ УВЕДОМЛЕНИЯ
--==================================================

local function removeToast(record)

	if record.Removed then
		return
	end

	record.Removed = true

	local index = table.find(activeToasts, record)

	if index then

		table.remove(activeToasts, index)

	end

	local frame = record.Frame

	if frame and frame.Parent then

		tween(

			frame,

			0.25,

			{

				Position = UDim2.new(
					1.7,
					0,
					0,
					frame.Position.Y.Offset
				),

				GroupTransparency = 1,

			}

		)

		task.delay(0.3, function()

			if frame.Parent then

				frame:Destroy()

			end

		end)

	end

	updatePositions()

end

--==================================================
-- СОЗДАНИЕ УВЕДОМЛЕНИЯ
--==================================================

local function showToast(message, notificationType)

	if typeof(message) ~= "string" then
		return
	end

	local theme = Themes[notificationType]
		or Themes.Info

	if #activeToasts >= MAX_NOTIFICATIONS then

		local oldest = activeToasts[#activeToasts]

		if oldest then

			removeToast(oldest)

		end

	end

	-- Основная карточка

	local frame = Instance.new("CanvasGroup")

	frame.Name = "Toast"

	frame.AnchorPoint = Vector2.new(0.5, 0)

	frame.Position = UDim2.new(0.5, 0, 0, -110)

	frame.Size = UDim2.new(
		1, 0, 0, TOAST_HEIGHT
	)

	frame.BackgroundColor3 = theme.Background

	frame.BackgroundTransparency = 0.03

	frame.BorderSizePixel = 0

	frame.GroupTransparency = 1

	frame.Parent = container

	addCorner(frame, 14)

	addStroke(frame, theme.Color, 2)

	-- Цветная боковая панель

	local accent = Instance.new("Frame")

	accent.Name = "Accent"

	accent.Size = UDim2.new(0, 6, 1, -20)

	accent.Position = UDim2.new(0, 0, 0, 10)

	accent.BackgroundColor3 = theme.Color

	accent.BorderSizePixel = 0

	accent.Parent = frame

	addCorner(accent, 5)

	-- Круг иконки

	local iconBackground = Instance.new("Frame")

	iconBackground.Name = "IconBackground"

	iconBackground.AnchorPoint = Vector2.new(
		0, 0.5
	)

	iconBackground.Position = UDim2.new(
		0, 17, 0.5, -2
	)

	iconBackground.Size = UDim2.fromOffset(44, 44)

	iconBackground.BackgroundColor3 = theme.Color

	iconBackground.BorderSizePixel = 0

	iconBackground.Parent = frame

	addCorner(iconBackground, 30)

	-- Иконка

	local icon = Instance.new("TextLabel")

	icon.Name = "Icon"

	icon.Size = UDim2.fromScale(1, 1)

	icon.BackgroundTransparency = 1

	icon.Text = theme.Icon

	icon.TextColor3 = Color3.fromRGB(
		20, 25, 32
	)

	icon.Font = Enum.Font.GothamBlack

	icon.TextSize = 29

	icon.Parent = iconBackground

	-- Заголовок

	local title = Instance.new("TextLabel")

	title.Name = "Title"

	title.Position = UDim2.new(
		0, 74, 0, 10
	)

	title.Size = UDim2.new(
		1, -85, 0, 22
	)

	title.BackgroundTransparency = 1

	title.Text = theme.Title

	title.TextColor3 = theme.Color

	title.TextXAlignment =
		Enum.TextXAlignment.Left

	title.Font = Enum.Font.GothamBlack

	title.TextSize = 16

	title.TextScaled = true

	title.Parent = frame

	local titleConstraint = Instance.new(
		"UITextSizeConstraint"
	)

	titleConstraint.MinTextSize = 10

	titleConstraint.MaxTextSize = 16

	titleConstraint.Parent = title

	-- Основное сообщение

	local text = Instance.new("TextLabel")

	text.Name = "Message"

	text.Position = UDim2.new(
		0, 74, 0, 33
	)

	text.Size = UDim2.new(
		1, -88, 0, 38
	)

	text.BackgroundTransparency = 1

	text.Text = message

	text.TextColor3 = Color3.fromRGB(
		245, 245, 255
	)

	text.TextXAlignment =
		Enum.TextXAlignment.Left

	text.TextYAlignment =
		Enum.TextYAlignment.Center

	text.Font = Enum.Font.GothamBold

	text.TextWrapped = true

	text.TextScaled = true

	text.Parent = frame

	local textConstraint = Instance.new(
		"UITextSizeConstraint"
	)

	textConstraint.MinTextSize = 11

	textConstraint.MaxTextSize = 16

	textConstraint.Parent = text

	-- Полоска оставшегося времени

	local progressBackground = Instance.new("Frame")

	progressBackground.Name = "ProgressBackground"

	progressBackground.AnchorPoint = Vector2.new(
		0, 1
	)

	progressBackground.Position = UDim2.new(
		0, 14, 1, -5
	)

	progressBackground.Size = UDim2.new(
		1, -28, 0, 3
	)

	progressBackground.BackgroundColor3 =
		Color3.fromRGB(255, 255, 255)

	progressBackground.BackgroundTransparency = 0.87

	progressBackground.BorderSizePixel = 0

	progressBackground.Parent = frame

	addCorner(progressBackground, 4)

	local progress = Instance.new("Frame")

	progress.Name = "Progress"

	progress.Size = UDim2.fromScale(1, 1)

	progress.BackgroundColor3 = theme.Color

	progress.BorderSizePixel = 0

	progress.Parent = progressBackground

	addCorner(progress, 4)

	-- Запись уведомления

	local record = {

		Frame = frame,

		Removed = false,

	}

	table.insert(activeToasts, 1, record)

	-- Плавное появление

	tween(

		frame,

		0.25,

		{

			GroupTransparency = 0,

		}

	)

	updatePositions()

	-- Анимация иконки

	iconBackground.Size = UDim2.fromOffset(15, 15)

	tween(

		iconBackground,

		0.4,

		{

			Size = UDim2.fromOffset(44, 44)

		},

		Enum.EasingStyle.Back

	)

	-- Таймер

	local progressTween = TweenService:Create(

		progress,

		TweenInfo.new(

			DISPLAY_TIME,

			Enum.EasingStyle.Linear,

			Enum.EasingDirection.Out

		),

		{

			Size = UDim2.fromScale(0, 1)

		}

	)

	progressTween:Play()

	task.delay(DISPLAY_TIME, function()

		removeToast(record)

	end)

end

--==================================================
-- ПОЛУЧЕНИЕ УВЕДОМЛЕНИЙ ОТ СЕРВЕРА
--==================================================

ToastNotification.OnClientEvent:Connect(function(

	message,

	notificationType

)

	showToast(message, notificationType)

end)

print("[ToastController] Уведомления готовы")