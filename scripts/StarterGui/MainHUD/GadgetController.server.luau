--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- GADGET CONTROLLER V1.0
-- Магазин, хотбар, перезарядка, управление
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local Config = require(
	RS:WaitForChild("Modules"):WaitForChild("GadgetsConfig")
)

local Remotes = RS:WaitForChild("Remotes")

local BuyGadget = Remotes:WaitForChild("BuyGadget")

local UseGadget = Remotes:WaitForChild("UseGadget")

local Models = RS:WaitForChild("GadgetModels")

--==================================================
-- НАСТРОЙКИ
--==================================================

local GADGETS = {

	{

		Id = "Banana",

		Name = "БАНАНОВАЯ КОЖУРА",

		ShortName = "БАНАН",

		Description = "Сосед и другие игроки поскользнутся!",

		Color = Color3.fromRGB(255, 208, 52),

		Slot = 1,

	},

	{

		Id = "Alarm",

		Name = "БУДИЛЬНИК",

		ShortName = "ЧАСЫ",

		Description = "Отвлеки Бориса громким звонком!",

		Color = Color3.fromRGB(255, 91, 95),

		Slot = 2,

	},

	{

		Id = "EnergyDrink",

		Name = "ЭНЕРГЕТИК",

		ShortName = "БУСТ",

		Description = "+10 скорости на 5 секунд!",

		Color = Color3.fromRGB(56, 211, 255),

		Slot = 3,

	},

}

local THEME = {

	Background = Color3.fromRGB(19, 24, 40),

	Panel = Color3.fromRGB(34, 43, 66),

	Card = Color3.fromRGB(43, 53, 80),

	White = Color3.fromRGB(255, 255, 255),

	Secondary = Color3.fromRGB(185, 199, 227),

	Green = Color3.fromRGB(48, 201, 109),

	Red = Color3.fromRGB(226, 72, 83),

	Yellow = Color3.fromRGB(255, 213, 65),

	Blue = Color3.fromRGB(70, 164, 255),

}

--==================================================
-- СОЗДАНИЕ ЭЛЕМЕНТОВ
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

		Thickness = thickness or 2,

		Transparency = 0.1,

		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,

	})

end

local function animate(object, duration, properties, style)

	local tween = TweenService:Create(

		object,

		TweenInfo.new(

			duration,

			style or Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	)

	tween:Play()

	return tween

end

local function text(parent, content, position, size, fontSize)

	local label = create("TextLabel", parent, {

		BackgroundTransparency = 1,

		Position = position,

		Size = size,

		Text = content,

		TextColor3 = THEME.White,

		TextSize = fontSize,

		Font = Enum.Font.GothamBold,

		TextWrapped = true,

	})

	return label

end

local function formatMoney(value)

	local result = tostring(math.floor(value))

	while true do

		local updated, count = string.gsub(

			result,

			"^(-?%d+)(%d%d%d)",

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
-- ОЧИСТКА ПРЕДЫДУЩЕГО GUI
--==================================================

local previous = playerGui:FindFirstChild(
	"GadgetInterface"
)

if previous then
	previous:Destroy()
end

local screen = create("ScreenGui", playerGui, {

	Name = "GadgetInterface",

	ResetOnSpawn = false,

	IgnoreGuiInset = false,

	DisplayOrder = 30,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

--==================================================
-- ТРЁХМЕРНАЯ МОДЕЛЬ В ИНТЕРФЕЙСЕ
--==================================================

local function createPreview(parent, id, position, size)

	local config = Config.GetGadget(id)

	local template = Models:FindFirstChild(
		config.ModelName
	)

	local viewport = create("ViewportFrame", parent, {

		Name = "Preview",

		Position = position,

		Size = size,

		BackgroundTransparency = 1,

		Ambient = Color3.fromRGB(210, 210, 210),

		LightColor = Color3.fromRGB(255, 250, 230),

		LightDirection = Vector3.new(-1, -1, -1),

		Active = false,

	})

	if not template then
		return viewport
	end

	local world = create("WorldModel", viewport)

	local camera = create("Camera", viewport, {

		FieldOfView = 37,

	})

	viewport.CurrentCamera = camera

	local model = template:Clone()

	model.Parent = world

	model:PivotTo(CFrame.new())

	local bounds, boundsSize = model:GetBoundingBox()

	local center = bounds.Position

	local largest = math.max(

		boundsSize.X,

		boundsSize.Y,

		boundsSize.Z

	)

	local direction

	if id == "Banana" then

		direction = Vector3.new(0.75, 1.2, -1)

	else

		direction = Vector3.new(0.55, 0.35, -1)

	end

	camera.CFrame = CFrame.lookAt(

		center + direction.Unit * largest * 2.05,

		center

	)

	return viewport

end

--==================================================
-- ПЕРЕМЕННЫЕ
--==================================================

local shopOpen = false

local currentShop = nil

local shopCards = {}

local hotbarSlots = {}

local moneyValue = nil

local shopAnimationToken = 0

local lastUse = 0

local lastBuy = 0

--==================================================
-- НИЖНЯЯ ПАНЕЛЬ
--==================================================

local hotbar = create("Frame", screen, {

	Name = "GadgetHotbar",

	AnchorPoint = Vector2.new(0.5, 1),

	Position = UDim2.new(0.5, 0, 1, -22),

	Size = UDim2.fromOffset(330, 106),

	BackgroundTransparency = 1,

})

local hotbarScale = create("UIScale", hotbar, {

	Scale = 1,

})

--==================================================
-- ИСПОЛЬЗОВАНИЕ ГАДЖЕТА
--==================================================

local function useGadget(id)

	if shopOpen then
		return
	end

	if player:GetAttribute("DataLoaded") ~= true then
		return
	end

	if player:GetAttribute("IsCaught") then
		return
	end

	if player:GetAttribute("IsHidden") then
		return
	end

	if player:GetAttribute("IsSlipped") then
		return
	end

	local now = os.clock()

	if now - lastUse < 0.2 then
		return
	end

	lastUse = now

	UseGadget:FireServer(id)

	local record = hotbarSlots[id]

	if record then

		record.Scale.Scale = 0.87

		animate(

			record.Scale,

			0.32,

			{Scale = 1},

			Enum.EasingStyle.Back

		)

	end

end

--==================================================
-- СОЗДАНИЕ СЛОТОВ
--==================================================

for index, info in ipairs(GADGETS) do

	local gadget = info

	local slot = create("TextButton", hotbar, {

		Name = gadget.Id,

		Position = UDim2.fromOffset(
			(index - 1) * 112,
			0
		),

		Size = UDim2.fromOffset(100, 100),

		BackgroundColor3 = THEME.Background,

		BackgroundTransparency = 0.06,

		BorderSizePixel = 0,

		AutoButtonColor = false,

		Text = "",

	})

	corner(slot, 17)

	local slotStroke = stroke(
		slot,
		gadget.Color,
		2.5
	)

	local slotScale = create("UIScale", slot, {

		Scale = 1,

	})

	createPreview(

		slot,

		gadget.Id,

		UDim2.fromOffset(12, 3),

		UDim2.fromOffset(76, 73)

	)

	local keyBackground = create("Frame", slot, {

		Position = UDim2.fromOffset(5, 5),

		Size = UDim2.fromOffset(24, 24),

		BackgroundColor3 = gadget.Color,

		BorderSizePixel = 0,

	})

	corner(keyBackground, 7)

	local key = text(

		keyBackground,

		tostring(gadget.Slot),

		UDim2.fromScale(0, 0),

		UDim2.fromScale(1, 1),

		16

	)

	key.Font = Enum.Font.GothamBlack

	key.TextColor3 = THEME.Background

	local amount = text(

		slot,

		"x0",

		UDim2.fromOffset(45, 51),

		UDim2.fromOffset(49, 24),

		19

	)

	amount.Font = Enum.Font.GothamBlack

	amount.TextXAlignment = Enum.TextXAlignment.Right

	amount.TextStrokeTransparency = 0

	local title = text(

		slot,

		gadget.ShortName,

		UDim2.fromOffset(3, 75),

		UDim2.fromOffset(94, 20),

		13

	)

	title.Font = Enum.Font.GothamBlack

	title.TextColor3 = gadget.Color

	local cooldown = create("Frame", slot, {

		Name = "Cooldown",

		Size = UDim2.fromScale(1, 1),

		BackgroundColor3 = Color3.fromRGB(8, 12, 23),

		BackgroundTransparency = 0.25,

		BorderSizePixel = 0,

		Visible = false,

		Active = false,

	})

	corner(cooldown, 17)

	local countdown = text(

		cooldown,

		"0.0",

		UDim2.fromOffset(0, 16),

		UDim2.new(1, 0, 0, 42),

		28

	)

	countdown.Font = Enum.Font.GothamBlack

	countdown.TextColor3 = gadget.Color

	local cooldownTitle = text(

		cooldown,

		"СЕК.",

		UDim2.fromOffset(0, 58),

		UDim2.new(1, 0, 0, 20),

		13

	)

	cooldownTitle.TextColor3 = THEME.Secondary

	local progressBackground = create("Frame", cooldown, {

		Position = UDim2.fromOffset(10, 84),

		Size = UDim2.fromOffset(80, 6),

		BackgroundColor3 = THEME.Card,

		BorderSizePixel = 0,

	})

	corner(progressBackground, 5)

	local progress = create("Frame", progressBackground, {

		Size = UDim2.fromScale(1, 1),

		BackgroundColor3 = gadget.Color,

		BorderSizePixel = 0,

	})

	corner(progress, 5)

	hotbarSlots[gadget.Id] = {

		Button = slot,

		Scale = slotScale,

		Stroke = slotStroke,

		Amount = amount,

		Cooldown = cooldown,

		Countdown = countdown,

		Progress = progress,

		Info = gadget,

	}

	slot.Activated:Connect(function()

		useGadget(gadget.Id)

	end)

	slot.MouseEnter:Connect(function()

		if not UIS.TouchEnabled then

			animate(slotScale, 0.15, {Scale = 1.07})

		end

	end)

	slot.MouseLeave:Connect(function()

		animate(slotScale, 0.15, {Scale = 1})

	end)

end

--==================================================
-- ИНДИКАТОР ЭНЕРГЕТИКА
--==================================================

local energyPanel = create("Frame", screen, {

	Name = "EnergyPanel",

	AnchorPoint = Vector2.new(0.5, 1),

	Position = UDim2.new(0.5, 0, 1, -145),

	Size = UDim2.fromOffset(280, 43),

	BackgroundColor3 = THEME.Background,

	BorderSizePixel = 0,

	Visible = false,

})

corner(energyPanel, 12)

stroke(

	energyPanel,

	Color3.fromRGB(60, 210, 255),

	2

)

local energyScale = create("UIScale", energyPanel, {

	Scale = 1,

})

local energyText = text(

	energyPanel,

	"УСКОРЕНИЕ",

	UDim2.fromOffset(5, 3),

	UDim2.new(1, -10, 0, 24),

	15

)

energyText.Font = Enum.Font.GothamBlack

energyText.TextColor3 = Color3.fromRGB(
	83, 225, 255
)

local energyBarBackground = create("Frame", energyPanel, {

	Position = UDim2.fromOffset(10, 30),

	Size = UDim2.new(1, -20, 0, 6),

	BackgroundColor3 = THEME.Card,

	BorderSizePixel = 0,

})

corner(energyBarBackground, 4)

local energyBar = create("Frame", energyBarBackground, {

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(69, 225, 255),

	BorderSizePixel = 0,

})

corner(energyBar, 4)

--==================================================
-- ЗАТЕМНЕНИЕ ЭКРАНА
--==================================================

local overlay = create("TextButton", screen, {

	Name = "ShopOverlay",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(4, 8, 18),

	BackgroundTransparency = 1,

	BorderSizePixel = 0,

	Text = "",

	AutoButtonColor = false,

	Visible = false,

	ZIndex = 5,

})

--==================================================
-- ГЛАВНОЕ ОКНО МАГАЗИНА
--==================================================

local shopWindow = create("Frame", screen, {

	Name = "GadgetShop",

	AnchorPoint = Vector2.new(0.5, 0.5),

	Position = UDim2.fromScale(0.5, 0.5),

	Size = UDim2.fromOffset(660, 550),

	BackgroundColor3 = THEME.Background,

	BorderSizePixel = 0,

	Visible = false,

	Active = true,

	ZIndex = 6,

})

corner(shopWindow, 22)

stroke(shopWindow, Color3.fromRGB(84, 112, 163), 3)

local windowScale = create("UIScale", shopWindow, {

	Scale = 1,

})

local targetShopScale = 1

--==================================================
-- ШАПКА МАГАЗИНА
--==================================================

local header = create("Frame", shopWindow, {

	Position = UDim2.fromOffset(14, 14),

	Size = UDim2.new(1, -28, 0, 81),

	BackgroundColor3 = Color3.fromRGB(73, 83, 184),

	BorderSizePixel = 0,

})

corner(header, 15)

create("UIGradient", header, {

	Color = ColorSequence.new(

		Color3.fromRGB(103, 111, 255),

		Color3.fromRGB(169, 76, 233)

	),

	Rotation = 15,

})

local shopTitle = text(

	header,

	"GADGET SHOP",

	UDim2.fromOffset(20, 5),

	UDim2.new(1, -85, 0, 40),

	32

)

shopTitle.Font = Enum.Font.GothamBlack

shopTitle.TextXAlignment = Enum.TextXAlignment.Left

shopTitle.TextStrokeTransparency = 0.55

local shopSubtitle = text(

	header,

	"Покупай гаджеты и обхитри Бориса!",

	UDim2.fromOffset(21, 45),

	UDim2.new(1, -90, 0, 25),

	16

)

shopSubtitle.TextXAlignment = Enum.TextXAlignment.Left

shopSubtitle.TextColor3 = Color3.fromRGB(
	235, 232, 255
)

local closeButton = create("TextButton", header, {

	AnchorPoint = Vector2.new(1, 0.5),

	Position = UDim2.new(1, -14, 0.5, 0),

	Size = UDim2.fromOffset(48, 48),

	BackgroundColor3 = Color3.fromRGB(236, 70, 79),

	Text = "X",

	TextColor3 = THEME.White,

	TextSize = 25,

	Font = Enum.Font.GothamBlack,

	BorderSizePixel = 0,

})

corner(closeButton, 13)

stroke(closeButton, Color3.fromRGB(255, 137, 140), 2)

--==================================================
-- БАЛАНС
--==================================================

local balancePanel = create("Frame", shopWindow, {

	Position = UDim2.fromOffset(18, 108),

	Size = UDim2.new(1, -36, 0, 50),

	BackgroundColor3 = THEME.Panel,

	BorderSizePixel = 0,

})

corner(balancePanel, 12)

local balanceTitle = text(

	balancePanel,

	"ТВОЙ БАЛАНС",

	UDim2.fromOffset(15, 0),

	UDim2.fromOffset(220, 50),

	17

)

balanceTitle.TextColor3 = THEME.Secondary

balanceTitle.TextXAlignment = Enum.TextXAlignment.Left

local balanceLabel = text(

	balancePanel,

	"$0",

	UDim2.new(0.42, 0, 0, 0),

	UDim2.new(0.58, -17, 1, 0),

	25

)

balanceLabel.Font = Enum.Font.GothamBlack

balanceLabel.TextColor3 = Color3.fromRGB(
	79, 245, 142
)

balanceLabel.TextXAlignment = Enum.TextXAlignment.Right

balanceLabel.TextScaled = true

create("UITextSizeConstraint", balanceLabel, {

	MaxTextSize = 25,

	MinTextSize = 12,

})

--==================================================
-- ПОКУПКА
--==================================================

local function buyGadget(id)

	if not shopOpen then
		return
	end

	local now = os.clock()

	if now - lastBuy < 0.5 then
		return
	end

	lastBuy = now

	BuyGadget:FireServer(id)

	local card = shopCards[id]

	if card then

		card.Scale.Scale = 0.9

		animate(

			card.Scale,

			0.3,

			{Scale = 1},

			Enum.EasingStyle.Back

		)

	end

end

--==================================================
-- КАРТОЧКИ ГАДЖЕТОВ
--==================================================

for index, info in ipairs(GADGETS) do

	local gadget = info

	local config = Config.GetGadget(gadget.Id)

	local card = create("Frame", shopWindow, {

		Name = gadget.Id .. "Card",

		Position = UDim2.fromOffset(

			18,

			172 + (index - 1) * 116

		),

		Size = UDim2.new(1, -36, 0, 105),

		BackgroundColor3 = THEME.Panel,

		BorderSizePixel = 0,

	})

	corner(card, 15)

	stroke(card, gadget.Color, 1.5)

	local iconPanel = create("Frame", card, {

		Position = UDim2.fromOffset(10, 10),

		Size = UDim2.fromOffset(85, 85),

		BackgroundColor3 = THEME.Background,

		BorderSizePixel = 0,

	})

	corner(iconPanel, 13)

	createPreview(

		iconPanel,

		gadget.Id,

		UDim2.fromScale(0, 0),

		UDim2.fromScale(1, 1)

	)

	local name = text(

		card,

		gadget.Name,

		UDim2.fromOffset(109, 10),

		UDim2.fromOffset(340, 25),

		19

	)

	name.TextXAlignment = Enum.TextXAlignment.Left

	name.TextColor3 = gadget.Color

	name.Font = Enum.Font.GothamBlack

	local description = text(

		card,

		gadget.Description,

		UDim2.fromOffset(109, 37),

		UDim2.fromOffset(335, 30),

		14

	)

	description.TextXAlignment = Enum.TextXAlignment.Left

	description.TextColor3 = THEME.Secondary

	local amount = text(

		card,

		"В наличии: 0",

		UDim2.fromOffset(109, 71),

		UDim2.fromOffset(330, 22),

		15

	)

	amount.TextXAlignment = Enum.TextXAlignment.Left

	amount.TextColor3 = THEME.White

	local buyButton = create("TextButton", card, {

		Name = "BuyButton",

		AnchorPoint = Vector2.new(1, 0.5),

		Position = UDim2.new(1, -13, 0.5, 0),

		Size = UDim2.fromOffset(149, 66),

		BackgroundColor3 = THEME.Green,

		BorderSizePixel = 0,

		Text = "КУПИТЬ\n" .. formatMoney(config.Price),

		TextColor3 = THEME.White,

		Font = Enum.Font.GothamBlack,

		TextSize = 19,

		TextStrokeTransparency = 0.65,

		AutoButtonColor = false,

	})

	corner(buyButton, 13)

	local buttonScale = create("UIScale", buyButton, {

		Scale = 1,

	})

	local buttonStroke = stroke(

		buyButton,

		Color3.fromRGB(110, 255, 170),

		2

	)

	shopCards[gadget.Id] = {

		Frame = card,

		Amount = amount,

		BuyButton = buyButton,

		Stroke = buttonStroke,

		Scale = buttonScale,

		Config = config,

	}

	buyButton.Activated:Connect(function()

		buyGadget(gadget.Id)

	end)

	buyButton.MouseEnter:Connect(function()

		if not UIS.TouchEnabled then

			animate(buttonScale, 0.15, {Scale = 1.05})

		end

	end)

	buyButton.MouseLeave:Connect(function()

		animate(buttonScale, 0.15, {Scale = 1})

	end)

end

local footer = text(

	shopWindow,

	"Гаджеты сохраняются после выхода из игры",

	UDim2.new(0, 10, 1, -32),

	UDim2.new(1, -20, 0, 24),

	13

)

footer.TextColor3 = THEME.Secondary

--==================================================
-- ОБНОВЛЕНИЕ ИНТЕРФЕЙСА
--==================================================

local function refresh()

	local money = moneyValue and moneyValue.Value or 0

	balanceLabel.Text = formatMoney(money)

	for _, gadget in ipairs(GADGETS) do

		local id = gadget.Id

		local amount = player:GetAttribute(
			"Gadget_" .. id
		) or 0

		local slot = hotbarSlots[id]

		local card = shopCards[id]

		local config = card.Config

		slot.Amount.Text = "x" .. amount

		if amount > 0 then

			slot.Amount.TextColor3 = THEME.White

			slot.Stroke.Color = gadget.Color

			slot.Button.BackgroundColor3 = THEME.Background

		else

			slot.Amount.TextColor3 = Color3.fromRGB(
				255, 115, 115
			)

			slot.Stroke.Color = Color3.fromRGB(
				88, 96, 120
			)

			slot.Button.BackgroundColor3 = Color3.fromRGB(
				30, 32, 43
			)

		end

		card.Amount.Text = string.format(

			"В наличии: %d / %d",

			amount,

			config.MaxInventory

		)

		if amount >= config.MaxInventory then

			card.BuyButton.Text = "МАКС."

			card.BuyButton.BackgroundColor3 =
				Color3.fromRGB(187, 143, 42)

			card.Stroke.Color = THEME.Yellow

		elseif money < config.Price then

			card.BuyButton.Text = "КУПИТЬ\n"
				.. formatMoney(config.Price)

			card.BuyButton.BackgroundColor3 = THEME.Red

			card.Stroke.Color = Color3.fromRGB(
				255, 137, 140
			)

		else

			card.BuyButton.Text = "КУПИТЬ\n"
				.. formatMoney(config.Price)

			card.BuyButton.BackgroundColor3 = THEME.Green

			card.Stroke.Color = Color3.fromRGB(
				110, 255, 170
			)

		end

	end

end

--==================================================
-- АДАПТАЦИЯ ПОД ТЕЛЕФОНЫ И РАЗНЫЕ ЭКРАНЫ
--==================================================

local function updateScreenSize()

	local camera = workspace.CurrentCamera

	if not camera then
		return
	end

	local size = camera.ViewportSize

	targetShopScale = math.clamp(

		math.min(

			(size.X - 25) / 660,

			(size.Y - 75) / 550,

			1

		),

		0.25,

		1

	)

	if shopOpen then

		windowScale.Scale = targetShopScale

	end

	local scale = math.clamp(

		math.min(

			size.X / 650,

			size.Y / 600

		),

		0.55,

		1

	)

	if UIS.TouchEnabled then

		scale = math.min(scale, 0.82)

	end

	hotbarScale.Scale = scale

	energyScale.Scale = scale

	energyPanel.Position = UDim2.new(

		0.5,

		0,

		1,

		-(30 + 110 * scale)

	)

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
		):Connect(updateScreenSize)

	end

	updateScreenSize()

end

workspace:GetPropertyChangedSignal(
	"CurrentCamera"
):Connect(bindCamera)

bindCamera()

--==================================================
-- ОТКРЫТИЕ МАГАЗИНА
--==================================================

local function openShop(shop)

	if not shop or not shop:IsA("BasePart") then
		return
	end

	shopAnimationToken += 1

	currentShop = shop

	shopOpen = true

	refresh()

	updateScreenSize()

	overlay.Visible = true

	shopWindow.Visible = true

	hotbar.Visible = false

	energyPanel.Visible = false

	overlay.BackgroundTransparency = 1

	windowScale.Scale = targetShopScale * 0.7

	animate(

		overlay,

		0.22,

		{BackgroundTransparency = 0.38}

	)

	animate(

		windowScale,

		0.38,

		{Scale = targetShopScale},

		Enum.EasingStyle.Back

	)

end

--==================================================
-- ЗАКРЫТИЕ МАГАЗИНА
--==================================================

local function closeShop()

	if not shopOpen then
		return
	end

	shopOpen = false

	currentShop = nil

	shopAnimationToken += 1

	local token = shopAnimationToken

	animate(

		windowScale,

		0.18,

		{Scale = targetShopScale * 0.74}

	)

	animate(

		overlay,

		0.18,

		{BackgroundTransparency = 1}

	)

	task.delay(0.19, function()

		if token ~= shopAnimationToken then
			return
		end

		if shopOpen then
			return
		end

		overlay.Visible = false

		shopWindow.Visible = false

		hotbar.Visible = true

	end)

end

closeButton.Activated:Connect(closeShop)

overlay.Activated:Connect(closeShop)

--==================================================
-- СОБЫТИЕ ОТ СЕРВЕРА
--==================================================

BuyGadget.OnClientEvent:Connect(function(action, shop)

	if action == "OpenShop" then

		openShop(shop)

	end

end)

--==================================================
-- КЛАВИАТУРА
--==================================================

local keybinds = {

	[Enum.KeyCode.One] = "Banana",

	[Enum.KeyCode.Two] = "Alarm",

	[Enum.KeyCode.Three] = "EnergyDrink",

}

UIS.InputBegan:Connect(function(input, processed)

	if UIS:GetFocusedTextBox() then
		return
	end

	if shopOpen then

		if input.KeyCode == Enum.KeyCode.Escape
			or input.KeyCode == Enum.KeyCode.ButtonB then

			closeShop()

		end

		return

	end

	if processed then
		return
	end

	local gadgetId = keybinds[input.KeyCode]

	if gadgetId then

		useGadget(gadgetId)

	end

end)

--==================================================
-- СИНХРОНИЗАЦИЯ КОЛИЧЕСТВА
--==================================================

for _, gadget in ipairs(GADGETS) do

	player:GetAttributeChangedSignal(

		"Gadget_" .. gadget.Id

	):Connect(refresh)

end

player:GetAttributeChangedSignal(
	"IsCaught"
):Connect(function()

	if player:GetAttribute("IsCaught") then

		closeShop()

	end

end)

player.CharacterRemoving:Connect(closeShop)

--==================================================
-- ДЕНЬГИ ИЗ LEADERSTATS
--==================================================

task.spawn(function()

	local leaderstats = player:WaitForChild("leaderstats")

	moneyValue = leaderstats:WaitForChild("Money")

	moneyValue.Changed:Connect(refresh)

	refresh()

end)

--==================================================
-- КУЛДАУНЫ И ЭНЕРГЕТИК
-- Обновление 10 раз в секунду
--==================================================

task.spawn(function()

	while screen.Parent do

		task.wait(0.1)

		local now = workspace:GetServerTimeNow()

		for id, slot in pairs(hotbarSlots) do

			local endTime = player:GetAttribute(
				"GadgetCooldown_" .. id
			) or 0

			local remaining = endTime - now

			if remaining > 0 then

				local config = Config.GetGadget(id)

				slot.Cooldown.Visible = true

				slot.Countdown.Text = string.format(
					"%.1f",
					remaining
				)

				local ratio = math.clamp(
					remaining / config.Cooldown,
					0,
					1
				)

				slot.Progress.Size = UDim2.fromScale(
					ratio,
					1
				)

			else

				slot.Cooldown.Visible = false

			end

		end

		local energyEnd = player:GetAttribute(
			"EnergyEndsAt"
		) or 0

		local energyRemaining = energyEnd - now

		if energyRemaining > 0 and not shopOpen then

			energyPanel.Visible = true

			energyText.Text = string.format(

				"УСКОРЕНИЕ  •  %.1f СЕК.",

				energyRemaining

			)

			local duration = Config.GetGadget(
				"EnergyDrink"
			).Settings.Duration

			energyBar.Size = UDim2.fromScale(

				math.clamp(
					energyRemaining / duration,
					0,
					1
				),

				1

			)

		else

			energyPanel.Visible = false

		end

	end

end)

--==================================================
-- ЗАКРЫТИЕ ПРИ УДАЛЕНИИ ОТ МАГАЗИНА
--==================================================

task.spawn(function()

	while screen.Parent do

		task.wait(0.25)

		if not shopOpen then
			continue
		end

		if not currentShop or not currentShop.Parent then

			closeShop()

			continue

		end

		local character = player.Character

		local root = character
			and character:FindFirstChild("HumanoidRootPart")

		if not root then

			closeShop()

			continue

		end

		if currentShop:GetAttribute("OwnerUserId")
			~= player.UserId then

			closeShop()

			continue

		end

		local distance = (
			root.Position - currentShop.Position
		).Magnitude

		if distance > (Config.ShopDistance or 12) then

			closeShop()

		end

	end

end)

--==================================================
-- ЗАПУСК
--==================================================

refresh()

print("[GadgetController] Магазин готов")

print("[GadgetController] Панель гаджетов готова")

print("[GadgetController] Управление: 1 / 2 / 3")