-- CRAZY_NEIGHBOR_PREMIUM_11_5
-- CRAZY_NEIGHBOR_PREMIUM_11_9_4
--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- HUD CONTROLLER V2
-- Основной игровой интерфейс
--==================================================
-- Обновление 11.9.4:
-- - скрытие HUD при RewardsMenuOpen
-- - VIP-баланс, золотая рамка и VIP-бейдж
-- - бонус продажи и итоговая цена
-- - 4-й слот добычи (MaxCarry)
-- - иконка скорости без Unicode
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local Modules = RS:WaitForChild("Modules")

local LootConfig = require(
	Modules:WaitForChild("LootConfig")
)

local Remotes = RS:WaitForChild("Remotes")

local UpdateHUD = Remotes:WaitForChild("UpdateHUD")

local DropLoot = Remotes:WaitForChild("DropLoot")

--==================================================
-- ЦВЕТА
--==================================================

local COLORS = {

	Background = Color3.fromRGB(18, 24, 40),

	Panel = Color3.fromRGB(30, 40, 62),

	Card = Color3.fromRGB(40, 51, 76),

	Border = Color3.fromRGB(81, 102, 142),

	White = Color3.fromRGB(255, 255, 255),

	Secondary = Color3.fromRGB(178, 196, 225),

	Green = Color3.fromRGB(65, 244, 142),

	Red = Color3.fromRGB(255, 79, 88),

	Yellow = Color3.fromRGB(255, 213, 67),

	Orange = Color3.fromRGB(255, 149, 59),

	Blue = Color3.fromRGB(74, 197, 255),

	Purple = Color3.fromRGB(201, 112, 255),

	Pink = Color3.fromRGB(255, 104, 196),

}

--==================================================
-- НАСТРОЙКИ
--==================================================

local STAT_INFO = {

	{

		Id = "Speed",

		Name = "СКОРОСТЬ",

		Icon = "",

		Color = COLORS.Blue,

	},

	{

		Id = "Strength",

		Name = "СИЛА",

		Icon = "◆",

		Color = COLORS.Orange,

	},

	{

		Id = "Capacity",

		Name = "РЮКЗАК",

		Icon = "▣",

		Color = COLORS.Purple,

	},

	{

		Id = "Lockpick",

		Name = "ОТМЫЧКА",

		Icon = "♦",

		Color = COLORS.Yellow,

	},

}

local statsExpanded = not UIS.TouchEnabled

local hudData = {

	Items = {},

	CarryCount = 0,

	TotalWeight = 0,

	TotalPrice = 0,

	MaxCarry = 1,

	WalkSpeed = 16,

}

local lastMoney = nil

local moneyTween = nil

local lastDanger = ""

local lastDrop = 0

local shopOpen = false

local currentScale = 1

local moneyChangeVersion = 0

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

local function corner(object, radius)

	return create("UICorner", object, {

		CornerRadius = UDim.new(0, radius),

	})

end

local function stroke(object, color, thickness)

	return create("UIStroke", object, {

		Color = color,

		Thickness = thickness or 2,

		Transparency = 0.13,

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

local function text(
	parent,
	name,
	content,
	position,
	size,
	fontSize,
	color
)

	return create("TextLabel", parent, {

		Name = name,

		Position = position,

		Size = size,

		BackgroundTransparency = 1,

		Text = content,

		TextColor3 = color or COLORS.White,

		Font = Enum.Font.GothamBold,

		TextSize = fontSize,

		TextWrapped = false,

		TextXAlignment = Enum.TextXAlignment.Left,

		TextYAlignment = Enum.TextYAlignment.Center,

	})

end

local function fitText(label, minSize, maxSize)

	label.TextScaled = true

	create("UITextSizeConstraint", label, {

		MinTextSize = minSize,

		MaxTextSize = maxSize,

	})

end

local function formatMoney(amount)

	local result = tostring(
		math.floor(math.max(0, amount))
	)

	while true do

		local updated, count = string.gsub(

			result,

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

local function formatNumber(amount)

	local value = formatMoney(amount)

	return string.sub(value, 2)

end

local function getAttribute(name, default)

	local value = player:GetAttribute(name)

	if value == nil then
		return default
	end

	return value

end

--==================================================
-- ОСНОВНОЙ SCREEN GUI
--==================================================

local old = playerGui:FindFirstChild(
	"CrazyNeighborHUD"
)

if old then
	old:Destroy()
end

local screen = create("ScreenGui", playerGui, {

	Name = "CrazyNeighborHUD",

	ResetOnSpawn = false,

	IgnoreGuiInset = false,

	DisplayOrder = 15,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

--==================================================
-- 1. ПАНЕЛЬ БАЛАНСА
--==================================================

local leftContainer = create("Frame", screen, {

	Name = "LeftContainer",

	Position = UDim2.fromOffset(16, 18),

	Size = UDim2.fromOffset(260, 390),

	BackgroundTransparency = 1,

})

local leftScale = create("UIScale", leftContainer, {

	Scale = 1,

})

local moneyPanel = create("Frame", leftContainer, {

	Name = "MoneyPanel",

	Size = UDim2.fromOffset(252, 108),

	BackgroundColor3 = COLORS.Background,

	BackgroundTransparency = 0.045,

	BorderSizePixel = 0,

})

corner(moneyPanel, 18)

local premiumMoneyStroke = stroke(moneyPanel, COLORS.Green, 2)

local moneyAccent = create("Frame", moneyPanel, {

	Position = UDim2.fromOffset(0, 19),

	Size = UDim2.fromOffset(5, 70),

	BackgroundColor3 = COLORS.Green,

	BorderSizePixel = 0,

})

corner(moneyAccent, 4)

local coinBackground = create("Frame", moneyPanel, {

	Position = UDim2.fromOffset(14, 13),

	Size = UDim2.fromOffset(48, 48),

	BackgroundColor3 = Color3.fromRGB(232, 163, 31),

	BorderSizePixel = 0,

})

corner(coinBackground, 30)

stroke(coinBackground, COLORS.Yellow, 2)

local coinInner = create("Frame", coinBackground, {

	Position = UDim2.fromOffset(5, 5),

	Size = UDim2.fromOffset(38, 38),

	BackgroundColor3 = Color3.fromRGB(255, 213, 67),

	BorderSizePixel = 0,

})

corner(coinInner, 30)

local dollar = text(

	coinInner,

	"Dollar",

	"$",

	UDim2.fromScale(0, 0),

	UDim2.fromScale(1, 1),

	27,

	Color3.fromRGB(154, 93, 14)

)

dollar.Font = Enum.Font.GothamBlack

dollar.TextXAlignment = Enum.TextXAlignment.Center

local balanceTitle = text(

	moneyPanel,

	"BalanceTitle",

	"ТВОЙ БАЛАНС",

	UDim2.fromOffset(74, 8),

	UDim2.fromOffset(165, 20),

	12,

	COLORS.Secondary

)

balanceTitle.Font = Enum.Font.GothamBlack

local moneyLabel = text(

	moneyPanel,

	"Money",

	"$0",

	UDim2.fromOffset(73, 26),

	UDim2.fromOffset(165, 37),

	28,

	COLORS.Green

)

moneyLabel.Font = Enum.Font.GothamBlack

moneyLabel.TextStrokeTransparency = 0.65

fitText(moneyLabel, 12, 28)

local moneySeparator = create("Frame", moneyPanel, {

	Position = UDim2.fromOffset(13, 69),

	Size = UDim2.fromOffset(226, 1),

	BackgroundColor3 = COLORS.Border,

	BackgroundTransparency = 0.48,

	BorderSizePixel = 0,

})

local stolenTitle = text(

	moneyPanel,

	"StolenTitle",

	"УКРАДЕНО",

	UDim2.fromOffset(15, 75),

	UDim2.fromOffset(130, 24),

	13,

	COLORS.Secondary

)

local stolenLabel = text(

	moneyPanel,

	"Stolen",

	"0",

	UDim2.fromOffset(131, 74),

	UDim2.fromOffset(105, 26),

	18,

	COLORS.Yellow

)

stolenLabel.Font = Enum.Font.GothamBlack

stolenLabel.TextXAlignment = Enum.TextXAlignment.Right

fitText(stolenLabel, 11, 18)

--==================================================
-- АНИМАЦИЯ ИЗМЕНЕНИЯ БАЛАНСА
--==================================================

--==================================================
-- PREMIUM VIP HUD
--==================================================

local premiumBadge = create("Frame", moneyPanel, {

	Name = "VIPBadge",

	Position = UDim2.fromOffset(194, 8),

	Size = UDim2.fromOffset(44, 19),

	BackgroundColor3 = Color3.fromRGB(255, 201, 49),

	BorderSizePixel = 0,

	Visible = false,

})

corner(premiumBadge, 6)

local premiumBadgeText = text(

	premiumBadge,

	"VIP",

	"VIP",

	UDim2.fromScale(0, 0),

	UDim2.fromScale(1, 1),

	12,

	Color3.fromRGB(94, 55, 12)

)

premiumBadgeText.Font = Enum.Font.GothamBlack

premiumBadgeText.TextXAlignment =
	Enum.TextXAlignment.Center

local saleBonusBadge = text(

	moneyPanel,

	"PremiumSaleBonus",

	"",

	UDim2.fromOffset(15, 101),

	UDim2.fromOffset(222, 23),

	13,

	COLORS.Yellow

)

saleBonusBadge.Font = Enum.Font.GothamBlack

saleBonusBadge.TextXAlignment =
	Enum.TextXAlignment.Center

saleBonusBadge.Visible = false

local premiumBalanceGradient = create(

	"UIGradient",

	premiumMoneyStroke,

	{

		Color = ColorSequence.new({

			ColorSequenceKeypoint.new(
				0,
				Color3.fromRGB(255, 168, 33)
			),

			ColorSequenceKeypoint.new(
				0.5,
				Color3.fromRGB(255, 248, 169)
			),

			ColorSequenceKeypoint.new(
				1,
				Color3.fromRGB(255, 177, 35)
			),

		}),

		Rotation = 20,

		Enabled = false,

	}

)

local premiumGradientTween =
	TweenService:Create(

		premiumBalanceGradient,

		TweenInfo.new(

			4,

			Enum.EasingStyle.Sine,

			Enum.EasingDirection.InOut,

			-1,

			true

		),

		{

			Rotation = 155,

		}

	)

local function updatePremiumBalance()

	local vip =
		player:GetAttribute("Premium_VIP") == true

	local percent = getAttribute(
		"PremiumSalePercent",
		0
	)

	premiumBadge.Visible = vip

	premiumBalanceGradient.Enabled = vip

	premiumMoneyStroke.Color =
		vip and COLORS.White or COLORS.Green

	premiumMoneyStroke.Thickness =
		vip and 3 or 2

	moneyAccent.BackgroundColor3 =
		vip and COLORS.Yellow or COLORS.Green

	balanceTitle.TextColor3 =
		vip and COLORS.Yellow or COLORS.Secondary

	if vip then

		balanceTitle.Text = "VIP БАЛАНС"

		premiumGradientTween:Play()

	else

		balanceTitle.Text = "ТВОЙ БАЛАНС"

		premiumGradientTween:Pause()

	end

	if percent > 0 then

		saleBonusBadge.Text =
			"БОНУС ПРОДАЖИ +" .. percent .. "%"

		saleBonusBadge.Visible = true

		moneyPanel.Size = UDim2.fromOffset(252, 131)

	else

		saleBonusBadge.Visible = false

		moneyPanel.Size = UDim2.fromOffset(252, 108)

	end

	local existingStats =
		leftContainer:FindFirstChild("StatsPanel")

	if existingStats then

		existingStats.Position = UDim2.fromOffset(

			0,

			percent > 0 and 144 or 121

		)

	end

end

player:GetAttributeChangedSignal(
	"Premium_VIP"
):Connect(updatePremiumBalance)

player:GetAttributeChangedSignal(
	"PremiumSalePercent"
):Connect(updatePremiumBalance)

local moneyChange = text(


	moneyPanel,

	"MoneyChange",

	"",

	UDim2.fromOffset(74, 55),

	UDim2.fromOffset(165, 27),

	18,

	COLORS.Green

)

moneyChange.Font = Enum.Font.GothamBlack

moneyChange.TextStrokeTransparency = 0.1

moneyChange.Visible = false

moneyChange.ZIndex = 5

local displayedMoney = create("NumberValue", screen, {

	Name = "DisplayedMoney",

	Value = 0,

})

displayedMoney.Changed:Connect(function(value)

	moneyLabel.Text = formatMoney(value + 0.5)

end)

local function showMoneyChange(difference)

	if difference == 0 then
		return
	end

	moneyChangeVersion += 1

	local version = moneyChangeVersion

	moneyChange.Visible = true

	moneyChange.TextTransparency = 0

	moneyChange.TextStrokeTransparency = 0.1

	moneyChange.Position = UDim2.fromOffset(74, 49)

	if difference > 0 then

		moneyChange.Text = "+"
			.. formatMoney(difference)

		moneyChange.TextColor3 = COLORS.Green

	else

		moneyChange.Text = "-"
			.. formatMoney(math.abs(difference))

		moneyChange.TextColor3 = COLORS.Red

	end

	animate(

		moneyChange,

		0.85,

		{

			Position = UDim2.fromOffset(74, -27),

		}

	)

	task.delay(0.65, function()

		if moneyChangeVersion ~= version then
			return
		end

		animate(

			moneyChange,

			0.35,

			{

				TextTransparency = 1,

				TextStrokeTransparency = 1,

			}

		)

	end)

	task.delay(1.05, function()

		if moneyChangeVersion == version then

			moneyChange.Visible = false

		end

	end)

end

local function updateMoney()

	if not getAttribute("HUD_Ready", false) then
		return
	end

	local amount = getAttribute("HUD_Money", 0)

	local stolen = getAttribute("HUD_Stolen", 0)

	stolenLabel.Text = formatNumber(stolen)

	if lastMoney == nil then

		lastMoney = amount

		displayedMoney.Value = amount

		moneyLabel.Text = formatMoney(amount)

		return

	end

	if amount == lastMoney then
		return
	end

	local difference = amount - lastMoney

	lastMoney = amount

	if moneyTween then

		moneyTween:Cancel()

	end

	moneyTween = animate(

		displayedMoney,

		0.65,

		{Value = amount}

	)

	showMoneyChange(difference)

	local flashColor

	if difference > 0 then

		flashColor = Color3.fromRGB(25, 76, 52)

	else

		flashColor = Color3.fromRGB(78, 31, 42)

	end

	moneyPanel.BackgroundColor3 = flashColor

	animate(

		moneyPanel,

		0.65,

		{BackgroundColor3 = COLORS.Background}

	)

end

--==================================================
-- 2. ХАРАКТЕРИСТИКИ
--==================================================

local statsPanel = create("Frame", leftContainer, {

	Name = "StatsPanel",

	Position = UDim2.fromOffset(0, 121),

	Size = UDim2.fromOffset(252, 248),

	BackgroundColor3 = COLORS.Background,

	BackgroundTransparency = 0.055,

	BorderSizePixel = 0,

	ClipsDescendants = true,

})

corner(statsPanel, 17)

stroke(statsPanel, COLORS.Border, 1.7)

local statsHeader = create("TextButton", statsPanel, {

	Name = "StatsHeader",

	Position = UDim2.fromOffset(0, 0),

	Size = UDim2.fromOffset(252, 44),

	BackgroundTransparency = 1,

	Text = "",

	AutoButtonColor = false,

})

local statsTitle = text(

	statsHeader,

	"Title",

	"ХАРАКТЕРИСТИКИ",

	UDim2.fromOffset(13, 0),

	UDim2.fromOffset(206, 44),

	15,

	COLORS.White

)

statsTitle.Font = Enum.Font.GothamBlack

local foldIcon = text(

	statsHeader,

	"Fold",

	"−",

	UDim2.fromOffset(211, 0),

	UDim2.fromOffset(32, 44),

	25,

	COLORS.Blue

)

foldIcon.Font = Enum.Font.GothamBlack

foldIcon.TextXAlignment = Enum.TextXAlignment.Center

local statRecords = {}

for index, info in ipairs(STAT_INFO) do

	local row = create("Frame", statsPanel, {

		Name = info.Id,

		Position = UDim2.fromOffset(

			10,

			45 + (index - 1) * 49

		),

		Size = UDim2.fromOffset(232, 43),

		BackgroundColor3 = COLORS.Panel,

		BorderSizePixel = 0,

	})

	corner(row, 10)

	local iconBackground = create("Frame", row, {

		Position = UDim2.fromOffset(6, 6),

		Size = UDim2.fromOffset(31, 31),

		BackgroundColor3 = info.Color,

		BackgroundTransparency = 0.78,

		BorderSizePixel = 0,

	})

	corner(iconBackground, 8)

	local icon = text(

		iconBackground,

		"Icon",

		info.Icon,

		UDim2.fromScale(0, 0),

		UDim2.fromScale(1, 1),

		19,

		info.Color

	)

	icon.Font = Enum.Font.GothamBlack

	icon.TextXAlignment = Enum.TextXAlignment.Center

	-- Собственная иконка скорости без Unicode.

	if info.Id == "Speed" then

		local function speedLine(x, y, w, h, rotation)

			local line = create("Frame", iconBackground, {

				AnchorPoint = Vector2.new(0.5, 0.5),

				Position = UDim2.fromScale(x, y),

				Size = UDim2.fromScale(w, h),

				Rotation = rotation,

				BackgroundColor3 = info.Color,

				BorderSizePixel = 0,

			})

			corner(line, 3)

		end

		speedLine(0.49, 0.31, 0.53, 0.12, -53)

		speedLine(0.50, 0.50, 0.47, 0.12, 0)

		speedLine(0.51, 0.69, 0.53, 0.12, -53)

	end

	local name = text(
		row,
		"StatName",


		info.Name,

		UDim2.fromOffset(45, 3),

		UDim2.fromOffset(110, 22),

		13,

		info.Color

	)

	name.Font = Enum.Font.GothamBlack

	local level = text(

		row,

		"Level",

		"0/0",

		UDim2.fromOffset(151, 3),

		UDim2.fromOffset(71, 22),

		14,

		COLORS.White

	)

	level.Font = Enum.Font.GothamBlack

	level.TextXAlignment = Enum.TextXAlignment.Right

	local barBackground = create("Frame", row, {

		Position = UDim2.fromOffset(45, 29),

		Size = UDim2.fromOffset(177, 6),

		BackgroundColor3 = Color3.fromRGB(57, 70, 98),

		BorderSizePixel = 0,

	})

	corner(barBackground, 4)

	local bar = create("Frame", barBackground, {

		Size = UDim2.fromScale(0, 1),

		BackgroundColor3 = info.Color,

		BorderSizePixel = 0,

	})

	corner(bar, 4)

	statRecords[info.Id] = {

		Level = level,

		Bar = bar,

		Color = info.Color,

		Last = nil,

	}

end

local function updateStats()

	for id, record in pairs(statRecords) do

		local level = getAttribute(
			"HUD_" .. id,
			0
		)

		local maximum = getAttribute(
			"HUD_Max_" .. id,
			1
		)

		maximum = math.max(1, maximum)

		local ratio = math.clamp(
			level / maximum,
			0,
			1
		)

		if level >= maximum then

			record.Level.Text = "MAX"

			record.Level.TextColor3 = COLORS.Yellow

			record.Bar.BackgroundColor3 = COLORS.Yellow

		else

			record.Level.Text = string.format(

				"%d / %d",

				level,

				maximum

			)

			record.Level.TextColor3 = COLORS.White

			record.Bar.BackgroundColor3 = record.Color

		end

		if record.Last ~= level then

			animate(

				record.Bar,

				0.45,

				{

					Size = UDim2.fromScale(ratio, 1)

				}

			)

			record.Last = level

		end

	end

end

local function updateStatsFold(instant)

	local height = statsExpanded and 248 or 44

	foldIcon.Text = statsExpanded and "−" or "+"

	if instant then

		statsPanel.Size = UDim2.fromOffset(
			252,
			height
		)

	else

		animate(

			statsPanel,

			0.3,

			{

				Size = UDim2.fromOffset(
					252,
					height
				)

			}

		)

	end

end

statsHeader.Activated:Connect(function()

	statsExpanded = not statsExpanded

	updateStatsFold(false)

end)

updateStatsFold(true)

--==================================================
-- 3. ИНТЕРФЕЙС ДОБЫЧИ
--==================================================

local lootPanel = create("Frame", screen, {

	Name = "LootPanel",

	AnchorPoint = Vector2.new(1, 0),

	Position = UDim2.new(1, -16, 0, 65),

	Size = UDim2.fromOffset(274, 350),

	BackgroundColor3 = COLORS.Background,

	BackgroundTransparency = 0.04,

	BorderSizePixel = 0,

	Visible = false,

})

corner(lootPanel, 18)

stroke(lootPanel, COLORS.Purple, 2)

local lootScale = create("UIScale", lootPanel, {

	Scale = 1,

})

local lootTitle = text(

	lootPanel,

	"Title",

	"ДОБЫЧА",

	UDim2.fromOffset(15, 8),

	UDim2.fromOffset(166, 35),

	20,

	COLORS.White

)

lootTitle.Font = Enum.Font.GothamBlack

local capacityBadge = create("Frame", lootPanel, {

	Position = UDim2.fromOffset(191, 10),

	Size = UDim2.fromOffset(68, 31),

	BackgroundColor3 = Color3.fromRGB(100, 61, 164),

	BorderSizePixel = 0,

})

corner(capacityBadge, 10)

local capacityLabel = text(

	capacityBadge,

	"Capacity",

	"0/1",

	UDim2.fromScale(0, 0),

	UDim2.fromScale(1, 1),

	17,

	COLORS.White

)

capacityLabel.Font = Enum.Font.GothamBlack

capacityLabel.TextXAlignment = Enum.TextXAlignment.Center

local lootRows = {}

for index = 1, 4 do

	local row = create("Frame", lootPanel, {

		Name = "Loot_" .. index,

		Position = UDim2.fromOffset(

			11,

			51 + (index - 1) * 56

		),

		Size = UDim2.fromOffset(252, 50),

		BackgroundColor3 = COLORS.Panel,

		BorderSizePixel = 0,

		Visible = false,

	})

	corner(row, 11)

	local accent = create("Frame", row, {

		Position = UDim2.fromOffset(5, 8),

		Size = UDim2.fromOffset(4, 34),

		BackgroundColor3 = COLORS.White,

		BorderSizePixel = 0,

	})

	corner(accent, 4)

	local name = text(

		row,

		"ItemName",

		"Предмет",

		UDim2.fromOffset(16, 3),

		UDim2.fromOffset(157, 24),

		15,

		COLORS.White

	)

	name.Font = Enum.Font.GothamBlack

	fitText(name, 9, 15)

	local rarity = text(

		row,

		"Rarity",

		"Обычный",

		UDim2.fromOffset(16, 26),

		UDim2.fromOffset(157, 18),

		12,

		COLORS.Secondary

	)

	fitText(rarity, 9, 12)

	local price = text(

		row,

		"Price",

		"$0",

		UDim2.fromOffset(172, 3),

		UDim2.fromOffset(70, 24),

		16,

		COLORS.Green

	)

	price.Font = Enum.Font.GothamBlack

	price.TextXAlignment = Enum.TextXAlignment.Right

	fitText(price, 10, 16)

	local weight = text(

		row,

		"Weight",

		"Вес: 0",

		UDim2.fromOffset(164, 26),

		UDim2.fromOffset(78, 18),

		11,

		COLORS.Orange

	)

	weight.TextXAlignment = Enum.TextXAlignment.Right

	lootRows[index] = {

		Frame = row,

		Name = name,

		Rarity = rarity,

		Price = price,

		Weight = weight,

		Accent = accent,

	}

end

--==================================================
-- ИТОГОВАЯ СТОИМОСТЬ И ВЕС
--==================================================

local lootSummary = create("Frame", lootPanel, {

	Name = "Summary",

	Position = UDim2.fromOffset(11, 221),

	Size = UDim2.fromOffset(252, 80),

	BackgroundColor3 = COLORS.Panel,

	BorderSizePixel = 0,

})

corner(lootSummary, 11)

local totalTitle = text(

	lootSummary,

	"TotalTitle",

	"СТОИМОСТЬ",

	UDim2.fromOffset(11, 4),

	UDim2.fromOffset(126, 27),

	14,

	COLORS.Secondary

)

local totalPrice = text(

	lootSummary,

	"TotalPrice",

	"$0",

	UDim2.fromOffset(128, 3),

	UDim2.fromOffset(111, 28),

	20,

	COLORS.Green

)

totalPrice.Font = Enum.Font.GothamBlack

totalPrice.TextXAlignment = Enum.TextXAlignment.Right

fitText(totalPrice, 11, 20)

local totalWeight = text(

	lootSummary,

	"TotalWeight",

	"Общий вес: 0",

	UDim2.fromOffset(11, 31),

	UDim2.fromOffset(230, 20),

	13,

	COLORS.Orange

)

local speedPenalty = text(

	lootSummary,

	"SpeedPenalty",

	"Замедление: 0",

	UDim2.fromOffset(11, 53),

	UDim2.fromOffset(230, 20),

	13,

	COLORS.Blue

)

--==================================================
-- КНОПКА БРОСКА
--==================================================

local premiumLootBonus = text(

	lootSummary,

	"PremiumBonus",

	"",

	UDim2.fromOffset(11, 76),

	UDim2.fromOffset(230, 21),

	13,

	COLORS.Yellow

)

premiumLootBonus.Font = Enum.Font.GothamBlack

premiumLootBonus.Visible = false

local premiumLootFinal = text(

	lootSummary,

	"PremiumFinal",

	"",

	UDim2.fromOffset(11, 99),

	UDim2.fromOffset(230, 25),

	16,

	COLORS.Green

)

premiumLootFinal.Font = Enum.Font.GothamBlack

premiumLootFinal.Visible = false

fitText(premiumLootFinal, 10, 16)

local dropButton = create("TextButton", lootPanel, {


	Name = "DropButton",

	Position = UDim2.fromOffset(11, 311),

	Size = UDim2.fromOffset(252, 43),

	BackgroundColor3 = Color3.fromRGB(196, 60, 75),

	BorderSizePixel = 0,

	Text = "[ G ] БРОСИТЬ ПРЕДМЕТ",

	TextColor3 = COLORS.White,

	TextSize = 15,

	Font = Enum.Font.GothamBlack,

	AutoButtonColor = true,

})

corner(dropButton, 12)

stroke(

	dropButton,

	Color3.fromRGB(255, 118, 126),

	1.5

)

dropButton.Activated:Connect(function()

	if player:GetAttribute("IsCaught")
		or player:GetAttribute("IsHidden") then

		return

	end

	if os.clock() - lastDrop < 0.5 then
		return
	end

	lastDrop = os.clock()

	DropLoot:FireServer()

end)

--==================================================
-- ОБНОВЛЕНИЕ ДОБЫЧИ
--==================================================

local function refreshLoot()

	local items = hudData.Items or {}

	local count = math.clamp(#items, 0, 4)

	local maxCarry = getAttribute(
		"MaxCarry",
		hudData.MaxCarry or getAttribute(
			"HUD_MaxCarry",
			1
		)
	)

	maxCarry = math.clamp(maxCarry, 1, 4)


	capacityLabel.Text = string.format(

		"%d/%d",

		count,

		maxCarry

	)

	if count >= maxCarry then

		capacityBadge.BackgroundColor3 =
			Color3.fromRGB(181, 116, 37)

	else

		capacityBadge.BackgroundColor3 =
			Color3.fromRGB(100, 61, 164)

	end

	local calculatedPrice = 0

	local calculatedWeight = 0

	for index, row in ipairs(lootRows) do

		local item = items[index]

		if item then

			local rarityConfig = LootConfig.Rarities[
			item.Rarity
			]

			local rarityColor = rarityConfig
				and rarityConfig.Color or COLORS.White

			row.Frame.Visible = true

			row.Name.Text = item.Name or item.Id

			row.Name.TextColor3 = COLORS.White

			row.Price.Text = formatMoney(item.Price or 0)

			row.Weight.Text = "Вес: "
				.. tostring(item.Weight or 0)

			row.Rarity.Text = rarityConfig
				and rarityConfig.DisplayName
				or tostring(item.Rarity)

			row.Rarity.TextColor3 = rarityColor

			row.Accent.BackgroundColor3 = rarityColor

			calculatedPrice += item.Price or 0

			calculatedWeight += item.Weight or 0

		else

			row.Frame.Visible = false

		end

	end

	local strength = getAttribute(
		"HUD_StrengthBonus",
		0
	)

	local penalty = math.max(
		0,
		calculatedWeight - strength
	)

	totalPrice.Text = formatMoney(calculatedPrice)

	totalWeight.Text = "Общий вес: "
		.. calculatedWeight

	if penalty > 0 then

		speedPenalty.Text = "Штраф веса: −"
			.. penalty
			.. " к скорости"

		speedPenalty.TextColor3 = COLORS.Orange

	else

		speedPenalty.Text = "Вес компенсирован силой"

		speedPenalty.TextColor3 = COLORS.Green

	end

	local summaryY = 51 + count * 56

	lootSummary.Position = UDim2.fromOffset(
		11,
		summaryY
	)

	local bonusPercent = getAttribute(
		"PremiumSalePercent",
		0
	)

	local premiumBonus = getAttribute(
		"CarryPremiumBonus",
		hudData.PremiumBonus or 0
	)

	local premiumTotal = getAttribute(
		"CarryPrice",
		hudData.TotalPrice or calculatedPrice
	)

	local hasPremiumBonus =
		bonusPercent > 0 and count > 0

	premiumLootBonus.Visible = hasPremiumBonus

	premiumLootFinal.Visible = hasPremiumBonus

	if hasPremiumBonus then

		premiumLootBonus.Text = string.format(

			"Бонус +%d%%: +%s",

			bonusPercent,

			formatMoney(premiumBonus)

		)

		premiumLootFinal.Text =
			"ПРИ ПРОДАЖЕ: " .. formatMoney(premiumTotal)

	end

	local summaryHeight =
		hasPremiumBonus and 130 or 80

	lootSummary.Size = UDim2.fromOffset(
		252,
		summaryHeight
	)

	local bottomY = summaryY + summaryHeight + 10


	-- На телефоне у нас уже есть DROP
	-- от существующего LootControls.

	dropButton.Visible = not UIS.TouchEnabled

	dropButton.Position = UDim2.fromOffset(
		11,
		bottomY
	)

	local height

	if UIS.TouchEnabled then

		height = summaryY + summaryHeight + 12

	else

		height = bottomY + 54

	end

	lootPanel.Size = UDim2.fromOffset(
		274,
		height
	)

	lootPanel.Visible = count > 0
		and not shopOpen
		and not player:GetAttribute("IsHidden")
		and not player:GetAttribute("IsCaught")

end

--==================================================
-- ПОЛУЧЕНИЕ ДАННЫХ ИЗ LOOT MANAGER
--==================================================

UpdateHUD.OnClientEvent:Connect(function(data)

	if typeof(data) ~= "table" then
		return
	end

	if typeof(data.Items) ~= "table" then
		return
	end

	hudData = data

	refreshLoot()

end)

--==================================================
-- ВОССТАНОВЛЕНИЕ НАЧАЛЬНОГО ИНТЕРФЕЙСА
-- Если первое событие пришло до запуска GUI
--==================================================

local function recoverCarriedItems()

	local character = player.Character

	if not character then
		return
	end

	local expected = getAttribute("CarryCount", 0)

	if expected == 0 then

		hudData.Items = {}

		refreshLoot()

		return

	end

	if #hudData.Items == expected then
		return
	end

	local found = {}

	for _, model in ipairs(character:GetChildren()) do

		if model:IsA("Model") and model.PrimaryPart then

			local weld = model.PrimaryPart:FindFirstChild(
				"CarryWeld"
			)

			local item = LootConfig.Items[model.Name]

			if weld and item then

				table.insert(found, {

					Id = model.Name,

					Name = item.Name,

					Price = item.Price,

					Weight = item.WeightSlowdown,

					Rarity = item.Rarity,

				})

			end

		end

	end

	if #found == expected then

		hudData.Items = found

		refreshLoot()

	end

end

player:GetAttributeChangedSignal(
	"CarryCount"
):Connect(function()

	task.delay(0.2, recoverCarriedItems)

end)

--==================================================
-- 4. ИНДИКАТОР ОПАСНОСТИ
--==================================================

local dangerPanel = create("Frame", screen, {

	Name = "DangerPanel",

	AnchorPoint = Vector2.new(0.5, 0),

	Position = UDim2.new(0.5, 0, 0, 15),

	Size = UDim2.fromOffset(340, 79),

	BackgroundColor3 = COLORS.Background,

	BackgroundTransparency = 0.06,

	BorderSizePixel = 0,

	Visible = false,

})

corner(dangerPanel, 17)

local dangerStroke = stroke(

	dangerPanel,

	COLORS.Green,

	2

)

local dangerScale = create("UIScale", dangerPanel, {

	Scale = 1,

})

local dangerIconBox = create("Frame", dangerPanel, {

	Position = UDim2.fromOffset(12, 12),

	Size = UDim2.fromOffset(54, 54),

	BackgroundColor3 = COLORS.Green,

	BorderSizePixel = 0,

})

corner(dangerIconBox, 15)

local dangerIcon = text(

	dangerIconBox,

	"Icon",

	"!",

	UDim2.fromScale(0, 0),

	UDim2.fromScale(1, 1),

	32,

	COLORS.Background

)

dangerIcon.Font = Enum.Font.GothamBlack

dangerIcon.TextXAlignment = Enum.TextXAlignment.Center

local dangerTitle = text(

	dangerPanel,

	"DangerTitle",

	"БЕЗОПАСНО",

	UDim2.fromOffset(77, 10),

	UDim2.fromOffset(250, 27),

	18,

	COLORS.Green

)

dangerTitle.Font = Enum.Font.GothamBlack

fitText(dangerTitle, 11, 18)

local dangerSubtitle = text(

	dangerPanel,

	"DangerSubtitle",

	"Борис тебя не видит",

	UDim2.fromOffset(78, 38),

	UDim2.fromOffset(249, 21),

	14,

	COLORS.Secondary

)

fitText(dangerSubtitle, 10, 14)

local dangerBarBackground = create("Frame", dangerPanel, {

	Position = UDim2.fromOffset(78, 64),

	Size = UDim2.fromOffset(247, 5),

	BackgroundColor3 = COLORS.Card,

	BorderSizePixel = 0,

})

corner(dangerBarBackground, 5)

local dangerBar = create("Frame", dangerBarBackground, {

	Size = UDim2.fromScale(0.1, 1),

	BackgroundColor3 = COLORS.Green,

	BorderSizePixel = 0,

})

corner(dangerBar, 5)

--==================================================
-- КРАСНОЕ СВЕЧЕНИЕ ПО КРАЯМ ЭКРАНА
--==================================================

local edgeEffects = {}

local function createEdge(name, position, size, rotation)

	local edge = create("Frame", screen, {

		Name = name,

		Position = position,

		Size = size,

		BackgroundColor3 = COLORS.Red,

		BackgroundTransparency = 1,

		BorderSizePixel = 0,

		ZIndex = 0,

		Active = false,

	})

	create("UIGradient", edge, {

		Rotation = rotation,

		Transparency = NumberSequence.new({

			NumberSequenceKeypoint.new(0, 0),

			NumberSequenceKeypoint.new(1, 1),

		}),

	})

	table.insert(edgeEffects, edge)

end

createEdge(

	"LeftDanger",

	UDim2.fromScale(0, 0),

	UDim2.fromScale(0.12, 1),

	0

)

createEdge(

	"RightDanger",

	UDim2.fromScale(0.88, 0),

	UDim2.fromScale(0.12, 1),

	180

)

createEdge(

	"TopDanger",

	UDim2.fromScale(0, 0),

	UDim2.fromScale(1, 0.12),

	90

)

createEdge(

	"BottomDanger",

	UDim2.fromScale(0, 0.88),

	UDim2.fromScale(1, 0.12),

	270

)

local function updateEdges(strength)

	for _, edge in ipairs(edgeEffects) do

		edge.BackgroundTransparency = math.clamp(

			1 - strength,

			0,

			1

		)

	end

end

--==================================================
-- ПРОВЕРКА ТЕРРИТОРИИ
--==================================================

local function isInsideTerritory(position)

	local map = workspace:FindFirstChild("Map")

	local house = map and map:FindFirstChild(
		"NeighborHouse"
	)

	local territory = house and house:FindFirstChild(
		"Territory"
	)

	if not territory then
		return false
	end

	local relative = territory.CFrame:PointToObjectSpace(
		position
	)

	local half = territory.Size / 2

	return math.abs(relative.X) <= half.X
		and math.abs(relative.Y) <= half.Y
		and math.abs(relative.Z) <= half.Z

end

--==================================================
-- СОСТОЯНИЯ БОРИСА
--==================================================

local function setDanger(
	stateId,
	title,
	subtitle,
	icon,
	color,
	ratio
)

	dangerPanel.Visible = true

	dangerTitle.Text = title

	dangerSubtitle.Text = subtitle

	dangerIcon.Text = icon

	dangerTitle.TextColor3 = color

	dangerStroke.Color = color

	dangerIconBox.BackgroundColor3 = color

	dangerBar.BackgroundColor3 = color

	dangerBar.Size = UDim2.fromScale(

		math.clamp(ratio, 0.02, 1),

		1

	)

	if lastDanger ~= stateId then

		lastDanger = stateId

		dangerPanel.BackgroundColor3 = color:Lerp(
			COLORS.Background,
			0.65
		)

		animate(

			dangerPanel,

			0.5,

			{

				BackgroundColor3 = COLORS.Background

			}

		)

	end

end

local function hideDanger()

	dangerPanel.Visible = false

	lastDanger = ""

	updateEdges(0)

end

local function updateDanger()

	if shopOpen then

		hideDanger()

		return

	end

	if player:GetAttribute("IsCaught") then

		hideDanger()

		return

	end

	local character = player.Character

	local root = character
		and character:FindFirstChild("HumanoidRootPart")

	if not root then

		hideDanger()

		return

	end

	local npc = workspace:FindFirstChild("Neighbor")

	local npcRoot = npc
		and npc:FindFirstChild("HumanoidRootPart")

	if not npc or not npcRoot then

		hideDanger()

		return

	end

	if not isInsideTerritory(root.Position) then

		hideDanger()

		return

	end

	local state = npc:GetAttribute("State") or "Patrol"

	local targetId = npc:GetAttribute("TargetUserId") or 0

	local angry = npc:GetAttribute("Angry") == true

	local distance = (
		npcRoot.Position - root.Position
	).Magnitude

	local roundedDistance = math.floor(distance + 0.5)

	local dangerRatio = math.clamp(

		1 - distance / 65,

		0.06,

		1

	)

	if player:GetAttribute("IsHidden") then

		setDanger(

			"Hidden",

			"ТЫ СПРЯТАЛСЯ",

			"Не выходи слишком рано",

			"✓",

			COLORS.Green,

			0.08

		)

		updateEdges(0)

		return

	end

	if state == "Stunned" then

		setDanger(

			"Stunned",

			"БОРИС ОГЛУШЁН!",

			"Используй этот момент!",

			"★",

			COLORS.Yellow,

			0.12

		)

		updateEdges(0)

		return

	end

	if state == "Chase" and targetId == player.UserId then

		local pulse = (
			math.sin(os.clock() * 6) + 1
		) * 0.5

		if angry then

			setDanger(

				"Angry",

				"БОРИС В ЯРОСТИ!",

				"Расстояние: "
					.. roundedDistance
					.. " студ.",

				"!!",

				Color3.fromRGB(255, 56, 46),

				dangerRatio

			)

			updateEdges(0.21 + pulse * 0.15)

		else

			setDanger(

				"Chase",

				"БОРИС ТЕБЯ ЗАМЕТИЛ!",

				"Расстояние: "
					.. roundedDistance
					.. " студ.",

				"!",

				COLORS.Red,

				dangerRatio

			)

			updateEdges(0.10 + pulse * 0.11)

		end

		return

	end

	updateEdges(0)

	if state == "Chase" and targetId ~= player.UserId then

		setDanger(

			"OtherChase",

			"БОРИС ОТВЛЕЧЁН",

			"Он преследует другого игрока",

			">",

			COLORS.Blue,

			0.18

		)

	elseif state == "Search" then

		setDanger(

			"Search",

			"БОРИС ЧТО-ТО ИЩЕТ",

			"Двигайся осторожно",

			"?",

			COLORS.Orange,

			math.max(0.35, dangerRatio)

		)

	elseif state == "Investigate" then

		setDanger(

			"Investigate",

			"БОРИС ОТВЛЁКСЯ",

			"Он проверяет будильник",

			"?",

			COLORS.Blue,

			0.2

		)

	elseif state == "Attack" then

		setDanger(

			"Attack",

			"БОРИС КОГО-ТО ПОЙМАЛ",

			"Используй момент!",

			"!",

			COLORS.Yellow,

			0.4

		)

	elseif distance < 18 then

		setDanger(

			"Close",

			"БОРИС РЯДОМ",

			"Не шуми и не попадайся на глаза",

			"!",

			COLORS.Yellow,

			dangerRatio

		)

	else

		setDanger(

			"Patrol",

			"БОРИС ПАТРУЛИРУЕТ",

			"Ты пока не обнаружен",

			"✓",

			COLORS.Green,

			0.1

		)

	end

end

--==================================================
-- АДАПТАЦИЯ ПОД РАЗМЕР ЭКРАНА
--==================================================

local function updateLayout()

	local camera = workspace.CurrentCamera

	if not camera then
		return
	end

	local size = camera.ViewportSize

	local width = size.X

	local height = size.Y

	currentScale = math.clamp(

		math.min(

			width / 1200,

			height / 720,

			1

		),

		0.5,

		1

	)

	if UIS.TouchEnabled then

		currentScale = math.min(

			currentScale,

			0.72

		)

	end

	leftScale.Scale = currentScale

	lootScale.Scale = currentScale

	local dangerWidthScale = math.max(

		0.36,

		(width - 550 * currentScale - 65) / 340

	)

	dangerScale.Scale = math.min(

		currentScale,

		dangerWidthScale,

		1

	)

	if UIS.TouchEnabled then

		leftContainer.Position = UDim2.fromOffset(
			9,
			8
		)

		lootPanel.Position = UDim2.new(
			1, -9, 0, 45
		)

		dangerPanel.Position = UDim2.new(
			0.5, 0, 0, 8
		)

	else

		leftContainer.Position = UDim2.fromOffset(
			16,
			18
		)

		lootPanel.Position = UDim2.new(
			1, -16, 0, 65
		)

		dangerPanel.Position = UDim2.new(
			0.5, 0, 0, 15
		)

	end

	-- Узкий вертикальный экран.

	if width < 600 and width < height then

		leftScale.Scale = 0.58

		lootScale.Scale = 0.6

		dangerScale.Scale = math.min(
			0.73,
			(width - 30) / 340
		)

		dangerPanel.Position = UDim2.new(
			0.5,
			0,
			0,
			6
		)

		leftContainer.Position = UDim2.fromOffset(
			8,
			76
		)

		lootPanel.Position = UDim2.new(
			1,
			-8,
			0,
			76
		)

	end

end

local cameraConnection

-- Обновление интерфейса после изменения пропусков.

for _, premiumAttribute in ipairs({

	"MaxCarry",

	"CarryPrice",

	"CarryPremiumBonus",

	"PremiumSalePercent",

	"Premium_BigBackpack",

	}) do

	player:GetAttributeChangedSignal(
		premiumAttribute
	):Connect(refreshLoot)

end

updatePremiumBalance()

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
-- ПРОГРЕСС: УРОВЕНЬ И ПЕРЕРОЖДЕНИЕ (ЭТАП 13)
--==================================================

local TS = game:GetService("TweenService")

local ProgressSync = Remotes:WaitForChild("ProgressSync")

local RequestRebirth = Remotes:WaitForChild("RequestRebirth")

local chipData = {

	Level = 1,

	XP = 0,

	XPNeeded = 40,

	RankName = "Мелкий воришка",

	Rebirths = 0,

	RebirthPercent = 0,

	CanRebirth = false,

}

local chip = create("Frame", screen, {

	Name = "LevelChip",

	AnchorPoint = Vector2.new(0.5, 0),

	Position = UDim2.new(0.5, 0, 0, 100),

	Size = UDim2.fromOffset(260, 64),

	BackgroundColor3 = COLORS.Background,

	Visible = false,

})

corner(chip, 14)

stroke(chip, COLORS.Purple, 2)

local chipRank = create("TextLabel", chip, {

	Position = UDim2.fromOffset(10, 7),

	Size = UDim2.fromOffset(240, 20),

	BackgroundTransparency = 1,

	Text = "УР. 1 · МЕЛКИЙ ВОРИШКА",

	TextColor3 = COLORS.White,

	TextSize = 15,

	Font = Enum.Font.GothamBlack,

	TextXAlignment = Enum.TextXAlignment.Left,

})

local xpBack = create("Frame", chip, {

	Position = UDim2.fromOffset(10, 33),

	Size = UDim2.fromOffset(186, 16),

	BackgroundColor3 = COLORS.Panel,

})

corner(xpBack, 8)

local xpFill = create("Frame", xpBack, {

	Size = UDim2.fromScale(0, 1),

	BackgroundColor3 = COLORS.Green,

})

corner(xpFill, 8)

local xpLabel = create("TextLabel", chip, {

	Position = UDim2.fromOffset(202, 33),

	Size = UDim2.fromOffset(52, 16),

	BackgroundTransparency = 1,

	Text = "0/40",

	TextColor3 = COLORS.Secondary,

	TextSize = 12,

	Font = Enum.Font.GothamBold,

	TextXAlignment = Enum.TextXAlignment.Left,

})

local rebirthButton = create("TextButton", screen, {

	Name = "RebirthButton",

	AnchorPoint = Vector2.new(0, 0.5),

	Position = UDim2.new(0.5, 144, 0, 132),

	Size = UDim2.fromOffset(172, 40),

	BackgroundColor3 = COLORS.Green,

	Text = "ПЕРЕРОЖДЕНИЕ",

	TextColor3 = COLORS.Background,

	TextSize = 16,

	Font = Enum.Font.GothamBlack,

	Visible = false,

})

corner(rebirthButton, 12)

local levelFlash = create("TextLabel", screen, {

	Name = "LevelFlash",

	AnchorPoint = Vector2.new(0.5, 0),

	Position = UDim2.new(0.5, 0, 0, 186),

	Size = UDim2.fromOffset(700, 60),

	BackgroundTransparency = 1,

	Text = "",

	TextColor3 = COLORS.Yellow,

	TextSize = 40,

	Font = Enum.Font.GothamBlack,

	TextStrokeColor3 = COLORS.Background,

	TextStrokeTransparency = 0.35,

	Visible = false,

})

-- Затемнение под попапом перерождения

local rebirthShade = create("Frame", screen, {

	Name = "RebirthShade",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(0, 0, 0),

	BackgroundTransparency = 0.55,

	Active = true,

	Visible = false,

	ZIndex = 29,

})

local rebirthPopup = create("Frame", screen, {

	Name = "RebirthPopup",

	AnchorPoint = Vector2.new(0.5, 0.5),

	Position = UDim2.fromScale(0.5, 0.5),

	Size = UDim2.fromOffset(470, 330),

	BackgroundColor3 = COLORS.Background,

	Visible = false,

	ZIndex = 30,

})

corner(rebirthPopup, 18)

stroke(rebirthPopup, COLORS.Purple, 2)

local popupTitle = create("TextLabel", rebirthPopup, {

	Position = UDim2.fromOffset(0, 16),

	Size = UDim2.new(1, 0, 0, 34),

	BackgroundTransparency = 1,

	Text = "ПЕРЕРОЖДЕНИЕ",

	TextColor3 = COLORS.Yellow,

	TextSize = 28,

	Font = Enum.Font.GothamBlack,

	ZIndex = 31,

})

local popupInfo = create("TextLabel", rebirthPopup, {

	Position = UDim2.fromOffset(24, 60),

	Size = UDim2.new(1, -48, 0, 140),

	BackgroundTransparency = 1,

	Text = "",

	TextColor3 = COLORS.Secondary,

	TextSize = 16,

	Font = Enum.Font.Gotham,

	TextXAlignment = Enum.TextXAlignment.Left,

	TextYAlignment = Enum.TextYAlignment.Top,

	TextWrapped = true,

	ZIndex = 31,

})

local popupBonus = create("TextLabel", rebirthPopup, {

	Position = UDim2.fromOffset(24, 212),

	Size = UDim2.new(1, -48, 0, 30),

	BackgroundTransparency = 1,

	Text = "",

	TextColor3 = COLORS.Green,

	TextSize = 18,

	Font = Enum.Font.GothamBlack,

	ZIndex = 31,

})

local popupConfirm = create("TextButton", rebirthPopup, {

	Position = UDim2.fromOffset(24, 262),

	Size = UDim2.fromOffset(200, 50),

	BackgroundColor3 = COLORS.Green,

	Text = "ДА, ПЕРЕРОЖДАТЬСЯ",

	TextColor3 = COLORS.Background,

	TextSize = 17,

	Font = Enum.Font.GothamBlack,

	ZIndex = 31,

})

corner(popupConfirm, 12)

local popupCancel = create("TextButton", rebirthPopup, {

	Position = UDim2.fromOffset(246, 262),

	Size = UDim2.fromOffset(200, 50),

	BackgroundColor3 = COLORS.Panel,

	Text = "ОТМЕНА",

	TextColor3 = COLORS.White,

	TextSize = 17,

	Font = Enum.Font.GothamBold,

	ZIndex = 31,

})

corner(popupCancel, 12)

local function renderChip()

	chipRank.Text = "УР. " .. chipData.Level .. " · "
		.. string.upper(chipData.RankName)

	local ratio = chipData.XPNeeded > 0

		and math.clamp(

			chipData.XP / chipData.XPNeeded,

			0,

			1

		)

		or 0

	xpFill.Size = UDim2.fromScale(ratio, 1)

	xpLabel.Text = chipData.XP .. "/" .. chipData.XPNeeded

	rebirthButton.Visible = chipData.CanRebirth
		and chip.Visible

	player:SetAttribute(

		"RebirthSalePercent",

		chipData.RebirthPercent

	)

end

ProgressSync.OnClientEvent:Connect(function(data)

	if type(data) ~= "table" then

		return

	end

	local oldLevel = chipData.Level

	if type(data.Level) == "number" then

		chipData.Level = data.Level

	end

	if type(data.XP) == "number" then

		chipData.XP = data.XP

	end

	if type(data.XPNeeded) == "number" then

		chipData.XPNeeded = data.XPNeeded

	end

	if type(data.RankName) == "string" then

		chipData.RankName = data.RankName

	end

	if type(data.Rebirths) == "number" then

		chipData.Rebirths = data.Rebirths

	end

	if type(data.RebirthPercent) == "number" then

		chipData.RebirthPercent = data.RebirthPercent

	end

	if type(data.CanRebirth) == "boolean" then

		chipData.CanRebirth = data.CanRebirth

	end

	renderChip()

	-- Вспышка нового уровня

	if chipData.Level > oldLevel then

		levelFlash.Text = "НОВЫЙ УРОВЕНЬ "

			.. chipData.Level .. "!"

		levelFlash.Visible = true

		levelFlash.TextTransparency = 0

		levelFlash.Position = UDim2.new(0.5, 0, 0, 186)

		TS:Create(

			levelFlash,

			TweenInfo.new(

				0.9,

				Enum.EasingStyle.Quad,

				Enum.EasingDirection.Out,

				0,

				false,

				0.8

			),

			{

				TextTransparency = 1,

				Position = UDim2.new(0.5, 0, 0, 156),

			}

		):Play()

		task.delay(2, function()

			levelFlash.Visible = false

		end)

	end

end)

rebirthButton.Activated:Connect(function()

	popupInfo.Text =

		"• Уровень и опыт → сброс\n"

		.. "• Деньги → сброс\n"

		.. "• Улучшения → стартовые\n\n"

		.. "СОХРАНЯЮТСЯ: гаджеты, донат, коллекция,\n"

		.. "достижения, титулы, статистика"

	popupBonus.Text = "БОНУС К ПРОДАЖЕ: +"

		.. (chipData.RebirthPercent + 10)

		.. "% ЗА КАЖДОЕ ПЕРЕРОЖДЕНИЕ"

	rebirthShade.Visible = true

	rebirthPopup.Visible = true

end)

popupConfirm.Activated:Connect(function()

	RequestRebirth:FireServer()

	rebirthShade.Visible = false

	rebirthPopup.Visible = false

end)

popupCancel.Activated:Connect(function()

	rebirthShade.Visible = false

	rebirthPopup.Visible = false

end)

renderChip()

task.delay(3, function()

	ProgressSync:FireServer()

end)

--==================================================
-- ОТСЛЕЖИВАНИЕ МАГАЗИНА
--==================================================

local function checkShop()

	local gadgetGui = playerGui:FindFirstChild(
		"GadgetInterface"
	)

	local window = gadgetGui and gadgetGui:FindFirstChild(
		"GadgetShop"
	)

	local opened = window
		and window.Visible
		and gadgetGui.Enabled
		or false

	opened = opened
		or player:GetAttribute("PremiumShopOpen") == true
		or player:GetAttribute("MainMenuOpen") == true
		or player:GetAttribute("RewardsMenuOpen") == true

	chip.Visible = not opened

	rebirthButton.Visible = not opened

		and chipData.CanRebirth

	if opened then

		rebirthShade.Visible = false

		rebirthPopup.Visible = false

	end

	if opened == shopOpen then

		return
	end

	shopOpen = opened

	leftContainer.Visible = not opened

	if opened then

		lootPanel.Visible = false

		hideDanger()

	else

		refreshLoot()

	end

end

--==================================================
-- СИНХРОНИЗАЦИЯ АТРИБУТОВ
--==================================================

for _, name in ipairs({

	"HUD_Money",

	"HUD_Stolen",

	"HUD_Ready",

	}) do

	player:GetAttributeChangedSignal(name):Connect(
		updateMoney
	)

end

for _, info in ipairs(STAT_INFO) do

	player:GetAttributeChangedSignal(

		"HUD_" .. info.Id

	):Connect(updateStats)

	player:GetAttributeChangedSignal(

		"HUD_Max_" .. info.Id

	):Connect(updateStats)

end

for _, name in ipairs({

	"HUD_MaxCarry",

	"HUD_StrengthBonus",

	"IsHidden",

	"IsCaught",

	}) do

	player:GetAttributeChangedSignal(name):Connect(
		refreshLoot
	)

end

player:GetAttributeChangedSignal(
	"HUD_Ready"
):Connect(function()

	updateStats()

	refreshLoot()

end)

player.CharacterAdded:Connect(function()

	hudData.Items = {}

	refreshLoot()

	task.delay(0.7, recoverCarriedItems)

end)

--==================================================
-- ОБНОВЛЕНИЕ ОПАСНОСТИ
-- Не используем RenderStepped.
--==================================================

task.spawn(function()

	while screen.Parent do

		checkShop()

		updateDanger()

		task.wait(0.12)

	end

end)

--==================================================
-- ПЕРВЫЙ ЗАПУСК
--==================================================

updateMoney()

updateStats()

refreshLoot()

updateLayout()

task.delay(0.5, recoverCarriedItems)

print("==========================================")
print("[HUDController] Интерфейс запущен")
print("[HUDController] Баланс готов")
print("[HUDController] Характеристики готовы")
print("[HUDController] Добыча готова")
print("[HUDController] Индикатор опасности готов")
print("[HUDController V2] Premium HUD готов")
print("[HUDController V2] Скрытие: меню, магазины, награды")
print("[HUDController V2] Маркер: CRAZY_NEIGHBOR_PREMIUM_11_9_4")
print("==========================================")