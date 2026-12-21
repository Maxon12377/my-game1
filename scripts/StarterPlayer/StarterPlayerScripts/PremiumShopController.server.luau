-- CRAZY_PRODUCTS_SHOP_11_8
-- CRAZY_NEIGHBOR_PREMIUM_11_6
--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- PREMIUM SHOP V1
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local Config = require(
	RS:WaitForChild("Modules"):WaitForChild("PremiumConfig")
)

local Remotes = RS:WaitForChild("Remotes")

local toggleCosmetic = Remotes:WaitForChild(
	"TogglePremiumCosmetic"
)

--==================================================
-- ЦВЕТА
--==================================================

local C = {

	Background = Color3.fromRGB(15, 19, 35),

	Panel = Color3.fromRGB(26, 32, 54),

	Card = Color3.fromRGB(34, 42, 69),

	Border = Color3.fromRGB(80, 89, 137),

	White = Color3.fromRGB(255, 255, 255),

	Muted = Color3.fromRGB(178, 192, 222),

	Gold = Color3.fromRGB(255, 214, 73),

	Green = Color3.fromRGB(39, 199, 112),

	Purple = Color3.fromRGB(153, 81, 244),

	Red = Color3.fromRGB(236, 75, 95),

}

local opened = false

local busy = false

local selectedCategory = 1

local productInfo = {}

local displayedCards = {}

local tabButtons = {}

local animationVersion = 0

local targetScale = 1

local currentPrompt = nil

--==================================================
-- СОЗДАНИЕ ОБЪЕКТОВ
--==================================================

local function new(className, parent, properties)

	local object = Instance.new(className)

	for key, value in pairs(properties or {}) do

		object[key] = value

	end

	object.Parent = parent

	return object

end

local function round(parent, radius)

	return new("UICorner", parent, {

		CornerRadius = UDim.new(0, radius),

	})

end

local function stroke(parent, color, thickness)

	return new("UIStroke", parent, {

		Color = color,

		Thickness = thickness,

		Transparency = 0.15,

		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,

	})

end

local function gradient(parent, top, bottom, rotation)

	return new("UIGradient", parent, {

		Color = ColorSequence.new(top, bottom),

		Rotation = rotation or 90,

	})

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

local function label(
	parent,
	content,
	position,
	size,
	fontSize,
	color
)

	return new("TextLabel", parent, {

		Position = position,

		Size = size,

		BackgroundTransparency = 1,

		Text = content,

		TextSize = fontSize,

		TextColor3 = color or C.White,

		Font = Enum.Font.GothamBlack,

		TextWrapped = true,

	})

end

local function button(parent, content, position, size, color)

	local object = new("TextButton", parent, {

		Position = position,

		Size = size,

		BackgroundColor3 = color,

		BorderSizePixel = 0,

		Text = content,

		TextColor3 = C.White,

		TextSize = 17,

		Font = Enum.Font.GothamBlack,

		AutoButtonColor = false,

	})

	round(object, 12)

	local scale = new("UIScale", object, {

		Scale = 1,

	})

	object.MouseEnter:Connect(function()

		if not UIS.TouchEnabled then

			tween(scale, 0.15, {Scale = 1.025})

		end

	end)

	object.MouseLeave:Connect(function()

		tween(scale, 0.15, {Scale = 1})

	end)

	object.Activated:Connect(function()

		scale.Scale = 0.95

		tween(

			scale,

			0.25,

			{Scale = 1},

			Enum.EasingStyle.Back

		)

	end)

	return object

end

--==================================================
-- СОЗДАНИЕ ИНТЕРФЕЙСА
--==================================================

local old = playerGui:FindFirstChild(
	"PremiumShopInterface"
)

if old then

	old:Destroy()

end

local screen = new("ScreenGui", playerGui, {

	Name = "PremiumShopInterface",

	ResetOnSpawn = false,

	IgnoreGuiInset = false,

	DisplayOrder = 45,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

local oldBlur = Lighting:FindFirstChild(
	"CrazyPremiumBlur"
)

if oldBlur then

	oldBlur:Destroy()

end

local blur = new("BlurEffect", Lighting, {

	Name = "CrazyPremiumBlur",

	Size = 0,

	Enabled = false,

})

--==================================================
-- КНОПКА PREMIUM SHOP
--==================================================

local launcher = new("TextButton", screen, {

	Name = "OpenPremiumShop",

	AnchorPoint = Vector2.new(1, 0.5),

	Position = UDim2.new(1, -19, 0.64, 0),

	Size = UDim2.fromOffset(190, 70),

	BackgroundColor3 = C.White,

	BorderSizePixel = 0,

	Text = "",

	AutoButtonColor = false,

	ClipsDescendants = true,

})

round(launcher, 18)

stroke(launcher, C.Gold, 3)

gradient(

	launcher,

	Color3.fromRGB(176, 76, 255),

	Color3.fromRGB(83, 36, 175),

	90

)

local launcherScale = new("UIScale", launcher, {

	Scale = 1,

})

local icon = new("Frame", launcher, {

	Position = UDim2.fromOffset(16, 20),

	Size = UDim2.fromOffset(30, 30),

	Rotation = 45,

	BackgroundColor3 = C.White,

	BorderSizePixel = 0,

})

round(icon, 6)

stroke(icon, Color3.fromRGB(235, 249, 255), 2)

gradient(

	icon,

	Color3.fromRGB(108, 247, 255),

	Color3.fromRGB(53, 136, 255),

	45

)

local premiumText = label(

	launcher,

	"PREMIUM",

	UDim2.fromOffset(53, 8),

	UDim2.fromOffset(130, 29),

	22,

	C.Gold

)

premiumText.TextStrokeTransparency = 0.55

local shopText = label(

	launcher,

	"МАГАЗИН",

	UDim2.fromOffset(53, 35),

	UDim2.fromOffset(130, 25),

	15,

	C.White

)

local shine = new("Frame", launcher, {

	Size = UDim2.fromOffset(34, 130),

	Position = UDim2.fromOffset(-75, -27),

	Rotation = 25,

	BackgroundColor3 = C.White,

	BackgroundTransparency = 0.77,

	BorderSizePixel = 0,

})

task.spawn(function()

	while screen.Parent do

		task.wait(4)

		if launcher.Visible and screen.Enabled then

			shine.Position = UDim2.fromOffset(-75, -27)

			tween(

				shine,

				0.85,

				{

					Position = UDim2.fromOffset(
						240,
						-27
					),

				},

				Enum.EasingStyle.Linear

			)

		end

	end

end)

--==================================================
-- ЗАТЕМНЕНИЕ
--==================================================

local overlay = new("TextButton", screen, {

	Name = "Overlay",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(5, 8, 18),

	BackgroundTransparency = 1,

	BorderSizePixel = 0,

	Text = "",

	AutoButtonColor = false,

	Visible = false,

	ZIndex = 5,

})

--==================================================
-- ГЛАВНОЕ ОКНО
--==================================================

local window = new("Frame", screen, {

	Name = "PremiumWindow",

	AnchorPoint = Vector2.new(0.5, 0.5),

	Position = UDim2.fromScale(0.5, 0.5),

	Size = UDim2.fromOffset(900, 630),

	BackgroundColor3 = C.Background,

	BorderSizePixel = 0,

	Visible = false,

	Active = true,

	ZIndex = 6,

})

round(window, 25)

stroke(window, Color3.fromRGB(178, 104, 255), 3)

local windowScale = new("UIScale", window, {

	Scale = 1,

})

--==================================================
-- ВЕРХНЯЯ ЧАСТЬ
--==================================================

local header = new("Frame", window, {

	Position = UDim2.fromOffset(10, 10),

	Size = UDim2.fromOffset(880, 94),

	BackgroundColor3 = C.White,

	BorderSizePixel = 0,

})

round(header, 19)

gradient(

	header,

	Color3.fromRGB(106, 50, 192),

	Color3.fromRGB(48, 35, 89),

	15

)

local title = label(

	header,

	"PREMIUM SHOP",

	UDim2.fromOffset(23, 9),

	UDim2.fromOffset(580, 45),

	34,

	C.Gold

)

title.TextXAlignment = Enum.TextXAlignment.Left

title.TextStrokeTransparency = 0.65

local subtitle = label(

	header,

	"ЭКСКЛЮЗИВНЫЕ ПРОПУСКИ И ПРЕДМЕТЫ",

	UDim2.fromOffset(25, 52),

	UDim2.fromOffset(630, 26),

	14,

	C.White

)

subtitle.TextXAlignment = Enum.TextXAlignment.Left

local closeButton = button(

	header,

	"X",

	UDim2.fromOffset(810, 19),

	UDim2.fromOffset(54, 54),

	C.Red

)

closeButton.TextSize = 23

stroke(closeButton, Color3.fromRGB(255, 142, 153), 2)

--==================================================
-- ВКЛАДКИ
--==================================================

local tabs = new("Frame", window, {

	Position = UDim2.fromOffset(19, 117),

	Size = UDim2.fromOffset(862, 47),

	BackgroundTransparency = 1,

})

local scrolling = new("ScrollingFrame", window, {

	Name = "Products",

	Position = UDim2.fromOffset(17, 178),

	Size = UDim2.fromOffset(866, 411),

	BackgroundTransparency = 1,

	BorderSizePixel = 0,

	CanvasSize = UDim2.fromOffset(0, 0),

	AutomaticCanvasSize = Enum.AutomaticSize.Y,

	ScrollBarThickness = 6,

	ScrollBarImageColor3 = C.Purple,

	ScrollingDirection = Enum.ScrollingDirection.Y,

})

local grid = new("UIGridLayout", scrolling, {

	CellSize = UDim2.fromOffset(273, 298),

	CellPadding = UDim2.fromOffset(12, 15),

	SortOrder = Enum.SortOrder.LayoutOrder,

	FillDirectionMaxCells = 3,

	HorizontalAlignment = Enum.HorizontalAlignment.Center,

})

new("UIPadding", scrolling, {

	PaddingTop = UDim.new(0, 6),

	PaddingBottom = UDim.new(0, 12),

})

local footer = label(

	window,

	"ПОСТОЯННЫЕ ПРОПУСКИ И ПОВТОРНЫЕ ПОКУПКИ",

	UDim2.fromOffset(20, 593),

	UDim2.fromOffset(860, 27),

	13,

	C.Muted

)

--==================================================
-- ИНФОРМАЦИЯ ROBLOX
--==================================================

local function getPriceText(key)

	local info = productInfo[key]

	if info and typeof(info.PriceInRobux) == "number" then

		return tostring(info.PriceInRobux) .. " R$"

	end

	return nil

end

local function refreshCard(key)

	local card = displayedCards[key]

	if not card then

		return

	end

	local item, kind = Config.GetItem(key)

	if not item then

		return

	end

	local buy = card.Button

	local price = getPriceText(key)

	local info = productInfo[key]

	local owned = kind == "Pass"
		and player:GetAttribute("Premium_" .. key) == true

	card.Price.Text = price or "ЦЕНА НЕДОСТУПНА"

	if info and info.IconImageAssetId
		and tonumber(info.IconImageAssetId)
		and tonumber(info.IconImageAssetId) > 0 then

		card.Image.Image = "rbxassetid://"
			.. tostring(info.IconImageAssetId)

		card.Image.Visible = true

		card.Symbol.Visible = false

	end

	if owned then

		if key == "RainbowTrail" then

			local enabled = player:GetAttribute(
				"RainbowTrailEnabled"
			)

			buy.Text = enabled
				and "ВЫКЛЮЧИТЬ"
				or "ВКЛЮЧИТЬ"

			buy.BackgroundColor3 = enabled
				and C.Purple
				or C.Green

		else

			if key == "CustomGarage" or key == "VIP" then

				buy.Text = "НАСТРОИТЬ ГАРАЖ"

			else

				buy.Text = "КУПЛЕНО"

			end


			buy.BackgroundColor3 = Color3.fromRGB(
				50,
				142,
				103
			)

		end

		card.Price.Text = "ПРИОБРЕТЕНО"

		return

	end

	if not item.Enabled then

		buy.Text = "СКОРО"

		buy.BackgroundColor3 = Color3.fromRGB(
			64,
			73,
			101
		)

		return

	end

	if kind == "Pass"
		and not player:GetAttribute(
			"PremiumChecked_" .. key
		) then

		if player:GetAttribute("PremiumError_" .. key) then

			buy.Text = "НЕТ СВЯЗИ"

		else

			buy.Text = "ПРОВЕРКА..."

		end

		buy.BackgroundColor3 = C.Border

		return

	end

	if not info then

		buy.Text = "ЗАГРУЗКА..."

		buy.BackgroundColor3 = C.Border

		return

	end

	if not price or info.IsForSale == false then

		buy.Text = "НЕДОСТУПНО"

		buy.BackgroundColor3 = C.Border

		return

	end

	buy.Text = "КУПИТЬ  " .. price

	buy.BackgroundColor3 = C.Green

end

--==================================================
-- ЗАПРОС ИНФОРМАЦИИ О ТОВАРАХ
--==================================================

local function loadProductInfo(key, item, kind)

	local infoType = kind == "Pass"
		and Enum.InfoType.GamePass
		or Enum.InfoType.Product

	for attempt = 1, 3 do

		local success, result = pcall(function()

			return MarketplaceService:GetProductInfoAsync(

				item.Id,

				infoType

			)

		end)

		if success and result then

			productInfo[key] = result

			refreshCard(key)

			return

		end

		task.wait(attempt * 2)

	end

	productInfo[key] = {}

	refreshCard(key)

	warn(

		"[PremiumShop] Не удалось получить информацию:",

		key,

		item.Id

	)

end

--==================================================
-- ПОКУПКИ
--==================================================

local function activateItem(key)

	if busy then

		return

	end

	local item, kind = Config.GetItem(key)

	if not item then

		return

	end

	if kind == "Pass"
		and player:GetAttribute(
			"Premium_" .. key
		) == true then

		if key == "RainbowTrail" then

			toggleCosmetic:FireServer("RainbowTrail")

		elseif key == "CustomGarage" or key == "VIP" then

			player:SetAttribute(

				"GarageStyleMenuOpen",

				true

			)


		end

		return

	end

	if not item.Enabled then

		return

	end

	if kind == "Pass"
		and not player:GetAttribute(
			"PremiumChecked_" .. key
		) then

		return

	end

	local info = productInfo[key]

	if not info or not getPriceText(key) then

		return

	end

	if info.IsForSale == false then

		return

	end

	-- Пока ProcessReceipt не подключён,
	-- повторные покупки не открываем.

	if kind == "Product" then

		if not player:GetAttribute("DataLoaded") then

			return

		end

		busy = true

		currentPrompt = item.Id

		local success, err = pcall(function()

			MarketplaceService:PromptProductPurchase(

				player,

				item.Id

			)

		end)

		if not success then

			busy = false

			currentPrompt = nil

			warn(
				"[PremiumShop] Ошибка открытия покупки:",
				err
			)

		end

		return

	end

	if kind ~= "Pass" then

		return

	end


	busy = true

	currentPrompt = item.Id

	local success, err = pcall(function()

		MarketplaceService:PromptGamePassPurchase(

			player,

			item.Id

		)

	end)

	if not success then

		busy = false

		currentPrompt = nil

		warn("[PremiumShop]", err)

	end

end

MarketplaceService.PromptGamePassPurchaseFinished:
	Connect(function(who, id)

		if who ~= player then

			return

		end

		if id == currentPrompt then

			busy = false

			currentPrompt = nil

		end

	end)

--==================================================
-- КАРТОЧКИ
--==================================================

local function createCard(key, order)

	local item, kind = Config.GetItem(key)

	if not item then

		return

	end

	local card = new("Frame", scrolling, {

		Name = "Card_" .. key,

		LayoutOrder = order,

		BackgroundColor3 = C.Card,

		BorderSizePixel = 0,

	})

	round(card, 18)

	local border = stroke(

		card,

		item.Color,

		2

	)

	border.Transparency = 0.35

	local top = new("Frame", card, {

		Position = UDim2.fromOffset(7, 7),

		Size = UDim2.fromOffset(259, 112),

		BackgroundColor3 = C.White,

		BorderSizePixel = 0,

		ClipsDescendants = true,

	})

	round(top, 15)

	gradient(

		top,

		item.SecondaryColor,

		item.Color,

		30

	)

	local circle = new("Frame", top, {

		AnchorPoint = Vector2.new(0.5, 0.5),

		Position = UDim2.fromScale(0.5, 0.5),

		Size = UDim2.fromOffset(155, 155),

		BackgroundColor3 = C.White,

		BackgroundTransparency = 0.87,

		BorderSizePixel = 0,

	})

	round(circle, 100)

	local symbol = label(

		top,

		item.Symbol,

		UDim2.fromOffset(10, 24),

		UDim2.fromOffset(239, 78),

		43,

		C.White

	)

	symbol.TextStrokeTransparency = 0.45

	local image = new("ImageLabel", top, {

		Name = "ProductIcon",

		AnchorPoint = Vector2.new(0.5, 0.5),

		Position = UDim2.fromScale(0.5, 0.54),

		Size = UDim2.fromOffset(94, 94),

		BackgroundTransparency = 1,

		ScaleType = Enum.ScaleType.Fit,

		Visible = false,

	})

	local badge = new("Frame", top, {

		Position = UDim2.fromOffset(6, 6),

		Size = UDim2.fromOffset(104, 23),

		BackgroundColor3 = C.Background,

		BackgroundTransparency = 0.12,

		BorderSizePixel = 0,

	})

	round(badge, 7)

	label(

		badge,

		item.Badge,

		UDim2.fromScale(0, 0),

		UDim2.fromScale(1, 1),

		11,

		C.White

	)

	local titleLabel = label(

		card,

		item.Name,

		UDim2.fromOffset(8, 123),

		UDim2.fromOffset(257, 29),

		20,

		item.Color

	)

	local description = label(

		card,

		item.Description,

		UDim2.fromOffset(11, 151),

		UDim2.fromOffset(251, 58),

		14,

		C.Muted

	)

	description.Font = Enum.Font.GothamBold

	local price = label(

		card,

		"ЗАГРУЗКА...",

		UDim2.fromOffset(10, 208),

		UDim2.fromOffset(253, 25),

		15,

		C.Gold

	)

	local buy = button(

		card,

		"ЗАГРУЗКА...",

		UDim2.fromOffset(11, 239),

		UDim2.fromOffset(251, 47),

		C.Green

	)

	buy.TextSize = 16

	stroke(

		buy,

		Color3.fromRGB(174, 231, 255),

		1.2

	)

	buy.Activated:Connect(function()

		activateItem(key)

	end)

	displayedCards[key] = {

		Frame = card,

		Button = buy,

		Price = price,

		Image = image,

		Symbol = symbol,

	}

	refreshCard(key)

end

--==================================================
-- ПЕРЕКЛЮЧЕНИЕ ВКЛАДОК
--==================================================

local function showCategory(index)

	local category = Config.Categories[index]

	if not category then

		return

	end

	selectedCategory = index

	for _, child in ipairs(scrolling:GetChildren()) do

		if child:IsA("Frame") then

			child:Destroy()

		end

	end

	table.clear(displayedCards)

	scrolling.CanvasPosition = Vector2.zero

	for i, tab in ipairs(tabButtons) do

		tween(

			tab,

			0.2,

			{

				BackgroundColor3 = i == index
					and C.Purple
					or C.Panel,

				TextColor3 = i == index
					and C.White
					or C.Muted,

			}

		)

	end

	for order, key in ipairs(category.Items) do

		createCard(key, order)

	end

end

for index, category in ipairs(Config.Categories) do

	local tab = button(

		tabs,

		category.Name,

		UDim2.fromOffset((index - 1) * 173, 0),

		UDim2.fromOffset(165, 45),

		C.Panel

	)

	tab.TextSize = 15

	tabButtons[index] = tab

	local tabIndex = index

	tab.Activated:Connect(function()

		showCategory(tabIndex)

	end)

end

--==================================================
-- АДАПТАЦИЯ ИНТЕРФЕЙСА
--==================================================

local function updateLayout()

	local size = screen.AbsoluteSize

	if size.X < 100 or size.Y < 100 then

		return

	end

	targetScale = math.min(

		(size.X - 24) / 900,

		(size.Y - 20) / 630,

		1

	)

	targetScale = math.max(targetScale, 0.2)

	if opened then

		windowScale.Scale = targetScale

	end

	if UIS.TouchEnabled or size.X < 900 then

		launcherScale.Scale = 0.68

		launcher.Position = UDim2.new(

			1,

			-13,

			0.48,

			0

		)

	else

		launcherScale.Scale = 1

		launcher.Position = UDim2.new(

			1,

			-19,

			0.64,

			0

		)

	end

end

screen:GetPropertyChangedSignal(
	"AbsoluteSize"
):Connect(updateLayout)

--==================================================
-- СОСТОЯНИЕ КНОПКИ
--==================================================

local function canShowLauncher()

	if opened then

		return false

	end

	if player:GetAttribute("MainMenuOpen") then

		return false

	end

	if player:GetAttribute("IsCaught") then

		return false

	end

	if player:GetAttribute("IsHidden") then

		return false

	end

	if (player:GetAttribute("CarryCount") or 0) > 0 then

		return false

	end

	local gadgetInterface = playerGui:FindFirstChild(
		"GadgetInterface"
	)

	local gadgetShop = gadgetInterface
		and gadgetInterface:FindFirstChild(
			"GadgetShop",
			true
		)

	if gadgetShop and gadgetShop.Visible then

		return false

	end

	return true

end

--==================================================
-- ОТКРЫТИЕ МАГАЗИНА
--==================================================

local function openShop()

	if opened or not canShowLauncher() then

		return

	end

	animationVersion += 1

	opened = true

	player:SetAttribute("PremiumShopOpen", true)

	launcher.Visible = false

	overlay.Visible = true

	window.Visible = true

	blur.Enabled = true

	updateLayout()

	showCategory(selectedCategory)

	windowScale.Scale = targetScale * 0.82

	overlay.BackgroundTransparency = 1

	tween(

		overlay,

		0.25,

		{BackgroundTransparency = 0.32}

	)

	tween(

		blur,

		0.3,

		{Size = 14}

	)

	tween(

		windowScale,

		0.38,

		{Scale = targetScale},

		Enum.EasingStyle.Back

	)

end

--==================================================
-- ЗАКРЫТИЕ МАГАЗИНА
--==================================================

local function closeShop()

	if not opened then

		return

	end

	animationVersion += 1

	local version = animationVersion

	opened = false

	player:SetAttribute("PremiumShopOpen", false)

	tween(

		windowScale,

		0.18,

		{Scale = targetScale * 0.82}

	)

	tween(

		blur,

		0.2,

		{Size = 0}

	)

	tween(

		overlay,

		0.2,

		{BackgroundTransparency = 1}

	)

	task.delay(0.21, function()

		if animationVersion ~= version then

			return

		end

		window.Visible = false

		overlay.Visible = false

		blur.Enabled = false

		launcher.Visible = canShowLauncher()

	end)

end

launcher.Activated:Connect(openShop)

closeButton.Activated:Connect(closeShop)

overlay.Activated:Connect(closeShop)

UIS.InputBegan:Connect(function(input)

	if not opened then

		return

	end

	if input.KeyCode == Enum.KeyCode.Escape
		or input.KeyCode == Enum.KeyCode.ButtonB then

		closeShop()

	end

end)

--==================================================
-- ОБНОВЛЕНИЕ ПОСЛЕ ПОКУПОК
--==================================================

for key in pairs(Config.Passes) do

	local passKey = key

	for _, prefix in ipairs({

		"Premium_",

		"PremiumChecked_",

		"PremiumError_",

		}) do

		player:GetAttributeChangedSignal(

			prefix .. passKey

		):Connect(function()

			refreshCard(passKey)

		end)

	end

end

player:GetAttributeChangedSignal(
	"RainbowTrailEnabled"
):Connect(function()

	refreshCard("RainbowTrail")

end)

player:GetAttributeChangedSignal(
	"IsCaught"
):Connect(function()

	if player:GetAttribute("IsCaught") then

		closeShop()

	end

end)

--==================================================
-- ЗАГРУЗКА ТОВАРОВ
--==================================================

task.spawn(function()

	for key, item in pairs(Config.Passes) do

		task.spawn(

			loadProductInfo,

			key,

			item,

			"Pass"

		)

		task.wait(0.2)

	end

	for key, item in pairs(Config.Products) do

		task.spawn(

			loadProductInfo,

			key,

			item,

			"Product"

		)

		task.wait(0.2)

	end

end)

--==================================================
-- СКРЫТИЕ КНОПКИ ПРИ ДРУГИХ ДЕЙСТВИЯХ
--==================================================

task.spawn(function()

	while screen.Parent do

		if not opened then

			launcher.Visible = canShowLauncher()

		else

			local gadgetInterface = playerGui:FindFirstChild(
				"GadgetInterface"
			)

			local shop = gadgetInterface
				and gadgetInterface:FindFirstChild(
					"GadgetShop",
					true
				)

			if shop and shop.Visible then

				closeShop()

			end

		end

		task.wait(0.2)

	end

end)

player:SetAttribute("PremiumShopOpen", false)

updateLayout()

showCategory(1)

print("[PremiumShop] Магазин загружен")
MarketplaceService.PromptProductPurchaseFinished:Connect(

	function(userId, productId)

		if userId ~= player.UserId then
			return
		end

		if currentPrompt ~= productId then
			return
		end

		busy = false

		currentPrompt = nil

	end

)

print("[PremiumShop] Developer Products 11.8 готовы")
