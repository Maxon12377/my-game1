-- LocalScript с именем EggMarket -> StarterPlayer -> StarterPlayerScripts
-- Окно рынка. Только показывает и просит: всё решает сервер
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local remote = ReplicatedStorage:WaitForChild("EggMarket")
local coins = player:WaitForChild("leaderstats"):WaitForChild("Монеты")
local eggs = player:WaitForChild("Eggs")

local CLICK_ID = 105197101727313

local DARK = Color3.fromRGB(45, 40, 66)
local CREAM = Color3.fromRGB(255, 240, 210)
local GREEN = Color3.fromRGB(70, 170, 80)
local BLUE = Color3.fromRGB(70, 140, 230)
local ORANGE = Color3.fromRGB(230, 130, 60)
local GRAY = Color3.fromRGB(95, 90, 110)

local click = Instance.new("Sound")
click.SoundId = "rbxassetid://" .. string.format("%.0f", CLICK_ID)
click.Volume = 0.4
click.Parent = SoundService

local gui = Instance.new("ScreenGui")
gui.Name = "MarketGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- окно рынка выше кнопок (у них 5), сообщения выше окон
local function layer(name, order)
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.ResetOnSpawn = false
	screen.DisplayOrder = order
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Parent = player.PlayerGui
	return screen
end
local windowGui = layer("MarketWindowGui", 9)
local toastGui = layer("MarketToastGui", 11)

local function round(object)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = object
end

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function label(parent, text, position, size, color)
	return make("TextLabel", parent, {
		Text = text, Position = position, Size = size, BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = color or CREAM,
	})
end

local function gradient(object, top, bottom)
	make("UIGradient", object, { Rotation = 90, Color = ColorSequence.new(top, bottom) })
end

local function outline(object, color, thickness)
	make("UIStroke", object, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = thickness })
end

local function button(parent, text, position, size, color, onClick)
	local b = make("TextButton", parent, {
		Text = text, Position = position, Size = size, BackgroundColor3 = color,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
	})
	round(b)
	gradient(b, Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 190))
	b.Activated:Connect(function()
		SoundService:PlayLocalSound(click)
		onClick()
	end)
	return b
end

local GOLD = Color3.fromRGB(240, 180, 45)

-- ===== монеты и кнопка рынка =====
local coinsLabel = label(gui, "", UDim2.fromOffset(12, 60), UDim2.fromOffset(190, 36), Color3.fromRGB(255, 255, 255))
coinsLabel.BackgroundColor3 = DARK
coinsLabel.BackgroundTransparency = 0
round(coinsLabel)

-- монетка: рисуем сами, эмодзи 🪙 в Roblox не отображается
local coin = make("Frame", coinsLabel, {
	AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(255, 200, 50), BorderSizePixel = 0,
})
make("UICorner", coin, { CornerRadius = UDim.new(1, 0) })
make("UIStroke", coin, { Color = Color3.fromRGB(190, 125, 20), Thickness = 2 })
local coinSign = label(coin, "$", UDim2.fromScale(0.15, 0.1), UDim2.fromScale(0.7, 0.8), Color3.fromRGB(140, 85, 10))

local panel = make("Frame", windowGui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.94, 0.8), BackgroundColor3 = Color3.new(1, 1, 1),
	Visible = false, Active = true,
})
round(panel)
gradient(panel, Color3.fromRGB(62, 48, 112), Color3.fromRGB(20, 16, 40))
outline(panel, GOLD, 5)
local banner = make("Frame", panel, {
	Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 0, 44),
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
})
round(banner)
gradient(banner, GOLD, Color3.fromRGB(150, 90, 20))
make("UISizeConstraint", panel, { MaxSize = Vector2.new(720, 700) })
local panelScale = make("UIScale", panel, {})

local content = make("ScrollingFrame", panel, {
	Position = UDim2.new(0, 8, 0, 104), Size = UDim2.new(1, -16, 1, -112),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIListLayout", content, { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })

local title = label(panel, "💰 Рынок яиц", UDim2.fromOffset(60, 10), UDim2.new(1, -120, 0, 36), Color3.new(1, 1, 1))
title.TextStrokeTransparency = 0.3
button(panel, "X", UDim2.new(1, -48, 0, 8), UDim2.fromOffset(40, 36), Color3.fromRGB(200, 60, 60), function()
	panel.Visible = false
end)

-- сообщения от сервера
local toast = label(toastGui, "", UDim2.new(0.5, -180, 0, 8), UDim2.fromOffset(360, 44))
toast.BackgroundColor3 = DARK
toast.BackgroundTransparency = 0
toast.Visible = false
toast.ZIndex = 10
round(toast)
local toastNumber = 0

local function showMessage(text)
	toastNumber += 1
	local current = toastNumber
	toast.Text = text
	toast.Visible = true
	task.delay(3, function()
		if current == toastNumber then toast.Visible = false end
	end)
end

-- ===== форма выставления лота =====
local form = make("Frame", windowGui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(320, 260), BackgroundColor3 = DARK, Visible = false, Active = true, ZIndex = 5,
})
round(form)
make("UIStroke", form, { Color = CREAM, Thickness = 2 })

local formTitle = label(form, "", UDim2.fromOffset(12, 10), UDim2.new(1, -24, 0, 30))
label(form, "Стартовая цена (монеты):", UDim2.fromOffset(12, 50), UDim2.new(1, -24, 0, 22))
local priceBox = make("TextBox", form, {
	Position = UDim2.fromOffset(40, 80), Size = UDim2.new(1, -80, 0, 44), Text = "",
	ClearTextOnFocus = false, Font = Enum.Font.FredokaOne, TextScaled = true,
	BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = Color3.new(0, 0, 0),
})
round(priceBox)
local formEgg = nil

for i, duration in ipairs(Config.DURATIONS) do
	button(form, duration >= 3600 and (duration // 3600 .. " ч") or (duration // 60 .. " мин"), UDim2.new((i - 1) / 3, 8, 0, 140),
		UDim2.new(1 / 3, -12, 0, 44), GREEN, function()
			local price = tonumber(priceBox.Text)
			if not price or price ~= math.floor(price) or price < 1 or price > Config.MAX_PRICE then
				return showMessage("Введи целое число от 1 до " .. Config.MAX_PRICE)
			end
			remote:FireServer("list", formEgg, price, duration)
			form.Visible = false
		end)
end
label(form, "Срок торгов ↑ · комиссия " .. math.floor(Config.TAX * 100) .. "%", UDim2.fromOffset(12, 192), UDim2.new(1, -24, 0, 18))
button(form, "Отмена", UDim2.new(0, 80, 1, -44), UDim2.new(1, -160, 0, 36), GRAY, function()
	form.Visible = false
end)

Windows.add(panel)
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then form.Visible = false end
end)

local lots = {}
local timers = {} -- подписи с обратным отсчётом
local tab = "sell"
local render

-- ===== поиск, сортировка и фильтр аукциона =====
local tools = make("Frame", panel, {
	Position = UDim2.new(0, 8, 0, 102), Size = UDim2.new(1, -16, 0, 36),
	BackgroundTransparency = 1, Visible = false,
})
local search = make("TextBox", tools, {
	Size = UDim2.new(0.4, -4, 1, 0), Text = "", PlaceholderText = "🔍 Поиск",
	ClearTextOnFocus = false, Font = Enum.Font.FredokaOne, TextScaled = true,
	BackgroundColor3 = Color3.new(1, 1, 1), TextColor3 = Color3.new(0, 0, 0),
})
round(search)

local SORTS = { "Скоро конец", "Дешёвые", "Дорогие", "Редкие" }
local FILTERS = { "Все", "Мои", "Обычное", "Необычное", "Редкое", "Мифическое", "Божественное" }
local sortIndex, filterIndex = 1, 1

local sortButton
sortButton = button(tools, "⇅ " .. SORTS[1], UDim2.new(0.4, 2, 0, 0), UDim2.new(0.3, -4, 1, 0), BLUE, function()
	sortIndex = sortIndex % #SORTS + 1
	sortButton.Text = "⇅ " .. SORTS[sortIndex]
	render()
end)
local filterButton
filterButton = button(tools, FILTERS[1], UDim2.new(0.7, 4, 0, 0), UDim2.new(0.3, -4, 1, 0), ORANGE, function()
	filterIndex = filterIndex % #FILTERS + 1
	filterButton.Text = FILTERS[filterIndex]
	render()
end)

-- string.lower не понимает русские буквы, поэтому своя функция
local function lower(text)
	local result = {}
	for _, code in utf8.codes(text) do
		if code >= 0x410 and code <= 0x42F then code += 32 end
		if code == 0x401 or code == 0x451 then code = 0x435 end -- ё = е
		table.insert(result, utf8.char(code))
	end
	return string.lower(table.concat(result))
end

local function visibleLots()
	local query = lower(search.Text)
	local filter = FILTERS[filterIndex]
	local list = {}
	for _, lot in ipairs(lots) do
		local egg = Config.EGGS[lot.eggId]
		local mine = lot.sellerId == player.UserId or lot.bidderId == player.UserId
		if lot.endsAt > workspace:GetServerTimeNow()
			and (filter == "Все" or (filter == "Мои" and mine) or filter == egg.rarity.name)
			and (string.find(lower(egg.name), query, 1, true) or string.find(lower(lot.sellerName), query, 1, true)) then
			table.insert(list, lot)
		end
	end
	table.sort(list, function(a, b)
		if sortIndex == 2 and a.price ~= b.price then return a.price < b.price end
		if sortIndex == 3 and a.price ~= b.price then return a.price > b.price end
		if sortIndex == 4 and a.eggId ~= b.eggId then return a.eggId > b.eggId end
		return a.endsAt < b.endsAt
	end)
	return list
end

-- ===== вкладки =====
local function row(order, eggId, title, subtitle, color)
	local accent = color or GOLD
	local frame = make("Frame", content, {
		Size = UDim2.new(1, -12, 0, 78), LayoutOrder = order,
		BackgroundColor3 = accent:Lerp(Color3.fromRGB(34, 28, 62), 0.75),
	})
	round(frame)
	outline(frame, accent, 2)
	if eggId then
		local halo = make("Frame", frame, {
			Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(60, 60),
			BackgroundColor3 = accent, BackgroundTransparency = 0.75, BorderSizePixel = 0,
		})
		make("UICorner", halo, { CornerRadius = UDim.new(1, 0) })
		local image = make("ImageLabel", frame, {
			Position = UDim2.fromOffset(4, 5), Size = UDim2.fromOffset(68, 68), BackgroundTransparency = 1,
		})
		Config.apply(image, eggId)
	end
	local left = eggId and 78 or 12
	local name = label(frame, title, UDim2.fromOffset(left, 10), UDim2.new(0.56, -left, 0, 26), color)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local info = label(frame, subtitle, UDim2.fromOffset(left, 44), UDim2.new(0.56, -left, 0, 22))
	info.TextXAlignment = Enum.TextXAlignment.Left
	return frame, info
end

local function rowButton(frame, slot, text, color, onClick)
	-- slot 1 - верхняя кнопка, 2 - нижняя
	return button(frame, text, UDim2.new(0.58, 0, 0, slot == 1 and 6 or 42), UDim2.new(0.42, -8, 0, 30), color, onClick)
end

local views = {}

function views.sell()
	for _, egg in ipairs(Config.EGGS) do
		local count = eggs[tostring(egg.id)].Value
		if count > 0 and not egg.secret then
			local frame = row(egg.id, egg.id, egg.name .. " x" .. count, "Цена: " .. egg.price, egg.rarity.color)
			rowButton(frame, 1, "Продать 1 (+" .. egg.price .. ")", GREEN, function()
				remote:FireServer("sell", egg.id, "one")
			end)
			if count > 1 then
				rowButton(frame, 2, "Все повторки (+" .. egg.price * (count - 1) .. ")", ORANGE, function()
					remote:FireServer("sell", egg.id, "extra")
				end)
			end
		end
	end
end

function views.list()
	for _, egg in ipairs(Config.EGGS) do
		local count = eggs[tostring(egg.id)].Value
		if count > 0 then
			local frame = row(egg.id, egg.id, egg.name .. " x" .. count, egg.secret and "Только аукцион" or "Выкуп игрой: " .. egg.price, egg.rarity.color)
			rowButton(frame, 1, "Выставить", BLUE, function()
				formEgg = egg.id
				formTitle.Text = egg.name
				priceBox.Text = tostring(egg.price)
				form.Visible = true
			end)
		end
	end
end

function views.auction()
	local list = visibleLots()
	if #list == 0 then
		row(1, nil, "Ничего не найдено", #lots == 0 and "Выставь своё яйцо" or "Измени поиск или фильтр")
	end
	for order, lot in ipairs(list) do
		local egg = Config.EGGS[lot.eggId]
		local leader = lot.bidderName and ("Лидер: " .. lot.bidderName) or ("Продаёт: " .. lot.sellerName)
		local frame, info = row(order, lot.eggId, egg.name .. " · " .. lot.price, leader, egg.rarity.color)
		table.insert(timers, { label = info, text = leader, endsAt = lot.endsAt })

		if lot.sellerId == player.UserId then
			if lot.bidderId then
				rowButton(frame, 1, "Твой лот: есть ставки", GRAY, function() end)
			else
				rowButton(frame, 1, "Отменить лот", Color3.fromRGB(200, 60, 60), function()
					remote:FireServer("cancel", lot.id)
				end)
			end
		else
			local minimum = Config.minBid(lot)
			local bigger = minimum + math.max(1, math.ceil(lot.price * 0.25))
			local mine = lot.bidderId == player.UserId
			rowButton(frame, 1, (mine and "Поднять до " or "Ставка ") .. minimum, mine and GRAY or GREEN, function()
				remote:FireServer("bid", lot.id, minimum)
			end)
			rowButton(frame, 2, "Перебить: " .. bigger, ORANGE, function()
				remote:FireServer("bid", lot.id, bigger)
			end)
		end
	end
end

function views.luck()
	local level = player:GetAttribute("Luck") or 0
	local chance = Config.DROP_CHANCE + level * Config.LUCK_BONUS
	local cost = Config.LUCK_COSTS[level + 1]
	local frame = row(1, nil, "⭐ Удача: уровень " .. level, "Навсегда · шанс за тап " .. chance .. "%", Color3.fromRGB(255, 215, 80))
	rowButton(frame, 1, cost and ("Улучшить за " .. cost) or "Максимум", cost and GREEN or GRAY, function()
		if cost then remote:FireServer("luck") end
	end)

	local chest, chestInfo = row(2, nil, "🎁 Сундук", "Яйцо необычное или лучше", Color3.fromRGB(190, 110, 255))
	rowButton(chest, 1, "Открыть за " .. Config.CHEST_COST, Color3.fromRGB(150, 80, 220), function()
		remote:FireServer("chest")
	end)

	local colors = { Color3.fromRGB(80, 200, 100), Color3.fromRGB(80, 170, 255), Color3.fromRGB(255, 130, 70) }
	for i, boost in ipairs(Config.BOOSTS) do
		local card, info = row(2 + i, nil, boost.name, boost.info, colors[i])
		local ends = player:GetAttribute("Boost_" .. boost.id) or 0
		local active = ends > workspace:GetServerTimeNow()
		if active then
			table.insert(timers, { label = info, text = "работает", endsAt = ends, onEnd = true })
		end
		rowButton(card, 1, (active and "+" or "") .. (boost.time // 60) .. " мин за " .. boost.cost, colors[i], function()
			remote:FireServer("boost", boost.id)
		end)
	end
end

function render()
	coinsLabel.Text = tostring(coins.Value)
	if not panel.Visible then return end
	table.clear(timers)
	for _, child in ipairs(content:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	local auction = tab == "auction"
	tools.Visible = auction
	content.Position = UDim2.new(0, 8, 0, auction and 144 or 104)
	content.Size = UDim2.new(1, -16, 1, auction and -152 or -112)
	views[tab]()
end

-- несколько изменений подряд перерисовывают окно один раз
local waiting = false
local function refresh()
	if waiting then return end
	waiting = true
	task.defer(function()
		waiting = false
		render()
	end)
end

local tabs = { { "sell", "Продать" }, { "auction", "Аукцион" }, { "list", "Выставить" }, { "luck", "Плюшки" } }
local tabButtons = {}
for i, info in ipairs(tabs) do
	tabButtons[info[1]] = button(panel, info[2], UDim2.new((i - 1) / 4, 6, 0, 56), UDim2.new(0.25, -9, 0, 38), GRAY, function()
		tab = info[1]
		for key, b in pairs(tabButtons) do
			b.BackgroundColor3 = key == tab and BLUE or GRAY
		end
		content.CanvasPosition = Vector2.zero
		if tab == "auction" then remote:FireServer("sync") end
		render()
	end)
end
tabButtons.sell.BackgroundColor3 = BLUE

local open = button(gui, "💰 Рынок", UDim2.fromOffset(12, 102), UDim2.fromOffset(190, 46), Color3.fromRGB(200, 140, 30), function()
	panel.Visible = not panel.Visible
	form.Visible = false
	if panel.Visible then
		panelScale.Scale = 0.7
		TweenService:Create(panelScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		remote:FireServer("sync")
		render()
	end
end)
-- ===== ЛАРЁК: кнопка рынка с навесом и яйцами на прилавке, крутящаяся монетка =====
do
	local WOOD, DEEP = Color3.fromRGB(176, 108, 58), Color3.fromRGB(95, 52, 28)
	local RED, PALE = Color3.fromRGB(232, 70, 70), Color3.fromRGB(255, 244, 220)
	local ROUND = UDim.new(1, 0)

	local function part(x, y, w, h, color, z, radius)
		local object = make("Frame", open, {
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
		})
		if radius then make("UICorner", object, { CornerRadius = radius }) end
		return object
	end

	open.Text, open.BackgroundTransparency = "", 1
	open.Position, open.Size = UDim2.fromOffset(104, 108), UDim2.fromOffset(98, 88)

	part(7, 16, 7, 56, DEEP, 1)
	part(84, 16, 7, 56, DEEP, 1)
	local goods = {}
	for i, id in ipairs({ 20, 27, 14 }) do
		goods[i] = make("ImageLabel", open, {
			Position = UDim2.fromOffset(i * 22 - 8, 25), Size = UDim2.fromOffset(32, 32), BackgroundTransparency = 1, ZIndex = 2,
		})
		Config.apply(goods[i], id)
	end
	local counter = part(1, 52, 96, 36, WOOD, 3, UDim.new(0, 8))
	make("UIStroke", counter, { Color = DEEP, Thickness = 2.5 })
	local sign = label(open, "РЫНОК", UDim2.fromOffset(8, 58), UDim2.fromOffset(82, 24), PALE)
	sign.ZIndex, sign.TextStrokeTransparency, sign.TextStrokeColor3 = 4, 0, DEEP
	for i = 0, 4 do -- полосатый навес с фестонами
		local color = i % 2 == 0 and RED or PALE
		part(i * 20 - 1, 10, 20, 20, color, 4, ROUND)
		part(i * 20 - 1, 2, 20, 18, color, 5)
	end
	part(-4, -3, 106, 9, DEEP, 6, ROUND)

	local scale = make("UIScale", open, {})
	local function to(value)
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = value }):Play()
	end
	open.MouseEnter:Connect(function() to(1.07) end)
	open.MouseLeave:Connect(function() to(1) end)
	open.MouseButton1Down:Connect(function() to(0.93) end)
	open.MouseButton1Up:Connect(function() to(1.07) end)

	task.spawn(function() -- яйца по очереди подпрыгивают
		while true do
			task.wait(3)
			for _, egg in ipairs(goods) do
				TweenService:Create(egg, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true),
					{ Position = egg.Position - UDim2.fromOffset(0, 8) }):Play()
				task.wait(0.14)
			end
		end
	end)

	coinsLabel.Position, coinsLabel.Size = UDim2.fromOffset(12, 58), UDim2.fromOffset(190, 38)
	coinsLabel:FindFirstChildOfClass("UICorner").CornerRadius = ROUND
	make("UIStroke", coinsLabel, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Thickness = 2.5 })
	coin.AnchorPoint, coin.Position = Vector2.new(0.5, 0.5), UDim2.new(0, 22, 0.5, 0)

	local previous = coins.Value
	coins.Changed:Connect(function(value)
		local gain = value - previous
		previous = value
		if gain <= 0 then return end
		TweenService:Create(coin, TweenInfo.new(0.14, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 1, true),
			{ Size = UDim2.fromOffset(4, 28) }):Play()
		local plus = label(gui, "+" .. gain, UDim2.fromOffset(136, 66), UDim2.fromOffset(62, 22), GOLD)
		plus.TextStrokeTransparency, plus.ZIndex = 0, 5
		TweenService:Create(plus, TweenInfo.new(0.9),
			{ Position = UDim2.fromOffset(136, 38), TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.9, function() plus:Destroy() end)
	end)
end

coins.Changed:Connect(refresh)
player:GetAttributeChangedSignal("Luck"):Connect(refresh)
for _, boost in ipairs(Config.BOOSTS) do
	player:GetAttributeChangedSignal("Boost_" .. boost.id):Connect(refresh)
end
for _, value in ipairs(eggs:GetChildren()) do
	value.Changed:Connect(refresh)
end

remote.OnClientEvent:Connect(function(kind, data)
	if kind == "message" then
		showMessage(data)
	elseif kind == "lots" then
		lots = data
		refresh()
	end
end)

task.spawn(function()
	while true do
		for _, timer in ipairs(timers) do
			local left = math.max(0, math.ceil(timer.endsAt - workspace:GetServerTimeNow()))
			local time = left >= 60 and (left // 60 .. " мин " .. left % 60 .. " сек") or (left .. " сек")
			timer.label.Text = time .. " · " .. timer.text
			if left == 0 and timer.onEnd then
				timer.onEnd = false
				refresh()
			end
		end
		task.wait(0.25)
	end
end)

search:GetPropertyChangedSignal("Text"):Connect(refresh)

-- пока открыт аукцион, обновляем список с других серверов
task.spawn(function()
	while true do
		task.wait(5)
		if panel.Visible and tab == "auction" then
			remote:FireServer("sync")
		end
	end
end)

render()