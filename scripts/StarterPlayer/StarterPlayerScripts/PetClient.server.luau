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
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(400, 570), BackgroundColor3 = WHITE, Visible = false, Active = true,
})
make("UICorner", panel, { CornerRadius = UDim.new(0, 18) })
make("UIGradient", panel, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(128, 52, 120), Color3.fromRGB(18, 13, 40)) })
make("UIStroke", panel, { Color = PINK, Thickness = 4 })
local panelScale = make("UIScale", panel, {})
Windows.add(panel)

local function panelFit()
	local size = panel.Parent.AbsoluteSize
	return math.min(1, (size.X - 16) / 400, (size.Y - 16) / 570)
end
panel.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() panelScale.Scale = panelFit() end)

text("TextLabel", panel, "🐾 ПИТОМЦЫ", UDim2.fromOffset(56, 10), UDim2.fromOffset(288, 36)).TextStrokeTransparency = 0.3
local close = text("TextButton", panel, "X", UDim2.fromOffset(350, 8), UDim2.fromOffset(40, 38), Color3.fromRGB(215, 55, 55))
close.BackgroundTransparency = 0
round(close)

-- ===== 2.5D ПРОСМОТР: стопка копий картинки, которую можно крутить =====
local openViewer
do
	local RunService = game:GetService("RunService")
	local UserInputService = game:GetService("UserInputService")
	local LAYERS, DEPTH, SIZE = 14, 34, 230 -- слоёв, толщина и размер в пикселях

	local back = make("TextButton", screen("PetViewerGui", 10), {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35,
		Text = "", AutoButtonColor = false, Visible = false,
	})
	local window = make("Frame", back, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(360, 500), BackgroundColor3 = WHITE, Active = true,
	})
	make("UICorner", window, { CornerRadius = UDim.new(0, 18) })
	make("UIGradient", window, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(96, 62, 150), Color3.fromRGB(18, 13, 40)) })
	local border = make("UIStroke", window, { Color = PINK, Thickness = 4 })
	local scale = make("UIScale", window, {})

	local name = text("TextLabel", window, "", UDim2.fromOffset(56, 14), UDim2.fromOffset(248, 32))
	local kind = text("TextLabel", window, "", UDim2.fromOffset(40, 50), UDim2.fromOffset(280, 20))
	local close = text("TextButton", window, "X", UDim2.fromOffset(310, 10), UDim2.fromOffset(40, 38), Color3.fromRGB(215, 55, 55))
	close.BackgroundTransparency = 0
	round(close)
	text("TextLabel", window, "Крути мышкой или пальцем", UDim2.fromOffset(30, 470), UDim2.fromOffset(300, 18))

	local wear = text("TextButton", window, "", UDim2.fromOffset(80, 414), UDim2.fromOffset(200, 46), DARK)
	wear.BackgroundTransparency = 0
	round(wear)
	make("UIPadding", wear, { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) })
	local viewed
	local function updateWear()
		local worn = viewed and player:GetAttribute("Pet") == viewed.id
		wear.Text = worn and "Снять" or "✔ Надеть"
		wear.BackgroundColor3 = worn and Color3.fromRGB(105, 98, 128) or Color3.fromRGB(70, 180, 90)
	end
	wear.Activated:Connect(function()
		if viewed then
			equipRemote:FireServer(player:GetAttribute("Pet") == viewed.id and 0 or viewed.id)
		end
	end)
	player:GetAttributeChangedSignal("Pet"):Connect(updateWear)

	local stage = make("TextButton", window, {
		Position = UDim2.fromOffset(20, 82), Size = UDim2.fromOffset(320, 320), Text = "",
		BackgroundColor3 = DARK, BackgroundTransparency = 0.45, AutoButtonColor = false, ClipsDescendants = true,
	})
	round(stage)
	local shadow = make("Frame", stage, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.9),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 0,
	})
	make("UICorner", shadow, { CornerRadius = UDim.new(1, 0) })

	-- слои создаются один раз и дальше только переиспользуются
	local layers = {}
	for i = 1, LAYERS do
		layers[i] = make("ImageLabel", stage, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 })
	end

	local yaw, pitch, speed, idle = 0, 0, 0, 0
	local dragging, last, mirrored, cellX, cellY = false, nil, false, 0, 0
	local shines = {}
	local connection
	local view3d, turn3d, rig3d

	local function draw()
		if turn3d then -- настоящий 3D: крутим камеру
			turn3d(yaw + math.rad(20), 0.15 + pitch)
			require(ReplicatedStorage.RedPets).pose(rig3d, CFrame.identity, os.clock())
			return
		end
		local cos, sin = math.cos(yaw), math.sin(yaw)
		local flip = cos < 0
		local width = SIZE * math.max(0.07, math.abs(cos)) -- сбоку остаётся тонкий край
		local height = SIZE * math.cos(pitch)
		for i, layer in ipairs(layers) do
			local z = ((i - 1) / (LAYERS - 1) - 0.5) * DEPTH
			local order = flip and (LAYERS + 1 - i) or i
			layer.ZIndex = order
			layer.Position = UDim2.new(0.5, z * sin, 0.5, z * math.sin(pitch) * cos)
			layer.Size = UDim2.fromOffset(width, height)
			-- передний слой яркий, внутренние темнее, чтобы был объём
			local light = order == LAYERS and 1 or (0.38 + 0.3 * order / LAYERS)
			layer.ImageColor3 = Color3.new(light, light, light)
		end
		if flip ~= mirrored then -- сзади картинка зеркальная
			mirrored = flip
			for _, layer in ipairs(layers) do
				layer.ImageRectSize = Vector2.new(flip and -256 or 256, 256)
				layer.ImageRectOffset = Vector2.new(cellX + (flip and 256 or 0), cellY)
			end
		end
		shadow.Size = UDim2.fromOffset(width * 0.6 + DEPTH * math.abs(sin), 18)
	end

	local function hide()
		back.Visible = false
		dragging = false
		if connection then -- когда окно закрыто, ничего не считается
			connection:Disconnect()
			connection = nil
		end
	end

	function openViewer(pet)
		hide()
		viewed = pet
		updateWear()
		local rarity = Config.EGGS[pet.eggId].rarity
		name.Text = pet.name
		kind.Text = pet.exclusive and "✨ Эксклюзив ✨" or rarity.name
		kind.TextColor3 = pet.exclusive and WHITE or rarity.color
		border.Color = pet.exclusive and WHITE or rarity.color
		for _, object in ipairs({ kind, border }) do
			local old = object:FindFirstChild("ExclusiveTint")
			if old then old:Destroy() end
			if pet.exclusive then PetConfig.paint(object, pet.eggId, 0.1) end
		end

		table.clear(shines)
		if view3d then view3d:Destroy() end
		view3d, turn3d, rig3d = nil, nil, nil
		if pet.secret then
			view3d, turn3d, rig3d = require(ReplicatedStorage:WaitForChild("RedPets")).viewport(pet.secret, stage, pet.exclusive)
		end
		shadow.Visible = not pet.secret
		for _, layer in ipairs(layers) do
			layer.Visible = not pet.secret
			if pet.secret then continue end
			PetConfig.apply(layer, pet.id, true)
			local old = layer:FindFirstChildOfClass("UIGradient")
			if old then old:Destroy() end
			if pet.exclusive then
				table.insert(shines, make("UIGradient", layer, { Color = PetConfig.palette(pet.eggId, 0.3) }))
			end
		end
		cellX, cellY = layers[1].ImageRectOffset.X, layers[1].ImageRectOffset.Y
		yaw, pitch, speed, idle, mirrored = 0, 0, 0, 1, false

		local parent = back.AbsoluteSize
		back.Visible = true
		local fit = parent.X > 0 and math.min(1, (parent.X - 16) / 360, (parent.Y - 16) / 500) or 1
		scale.Scale = fit * 0.8
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fit }):Play()
		draw()

		connection = RunService.RenderStepped:Connect(function(dt)
			if not dragging then
				idle += dt
				yaw += speed * dt
				speed *= math.max(0, 1 - 3 * dt) -- инерция после броска
				if idle > 1.5 then -- сам медленно поворачивается
					yaw += 0.7 * dt
					pitch *= math.max(0, 1 - 2 * dt)
				end
			end
			for _, shine in ipairs(shines) do
				shine.Rotation = (os.clock() * 90) % 360
			end
			draw()
		end)
	end

	local function isPointer(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	stage.InputBegan:Connect(function(input)
		if isPointer(input) then
			dragging, last, speed = true, input.Position, 0
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local delta = input.Position - last
		last = input.Position
		yaw += delta.X * 0.012
		pitch = math.clamp(pitch + delta.Y * 0.006, -0.5, 0.5)
		speed = delta.X * 0.35
	end)
	UserInputService.InputEnded:Connect(function(input)
		if isPointer(input) then
			dragging, idle = false, 0
		end
	end)

	close.Activated:Connect(hide)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then hide() end
	end)
end

-- ===== ДВЕ ВКЛАДКИ: коллекция и свои питомцы =====
local TAB_OFF = Color3.fromRGB(58, 46, 96)
local GRAY = Color3.fromRGB(105, 98, 128)
local PURPLE = PetConfig.EXCLUSIVE_COLOR

local function tabButton(x)
	local b = text("TextButton", panel, "", UDim2.fromOffset(x, 54), UDim2.fromOffset(184, 38), TAB_OFF)
	b.BackgroundTransparency = 0
	round(b)
	make("UIPadding", b, { PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
	return b
end
local mineTab, allTab = tabButton(12), tabButton(204)

local summary = text("TextLabel", panel, "", UDim2.fromOffset(12, 100), UDim2.fromOffset(376, 18))
local progress = make("Frame", panel, { Position = UDim2.fromOffset(40, 122), Size = UDim2.fromOffset(320, 8), BackgroundColor3 = DARK, BorderSizePixel = 0 })
round(progress)
local progressFill = make("Frame", progress, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = PINK, BorderSizePixel = 0 })
round(progressFill)

local function scroller()
	return make("ScrollingFrame", panel, {
		Position = UDim2.fromOffset(8, 138), Size = UDim2.fromOffset(384, 424),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false,
	})
end
local mine, all = scroller(), scroller()
make("UIGridLayout", mine, {
	CellSize = UDim2.fromOffset(116, 150), CellPadding = UDim2.fromOffset(8, 8),
	HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
})
make("UIPadding", mine, { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) })
make("UIListLayout", all, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", all, { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) })

local empty = text("TextLabel", panel, "Пока нет питомцев.\nВыведи первого в инкубаторе!", UDim2.fromOffset(40, 270), UDim2.fromOffset(320, 60))

local values = {}
for _, pet in ipairs(PetConfig.PETS) do
	values[pet.id] = pets:WaitForChild(tostring(pet.id))
end

local tab = "mine"
local mineCards = {}

local function card(parent, pet, size)
	local rarity = Config.EGGS[pet.eggId].rarity
	local b = make("TextButton", parent, { Text = "", Size = size, BackgroundColor3 = WHITE, AutoButtonColor = true })
	round(b)
	local background = make("UIGradient", b, { Rotation = 90, Color = ColorSequence.new(rarity.color:Lerp(DARK, 0.45), DARK) })
	local border = make("UIStroke", b, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = rarity.color })
	if pet.exclusive then
		-- по диагонали фиолетовый переходит в цвет редкости
		background.Rotation = 55
		background.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, PURPLE:Lerp(DARK, 0.2)),
			ColorSequenceKeypoint.new(0.5, PetConfig.blend(pet.eggId):Lerp(DARK, 0.6)),
			ColorSequenceKeypoint.new(1, rarity.color:Lerp(DARK, 0.3)),
		})
		border.Color = WHITE
		PetConfig.paint(border, pet.eggId)
	end
	return b, border
end

-- свои питомцы: одинаковые складываются в стопку
local function mineCard(pet)
	local item = mineCards[pet.id]
	if item then return item end
	local b, border = card(mine, pet, UDim2.new())
	b.LayoutOrder = (pet.exclusive and 0 or 1000) + (32 - pet.eggId) * 10 + pet.id % 10
	local image = make("ImageLabel", b, { Position = UDim2.fromOffset(9, 8), Size = UDim2.fromOffset(98, 98), BackgroundTransparency = 1 })
	PetConfig.apply(image, pet.id, true)
	text("TextLabel", b, pet.name, UDim2.fromOffset(5, 108), UDim2.fromOffset(106, 20))
	local kind = text("TextLabel", b, pet.exclusive and "Эксклюзив" or Config.EGGS[pet.eggId].rarity.name, UDim2.fromOffset(5, 130), UDim2.fromOffset(106, 14))
	kind.TextColor3 = pet.exclusive and WHITE or Config.EGGS[pet.eggId].rarity.color
	kind.TextStrokeTransparency = 0.2
	if pet.exclusive then PetConfig.paint(kind, pet.eggId, 0.2) end
	local count = text("TextLabel", b, "", UDim2.fromOffset(78, 5), UDim2.fromOffset(33, 19), DARK)
	count.BackgroundTransparency = 0.15
	round(count)
	local worn = text("TextLabel", b, "✔", UDim2.fromOffset(5, 5), UDim2.fromOffset(22, 22), Color3.fromRGB(70, 190, 90))
	worn.BackgroundTransparency = 0
	round(worn)
	b.Activated:Connect(function()
		openViewer(pet)
	end)
	item = { button = b, border = border, image = image, count = count, worn = worn, animated = false }
	mineCards[pet.id] = item
	return item
end

-- перелив только там, где его сейчас видно
local function animateMine()
	for id, item in pairs(mineCards) do
		if PetConfig.PETS[id].exclusive then
			local need = panel.Visible and tab == "mine" and values[id].Value > 0
			if need ~= item.animated then
				item.animated = need
				PetConfig.apply(item.image, id, not need)
			end
		end
	end
end

local function refreshPet(pet)
	local count = values[pet.id].Value
	if count > 0 or mineCards[pet.id] then
		local item = mineCard(pet)
		local worn = player:GetAttribute("Pet") == pet.id
		item.button.Visible = count > 0
		item.count.Text = "x" .. count
		item.worn.Visible = worn
		item.border.Color = (worn or pet.exclusive) and WHITE or Config.EGGS[pet.eggId].rarity.color
		if pet.exclusive then -- надетый отмечен белой рамкой
			item.border.ExclusiveTint.Enabled = not worn
		end
		item.border.Thickness = worn and 4 or 2
	end
end

local function refreshSummary()
	local kinds, total = 0, 0
	for _, value in ipairs(values) do
		if value.Value > 0 then
			kinds += 1
			total += value.Value
		end
	end
	mineTab.Text = "🎒 Мои (" .. total .. ")"
	allTab.Text = "📖 Коллекция"
	summary.Text = tab == "mine" and ("Видов: " .. kinds .. " · всего: " .. total .. " · нажми, чтобы осмотреть")
		or ("Открыто " .. kinds .. " из " .. #PetConfig.PETS)
	progressFill.Size = UDim2.fromScale(kinds / #PetConfig.PETS, 1)
	empty.Visible = tab == "mine" and total == 0
end

-- коллекция строится при первом открытии вкладки, чтобы не тормозить запуск
local built = false
local function buildCollection()
	if built then return end
	built = true
	for _, egg in ipairs(Config.EGGS) do
		local list = {}
		for _, pet in ipairs(PetConfig.BY_EGG[egg.id]) do table.insert(list, pet) end
		for _, pet in ipairs(PetConfig.BY_EGG[egg.id]) do
			table.insert(list, PetConfig.PETS[pet.twin or PetConfig.BASE_COUNT + pet.id])
		end

		local section = make("Frame", all, {
			LayoutOrder = egg.id, Size = UDim2.fromOffset(372, 48 + math.ceil(#list / 4) * 108),
			BackgroundColor3 = DARK, BackgroundTransparency = 0.35,
		})
		round(section)
		local icon = make("ImageLabel", section, { Position = UDim2.fromOffset(8, 5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1 })
		Config.apply(icon, egg.id)
		local title = text("TextLabel", section, egg.name .. " · " .. egg.rarity.name, UDim2.fromOffset(48, 11), UDim2.fromOffset(250, 20))
		title.TextColor3 = egg.rarity.color
		title.TextXAlignment = Enum.TextXAlignment.Left
		local found = text("TextLabel", section, "", UDim2.fromOffset(308, 12), UDim2.fromOffset(54, 18))

		local function countFound()
			local n = 0
			for _, pet in ipairs(list) do
				if values[pet.id].Value > 0 then n += 1 end
			end
			found.Text = n .. " / " .. #list
		end

		for index, pet in ipairs(list) do
			local b, border = card(section, pet, UDim2.fromOffset(84, 102))
			b.Position = UDim2.fromOffset(9 + (index - 1) % 4 * 90, 44 + (index - 1) // 4 * 108)
			local image = make("ImageLabel", b, { Position = UDim2.fromOffset(10, 3), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1 })
			PetConfig.apply(image, pet.id, true)
			local name = text("TextLabel", b, "", UDim2.fromOffset(3, 68), UDim2.fromOffset(78, 17))
			local info = text("TextLabel", b, "", UDim2.fromOffset(3, 86), UDim2.fromOffset(78, 13))
			local function update()
				local owned = values[pet.id].Value > 0
				image.ImageColor3 = owned and WHITE or Color3.new(0, 0, 0)
				name.Text = owned and pet.name or "???"
				info.Text = pet.exclusive and "Эксклюзив" or (owned and "Есть ✔" or string.format("%g%%", pet.chance))
				info.TextColor3 = (not pet.exclusive and owned) and Color3.fromRGB(140, 255, 160) or WHITE
				border.Color = pet.exclusive and WHITE or (owned and egg.rarity.color or GRAY)
				border.Transparency = (pet.exclusive and not owned) and 0.35 or 0
				countFound()
			end
			if pet.exclusive then PetConfig.paint(info, pet.eggId, 0.2) end
			values[pet.id].Changed:Connect(update)
			update()
			b.Activated:Connect(function()
				if values[pet.id].Value > 0 then
					openViewer(pet)
				else
					summary.Text = "Выпадает из яйца «" .. egg.name .. "»" .. (pet.exclusive and " (эксклюзив)" or "")
				end
			end)
		end
	end
end

local function setTab(value)
	tab = value
	if tab == "all" then buildCollection() end
	mine.Visible = tab == "mine"
	all.Visible = tab == "all"
	mineTab.BackgroundColor3 = tab == "mine" and PINK or TAB_OFF
	allTab.BackgroundColor3 = tab == "all" and PINK or TAB_OFF
	refreshSummary()
	animateMine()
end

for _, pet in ipairs(PetConfig.PETS) do
	values[pet.id].Changed:Connect(function()
		refreshPet(pet)
		refreshSummary()
		animateMine()
	end)
	refreshPet(pet)
end
player:GetAttributeChangedSignal("Pet"):Connect(function()
	for _, pet in ipairs(PetConfig.PETS) do
		refreshPet(pet)
	end
end)

mineTab.Activated:Connect(function() setTab("mine") end)
allTab.Activated:Connect(function() setTab("all") end)
panel:GetPropertyChangedSignal("Visible"):Connect(animateMine)
setTab("mine")

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		panelScale.Scale = panelFit() * 0.75
		TweenService:Create(panelScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = panelFit() }):Play()
	end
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
			local total = PetConfig.hatchTime(eggId) / (player:GetAttribute("PassVIP") and 2 or 1)
			local part = math.clamp(1 - left / total, 0, 1)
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
			text("TextLabel", card, "⏳ " .. PetConfig.formatTime(PetConfig.hatchTime(egg.id) // (player:GetAttribute("PassVIP") and 2 or 1)), UDim2.fromOffset(6, 120), UDim2.fromOffset(104, 16)).TextColor3 = YELLOW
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
	if not pet then -- не повезло: 20% у красных яиц
		image.ImageTransparency = 0.6
		title.Text = "Яйцо оказалось пустым..."
		task.wait(3)
		if current == shown then back:Destroy() end
		return
	end
	PetConfig.apply(image, petId)
	image.Size = UDim2.fromOffset(40, 40)
	TweenService:Create(image, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(260, 260) }):Play()
	title.Text = pet.name .. " · " .. pet.chance .. "%"
	title.TextColor3 = rarity.color
	if pet.exclusive then
		title.Text = pet.name
		local tag = text("TextLabel", back, "✨ Эксклюзив ✨", UDim2.fromScale(0.05, 0.76), UDim2.fromScale(0.9, 0.07))
		PetConfig.paint(tag, pet.eggId, 0.15)
		tag.TextStrokeTransparency = 0
	end

	task.wait(3)
	if current == shown then back:Destroy() end
end)