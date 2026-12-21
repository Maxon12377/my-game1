--==================================================
-- GARAGE STYLE CONTROLLER V1
--==================================================

local Players = game:GetService("Players")

local RS = game:GetService("ReplicatedStorage")

local TweenService = game:GetService("TweenService")

local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local Styles = require(

	RS:WaitForChild("Modules")
		:WaitForChild("GarageStylesConfig")

)

local remote = RS:WaitForChild("Remotes")
	:WaitForChild("SelectGarageStyle")

local C = {

	Background = Color3.fromRGB(16, 21, 36),

	Panel = Color3.fromRGB(32, 41, 65),

	White = Color3.fromRGB(255, 255, 255),

	Muted = Color3.fromRGB(181, 193, 219),

	Gold = Color3.fromRGB(255, 212, 68),

	Green = Color3.fromRGB(39, 187, 107),

	Purple = Color3.fromRGB(140, 76, 230),

	Red = Color3.fromRGB(223, 68, 89),

	Gray = Color3.fromRGB(67, 78, 106),

}

local cards = {}

local opened = false

local lastSelection = 0

local targetScale = 1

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

		CornerRadius = UDim.new(0, radius),

	})

end

local function stroke(parent, color, thickness)

	return new("UIStroke", parent, {

		Color = color,

		Thickness = thickness,

		ApplyStrokeMode =
			Enum.ApplyStrokeMode.Border,

	})

end

local function text(parent, content, position, size, fontSize, color)

	return new("TextLabel", parent, {

		Position = position,

		Size = size,

		BackgroundTransparency = 1,

		Text = content,

		TextColor3 = color,

		TextSize = fontSize,

		TextWrapped = true,

		Font = Enum.Font.GothamBlack,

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

		TextSize = 15,

		Font = Enum.Font.GothamBlack,

		AutoButtonColor = true,

	})

	corner(object, 11)

	return object

end

local function tween(object, duration, properties)

	TweenService:Create(

		object,

		TweenInfo.new(

			duration,

			Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	):Play()

end

--==================================================
-- ОСНОВНОЙ GUI
--==================================================

local previous = playerGui:FindFirstChild(
	"GarageStyleInterface"
)

if previous then
	previous:Destroy()
end

local screen = new("ScreenGui", playerGui, {

	Name = "GarageStyleInterface",

	ResetOnSpawn = false,

	DisplayOrder = 48,

	IgnoreGuiInset = false,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

local overlay = new("TextButton", screen, {

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(4, 6, 14),

	BackgroundTransparency = 0.25,

	Text = "",

	AutoButtonColor = false,

	BorderSizePixel = 0,

	Visible = false,

})

local window = new("Frame", screen, {

	Name = "GarageStyleWindow",

	AnchorPoint = Vector2.new(0.5, 0.5),

	Position = UDim2.fromScale(0.5, 0.5),

	Size = UDim2.fromOffset(750, 580),

	BackgroundColor3 = C.Background,

	BorderSizePixel = 0,

	Visible = false,

	Active = true,

})

corner(window, 23)

stroke(window, C.Purple, 3)

local scale = new("UIScale", window, {

	Scale = 1,

})

local header = new("Frame", window, {

	Position = UDim2.fromOffset(10, 10),

	Size = UDim2.fromOffset(730, 85),

	BackgroundColor3 = C.White,

	BorderSizePixel = 0,

})

corner(header, 17)

new("UIGradient", header, {

	Color = ColorSequence.new(

		Color3.fromRGB(110, 55, 198),

		Color3.fromRGB(44, 41, 92)

	),

	Rotation = 12,

})

local title = text(

	header,

	"ОФОРМЛЕНИЕ ГАРАЖА",

	UDim2.fromOffset(20, 10),

	UDim2.fromOffset(590, 37),

	27,

	C.White

)

title.TextXAlignment = Enum.TextXAlignment.Left

local subtitle = text(

	header,

	"ВЫБЕРИ СВОЙ СТИЛЬ",

	UDim2.fromOffset(22, 48),

	UDim2.fromOffset(570, 25),

	14,

	C.Gold

)

subtitle.TextXAlignment = Enum.TextXAlignment.Left

local closeButton = button(

	header,

	"X",

	UDim2.fromOffset(662, 15),

	UDim2.fromOffset(53, 53),

	C.Red

)

closeButton.TextSize = 23

--==================================================
-- ПРОКРУТКА
--==================================================

local scroll = new("ScrollingFrame", window, {

	Position = UDim2.fromOffset(13, 107),

	Size = UDim2.fromOffset(724, 430),

	BackgroundTransparency = 1,

	BorderSizePixel = 0,

	ScrollBarThickness = 6,

	ScrollBarImageColor3 = C.Purple,

	AutomaticCanvasSize = Enum.AutomaticSize.Y,

	CanvasSize = UDim2.fromOffset(0, 0),

	ScrollingDirection = Enum.ScrollingDirection.Y,

})

new("UIGridLayout", scroll, {

	CellSize = UDim2.fromOffset(222, 190),

	CellPadding = UDim2.fromOffset(12, 12),

	HorizontalAlignment =
		Enum.HorizontalAlignment.Center,

	FillDirectionMaxCells = 3,

	SortOrder = Enum.SortOrder.LayoutOrder,

})

new("UIPadding", scroll, {

	PaddingTop = UDim.new(0, 7),

	PaddingBottom = UDim.new(0, 12),

})

local footer = text(

	window,

	"ТВОЙ СТИЛЬ ВИДЯТ ВСЕ ИГРОКИ",

	UDim2.fromOffset(15, 542),

	UDim2.fromOffset(720, 28),

	13,

	C.Muted

)

--==================================================
-- РИСУЕМ МИНИАТЮРУ ГАРАЖА
--==================================================

local function drawGarage(parent, style)

	local preview = new("Frame", parent, {

		Position = UDim2.fromOffset(8, 8),

		Size = UDim2.fromOffset(206, 98),

		BackgroundColor3 = Color3.fromRGB(20, 27, 45),

		BorderSizePixel = 0,

		ClipsDescendants = true,

	})

	corner(preview, 12)

	local function rect(x, y, w, h, color)

		return new("Frame", preview, {

			Position = UDim2.fromOffset(x, y),

			Size = UDim2.fromOffset(w, h),

			BackgroundColor3 = color,

			BorderSizePixel = 0,

		})

	end

	-- Земля

	rect(

		15, 84, 176, 5,

		Color3.fromRGB(69, 84, 109)

	)

	-- Строение

	local building = rect(

		39, 24, 128, 60,

		style.Color

	)

	corner(building, 4)

	-- Внутренняя часть

	rect(

		59, 39, 88, 45,

		Color3.fromRGB(20, 25, 38)

	)

	-- Роллеты

	for i = 1, 5 do

		rect(

			62,

			39 + (i - 1) * 8,

			82,

			6,

			Color3.fromRGB(
				72 + i * 3,
				83 + i * 3,
				105 + i * 3
			)

		)

	end

	-- Крыша

	local roof = rect(

		31, 17, 144, 12,

		style.Accent

	)

	corner(roof, 4)

	-- Световые полосы

	rect(44, 35, 6, 43, style.Accent)

	rect(156, 35, 6, 43, style.Accent)

	rect(82, 30, 42, 4, style.Accent)

	if style.Rainbow then

		roof.BackgroundColor3 = C.White

		new("UIGradient", roof, {

			Color = ColorSequence.new({

				ColorSequenceKeypoint.new(
					0,
					Color3.fromRGB(255, 55, 90)
				),

				ColorSequenceKeypoint.new(
					0.25,
					Color3.fromRGB(255, 231, 63)
				),

				ColorSequenceKeypoint.new(
					0.5,
					Color3.fromRGB(64, 255, 133)
				),

				ColorSequenceKeypoint.new(
					0.75,
					Color3.fromRGB(49, 180, 255)
				),

				ColorSequenceKeypoint.new(
					1,
					Color3.fromRGB(222, 94, 255)
				),

			}),

		})

	end

end

--==================================================
-- ОБНОВЛЕНИЕ КАРТОЧЕК
--==================================================

local function refresh()

	local selected = player:GetAttribute(
		"CurrentGarageStyle"
	) or "Classic"

	for id, card in pairs(cards) do

		local style = Styles.GetStyle(id)

		local allowed = Styles.CanUse(player, id)

		if selected == id then

			card.Button.Text = "ВЫБРАН"

			card.Button.BackgroundColor3 = C.Green

			card.Border.Color = C.Gold

			card.Border.Thickness = 3

		elseif allowed then

			card.Button.Text = "ПРИМЕНИТЬ"

			card.Button.BackgroundColor3 = C.Purple

			card.Border.Color = style.Accent

			card.Border.Thickness = 1.5

		else

			card.Button.Text =
				style.RequiredPass == "VIP"
				and "НУЖЕН VIP"
				or "НУЖЕН ПРОПУСК"

			card.Button.BackgroundColor3 = C.Gray

			card.Border.Color = C.Gray

			card.Border.Thickness = 1.3

		end

	end

end

--==================================================
-- СОЗДАНИЕ КАРТОЧЕК
--==================================================

for index, id in ipairs(Styles.Order) do

	local styleId = id

	local style = Styles.GetStyle(styleId)

	local card = new("Frame", scroll, {

		Name = "Style_" .. styleId,

		LayoutOrder = index,

		BackgroundColor3 = C.Panel,

		BorderSizePixel = 0,

	})

	corner(card, 15)

	local border = stroke(

		card,

		style.Accent,

		1.5

	)

	drawGarage(card, style)

	text(

		card,

		style.Name,

		UDim2.fromOffset(8, 107),

		UDim2.fromOffset(206, 30),

		17,

		style.Accent

	)

	local selectButton = button(

		card,

		"ПРИМЕНИТЬ",

		UDim2.fromOffset(10, 140),

		UDim2.fromOffset(202, 40),

		C.Purple

	)

	selectButton.Activated:Connect(function()

		if not Styles.CanUse(player, styleId) then
			return
		end

		if player:GetAttribute(
			"CurrentGarageStyle"
			) == styleId then

			return

		end

		if os.clock() - lastSelection < 0.55 then
			return
		end

		lastSelection = os.clock()

		remote:FireServer(styleId)

	end)

	cards[styleId] = {

		Button = selectButton,

		Border = border,

	}

end

--==================================================
-- МАСШТАБИРОВАНИЕ
--==================================================

local function updateScale()

	local size = screen.AbsoluteSize

	if size.X < 100 or size.Y < 100 then
		return
	end

	targetScale = math.min(

		(size.X - 20) / 750,

		(size.Y - 20) / 580,

		1

	)

	if opened then

		scale.Scale = targetScale

	end

end

screen:GetPropertyChangedSignal(
	"AbsoluteSize"
):Connect(updateScale)

--==================================================
-- ОТКРЫТИЕ И ЗАКРЫТИЕ
--==================================================

local function open()

	if opened then
		return
	end

	if not player:GetAttribute("PremiumShopOpen") then
		return
	end

	opened = true

	updateScale()

	refresh()

	overlay.Visible = true

	window.Visible = true

	scale.Scale = targetScale * 0.84

	tween(

		scale,

		0.3,

		{Scale = targetScale}

	)

end

local function close()

	opened = false

	window.Visible = false

	overlay.Visible = false

	player:SetAttribute(
		"GarageStyleMenuOpen",
		false
	)

end

closeButton.Activated:Connect(close)

overlay.Activated:Connect(close)

player:GetAttributeChangedSignal(
	"GarageStyleMenuOpen"
):Connect(function()

	if player:GetAttribute(
		"GarageStyleMenuOpen"
		) then

		open()

	else

		close()

	end

end)

player:GetAttributeChangedSignal(
	"PremiumShopOpen"
):Connect(function()

	if not player:GetAttribute(
		"PremiumShopOpen"
		) then

		close()

	end

end)

for _, attribute in ipairs({

	"CurrentGarageStyle",

	"Premium_CustomGarage",

	"Premium_VIP",

	}) do

	player:GetAttributeChangedSignal(
		attribute
	):Connect(refresh)

end

UIS.InputBegan:Connect(function(input)

	if not opened then
		return
	end

	if input.KeyCode == Enum.KeyCode.Escape
		or input.KeyCode == Enum.KeyCode.ButtonB then

		close()

	end

end)

updateScale()

refresh()

print("[GarageStyleController] Меню стилей готово")