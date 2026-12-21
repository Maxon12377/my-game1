--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- GARAGE VISUALS V3
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local Bases = workspace:WaitForChild("Map")
	:WaitForChild("PlayerBases")

local records = {}
local registeredBases = {}

local money = nil

local COLORS = {

	Speed = Color3.fromRGB(66, 194, 255),

	Strength = Color3.fromRGB(255, 138, 70),

	Capacity = Color3.fromRGB(188, 104, 255),

	Lockpick = Color3.fromRGB(255, 210, 67),

	SellZone = Color3.fromRGB(57, 226, 130),

	GadgetShop = Color3.fromRGB(255, 102, 200),

}

local NAMES = {

	Speed = "СКОРОСТЬ",

	Strength = "СИЛА",

	Capacity = "РЮКЗАК",

	Lockpick = "ОТМЫЧКА",

}

local WHITE = Color3.fromRGB(255, 255, 255)
local GREEN = Color3.fromRGB(67, 239, 146)
local RED = Color3.fromRGB(255, 101, 115)
local GOLD = Color3.fromRGB(255, 214, 68)

local DARK = Color3.fromRGB(24, 32, 48)
local PANEL = Color3.fromRGB(15, 21, 37)

--==================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
--==================================================

local function new(className, parent, properties)

	local object = Instance.new(className)

	for key, value in pairs(properties or {}) do

		object[key] = value

	end

	object.Parent = parent

	return object

end

local function corner(parent, radius)

	return new("UICorner", parent, {

		CornerRadius = UDim.new(radius, 0),

	})

end

local function stroke(parent, color, thickness)

	return new("UIStroke", parent, {

		Color = color,

		Thickness = thickness,

		Transparency = 0.08,

		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,

	})

end

local function text(parent, name, content, x, y, w, h, color)

	return new("TextLabel", parent, {

		Name = name,

		Position = UDim2.fromScale(x, y),

		Size = UDim2.fromScale(w, h),

		BackgroundTransparency = 1,

		Text = content,

		Font = Enum.Font.GothamBlack,

		TextScaled = true,

		TextWrapped = false,

		TextColor3 = color,

		TextStrokeTransparency = 0.65,

	})

end

local function formatMoney(amount)

	local result = tostring(math.floor(amount))

	while true do

		local updated, count = result:gsub(

			"^(%d+)(%d%d%d)",

			"%1,%2"

		)

		result = updated

		if count == 0 then
			break
		end

	end

	return "$" .. result

end

--==================================================
-- ДЕКОРАТИВНЫЙ ЦИЛИНДР
--==================================================

local function cylinder(
	parent,
	name,
	position,
	diameter,
	height,
	color,
	material
)

	local item = Instance.new("Part")

	item.Name = name

	item.Shape = Enum.PartType.Cylinder

	item.Size = Vector3.new(

		height,

		diameter,

		diameter

	)

	item.CFrame = CFrame.new(position)
		* CFrame.Angles(0, 0, math.rad(90))

	item.Anchored = true

	item.CanCollide = false

	item.CanTouch = false

	item.CanQuery = false

	item.CastShadow = false

	item.Material = material

	item.Color = color

	item.TopSurface = Enum.SurfaceType.Smooth

	item.BottomSurface = Enum.SurfaceType.Smooth

	item.Parent = parent

	return item

end

--==================================================
-- ПЛОЩАДКИ С ЦВЕТНЫМ ОБОДКОМ
--==================================================

local function buildPad(record)

	local pad = record.Part

	local old = pad:FindFirstChild(
		"GaragePadVisualV3"
	)

	if old then
		old:Destroy()
	end

	-- Скрываем только графику старой площадки.
	-- Её серверный хитбокс остаётся на месте.

	pad.LocalTransparencyModifier = 1

	local folder = new("Folder", pad, {

		Name = "GaragePadVisualV3",

	})

	local diameter = math.max(
		pad.Size.Y,
		pad.Size.Z
	)

	if pad.Shape ~= Enum.PartType.Cylinder then

		diameter = math.max(
			pad.Size.X,
			pad.Size.Z
		)

	end

	local top = pad.Position.Y
		+ pad.Size.X / 2

	local center = Vector3.new(

		pad.Position.X,

		top,

		pad.Position.Z

	)

	local base = cylinder(

		folder,

		"Base",

		center - Vector3.new(0, 0.16, 0),

		diameter + 0.18,

		0.28,

		Color3.fromRGB(38, 45, 61),

		Enum.Material.Metal

	)

	local ring = cylinder(

		folder,

		"GlowRing",

		center,

		diameter,

		0.095,

		record.Color,

		Enum.Material.Neon

	)

	local inner = cylinder(

		folder,

		"DarkCenter",

		center + Vector3.new(0, 0.055, 0),

		diameter - 0.48,

		0.105,

		DARK,

		Enum.Material.SmoothPlastic

	)

	local detail = cylinder(

		folder,

		"InnerAccent",

		center + Vector3.new(0, 0.115, 0),

		diameter - 0.94,

		0.035,

		record.Color:Lerp(DARK, 0.76),

		Enum.Material.SmoothPlastic

	)

	local middle = cylinder(

		folder,

		"Center",

		center + Vector3.new(0, 0.14, 0),

		diameter - 1.13,

		0.035,

		DARK,

		Enum.Material.SmoothPlastic

	)

	record.Ring = ring

	record.Detail = detail

	record.Decorations = folder

	-- Убираем пересвет от старых источников света.

	local function reduceLight(object)

		if object:IsA("Light")
			and object.Name ~= "UpgradeFlash" then

			object.Enabled = false

		end

	end

	for _, object in ipairs(pad:GetDescendants()) do

		reduceLight(object)

	end

	pad.DescendantAdded:Connect(reduceLight)

end

--==================================================
-- СКРЫТИЕ СТАРЫХ НАДПИСЕЙ
--==================================================

local function suppressOldGui(object)

	if not object:IsA("BillboardGui") then
		return
	end

	if object.Name == "GarageCardV3" then
		return
	end

	object.Enabled = false

	object:GetPropertyChangedSignal(
		"Enabled"
	):Connect(function()

		if object.Enabled then

			object.Enabled = false

		end

	end)

end

--==================================================
-- КАРТОЧКА
--==================================================

local function createCard(record)

	local pad = record.Part

	local zone = record.IsZone

	local gui = new("BillboardGui", pad, {

		Name = "GarageCardV3",

		Adornee = pad,

		Size = zone
			and UDim2.new(5.8, 0, 2.6, 0)
			or UDim2.new(5.9, 0, 3.65, 0),

		StudsOffsetWorldSpace = Vector3.new(

			0,

			zone and 4.65 or 4.9,

			0

		),

		AlwaysOnTop = true,

		LightInfluence = 0,

		MaxDistance = zone and 39 or 35,

		Enabled = false,

	})

	local frame = new("Frame", gui, {

		Name = "Card",

		AnchorPoint = Vector2.new(0.5, 0.5),

		Position = UDim2.fromScale(0.5, 0.5),

		Size = UDim2.fromScale(0.88, 0.87),

		BackgroundColor3 = PANEL,

		BackgroundTransparency = 0.035,

		BorderSizePixel = 0,

	})

	corner(frame, 0.13)

	local border = stroke(frame, record.Color, 1.8)

	local scale = new("UIScale", frame, {

		Scale = 1,

	})

	local topLine = new("Frame", frame, {

		Position = UDim2.fromScale(0.17, 0.015),

		Size = UDim2.fromScale(0.66, 0.025),

		BackgroundColor3 = record.Color,

		BorderSizePixel = 0,

	})

	corner(topLine, 0.5)

	record.Gui = gui

	record.Frame = frame

	record.Stroke = border

	record.Scale = scale

	record.TopLine = topLine

	if zone then

		local sell = record.Id == "SellZone"

		record.Title = text(

			frame,

			"Title",

			sell and "SELL" or "SHOP",

			0.05, 0.09, 0.9, 0.45,

			record.Color

		)

		record.Subtitle = text(

			frame,

			"Subtitle",

			sell
				and "ПРОДАТЬ ДОБЫЧУ"
				or "МАГАЗИН ГАДЖЕТОВ",

			0.055, 0.59, 0.89, 0.27,

			WHITE

		)

		return

	end

	record.Title = text(

		frame,

		"Title",

		NAMES[record.Id],

		0.055, 0.07, 0.89, 0.22,

		record.Color

	)

	record.Level = text(

		frame,

		"Level",

		"УР. 0 / 10",

		0.07, 0.32, 0.86, 0.17,

		WHITE

	)

	local bar = new("Frame", frame, {

		Position = UDim2.fromScale(0.1, 0.55),

		Size = UDim2.fromScale(0.8, 0.065),

		BackgroundColor3 = Color3.fromRGB(
			55,
			65,
			88
		),

		BorderSizePixel = 0,

	})

	corner(bar, 0.5)

	record.Progress = new("Frame", bar, {

		Size = UDim2.fromScale(0, 1),

		BackgroundColor3 = record.Color,

		BorderSizePixel = 0,

	})

	corner(record.Progress, 0.5)

	record.Price = text(

		frame,

		"Price",

		"...",

		0.05, 0.67, 0.9, 0.25,

		GREEN

	)

end

--==================================================
-- ОБНОВЛЕНИЕ КАРТОЧКИ
--==================================================

local function refresh(record)

	local pad = record.Part

	local base = record.Base

	if not pad.Parent or not base.Parent then
		return
	end

	local owned =
		base:GetAttribute("OwnerUserId") == player.UserId

	local active = owned
		and not player:GetAttribute("MainMenuOpen")
		and not player:GetAttribute("PremiumShopOpen")

	record.Gui.Enabled = active

	if not owned then

		record.LastLevel = nil

		return

	end

	if record.IsZone then
		return
	end

	local level = pad:GetAttribute("CurrentLevel")

	local maximum = pad:GetAttribute("MaxLevel")

	local price = pad:GetAttribute("NextPrice")

	if typeof(level) ~= "number" then

		level = player:GetAttribute(
			"HUD_" .. record.Id
		)

	end

	if typeof(maximum) ~= "number" then

		maximum = player:GetAttribute(
			"HUD_Max_" .. record.Id
		)

	end

	if typeof(level) ~= "number"
		or typeof(maximum) ~= "number"
		or maximum <= 0 then

		record.Gui.Enabled = false

		return

	end

	local maxed = level >= maximum
		or pad:GetAttribute("IsMaxLevel") == true

	local color = maxed and GOLD or record.Color

	record.Title.TextColor3 = color

	record.Stroke.Color = color

	record.TopLine.BackgroundColor3 = color

	record.Ring.Color = color

	record.Progress.BackgroundColor3 = color

	record.Detail.Color = color:Lerp(DARK, 0.76)

	record.Level.Text = string.format(

		"УР. %d / %d",

		level,

		maximum

	)

	record.Progress.Size = UDim2.fromScale(

		math.clamp(level / maximum, 0, 1),

		1

	)

	if maxed then

		record.Price.Text = "МАКСИМУМ"

		record.Price.TextColor3 = GOLD

	elseif typeof(price) == "number" and price > 0 then

		record.Price.Text = formatMoney(price)

		local balance = money and money.Value or 0

		record.Price.TextColor3 =
			balance >= price and GREEN or RED

	else

		record.Price.Text = "..."

		record.Price.TextColor3 = WHITE

	end

	if record.LastLevel ~= nil
		and level > record.LastLevel then

		record.Scale.Scale = 0.85

		TweenService:Create(

			record.Scale,

			TweenInfo.new(

				0.35,

				Enum.EasingStyle.Back,

				Enum.EasingDirection.Out

			),

			{Scale = 1}

		):Play()

	end

	record.LastLevel = level

end

local function refreshAll()

	for _, record in pairs(records) do

		refresh(record)

	end

end

--==================================================
-- РЕГИСТРАЦИЯ ПЛОЩАДКИ
--==================================================

local function setupPad(base, pad, id)

	if not pad:IsA("Part") then
		return
	end

	if records[pad] then
		return
	end

	if not COLORS[id] then
		return
	end

	local record = {

		Part = pad,

		Base = base,

		Id = id,

		Color = COLORS[id],

		IsZone = id == "SellZone"
			or id == "GadgetShop",

		LastLevel = nil,

	}

	records[pad] = record

	for _, object in ipairs(pad:GetDescendants()) do

		suppressOldGui(object)

	end

	pad.DescendantAdded:Connect(suppressOldGui)

	buildPad(record)

	createCard(record)

	local ownerConnection =
		base:GetAttributeChangedSignal(
			"OwnerUserId"
		):Connect(function()

		task.defer(refresh, record)

	end)

	for _, attribute in ipairs({

		"CurrentLevel",

		"MaxLevel",

		"NextPrice",

		"IsMaxLevel",

		}) do

		pad:GetAttributeChangedSignal(
			attribute
		):Connect(function()

			task.defer(refresh, record)

		end)

	end

	pad.Destroying:Connect(function()

		ownerConnection:Disconnect()

		records[pad] = nil

	end)

	refresh(record)

end

--==================================================
-- РЕГИСТРАЦИЯ БАЗ
--==================================================

local function setupBase(base)

	if not base:IsA("Model") then
		return
	end

	if registeredBases[base] then
		return
	end

	registeredBases[base] = true

	local function handle(child)

		if child.Name == "UpgradeButtons" then

			local function addButton(button)

				setupPad(

					base,

					button,

					button:GetAttribute("UpgradeId")
						or button.Name

				)

			end

			for _, button in ipairs(child:GetChildren()) do

				addButton(button)

			end

			child.ChildAdded:Connect(addButton)

		elseif child.Name == "SellZone"
			or child.Name == "GadgetShop" then

			setupPad(base, child, child.Name)

		end

	end

	for _, child in ipairs(base:GetChildren()) do

		handle(child)

	end

	base.ChildAdded:Connect(handle)

	base.Destroying:Connect(function()

		registeredBases[base] = nil

	end)

end

for _, base in ipairs(Bases:GetChildren()) do

	setupBase(base)

end

Bases.ChildAdded:Connect(setupBase)

--==================================================
-- ОБНОВЛЕНИЕ ДАННЫХ
--==================================================

task.spawn(function()

	local leaderstats = player:WaitForChild(
		"leaderstats"
	)

	money = leaderstats:WaitForChild("Money")

	money.Changed:Connect(refreshAll)

	refreshAll()

end)

for _, attribute in ipairs({

	"BaseName",

	"DataLoaded",

	"HUD_Ready",

	"MainMenuOpen",

	"PremiumShopOpen",

	}) do

	player:GetAttributeChangedSignal(
		attribute
	):Connect(refreshAll)

end

refreshAll()

print("==========================================")
print("✅ GARAGE VISUALS V3")
print("✅ Новые площадки")
print("✅ Карточки улучшений")
print("✅ SELL и SHOP")
print("==========================================")