-- LocalScript с именем PetClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local PetConfig = require(ReplicatedStorage:WaitForChild("PetConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local openRemote = ReplicatedStorage:WaitForChild("PetOpen")
local equipRemote = ReplicatedStorage:WaitForChild("PetEquip")
local claimRemote = ReplicatedStorage:WaitForChild("PetClaim")
local eggs = player:WaitForChild("Eggs")
local taps = player:WaitForChild("leaderstats"):WaitForChild("Тапы")
local pets = player:WaitForChild("Pets")

local DARK = Color3.fromRGB(30, 24, 58)
local PINK = Color3.fromRGB(215, 80, 150)
local WHITE = Color3.new(1, 1, 1)

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function round(object)
	make("UICorner", object, { CornerRadius = UDim.new(0, 10) })
end

local function text(class, parent, value, position, size, color)
	return make(class, parent, {
		Text = value, Position = position, Size = size, BackgroundTransparency = 1,
		BackgroundColor3 = color or DARK,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = WHITE,
	})
end

local function screen(name, order)
	return make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = name, ResetOnSpawn = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
end

-- кнопка в нижнем ряду главного экрана, рядом с "Шансы"
local mainScreen = player.PlayerGui:WaitForChild("EggGui"):WaitForChild("Frame")
local open = text("TextButton", mainScreen, "🐾 Питомцы", UDim2.fromScale(0.86, 0.92), UDim2.fromScale(0.23, 0.07), PINK)
open.AnchorPoint = Vector2.new(0.5, 0.5)
open.BackgroundTransparency = 0
open.TextStrokeTransparency = 0.4
round(open)
make("UIStroke", open, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(80, 50, 20), Thickness = 4 })

local panel = make("Frame", screen("PetGui", 9), {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.92, 0.8), BackgroundColor3 = DARK, Visible = false, Active = true,
})
round(panel)
make("UISizeConstraint", panel, { MaxSize = Vector2.new(460, 640) })
make("UIStroke", panel, { Color = PINK, Thickness = 4 })
Windows.add(panel)

text("TextLabel", panel, "🐾 ПИТОМЦЫ", UDim2.fromOffset(56, 10), UDim2.new(1, -112, 0, 34))
local close = text("TextButton", panel, "X", UDim2.new(1, -48, 0, 8), UDim2.fromOffset(40, 36), Color3.fromRGB(200, 60, 60))
close.BackgroundTransparency = 0
round(close)
local hint = text("TextLabel", panel, "Нажми на питомца, чтобы надеть или снять", UDim2.fromOffset(8, 50), UDim2.new(1, -16, 0, 20))

local grid = make("ScrollingFrame", panel, {
	Position = UDim2.fromOffset(8, 76), Size = UDim2.new(1, -16, 1, -84),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIGridLayout", grid, {
	CellSize = UDim2.fromOffset(100, 126), CellPadding = UDim2.fromOffset(8, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
})

for _, pet in ipairs(PetConfig.PETS) do
	local rarity = Config.EGGS[pet.eggId].rarity
	local card = text("TextButton", grid, "", UDim2.new(), UDim2.new(), DARK)
	card.LayoutOrder = pet.id
	card.BackgroundTransparency = 0
	round(card)
	local stroke = make("UIStroke", card, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2 })
	local image = make("ImageLabel", card, { Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(80, 80), BackgroundTransparency = 1 })
	PetConfig.apply(image, pet.id)
	local name = text("TextLabel", card, "", UDim2.fromOffset(4, 86), UDim2.fromOffset(92, 20))
	local info = text("TextLabel", card, "", UDim2.fromOffset(4, 108), UDim2.fromOffset(92, 14))
	local value = pets:WaitForChild(tostring(pet.id))

	local function update()
		local owned = value.Value > 0
		local worn = player:GetAttribute("Pet") == pet.id
		card.BackgroundColor3 = rarity.color:Lerp(DARK, worn and 0.35 or 0.75)
		stroke.Color = worn and WHITE or (owned and rarity.color or Color3.fromRGB(95, 90, 110))
		image.ImageColor3 = owned and WHITE or Color3.new(0, 0, 0)
		name.Text = owned and pet.name or "???"
		info.Text = worn and "Надет ✔" or (owned and ("x" .. value.Value) or (pet.chance .. "% · " .. Config.EGGS[pet.eggId].name))
	end
	value.Changed:Connect(update)
	player:GetAttributeChangedSignal("Pet"):Connect(update)
	update()

	card.Activated:Connect(function()
		if value.Value > 0 then
			equipRemote:FireServer(player:GetAttribute("Pet") == pet.id and 0 or pet.id)
		else
			hint.Text = "Выпадает из яйца «" .. Config.EGGS[pet.eggId].name .. "»"
		end
	end)
end

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
close.Activated:Connect(function()
	panel.Visible = false
end)

-- ===== ИНКУБАТОР =====
local ORANGE = Color3.fromRGB(255, 160, 70)
local BLUE = Color3.fromRGB(70, 140, 230)
local GREEN = Color3.fromRGB(70, 190, 90)
local GRAY = Color3.fromRGB(95, 90, 110)
local CARD = Color3.fromRGB(48, 40, 82)
local YELLOW = Color3.fromRGB(255, 225, 120)

local function corner(object, radius)
	make("UICorner", object, { CornerRadius = radius or UDim.new(0, 14) })
end

local function outline(object, color, thickness)
	return make("UIStroke", object, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = thickness })
end

local function gradient(object, top, bottom)
	make("UIGradient", object, { Rotation = 90, Color = ColorSequence.new(top, bottom) })
end

-- кнопка с отступами, чтобы текст не упирался в края
local function pill(parent, value, position, size, color)
	local b = text("TextButton", parent, value, position, size, color)
	b.BackgroundTransparency = 0
	corner(b, UDim.new(0, 12))
	gradient(b, WHITE, Color3.fromRGB(180, 180, 195))
	make("UIPadding", b, { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
	return b
end

local incOpen = text("TextButton", screen("IncubatorButtonGui", 5), "🥚 ИНКУБАТОР", UDim2.new(1, -12, 0, 264), UDim2.fromOffset(170, 46), Color3.fromRGB(220, 120, 50))
incOpen.AnchorPoint = Vector2.new(1, 0)
incOpen.BackgroundTransparency = 0
round(incOpen)
outline(incOpen, Color3.new(0, 0, 0), 3)

-- размер как у улучшителя: 400x570
local incPanel = make("Frame", screen("IncubatorGui", 9), {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(400, 570), BackgroundColor3 = WHITE, Visible = false, Active = true,
})
corner(incPanel, UDim.new(0, 18))
gradient(incPanel, Color3.fromRGB(128, 66, 58), Color3.fromRGB(20, 14, 38))
outline(incPanel, ORANGE, 4)
Windows.add(incPanel)

local incScale = make("UIScale", incPanel, {})
local function fit()
	local size = incPanel.Parent.AbsoluteSize
	return math.min(1, (size.X - 16) / 400, (size.Y - 16) / 570)
end
incPanel.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	incScale.Scale = fit()
end)

text("TextLabel", incPanel, "🥚 ИНКУБАТОР", UDim2.fromOffset(56, 12), UDim2.fromOffset(288, 36)).TextStrokeTransparency = 0.3
local incClose = pill(incPanel, "X", UDim2.fromOffset(350, 10), UDim2.fromOffset(40, 38), Color3.fromRGB(215, 55, 55))
local status = text("TextLabel", incPanel, "", UDim2.fromOffset(20, 52), UDim2.fromOffset(360, 18))
status.TextColor3 = YELLOW

local slots = {}
local openPicker -- описана ниже

for i = 1, PetConfig.SLOTS do
	local box = make("Frame", incPanel, {
		Position = UDim2.fromOffset(12, 78 + (i - 1) * 158), Size = UDim2.fromOffset(376, 148), BackgroundColor3 = CARD,
	})
	corner(box)
	local stroke = outline(box, GRAY, 3)

	-- круглое гнездо для яйца
	local nest = make("Frame", box, { Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(116, 116), BackgroundColor3 = DARK })
	corner(nest, UDim.new(1, 0))
	local ring = outline(nest, GRAY, 3)
	local plus = text("TextLabel", nest, "+", UDim2.fromOffset(28, 26), UDim2.fromOffset(60, 60))
	plus.TextColor3 = GRAY
	local image = make("ImageLabel", nest, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(104, 104), BackgroundTransparency = 1,
	})

	local name = text("TextLabel", box, "", UDim2.fromOffset(144, 14), UDim2.fromOffset(218, 28))
	local rarity = text("TextLabel", box, "", UDim2.fromOffset(144, 46), UDim2.fromOffset(218, 18))

	local bar = make("Frame", box, { Position = UDim2.fromOffset(144, 72), Size = UDim2.fromOffset(218, 20), BackgroundColor3 = DARK })
	corner(bar, UDim.new(1, 0))
	local fill = make("Frame", bar, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ORANGE, BorderSizePixel = 0 })
	corner(fill, UDim.new(1, 0))
	local percent = text("TextLabel", bar, "", UDim2.fromOffset(0, 2), UDim2.new(1, 0, 1, -4))
	percent.ZIndex = 2

	local action = pill(box, "", UDim2.fromOffset(144, 100), UDim2.fromOffset(218, 36), BLUE)
	action.Activated:Connect(function()
		if (player:GetAttribute("IncEgg" .. i) or 0) == 0 then
			openPicker(i)
		else
			claimRemote:FireServer(i)
		end
	end)

	slots[i] = { stroke = stroke, ring = ring, plus = plus, image = image, name = name, rarity = rarity,
		bar = bar, fill = fill, percent = percent, action = action, egg = 0 }
end

-- замок до нужного уровня (крестик в шапке остаётся доступным)
local lock = make("Frame", incPanel, {
	Position = UDim2.fromOffset(12, 78), Size = UDim2.fromOffset(376, 480),
	BackgroundColor3 = DARK, Active = true, Visible = false, ZIndex = 4,
})
corner(lock)
outline(lock, GRAY, 3)
text("TextLabel", lock, "🔒", UDim2.fromOffset(128, 60), UDim2.fromOffset(120, 120))
text("TextLabel", lock, "Откроется на " .. PetConfig.INCUBATOR_LEVEL .. " уровне", UDim2.fromOffset(18, 205), UDim2.fromOffset(340, 34))
local lockLevel = text("TextLabel", lock, "", UDim2.fromOffset(18, 260), UDim2.fromOffset(340, 24))
lockLevel.TextColor3 = YELLOW
local lockBar = make("Frame", lock, { Position = UDim2.fromOffset(38, 300), Size = UDim2.fromOffset(300, 24), BackgroundColor3 = CARD })
corner(lockBar, UDim.new(1, 0))
local lockFill = make("Frame", lockBar, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = ORANGE, BorderSizePixel = 0 })
corner(lockFill, UDim.new(1, 0))
local lockTaps = text("TextLabel", lock, "", UDim2.fromOffset(18, 338), UDim2.fromOffset(340, 22))

local function updateIncubator()
	local level = Config.levelOf(taps.Value)
	local locked = level < PetConfig.INCUBATOR_LEVEL
	lock.Visible = locked
	incOpen.BackgroundColor3 = locked and GRAY or Color3.fromRGB(220, 120, 50)
	if locked then
		local need = Config.levelStart(PetConfig.INCUBATOR_LEVEL)
		lockLevel.Text = "Твой уровень: " .. level
		lockFill.Size = UDim2.fromScale(math.clamp(taps.Value / need, 0, 1), 1)
		lockTaps.Text = "Осталось тапов: " .. math.max(0, need - taps.Value)
	end
	local busy, ready = 0, 0
	for i, slot in ipairs(slots) do
		local eggId = player:GetAttribute("IncEgg" .. i) or 0
		local left = math.max(0, math.ceil((player:GetAttribute("IncReady" .. i) or 0) - workspace:GetServerTimeNow()))
		if eggId ~= slot.egg then
			slot.egg = eggId
			if eggId > 0 then Config.apply(slot.image, eggId) end
		end
		slot.image.Visible = eggId > 0
		slot.image.Rotation = 0
		slot.plus.Visible = eggId == 0
		slot.bar.Visible = eggId > 0
		if eggId == 0 then
			slot.name.Text = "Свободное место"
			slot.name.TextColor3 = WHITE
			slot.rarity.Text = "Положи сюда яйцо"
			slot.rarity.TextColor3 = Color3.fromRGB(170, 160, 200)
			slot.stroke.Color = GRAY
			slot.ring.Color = GRAY
			slot.action.Text = "+ Выбрать яйцо"
			slot.action.BackgroundColor3 = BLUE
		else
			busy += 1
			local egg = Config.EGGS[eggId]
			local part = math.clamp(1 - left / PetConfig.hatchTime(eggId), 0, 1)
			slot.name.Text = egg.name
			slot.name.TextColor3 = egg.rarity.color
			slot.rarity.Text = egg.rarity.name
			slot.rarity.TextColor3 = WHITE
			slot.ring.Color = egg.rarity.color
			slot.stroke.Color = left > 0 and egg.rarity.color or GREEN
			slot.fill.Size = UDim2.fromScale(part, 1)
			slot.fill.BackgroundColor3 = left > 0 and ORANGE or GREEN
			slot.percent.Text = math.floor(part * 100) .. "%"
			slot.action.Text = left > 0 and ("⏳ " .. PetConfig.formatTime(left)) or "🐣 ЗАБРАТЬ!"
			slot.action.BackgroundColor3 = left > 0 and GRAY or GREEN
			if left == 0 then
				ready += 1
				slot.image.Rotation = math.sin(os.clock() * 12) * 8 -- готовое яйцо трясётся
			end
		end
	end
	status.Text = ready > 0 and ("Готово к вылуплению: " .. ready) or ("Занято мест: " .. busy .. " из " .. PetConfig.SLOTS)
	incOpen.Text = ready > 0 and "🐣 ГОТОВО!" or "🥚 ИНКУБАТОР"
	if locked then
		status.Text = ""
		incOpen.Text = "🔒 " .. PetConfig.INCUBATOR_LEVEL .. " УРОВЕНЬ"
	end
end

-- список своих яиц поверх окна инкубатора
local picker = make("Frame", incPanel, {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = DARK, Visible = false, Active = true, ZIndex = 5,
})
corner(picker, UDim.new(0, 18))
text("TextLabel", picker, "Какое яйцо?", UDim2.fromOffset(14, 12), UDim2.fromOffset(250, 36))
local back = pill(picker, "← Назад", UDim2.fromOffset(286, 10), UDim2.fromOffset(102, 38), BLUE)
local eggList = make("ScrollingFrame", picker, {
	Position = UDim2.fromOffset(8, 60), Size = UDim2.new(1, -16, 1, -68),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIPadding", eggList, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) })
make("UIGridLayout", eggList, {
	CellSize = UDim2.fromOffset(116, 142), CellPadding = UDim2.fromOffset(8, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
})

function openPicker(slot)
	for _, child in ipairs(eggList:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for _, egg in ipairs(Config.EGGS) do
		local count = eggs[tostring(egg.id)].Value
		if count > 0 then
			local card = text("TextButton", eggList, "", UDim2.new(), UDim2.new(), egg.rarity.color:Lerp(DARK, 0.7))
			card.LayoutOrder = egg.id
			card.BackgroundTransparency = 0
			corner(card, UDim.new(0, 12))
			outline(card, egg.rarity.color, 2)
			local image = make("ImageLabel", card, { Position = UDim2.fromOffset(20, 4), Size = UDim2.fromOffset(76, 76), BackgroundTransparency = 1 })
			Config.apply(image, egg.id)
			text("TextLabel", card, egg.name, UDim2.fromOffset(6, 82), UDim2.fromOffset(104, 20))
			text("TextLabel", card, "x" .. count, UDim2.fromOffset(6, 102), UDim2.fromOffset(104, 16))
			text("TextLabel", card, "⏳ " .. PetConfig.formatTime(PetConfig.hatchTime(egg.id)), UDim2.fromOffset(6, 120), UDim2.fromOffset(104, 16)).TextColor3 = YELLOW
			card.Activated:Connect(function()
				picker.Visible = false
				openRemote:FireServer(egg.id, slot)
			end)
		end
	end
	eggList.CanvasPosition = Vector2.zero
	picker.Visible = true
end

back.Activated:Connect(function()
	picker.Visible = false
end)
incClose.Activated:Connect(function()
	incPanel.Visible = false
end)
incPanel:GetPropertyChangedSignal("Visible"):Connect(function()
	picker.Visible = false
end)
incOpen.Activated:Connect(function()
	incPanel.Visible = not incPanel.Visible
	if incPanel.Visible then
		updateIncubator()
		incScale.Scale = fit() * 0.75
		TweenService:Create(incScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fit() }):Play()
	end
end)

task.spawn(function()
	while true do
		updateIncubator()
		task.wait(0.1)
	end
end)

-- ===== анимация открытия яйца =====
local fx = screen("PetHatchGui", 12)
local shown = 0

openRemote.OnClientEvent:Connect(function(eggId, petId)
	shown += 1
	local current = shown
	fx:ClearAllChildren()
	local pet = PetConfig.PETS[petId]
	local rarity = Config.EGGS[eggId].rarity

	local back = make("TextButton", fx, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = DARK, BackgroundTransparency = 0.25, Text = "" })
	local image = make("ImageLabel", back, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromOffset(220, 220), BackgroundTransparency = 1,
	})
	Config.apply(image, eggId)
	local title = text("TextLabel", back, "Открываем...", UDim2.fromScale(0.05, 0.68), UDim2.fromScale(0.9, 0.07))
	back.Activated:Connect(function()
		back:Destroy()
	end)

	for i = 1, 16 do
		if current ~= shown or not back.Parent then return end
		image.Rotation = (i % 2 == 0 and 1 or -1) * (4 + i)
		task.wait(0.07)
	end
	if current ~= shown or not back.Parent then return end

	image.Rotation = 0
	PetConfig.apply(image, petId)
	image.Size = UDim2.fromOffset(40, 40)
	TweenService:Create(image, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(260, 260) }):Play()
	title.Text = pet.name .. " · " .. pet.chance .. "%"
	title.TextColor3 = rarity.color

	task.wait(3)
	if current == shown then back:Destroy() end
end)