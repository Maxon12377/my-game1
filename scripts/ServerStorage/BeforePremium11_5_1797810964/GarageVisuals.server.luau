--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- GARAGE VISUALS V1.0
-- Оформление личных гаражей
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local Map = workspace:WaitForChild("Map")
local Bases = Map:WaitForChild("PlayerBases")

--==================================================
-- НАСТРОЙКИ
--==================================================

local SHOW_ONLY_MY_UPGRADES = true

local BUTTON_WIDTH = 5.9
local BUTTON_HEIGHT = 3.8

local BUTTON_VIEW_DISTANCE = 38

local COLORS = {

	Speed = Color3.fromRGB(60, 210, 255),

	Strength = Color3.fromRGB(255, 132, 56),

	Capacity = Color3.fromRGB(210, 85, 255),

	Lockpick = Color3.fromRGB(255, 213, 55),

}

local NAMES = {

	Speed = "SPEED",

	Strength = "STRENGTH",

	Capacity = "BACKPACK",

	Lockpick = "LOCKPICK",

}

local BACKGROUND = Color3.fromRGB(20, 25, 41)

local WHITE = Color3.fromRGB(255, 255, 255)

local GREEN = Color3.fromRGB(78, 255, 139)

local RED = Color3.fromRGB(255, 110, 110)

local GOLD = Color3.fromRGB(255, 220, 70)

local records = {}

local moneyValue = nil

--==================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
--==================================================

local function create(className, parent, properties)

	local object = Instance.new(className)

	for property, value in pairs(properties or {}) do
		object[property] = value
	end

	object.Parent = parent

	return object

end

local function formatMoney(amount)

	local text = tostring(math.floor(amount))

	while true do

		local result, count = string.gsub(
			text,
			"^(-?%d+)(%d%d%d)",
			"%1,%2"
		)

		text = result

		if count == 0 then
			break
		end

	end

	return "$" .. text

end

local function addCorner(parent, radius)

	return create("UICorner", parent, {

		CornerRadius = UDim.new(radius, 0),

	})

end

local function addStroke(parent, color, thickness)

	return create("UIStroke", parent, {

		Color = color,

		Thickness = thickness,

		Transparency = 0.08,

		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,

	})

end

--==================================================
-- СКРЫТИЕ СТАРЫХ НАДПИСЕЙ
--==================================================

local function hideOriginal(gui)

	if not gui:IsA("BillboardGui") then
		return
	end

	if gui.Name == "GarageVisualCard" then
		return
	end

	if gui.Name == "GarageZoneCard" then
		return
	end

	gui.Enabled = false

	gui:GetPropertyChangedSignal("Enabled"):Connect(function()

		if gui.Enabled then
			gui.Enabled = false
		end

	end)

end

local function hideOriginals(part)

	for _, child in ipairs(part:GetDescendants()) do

		if child:IsA("BillboardGui") then
			hideOriginal(child)
		end

	end

	part.DescendantAdded:Connect(function(child)

		if child:IsA("BillboardGui") then
			hideOriginal(child)
		end

	end)

end

--==================================================
-- СОЗДАНИЕ ТЕКСТА
--==================================================

local function makeText(
	parent,
	name,
	content,
	position,
	size,
	color
)

	local label = create("TextLabel", parent, {

		Name = name,

		BackgroundTransparency = 1,

		Position = position,

		Size = size,

		Text = content,

		TextColor3 = color,

		TextScaled = true,

		TextWrapped = false,

		Font = Enum.Font.GothamBlack,

		TextStrokeTransparency = 0.55,

		TextStrokeColor3 = Color3.fromRGB(0, 0, 0),

	})

	return label

end

--==================================================
-- ОБНОВЛЕНИЕ КАРТОЧЕК
--==================================================

local function refreshCard(record)

	local button = record.Button
	local base = record.Base

	if not button.Parent or not base.Parent then

		record.Gui.Enabled = false
		return

	end

	local ownerId = base:GetAttribute("OwnerUserId")

	if typeof(ownerId) ~= "number" then

		record.Gui.Enabled = false
		return

	end

	if SHOW_ONLY_MY_UPGRADES and ownerId ~= player.UserId then

		record.Gui.Enabled = false
		return

	end

	local level = button:GetAttribute("CurrentLevel")

	local maxLevel = button:GetAttribute("MaxLevel")

	local price = button:GetAttribute("NextPrice")

	local isMax = button:GetAttribute("IsMaxLevel")

	if typeof(level) ~= "number"
		or typeof(maxLevel) ~= "number"
		or maxLevel <= 0 then

		record.Gui.Enabled = false
		return

	end

	record.Gui.Enabled = true

	record.Level.Text = string.format(
		"LV. %d/%d",
		level,
		maxLevel
	)

	local ratio = math.clamp(
		level / maxLevel,
		0,
		1
	)

	record.Progress.Size = UDim2.fromScale(ratio, 1)

	if isMax or level >= maxLevel then

		record.Price.Text = "MAX!"

		record.Price.TextColor3 = GOLD

		record.Stroke.Color = GOLD

		record.Title.TextColor3 = GOLD

		record.Progress.BackgroundColor3 = GOLD

	else

		record.Stroke.Color = record.Color

		record.Title.TextColor3 = record.Color

		record.Progress.BackgroundColor3 = record.Color

		if typeof(price) == "number" and price > 0 then

			record.Price.Text = formatMoney(price)

			local balance = moneyValue and moneyValue.Value or 0

			if balance >= price then

				record.Price.TextColor3 = GREEN

			else

				record.Price.TextColor3 = RED

			end

		else

			record.Price.Text = "..."

			record.Price.TextColor3 = WHITE

		end

	end

	if record.LastLevel ~= nil
		and level > record.LastLevel
		and record.LastOwner == ownerId then

		record.Scale.Scale = 1.18

		TweenService:Create(

			record.Scale,

			TweenInfo.new(
				0.4,
				Enum.EasingStyle.Back,
				Enum.EasingDirection.Out
			),

			{Scale = 1}

		):Play()

	end

	record.LastLevel = level

	record.LastOwner = ownerId

end

local function refreshAll()

	for _, record in pairs(records) do

		refreshCard(record)

	end

end

--==================================================
-- СОЗДАНИЕ КАРТОЧКИ УЛУЧШЕНИЯ
--==================================================

local function setupButton(base, button)

	if not button:IsA("BasePart") then
		return
	end

	if records[button] then
		return
	end

	local upgradeId = button:GetAttribute("UpgradeId")
		or button.Name

	local color = COLORS[upgradeId]

	if not color then
		return
	end

	hideOriginals(button)

	local old = button:FindFirstChild("GarageVisualCard")

	if old then
		old:Destroy()
	end

	local gui = create("BillboardGui", button, {

		Name = "GarageVisualCard",

		Adornee = button,

		Size = UDim2.new(
			BUTTON_WIDTH,
			0,
			BUTTON_HEIGHT,
			0
		),

		StudsOffsetWorldSpace = Vector3.new(
			0, 3.25, 0
		),

		AlwaysOnTop = false,

		LightInfluence = 0,

		MaxDistance = BUTTON_VIEW_DISTANCE,

		Enabled = false,

	})

	local frame = create("Frame", gui, {

		Name = "Card",

		AnchorPoint = Vector2.new(0.5, 0.5),

		Position = UDim2.fromScale(0.5, 0.5),

		Size = UDim2.fromScale(0.92, 0.91),

		BackgroundColor3 = BACKGROUND,

		BackgroundTransparency = 0.08,

		BorderSizePixel = 0,

	})

	addCorner(frame, 0.16)

	local border = addStroke(frame, color, 1.7)

	local scale = create("UIScale", frame, {

		Scale = 1,

	})

	local title = makeText(

		frame,

		"UpgradeName",

		NAMES[upgradeId],

		UDim2.fromScale(0.045, 0.045),

		UDim2.fromScale(0.91, 0.255),

		color

	)

	local level = makeText(

		frame,

		"Level",

		"LV. 0/10",

		UDim2.fromScale(0.06, 0.335),

		UDim2.fromScale(0.88, 0.19),

		WHITE

	)

	local progressBackground = create("Frame", frame, {

		Name = "ProgressBackground",

		Position = UDim2.fromScale(0.095, 0.57),

		Size = UDim2.fromScale(0.81, 0.065),

		BackgroundColor3 = Color3.fromRGB(61, 70, 94),

		BorderSizePixel = 0,

	})

	addCorner(progressBackground, 0.5)

	local progress = create("Frame", progressBackground, {

		Name = "Progress",

		Size = UDim2.fromScale(0, 1),

		BackgroundColor3 = color,

		BorderSizePixel = 0,

	})

	addCorner(progress, 0.5)

	local price = makeText(

		frame,

		"Price",

		"$0",

		UDim2.fromScale(0.05, 0.68),

		UDim2.fromScale(0.9, 0.265),

		GREEN

	)

	local record = {

		Button = button,

		Base = base,

		Gui = gui,

		Frame = frame,

		Title = title,

		Level = level,

		Price = price,

		Progress = progress,

		Stroke = border,

		Scale = scale,

		Color = color,

		LastLevel = nil,

		LastOwner = nil,

	}

	records[button] = record

	local attributes = {

		"CurrentLevel",

		"MaxLevel",

		"NextPrice",

		"IsMaxLevel",

	}

	for _, attribute in ipairs(attributes) do

		button:GetAttributeChangedSignal(
			attribute
		):Connect(function()

			task.defer(refreshCard, record)

		end)

	end

	base:GetAttributeChangedSignal(
		"OwnerUserId"
	):Connect(function()

		task.defer(refreshCard, record)

	end)

	button.Destroying:Connect(function()

		records[button] = nil

	end)

	refreshCard(record)

end

--==================================================
-- ОФОРМЛЕНИЕ SELL И SHOP
--==================================================

local function setupZone(
	base,
	part,
	title,
	subtitle,
	color
)

	if not part or not part:IsA("BasePart") then
		return
	end

	if part:FindFirstChild("GarageZoneCard") then
		return
	end

	hideOriginals(part)

	local gui = create("BillboardGui", part, {

		Name = "GarageZoneCard",

		Adornee = part,

		Size = UDim2.new(5.5, 0, 2.25, 0),

		StudsOffsetWorldSpace = Vector3.new(
			0, 2.7, 0
		),

		AlwaysOnTop = false,

		LightInfluence = 0,

		MaxDistance = 38,

		Enabled = false,

	})

	local frame = create("Frame", gui, {

		AnchorPoint = Vector2.new(0.5, 0.5),

		Position = UDim2.fromScale(0.5, 0.5),

		Size = UDim2.fromScale(0.93, 0.9),

		BackgroundColor3 = BACKGROUND,

		BackgroundTransparency = 0.12,

		BorderSizePixel = 0,

	})

	addCorner(frame, 0.22)

	addStroke(frame, color, 1.8)

	makeText(

		frame,

		"Title",

		title,

		UDim2.fromScale(0.05, 0.08),

		UDim2.fromScale(0.9, 0.49),

		color

	)

	makeText(

		frame,

		"Subtitle",

		subtitle,

		UDim2.fromScale(0.04, 0.625),

		UDim2.fromScale(0.92, 0.25),

		WHITE

	)

	local function refreshZone()

		gui.Enabled = (
			base:GetAttribute("OwnerUserId") == player.UserId
		)

	end

	base:GetAttributeChangedSignal(
		"OwnerUserId"
	):Connect(refreshZone)

	refreshZone()

end

--==================================================
-- РЕГИСТРАЦИЯ ГАРАЖЕЙ
--==================================================

local registeredBases = {}

local function setupBase(base)

	if not base:IsA("Model") then
		return
	end

	if registeredBases[base] then
		return
	end

	registeredBases[base] = true

	local function handleBaseChild(child)

		if child.Name == "UpgradeButtons" then

			for _, button in ipairs(child:GetChildren()) do

				setupButton(base, button)

			end

			child.ChildAdded:Connect(function(button)

				setupButton(base, button)

			end)

		elseif child.Name == "SellZone" then

			setupZone(

				base,

				child,

				"SELL",

				"ПРОДАТЬ ДОБЫЧУ",

				Color3.fromRGB(54, 255, 145)

			)

		elseif child.Name == "GadgetShop" then

			setupZone(

				base,

				child,

				"SHOP",

				"МАГАЗИН",

				Color3.fromRGB(255, 103, 216)

			)

		end

	end

	for _, child in ipairs(base:GetChildren()) do

		handleBaseChild(child)

	end

	base.ChildAdded:Connect(handleBaseChild)

	base.Destroying:Connect(function()

		registeredBases[base] = nil

	end)

end

--==================================================
-- ЗАПУСК
--==================================================

for _, base in ipairs(Bases:GetChildren()) do

	setupBase(base)

end

Bases.ChildAdded:Connect(setupBase)

--==================================================
-- ОБНОВЛЕНИЕ ЦВЕТА ЦЕН ПРИ ИЗМЕНЕНИИ БАЛАНСА
--==================================================

task.spawn(function()

	local leaderstats = player:WaitForChild(
		"leaderstats"
	)

	moneyValue = leaderstats:WaitForChild("Money")

	moneyValue.Changed:Connect(refreshAll)

	refreshAll()

end)

player:GetAttributeChangedSignal(
	"DataLoaded"
):Connect(refreshAll)

player:GetAttributeChangedSignal(
	"BaseName"
):Connect(refreshAll)

refreshAll()

print("====================================")

print("[GarageVisuals] Оформление гаражей готово")

print("[GarageVisuals] Карточки улучшений готовы")

print("[GarageVisuals] SELL и SHOP обновлены")

print("====================================")