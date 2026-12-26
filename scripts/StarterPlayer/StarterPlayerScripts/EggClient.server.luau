-- LocalScript -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local Style = require(ReplicatedStorage:WaitForChild("WindowStyle"))
local selectRemote = ReplicatedStorage:WaitForChild("EggSelect")
local upgradeRemote = ReplicatedStorage:WaitForChild("EggUpgrade")
local tapRemote = ReplicatedStorage:WaitForChild("EggTap")
local dropRemote = ReplicatedStorage:WaitForChild("EggDrop")
local taps = player:WaitForChild("leaderstats"):WaitForChild("Тапы")
local eggs = player:WaitForChild("Eggs")

-- ===== ЗВУКИ =====
-- загрузи egg_tap, egg_click, egg_drop и впиши ID (только цифры)
-- пока стоит 0, играют запасные звуки из самого Roblox
local TAP_ID, CLICK_ID, DROP_ID = 111582329204683, 105197101727313, 114821984599616

local SoundService = game:GetService("SoundService")

local function makeSound(id, fallback, volume)
	local sound = Instance.new("Sound")
	sound.SoundId = id > 0 and ("rbxassetid://" .. string.format("%.0f", id)) or fallback
	sound.Volume = volume
	sound.Parent = SoundService
	return sound
end

local tapSound = makeSound(TAP_ID, "rbxasset://sounds/clickfast.wav", 0.5)
local clickSound = makeSound(CLICK_ID, "rbxasset://sounds/clickfast.wav", 0.4)

-- звуки выпадения по редкостям: обычное, необычное, редкое, мифическое
-- пока стоит 0, играет твой старый звук с другой высотой
local TIER_IDS = { 85055903545106, 83389650479809, 104547158417057, 138443168629170 }
local TIER_PITCH = { 1.2, 1, 0.85, 0.7 }
local dropSounds = {}
for tier, id in ipairs(TIER_IDS) do
	local oldId = "rbxassetid://" .. string.format("%.0f", DROP_ID)
	dropSounds[tier] = makeSound(id, oldId, 0.4 + tier * 0.15)
	if id > 0 then TIER_PITCH[tier] = 1 end
end

local function play(sound, pitch)
	local copy = sound:Clone() -- копия, чтобы быстрые тапы не обрывали друг друга
	copy.PlaybackSpeed = pitch or 1
	copy.Parent = SoundService
	copy.Ended:Connect(function()
		copy:Destroy()
	end)
	copy:Play()
	-- если звук не загрузился, Ended не сработает: удаляем по таймеру
	game:GetService("Debris"):AddItem(copy, 10)
end

local gui = Instance.new("ScreenGui")
gui.Name = "EggGui"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local background = Instance.new("Frame")
background.Size = UDim2.fromScale(1, 1)
background.BackgroundColor3 = Color3.fromRGB(255, 225, 140)
background.Parent = gui

local function makeText(y, height)
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, y)
	label.Size = UDim2.fromScale(0.9, height)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(80, 50, 20)
	label.Parent = background
	return label
end

local counter = makeText(0.15, 0.12)
local dropText = makeText(0.82, 0.06)
dropText.Text = "Тапай, чтобы выбить яйцо!"

local egg = Instance.new("TextButton")
egg.AnchorPoint = Vector2.new(0.5, 0.5)
egg.Position = UDim2.fromScale(0.5, 0.5)
egg.Size = UDim2.fromScale(0.9, 0.6)
egg.BackgroundTransparency = 1
egg.Text = ""
egg.Parent = background

local aspect = Instance.new("UIAspectRatioConstraint")
aspect.AspectRatio = 1
aspect.Parent = egg

local eggImage = Instance.new("ImageLabel")
eggImage.Size = UDim2.fromScale(1, 1)
eggImage.BackgroundTransparency = 1
eggImage.Parent = egg

local scale = Instance.new("UIScale")
scale.Parent = egg

-- анимация тапа: яйцо сжимается, качается и из него вылетает "+1"
local tilt = 1

local function flyPlusOne()
	local plus = makeText(0.5, 0.07)
	plus.Text = "+1"
	plus.Size = UDim2.fromScale(0.2, 0.07)
	plus.Position = UDim2.fromScale(0.5 + math.random(-25, 25) / 100, 0.45 + math.random(-10, 10) / 100)
	plus.ZIndex = 5

	local fly = TweenService:Create(plus, TweenInfo.new(0.7, Enum.EasingStyle.Quad), {
		Position = plus.Position - UDim2.fromScale(0, 0.2),
		TextTransparency = 1,
	})
	fly.Completed:Connect(function()
		plus:Destroy()
	end)
	fly:Play()
end

egg.Activated:Connect(function()
	tapRemote:FireServer()
	play(tapSound, 0.9 + math.random() * 0.25)

	scale.Scale = 0.8
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()

	tilt = -tilt
	egg.Rotation = 12 * tilt
	TweenService:Create(egg, TweenInfo.new(0.4, Enum.EasingStyle.Elastic), { Rotation = 0 }):Play()

	flyPlusOne()
end)

local progress = makeText(0.235, 0.04)

local counterScale = Instance.new("UIScale")
counterScale.Parent = counter

local function updateCounter()
	counter.Text = tostring(taps.Value)
	progress.Text = "Шанс яйца за тап: " .. (Config.DROP_CHANCE + (player:GetAttribute("Luck") or 0) * Config.LUCK_BONUS) .. "%"
	counterScale.Scale = 1.2
	TweenService:Create(counterScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

-- яйцо плавно покачивается, пока его не трогают
TweenService:Create(eggImage, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
	Position = UDim2.fromScale(0, -0.025),
}):Play()

local function updateSelected()
	Config.apply(eggImage, player:GetAttribute("SelectedEgg") or 1)
end

local function percent(weight)
	local text = string.format("%.7f", weight / Config.TOTAL_WEIGHT * 100)
	text = text:gsub("0+$", ""):gsub("%.$", "")
	return text .. "%"
end

local function round(object)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = object
end

local function makeButton(parent, text, color)
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = color
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = text
	button.AutoButtonColor = false
	button.Parent = parent
	round(button)

	if text ~= "" then
		Style.button(button)
	else -- карточка: мягкая тень снизу
		local shade = Instance.new("UIGradient")
		shade.Rotation = 90
		shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 190))
		shade.Parent = button
	end

	-- анимации: наведение увеличивает, нажатие вдавливает
	local buttonScale = Instance.new("UIScale")
	buttonScale.Parent = button
	local function animate(value)
		TweenService:Create(buttonScale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function() animate(1.07) end)
	button.MouseLeave:Connect(function() animate(1) end)
	button.MouseButton1Down:Connect(function() animate(0.9) end)
	button.MouseButton1Up:Connect(function() animate(1.07) end)
	button.Activated:Connect(function()
		play(clickSound)
		buttonScale.Scale = 0.9
		animate(1)
	end)
	return button
end

-- окно с прокручиваемой сеткой карточек
local panels = {}

-- окна лежат выше кнопки рынка, а анимация выпадения - выше окон
local function makeLayer(name, order)
	local layer = Instance.new("ScreenGui")
	layer.Name = name
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Global
	layer.DisplayOrder = order
	layer.Parent = player.PlayerGui
	return layer
end

local panelGui = makeLayer("EggPanels", 8)
panelGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- чтобы украшения окон лежали под содержимым
local fxGui = makeLayer("EggEffects", 10)

local function outline(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Parent = object
	return stroke
end

local function makePanel(title, themeName)
	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.52)
	panel.Size = UDim2.fromScale(0.9, 0.8)
	panel.BackgroundColor3 = Color3.new(1, 1, 1) -- цвет задаёт градиент
	panel.Visible = false
	panel.ZIndex = 10
	panel.Active = true -- чтобы клики не проходили к яйцу
	panel.Parent = panelGui
	local theme = Style.window(panel, themeName, { plate = false })

	local banner = Instance.new("Frame")
	banner.Position = UDim2.fromOffset(10, 10)
	banner.Size = UDim2.new(1, -20, 0, 56)
	banner.BackgroundColor3 = Color3.new(1, 1, 1)
	banner.BorderSizePixel = 0
	banner.ZIndex = 11
	banner.Parent = panel
	Style.banner(banner, themeName)

	local header = Instance.new("TextLabel")
	header.Position = UDim2.fromOffset(60, 8)
	header.Size = UDim2.new(1, -120, 1, -16)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.FredokaOne
	header.TextScaled = true
	header.TextColor3 = Color3.new(1, 1, 1)
	header.TextStrokeTransparency = 0.3
	header.Text = title
	header.ZIndex = 12
	header.Parent = banner

	local close = makeButton(banner, "X", Color3.fromRGB(230, 65, 65))
	close.Position = UDim2.new(1, -50, 0, 7)
	close.Size = UDim2.fromOffset(42, 42)
	close.ZIndex = 12
	Style.close(close)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(10, 76)
	scroll.Size = UDim2.new(1, -20, 1, -86)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 6
	scroll.ScrollBarImageColor3 = theme.accent
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ZIndex = 11
	scroll.Parent = panel

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.Parent = scroll

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(140, 190)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	-- окно "выпрыгивает" при открытии
	local panelScale = Instance.new("UIScale")
	panelScale.Parent = panel
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			panelScale.Scale = 0.6
			TweenService:Create(panelScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end)

	table.insert(panels, panel)
	Windows.add(panel)
	return panel, scroll
end

-- цвет карточки по редкости
local function cardColor(info, themeName)
	return info.rarity.color:Lerp(Style.THEMES[themeName].card, 0.72)
end

local function makeCard(parent, info, themeName)
	local card = makeButton(parent, "", cardColor(info, themeName))
	card.LayoutOrder = info.id
	card.ZIndex = 12
	outline(card, info.rarity.color, 3)

	-- свечение за яйцом: два круга друг в друге
	for i, size in ipairs({ 100, 70 }) do
		local halo = Instance.new("Frame")
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.new(0.5, 0, 0, 56)
		halo.Size = UDim2.fromOffset(size, size)
		halo.BackgroundColor3 = info.rarity.color
		halo.BackgroundTransparency = i == 1 and 0.82 or 0.7
		halo.BorderSizePixel = 0
		halo.ZIndex = 12
		halo.Parent = card
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = halo
	end

	local image = Instance.new("ImageLabel")
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.new(0.5, 0, 0, 56)
	image.Size = UDim2.fromOffset(112, 112)
	image.BackgroundTransparency = 1
	image.ZIndex = 13
	image.Parent = card
	Config.apply(image, info.id)

	local function line(y, height, text, color)
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromOffset(6, y)
		label.Size = UDim2.new(1, -12, 0, height)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.5
		label.Text = text
		label.ZIndex = 13
		label.Parent = card
		return label
	end

	line(112, 22, info.name, Color3.new(1, 1, 1))

	-- цветная плашка редкости
	local middle = line(138, 18, info.rarity.name, Color3.new(1, 1, 1))
	middle.BackgroundTransparency = 0
	middle.BackgroundColor3 = info.rarity.color:Lerp(Color3.new(0, 0, 0), 0.35)
	round(middle)

	local bottom = line(161, 23, "", Color3.fromRGB(255, 225, 120))
	return card, bottom, middle
end

local inventoryPanel, inventoryList = makePanel("🎒 Инвентарь", "crate")
local chancePanel, chanceList = makePanel("🎲 Шансы выпадения", "casino")

local inventoryCards = {}

for _, info in ipairs(Config.EGGS) do
	local _, chanceLabel = makeCard(chanceList, info, "casino")
	local oneIn = math.floor(Config.TOTAL_WEIGHT / info.weight + 0.5)
	chanceLabel.Text = percent(info.weight) .. " (1 из " .. oneIn .. ")"

	local card, countLabel = makeCard(inventoryList, info, "crate")
	table.insert(inventoryCards, { card = card, info = info })
	local value = eggs:WaitForChild(tostring(info.id))
	local function update()
		card.Visible = value.Value > 0
		local chosen = player:GetAttribute("SelectedEgg") == info.id
		countLabel.Text = chosen and ("Выбрано · x" .. value.Value) or ("x" .. value.Value)
	end
	value.Changed:Connect(update)
	player:GetAttributeChangedSignal("SelectedEgg"):Connect(update)
	update()

	card.Activated:Connect(function()
		selectRemote:FireServer(info.id)
		inventoryPanel.Visible = false
	end)
end

-- красный значок "[N]": сколько новых яиц ещё не посмотрели
local newEggs = 0
local badge

local function updateBadge()
	badge.Visible = newEggs > 0
	badge.Text = "[" .. newEggs .. "]"
end

-- апгрейдер: много одинаковых яиц превращаются в одно следующее
local upgradePanel, upgradeList = makePanel("⚡ Апгрейд", "forge")

for _, info in ipairs(Config.EGGS) do
	local nextEgg = Config.EGGS[info.id + 1]
	if not nextEgg or nextEgg.secret then break end

	local card, progress, target = makeCard(upgradeList, info, "forge")
	target.Text = "→ " .. nextEgg.name
	target.TextColor3 = nextEgg.rarity.color

	local value = eggs:WaitForChild(tostring(info.id))
	local function update()
		local ready = value.Value >= info.cost
		progress.Text = value.Value .. " / " .. info.cost .. (ready and " ЖМИ!" or "")
		card.BackgroundColor3 = ready and Color3.fromRGB(50, 150, 65) or cardColor(info, "forge")
	end
	value.Changed:Connect(update)
	update()

	card.Activated:Connect(function()
		if value.Value >= info.cost then
			upgradeRemote:FireServer(info.id)
		end
	end)
end

-- сортировка в окне инвентаря
do
	local MODES = { "По порядку", "Сначала редкие", "Больше штук" }
	local mode = 1

	inventoryList.Position = UDim2.fromOffset(10, 114)
	inventoryList.Size = UDim2.new(1, -20, 1, -124)

	local sortButton = makeButton(inventoryPanel, "⇅ " .. MODES[mode], Color3.fromRGB(70, 140, 230))
	sortButton.AnchorPoint = Vector2.new(0.5, 0)
	sortButton.Position = UDim2.new(0.5, 0, 0, 74)
	sortButton.Size = UDim2.fromOffset(220, 34)
	sortButton.ZIndex = 12

	local function sortCards()
		for _, item in ipairs(inventoryCards) do
			local id, count = item.info.id, eggs[tostring(item.info.id)].Value
			local order = id
			if mode == 2 then
				order = -id
			elseif mode == 3 then
				order = id - count * 100
			end
			item.card.LayoutOrder = order
		end
		inventoryList.CanvasPosition = Vector2.zero
	end

	sortButton.Activated:Connect(function()
		mode = mode % #MODES + 1
		sortButton.Text = "⇅ " .. MODES[mode]
		sortCards()
	end)

	-- пересортировка при открытии, чтобы карточки не прыгали под пальцем
	inventoryPanel:GetPropertyChangedSignal("Visible"):Connect(function()
		if inventoryPanel.Visible then sortCards() end
	end)
end

local function makeMenuButton(x, text, panel, color)
	local button = makeButton(background, text, color)
	button.TextStrokeTransparency = 0.4

	local outline = Instance.new("UIStroke")
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Color = Color3.fromRGB(80, 50, 20)
	outline.Thickness = 4
	outline.Parent = button
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.Position = UDim2.fromScale(x, 0.92)
	button.Size = UDim2.fromScale(0.23, 0.07)
	button.Activated:Connect(function()
		local open = not panel.Visible
		for _, other in ipairs(panels) do
			other.Visible = false
		end
		panel.Visible = open
		if open and panel == inventoryPanel then
			newEggs = 0
			updateBadge()
		end
	end)
	return button
end

local inventoryButton = makeMenuButton(0.14, "🎒 Инвентарь", inventoryPanel, Color3.fromRGB(80, 160, 255))
makeMenuButton(0.38, "⚡ Апгрейд", upgradePanel, Color3.fromRGB(90, 205, 90))
makeMenuButton(0.62, "🎲 Шансы", chancePanel, Color3.fromRGB(255, 130, 70))

badge = Instance.new("TextLabel")
badge.AnchorPoint = Vector2.new(0.5, 0.5)
badge.Position = UDim2.fromScale(1, 0)
badge.Size = UDim2.fromOffset(54, 34)
badge.BackgroundColor3 = Color3.fromRGB(230, 55, 55)
badge.Font = Enum.Font.FredokaOne
badge.TextScaled = true
badge.TextColor3 = Color3.new(1, 1, 1)
badge.ZIndex = 2
badge.Parent = inventoryButton
round(badge)
updateBadge()

taps.Changed:Connect(updateCounter)
player:GetAttributeChangedSignal("Luck"):Connect(updateCounter)
player:GetAttributeChangedSignal("SelectedEgg"):Connect(updateSelected)
updateCounter()
updateSelected()

if Config.ATLAS_1 == 0 or (not Config.FULL_SHEET and Config.ATLAS_2 == 0) then
	dropText.Text = "Вставь ID картинок в EggConfig"
end

-- окно с анимацией выпавшего яйца (клики проходят сквозь него)
local popup = Instance.new("Frame")
popup.AnchorPoint = Vector2.new(0.5, 0.5)
popup.Position = UDim2.fromScale(0.5, 0.48)
popup.Size = UDim2.fromScale(0.8, 0.55)
popup.BackgroundTransparency = 1
popup.Visible = false
popup.ZIndex = 20
popup.Parent = fxGui

local popupAspect = Instance.new("UIAspectRatioConstraint")
popupAspect.AspectRatio = 1
popupAspect.Parent = popup

local popupScale = Instance.new("UIScale")
popupScale.Parent = popup

-- цветное свечение по редкости
local glow = Instance.new("Frame")
glow.AnchorPoint = Vector2.new(0.5, 0.5)
glow.Position = UDim2.fromScale(0.5, 0.5)
glow.Size = UDim2.fromScale(0.85, 0.85)
glow.BorderSizePixel = 0
glow.ZIndex = 20
glow.Parent = popup
local glowCorner = Instance.new("UICorner")
glowCorner.CornerRadius = UDim.new(1, 0)
glowCorner.Parent = glow

local popupImage = Instance.new("ImageLabel")
popupImage.AnchorPoint = Vector2.new(0.5, 0.5)
popupImage.Position = UDim2.fromScale(0.5, 0.5)
popupImage.Size = UDim2.fromScale(1, 1)
popupImage.BackgroundTransparency = 1
popupImage.ZIndex = 21
popupImage.Parent = popup

local function popupText(y)
	local label = makeText(y, 0.13)
	label.Size = UDim2.fromScale(1.3, 0.13)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.ZIndex = 22
	label.Parent = popup
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(60, 35, 15)
	stroke.Parent = label
	return label
end

local popupTitle = popupText(0)
local popupName = popupText(1)
-- ===== АНИМАЦИИ ВЫПАДЕНИЯ: чем реже яйцо, тем круче =====
local TITLES = { "НОВОЕ ЯЙЦО!", "НЕОБЫЧНОЕ!", "РЕДКОЕ!!", "МИФИЧЕСКОЕ!!!", "🔥 БОЖЕСТВЕННОЕ 🔥" }
local DURATION = { 1.4, 2, 3, 4.5, 7 }
dropSounds[5], TIER_PITCH[5] = dropSounds[4], 0.55

local shown = 0
local showingTier = 0
local effects -- папка со всеми эффектами текущего выпадения

local function tween(object, time, goal, style, direction, repeats)
	local result = TweenService:Create(object, TweenInfo.new(time,
		style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, repeats or 0), goal)
	result:Play()
	return result
end

local function frame(props)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.48)
	f.BorderSizePixel = 0
	for key, value in pairs(props) do
		f[key] = value
	end
	f.Parent = effects
	return f
end

local function circle(object)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = object
end

-- расходящееся кольцо
local function ring(color, size, time)
	local r = frame({ Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 19 })
	circle(r)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 10
	stroke.Parent = r
	tween(r, time, { Size = UDim2.fromOffset(size, size) })
	tween(stroke, time, { Transparency = 1, Thickness = 2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- звёздочки, разлетающиеся из центра
local function burst(count, color, radius, rainbow)
	for i = 1, count do
		local star = Instance.new("TextLabel")
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(0.5, 0.48)
		star.Size = UDim2.fromOffset(20, 20) + UDim2.fromOffset(math.random(0, 25), math.random(0, 25))
		star.BackgroundTransparency = 1
		star.Text = "★"
		star.TextScaled = true
		star.TextColor3 = rainbow and Color3.fromHSV(math.random(), 0.8, 1) or color
		star.TextStrokeTransparency = 0.3
		star.ZIndex = 23
		star.Parent = effects

		local angle = i / count * math.pi * 2 + math.random() * 0.4
		local distance = radius * (0.5 + math.random() * 0.6)
		local time = 0.8 + math.random() * 0.6
		tween(star, time, {
			Position = UDim2.new(0.5, math.cos(angle) * distance, 0.48, math.sin(angle) * distance),
			Rotation = math.random(-360, 360),
		})
		tween(star, time, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	end
end

-- крутящиеся лучи за яйцом
local function rays(color, count, length)
	local holder = frame({ Size = UDim2.fromOffset(length, length), BackgroundTransparency = 1, ZIndex = 19 })
	for i = 1, count do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.06, 1)
		ray.Rotation = i * 180 / count
		ray.BackgroundColor3 = color
		ray.BorderSizePixel = 0
		ray.ZIndex = 19
		ray.Parent = holder
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = ray
	end
	tween(holder, 5, { Rotation = 360 }, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1)
end

local function flash(color, strength)
	local f = frame({ Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color, BackgroundTransparency = 1 - strength, ZIndex = 24 })
	tween(f, 0.5, { BackgroundTransparency = 1 })
end

-- поверх открытого окна выскакивают только яйца не ниже этой редкости
-- 1 обычное, 2 необычное, 3 редкое, 4 мифическое, 5 божественное
local MIN_TIER_OVER_WINDOW = 3

local function showDrop(info, upgraded, fromChest)
	local tier = info.secret and 5 or math.floor((info.id - 1) / 8) + 1
	-- апгрейд и сундук игрок открывает сам, их показываем всегда
	if tier < MIN_TIER_OVER_WINDOW and not upgraded and not fromChest and Windows.isOpen() then
		play(dropSounds[tier], TIER_PITCH[tier])
		return
	end
	-- обычное яйцо не должно перебивать анимацию более редкого
	if popup.Visible and tier < showingTier then return end

	shown += 1
	local current = shown
	showingTier = tier
	if effects then effects:Destroy() end
	effects = Instance.new("Folder")
	effects.Parent = fxGui

	local color = info.rarity.color
	local height = gui.AbsoluteSize.Y

	Config.apply(popupImage, info.id)
	popupTitle.Text = upgraded and "АПГРЕЙД!" or TITLES[tier]
	popupTitle.TextColor3 = tier == 1 and Color3.new(1, 1, 1) or color
	popupName.Text = info.name .. " · " .. info.rarity.name
	glow.BackgroundColor3 = color
	glow.Size = UDim2.fromScale(0.3, 0.3)
	glow.BackgroundTransparency = 0.3
	popupImage.Rotation = 0
	popupImage.ImageColor3 = Color3.new(1, 1, 1)
	popupScale.Scale = 0
	popup.Visible = true
	play(dropSounds[tier], TIER_PITCH[tier])

	task.spawn(function()
		if tier == 1 then
			-- простое появление
			tween(popupScale, 0.3, { Scale = 0.7 }, Enum.EasingStyle.Back)
		elseif tier == 2 then
			-- поворот и одно кольцо
			popupImage.Rotation = -180
			tween(popupScale, 0.5, { Scale = 0.85 }, Enum.EasingStyle.Back)
			tween(popupImage, 0.5, { Rotation = 0 }, Enum.EasingStyle.Back)
			ring(color, height * 0.8, 0.8)
			burst(10, color, height * 0.3)
		elseif tier == 3 then
			-- вспышка, лучи, два кольца и много звёзд
			flash(color, 0.6)
			rays(color, 6, height * 0.9)
			popupImage.Rotation = -720
			tween(popupScale, 0.8, { Scale = 1 }, Enum.EasingStyle.Back)
			tween(popupImage, 0.8, { Rotation = 0 }, Enum.EasingStyle.Quart)
			ring(color, height, 0.9)
			burst(25, color, height * 0.45)
			task.wait(0.4)
			if current ~= shown then return end
			ring(Color3.new(1, 1, 1), height * 0.8, 0.8)
		else
			-- мифическое: темнеет экран, яйцо трясётся, потом взрыв
			local dim = frame({ Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(10, 5, 25), BackgroundTransparency = 1, ZIndex = 18 })
			tween(dim, 0.4, { BackgroundTransparency = 0.2 })
			popupTitle.Text = "???"
			popupName.Text = ""
			popupImage.ImageColor3 = Color3.new(0, 0, 0) -- виден только силуэт
			tween(popupScale, 1.2, { Scale = 0.8 })
			for i = 1, 20 do
				if current ~= shown then return end
				popupImage.Rotation = (i % 2 == 0 and 1 or -1) * (3 + i)
				if i % 5 == 0 then ring(color, height * 0.6, 0.5) end
				task.wait(0.06)
			end
			if current ~= shown then return end

			popupImage.ImageColor3 = Color3.new(1, 1, 1)
			popupImage.Rotation = 0
			popupTitle.Text = upgraded and "АПГРЕЙД!" or TITLES[tier]
			popupName.Text = info.name .. " · " .. info.rarity.name
			popupScale.Scale = 1.6
			tween(popupScale, 0.6, { Scale = 1.1 }, Enum.EasingStyle.Elastic)
			flash(Color3.new(1, 1, 1), 1)
			rays(color, 9, height * 1.5)
			ring(color, height * 1.4, 1)
			burst(60, color, height * 0.7, true)
			task.spawn(function()
				local hue = 0
				while current == shown and popup.Visible do
					hue = (hue + 0.02) % 1
					popupTitle.TextColor3 = Color3.fromHSV(hue, 0.7, 1)
					task.wait(0.03)
				end
			end)
			task.wait(0.7)
			if current ~= shown then return end
			burst(40, color, height * 0.6, true)
			ring(Color3.new(1, 1, 1), height * 1.2, 1)
		end
		tween(glow, 1, { Size = UDim2.fromScale(1.15, 1.15), BackgroundTransparency = 0.65 })
	end)

	task.delay(DURATION[tier], function()
		if current ~= shown then return end -- уже выпало следующее
		if effects then effects:Destroy() end
		local hide = tween(popupScale, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		hide.Completed:Wait()
		if current == shown then
			popup.Visible = false
		end
	end)
end

-- только в Studio: клавиши 1-4 показывают анимации (яйца не выдаются)
if game:GetService("RunService"):IsStudio() then
	local keys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5 }
	game:GetService("UserInputService").InputBegan:Connect(function(input, typing)
		if typing then return end -- цифры в поле цены не запускают анимацию
		local tier = keys[input.KeyCode]
		if tier then
			showingTier = 0
			showDrop(Config.EGGS[tier == 5 and 33 or tier * 8])
		end
	end)
end

dropRemote.OnClientEvent:Connect(function(id, upgraded, fromChest)
	local info = Config.EGGS[id]
	if upgraded then
		dropText.Text = "Апгрейд: " .. info.name .. " · " .. info.rarity.name
	else
		dropText.Text = "Выпало: " .. info.name .. " · " .. info.rarity.name .. " (" .. percent(info.weight) .. ")"
	end
	if not inventoryPanel.Visible then
		newEggs += 1
		updateBadge()
	end
	showDrop(info, upgraded, fromChest)
end)