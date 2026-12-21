--==================================================
-- CRAZY NEIGHBOR
-- PREMIUM 3D PREVIEWS V1
--==================================================

local Players = game:GetService("Players")

local RS = game:GetService("ReplicatedStorage")

local RunService = game:GetService("RunService")

local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local models = RS:WaitForChild("PremiumModels")

local records = {}

--==================================================
-- НАСТРОЙКИ ПРЕДМЕТОВ
--==================================================

local settings = {

	VIP = {

		Speed = 0.52,

		Angle = 0.42,

		Spin = true,

	},

	ExtraMoney = {

		Speed = 0.43,

		Angle = 0.48,

		Spin = true,

	},

	BigBackpack = {

		Speed = 0.65,

		Angle = 0.24,

		Spin = false,

	},

	RainbowTrail = {

		Speed = 0.75,

		Angle = 0.22,

		Spin = true,

	},

	CustomGarage = {

		Speed = 0.54,

		Angle = 0.36,

		Spin = false,

	},

	SmallCash = {

		Speed = 0.45,

		Angle = 0.52,

		Spin = true,

	},

	MediumCash = {

		Speed = 0.42,

		Angle = 0.45,

		Spin = true,

	},

	BigCash = {

		Speed = 0.54,

		Angle = 0.43,

		Spin = false,

	},

	TrollPack = {

		Speed = 0.59,

		Angle = 0.32,

		Spin = false,

	},

}

--==================================================
-- ПОИСК ГРАФИЧЕСКОЙ ОБЛАСТИ
--==================================================

local function findPreviewArea(card)

	local icon = card:FindFirstChild(
		"ProductIcon",
		true
	)

	if not icon then
		return nil
	end

	return icon.Parent, icon

end

--==================================================
-- СОЗДАНИЕ VIEWPORTFRAME
--==================================================

local function setupCard(card)

	if records[card] then
		return
	end

	local key = card.Name:match("^Card_(.+)$")

	if not key then
		return
	end

	local template = models:FindFirstChild(key)

	local config = settings[key]

	if not template or not config then
		return
	end

	local area, icon = findPreviewArea(card)

	if not area then
		return
	end

	local old = area:FindFirstChild(
		"Premium3DPreview"
	)

	if old then
		old:Destroy()
	end

	local viewport = Instance.new("ViewportFrame")

	viewport.Name = "Premium3DPreview"

	viewport.AnchorPoint = Vector2.new(0.5, 0.5)

	viewport.Position = UDim2.fromScale(0.5, 0.52)

	viewport.Size = UDim2.fromScale(0.92, 0.98)

	viewport.BackgroundTransparency = 1

	viewport.BorderSizePixel = 0

	viewport.Ambient = Color3.fromRGB(
		181,
		184,
		199
	)

	viewport.LightColor = Color3.fromRGB(
		255,
		245,
		218
	)

	viewport.LightDirection = Vector3.new(
		-1,
		-1,
		-1
	)

	viewport.Active = false

	viewport.Parent = area

	local world = Instance.new("WorldModel")

	world.Name = "ModelWorld"

	world.Parent = viewport

	local clone = template:Clone()

	clone.Parent = world

	local camera = Instance.new("Camera")

	camera.Name = "PreviewCamera"

	camera.FieldOfView = 33

	camera.Parent = viewport

	viewport.CurrentCamera = camera

	-- Центрирование модели

	local box, size = clone:GetBoundingBox()

	local originalPivot = clone:GetPivot()

	local relative = box:ToObjectSpace(
		originalPivot
	)

	clone:PivotTo(relative)

	local radius = size.Magnitude * 0.5

	local distance = radius
		/ math.sin(math.rad(camera.FieldOfView * 0.5))
		* 1.07

	camera.CFrame = CFrame.lookAt(

		Vector3.new(

			0,

			math.sin(config.Angle) * distance,

			-math.cos(config.Angle) * distance

		),

		Vector3.zero

	)

	-- Скрываем стандартную серую иконку Roblox

	icon.ImageTransparency = 1

	local iconConnection =
		icon:GetPropertyChangedSignal(
			"ImageTransparency"
		):Connect(function()

		if icon.ImageTransparency ~= 1 then

			icon.ImageTransparency = 1

		end

	end)

	-- Скрываем только стандартный большой текст.
	-- Цены, названия и кнопки не трогаем.

	for _, child in ipairs(area:GetChildren()) do

		if child:IsA("TextLabel")
			and child.TextSize >= 30 then

			child.TextTransparency = 1

			child.TextStrokeTransparency = 1

		elseif child:IsA("Frame") then

			for _, label in ipairs(
				child:GetChildren()
				) do

				if label:IsA("TextLabel") then

					child.ZIndex = viewport.ZIndex + 2

					label.ZIndex = child.ZIndex + 1

				end

			end

		end

	end

	local record = {

		Card = card,

		Area = area,

		Viewport = viewport,

		Camera = camera,

		Model = clone,

		Relative = relative,

		Config = config,

		Distance = distance,

		Radius = radius,

		Hover = false,

		Zoom = 1,

		Phase = math.random() * 6,

	}

	records[card] = record

	card.MouseEnter:Connect(function()

		if not UIS.TouchEnabled then

			record.Hover = true

		end

	end)

	card.MouseLeave:Connect(function()

		record.Hover = false

	end)

	card.Destroying:Connect(function()

		iconConnection:Disconnect()

		records[card] = nil

	end)

end

--==================================================
-- ПРОВЕРКА ВИДИМОСТИ КАРТОЧКИ
--==================================================

local function isVisible(record)

	local card = record.Card

	if not card.Parent or not card.Visible then
		return false
	end

	local scroll = card:FindFirstAncestorWhichIsA(
		"ScrollingFrame"
	)

	if not scroll then
		return true
	end

	local top = card.AbsolutePosition.Y

	local bottom = top + card.AbsoluteSize.Y

	local scrollTop = scroll.AbsolutePosition.Y

	local scrollBottom =
		scrollTop + scroll.AbsoluteSize.Y

	return bottom > scrollTop
		and top < scrollBottom

end

--==================================================
-- АНИМАЦИЯ
--==================================================

local accumulated = 0

local activeScreen = nil

local activeWindow = nil

RunService.Heartbeat:Connect(function(dt)

	if not activeScreen or not activeScreen.Enabled then
		return
	end

	if not activeWindow or not activeWindow.Visible then
		return
	end

	if not player:GetAttribute("PremiumShopOpen") then
		return
	end

	accumulated += dt

	local interval = UIS.TouchEnabled
		and 1 / 20
		or 1 / 30

	if accumulated < interval then
		return
	end

	local step = math.min(accumulated, 0.1)

	accumulated = 0

	local now = os.clock()

	for _, record in pairs(records) do

		if not isVisible(record) then
			continue
		end

		local config = record.Config

		local t = now + record.Phase

		local rotation

		if config.Spin then

			rotation = t * config.Speed

		else

			rotation = math.sin(
				t * config.Speed
			) * 0.62

		end

		local bob = math.sin(t * 1.8)
			* record.Radius
			* 0.045

		local desiredZoom = record.Hover
			and 1.12
			or 1

		record.Zoom += (

			desiredZoom - record.Zoom

		) * math.min(1, step * 9)

		local distance = record.Distance
			/ record.Zoom

		record.Camera.CFrame = CFrame.lookAt(

			Vector3.new(

				0,

				math.sin(config.Angle) * distance,

				-math.cos(config.Angle) * distance

			),

			Vector3.zero

		)

		record.Model:PivotTo(

			CFrame.new(0, bob, 0)

				* CFrame.Angles(0, rotation, 0)

				* record.Relative

		)

	end

end)

--==================================================
-- РЕГИСТРАЦИЯ МАГАЗИНА
--==================================================

local function setupShop(screen)

	if activeScreen == screen then
		return
	end

	local window = screen:WaitForChild(
		"PremiumWindow",
		15
	)

	if not window then

		warn(
			"[Premium3D] Не найден PremiumWindow"
		)

		return

	end

	local scroll = window:WaitForChild(
		"Products",
		15
	)

	if not scroll then

		warn(
			"[Premium3D] Не найден Products"
		)

		return

	end

	activeScreen = screen

	activeWindow = window

	local function checkCard(card)

		if not card:IsA("Frame") then
			return
		end

		if not card.Name:match("^Card_") then
			return
		end

		task.defer(function()

			if not card.Parent then
				return
			end

			local success, err = pcall(

				setupCard,

				card

			)

			if not success then

				warn(

					"[Premium3D] Ошибка модели:",

					card.Name,

					err

				)

			end

		end)

	end

	scroll.ChildAdded:Connect(checkCard)

	for _, child in ipairs(scroll:GetChildren()) do

		checkCard(child)

	end

	screen.Destroying:Connect(function()

		if activeScreen == screen then

			activeScreen = nil

			activeWindow = nil

		end

	end)

	print("[Premium3D] Магазин подключён")

end

playerGui.ChildAdded:Connect(function(child)

	if child.Name == "PremiumShopInterface" then

		task.spawn(setupShop, child)

	end

end)

local existing = playerGui:FindFirstChild(
	"PremiumShopInterface"
)

if existing then

	task.spawn(setupShop, existing)

end

print("✅ PremiumPreviewController запущен")