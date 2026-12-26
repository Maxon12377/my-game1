-- LocalScript с именем DonateClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Donate = require(ReplicatedStorage:WaitForChild("DonateConfig"))
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local PetConfig = require(ReplicatedStorage:WaitForChild("PetConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local Style = require(ReplicatedStorage:WaitForChild("WindowStyle"))
local player = Players.LocalPlayer

-- бусты влияют на шансы: где платные случайные предметы запрещены, магазина нет
local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
if not ok or policy.ArePaidRandomItemsRestricted then return end

local offers, byKey = {}, {}
for _, offer in ipairs(Donate.OFFERS) do
	if offer.id > 0 or RunService:IsStudio() then
		table.insert(offers, offer)
		byKey[offer.key] = offer
	end
end
if #offers == 0 then return end

local WHITE, GOLD = Color3.new(1, 1, 1), Color3.fromRGB(255, 205, 50)
local GREEN, GRAY = Color3.fromRGB(40, 190, 80), Color3.fromRGB(110, 110, 125)

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do object[key] = value end
	object.Parent = parent
	return object
end

local function text(class, parent, value, x, y, w, h, color)
	local object = make(class, parent, {
		Text = value, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = color and 0 or 1, BackgroundColor3 = color or WHITE, BorderSizePixel = 0,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = WHITE, TextStrokeTransparency = 0.4,
	})
	make("UICorner", object, {})
	return object
end

local function pulse(object, size, time)
	local scale = make("UIScale", object, {})
	TweenService:Create(scale, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = size }):Play()
end

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "DonateGui", ResetOnSpawn = false, DisplayOrder = 8, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

-- ===== КНОПКИ НА ЭКРАНЕ =====
local open = text("TextButton", gui, "💎 МАГАЗИН", 0, 0, 170, 46, Color3.fromRGB(230, 60, 140))
open.AnchorPoint, open.Position = Vector2.new(1, 0), UDim2.new(1, -12, 0, 320)
make("UIStroke", open, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Thickness = 3 })
pulse(open, 1.08, 0.7)
-- значок на кнопке, пока стартовый набор не куплен
local sticker = text("TextLabel", open, "🔥", 0, 0, 48, 22, Color3.fromRGB(230, 45, 55))
sticker.AnchorPoint, sticker.Position, sticker.Rotation = Vector2.new(0.5, 0.5), UDim2.new(1, -18, 0, 1), 8
make("UIStroke", sticker, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Thickness = 1.5 })

-- ===== ЯЙЦО, КОТОРОЕ СТУЧИТСЯ: кнопка "вылупить всё" =====
local quick = text("TextButton", gui, "", 0, 0, 132, 146)
quick.AnchorPoint, quick.Visible = Vector2.new(0.5, 0), false
local DARK, ORANGE = Color3.fromRGB(70, 35, 25), Color3.fromRGB(255, 120, 50)

-- объект с центром в точке (x, y) внутри кнопки
local function at(class, x, y, w, h, z, props)
	local object = make(class, quick, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BorderSizePixel = 0, ZIndex = z,
	})
	for key, value in pairs(props) do object[key] = value end
	return object
end

local function label(x, y, w, h, z, value, props)
	local object = at("TextLabel", x, y, w, h, z, props)
	object.Text, object.Font, object.TextScaled = value, Enum.Font.FredokaOne, true
	return object
end

local function round(object, radius, strokeColor)
	make("UICorner", object, { CornerRadius = UDim.new(radius, 0) })
	make("UIStroke", object, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = strokeColor, Thickness = 2.5 })
end

-- крутящиеся лучи за яйцом
local rays = {}
for i = 1, 6 do
	rays[i] = at("Frame", 66, 56, 9, 112, 1, { BackgroundColor3 = ORANGE, Rotation = i * 30 })
	make("UIGradient", rays[i], { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
	}) })
end

local glow = at("Frame", 66, 56, 74, 74, 2, { BackgroundColor3 = WHITE, BackgroundTransparency = 0.2 })
round(glow, 1, ORANGE)
pulse(glow, 1.1, 0.8)

local shell = at("ImageLabel", 66, 54, 86, 86, 3, { BackgroundTransparency = 1 })
local shellScale = make("UIScale", shell, {})

for i, spot in ipairs({ { 20, 28 }, { 114, 66 }, { 26, 84 } }) do
	local star = label(spot[1], spot[2], 20, 20, 4, "✦", {
		BackgroundTransparency = 1, TextColor3 = WHITE, TextStrokeColor3 = ORANGE,
		TextTransparency = 1, TextStrokeTransparency = 1,
	})
	TweenService:Create(star, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.35),
		{ TextTransparency = 0, TextStrokeTransparency = 0 }):Play()
end

local priceTag = label(66, 104, 128, 28, 5, "⚡ Вылупить", {
	BackgroundColor3 = GREEN, TextColor3 = WHITE, TextStrokeTransparency = 0.4, Rotation = -4,
})
round(priceTag, 0.4, WHITE)
make("UIPadding", priceTag, { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })

local timer = label(66, 132, 132, 17, 5, "", {
	BackgroundTransparency = 1, TextColor3 = WHITE, TextStrokeColor3 = DARK, TextStrokeTransparency = 0,
})

local bubble = label(106, 12, 70, 24, 6, "Тук-тук!", { BackgroundColor3 = WHITE, TextColor3 = DARK, Rotation = 8, Visible = false })
round(bubble, 0.5, DARK)
make("UIPadding", bubble, { PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) })

RunService.RenderStepped:Connect(function()
	if not quick.Visible then return end
	for i, ray in ipairs(rays) do ray.Rotation = i * 30 + os.clock() * 25 % 360 end
end)

-- яйцо время от времени трясётся
task.spawn(function()
	while true do
		task.wait(2.4)
		if quick.Visible then
			bubble.Visible = true
			for _, angle in ipairs({ -16, 14, -11, 8, -4, 0 }) do
				TweenService:Create(shell, TweenInfo.new(0.08), { Rotation = angle }):Play()
				task.wait(0.08)
			end
			task.wait(0.8)
			bubble.Visible = false
		end
	end
end)

local quickScale = make("UIScale", quick, {})
local function squash(value)
	TweenService:Create(shellScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = value }):Play()
end
quick.MouseEnter:Connect(function() squash(1.15) end)
quick.MouseLeave:Connect(function() squash(1) end)
quick.MouseButton1Down:Connect(function() squash(0.85) end)
quick.MouseButton1Up:Connect(function() squash(1.15) end)

-- под кнопкой магазина; на низком экране - слева от колонки кнопок
local function placeQuick()
	local low = gui.AbsoluteSize.Y < 525
	quick.Position = low and UDim2.new(1, -272, 0, 270) or UDim2.new(1, -97, 0, 374)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeQuick)
placeQuick()

-- ===== ОКНО =====
local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 560),
	BackgroundColor3 = Color3.fromRGB(30, 22, 55), Visible = false, Active = true,
})
Style.window(panel, "treasure")
local scale = make("UIScale", panel, {})
Windows.add(panel)
text("TextLabel", panel, "💎 МАГАЗИН 💎", 60, 10, 280, 36).TextColor3 = GOLD
local close = text("TextButton", panel, "X", 350, 8, 40, 38, Color3.fromRGB(215, 55, 55))
Style.close(close)
close.Activated:Connect(function() panel.Visible = false end)

local list = make("ScrollingFrame", panel, {
	Position = UDim2.fromOffset(8, 54), Size = UDim2.fromOffset(384, 498), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIListLayout", list, { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", list, { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) })

local prices, cards, sections = {}, {}, {}

local function owned(offer)
	if offer.key == "vip" then return player:GetAttribute("PassVIP") == true end
	if offer.key == "auto" then return player:GetAttribute("PassAuto") == true end
	return offer.key == "starter" and player:GetAttribute("StarterBought") == true
end

-- сколько секунд ждать самое долгое яйцо в инкубаторе и какое оно
local function longestWait()
	local longest, eggId = 0, nil
	for slot = 1, PetConfig.SLOTS do
		local left = math.ceil((player:GetAttribute("IncReady" .. slot) or 0) - workspace:GetServerTimeNow())
		if left > longest then longest, eggId = left, player:GetAttribute("IncEgg" .. slot) end
	end
	return longest, eggId
end

local function buy(offer)
	if offer.id <= 0 or owned(offer) then return end
	if offer.key == "hatch" and longestWait() <= 0 then return end
	if offer.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(player, offer.id)
	else
		MarketplaceService:PromptProductPurchase(player, offer.id)
	end
end

local function refresh()
	local wait_, waitEgg = longestWait()
	for offer, card in pairs(cards) do
		local price = prices[offer.key] and (prices[offer.key] .. " R$") or (offer.id > 0 and "..." or "нет ID")
		local label, note, color = price, "", GREEN
		if owned(offer) then
			label, color = "✔ ЕСТЬ", GRAY
		elseif offer.key == "double" or offer.key == "magnet" then
			local left = math.ceil((player:GetAttribute("Boost_" .. offer.key) or 0) - workspace:GetServerTimeNow())
			if left > 0 then
				note, label = "⏳ Работает: " .. PetConfig.formatTime(left), "+" .. Donate.BOOST_MINUTES .. " мин\n" .. price
			end
		elseif offer.key == "hatch" then
			if wait_ > 0 then
				note = "Сэкономишь " .. PetConfig.formatTime(wait_)
			else
				note, color = "Сначала положи яйцо в инкубатор", GRAY
			end
		end
		card.button.Text, card.button.BackgroundColor3, card.note.Text = label, color, note
	end

	-- выгода считается из настоящих цен: столько же удачи и магнита по отдельности
	local saving
	local starter = byKey.starter
	if starter and prices.starter and prices.double and prices.magnet then
		local separate = (prices.double + prices.magnet) * (Donate.STARTER_MINUTES / Donate.BOOST_MINUTES)
		if prices.starter < separate then saving = math.floor((1 - prices.starter / separate) * 100) end
	end
	if cards[starter] then
		cards[starter].frame.Visible = not owned(starter)
		cards[starter].note.Text = saving and ("⭐ ВЫГОДА " .. saving .. "%") or ""
	end
	sticker.Visible = starter ~= nil and not owned(starter)
	sticker.Text = saving and ("-" .. saving .. "%") or "🔥"

	local hatch = byKey.hatch
	local visible = hatch ~= nil and wait_ > 120 and not panel.Visible
	if visible and not quick.Visible then
		quickScale.Scale = 0.3
		TweenService:Create(quickScale, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	quick.Visible = visible
	if visible then
		if waitEgg and Config.EGGS[waitEgg] then Config.apply(shell, waitEgg) end
		priceTag.Text = "⚡ Вылупить" .. (prices.hatch and (" " .. prices.hatch .. " R$") or "")
		timer.Text = "ждать ещё " .. (wait_ >= 3600 and (wait_ // 3600 .. "ч " .. wait_ % 3600 // 60 .. "м") or (math.ceil(wait_ / 60) .. " мин"))
	end
end

for order, offer in ipairs(offers) do
	if offer.section and not sections[offer.section] then
		sections[offer.section] = true
		local header = text("TextLabel", list, offer.section, 0, 0, 368, 24)
		header.LayoutOrder, header.TextColor3 = order * 10 - 1, GOLD
	end
	local hero = offer.key == "starter"
	local height = hero and 156 or (offer.key == "vip" and 128 or 100)
	local frame = make("Frame", list, { LayoutOrder = order * 10, Size = UDim2.fromOffset(368, height), BackgroundColor3 = offer.color })
	make("UICorner", frame, { CornerRadius = UDim.new(0, 14) })
	local gradient = make("UIGradient", frame, { Rotation = 90, Color = ColorSequence.new(WHITE, Color3.fromRGB(135, 135, 135)) })
	local stroke = make("UIStroke", frame, { Color = hero and GOLD or WHITE, Thickness = hero and 4 or 1.5, Transparency = hero and 0 or 0.6 })
	if hero then
		gradient.Rotation = 60
		TweenService:Create(stroke, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Color = WHITE }):Play()
	end
	local title = text("TextLabel", frame, offer.title, 12, 8, offer.badge and 236 or 340, hero and 30 or 24)
	title.TextXAlignment = Enum.TextXAlignment.Left
	local info = text("TextLabel", frame, offer.info, 12, hero and 42 or 36, 232, height - (hero and 70 or 62))
	info.TextScaled, info.TextSize, info.TextWrapped, info.Font = false, 14, true, Enum.Font.GothamBold
	info.TextXAlignment, info.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	local note = text("TextLabel", frame, "", 12, height - 25, 232, 18)
	note.TextXAlignment, note.TextColor3 = Enum.TextXAlignment.Left, Color3.fromRGB(255, 240, 120)
	if offer.badge then
		local badge = text("TextLabel", frame, offer.badge, 262, 8, 94, 22, Color3.fromRGB(255, 180, 20))
		badge.Rotation = 4
	end
	local button = text("TextButton", frame, "...", 256, height - 58, 102, 46, GREEN)
	Style.button(button)
	make("UIStroke", button, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Thickness = 2 })
	if hero then pulse(button, 1.07, 0.6) end
	button.Activated:Connect(function() buy(offer) end)
	cards[offer] = { frame = frame, button = button, note = note }

	if offer.id > 0 then
		task.spawn(function()
			local infoType = offer.kind == "pass" and Enum.InfoType.GamePass or Enum.InfoType.Product
			local found, data = pcall(MarketplaceService.GetProductInfo, MarketplaceService, offer.id, infoType)
			if found then
				prices[offer.key] = data.PriceInRobux
				refresh()
			end
		end)
	end
end

-- настоящие шансы, которые меняют покупки
local odds = make("TextLabel", list, {
	LayoutOrder = 1000, Size = UDim2.fromOffset(368, 150), BackgroundColor3 = Style.THEMES.treasure.card,
	Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = WHITE, TextWrapped = true,
})
make("UICorner", odds, {})

local function updateOdds()
	local base = Config.DROP_CHANCE + (player:GetAttribute("Luck") or 0) * Config.LUCK_BONUS
	local lines = { string.format("📊 Шанс яйца за тап: %g%%, с двойной удачей %g%%", base, base * 2), "Редкость выпавшего яйца: обычно → с магнитом" }
	local sums, boosted, total, totalBoosted = {}, {}, 0, 0
	for _, egg in ipairs(Config.EGGS) do
		local weight = egg.weight * ((egg.id > 16 and not egg.secret) and 3 or 1)
		local name = egg.rarity.name
		sums[name] = (sums[name] or 0) + egg.weight
		boosted[name] = (boosted[name] or 0) + weight
		total += egg.weight
		totalBoosted += weight
	end
	for _, rarity in ipairs(Config.RARITIES) do
		table.insert(lines, string.format("%s: %.5f%% → %.5f%%", rarity.name,
			(sums[rarity.name] or 0) / total * 100, (boosted[rarity.name] or 0) / totalBoosted * 100))
	end
	odds.Text = table.concat(lines, "\n")
end

local function show()
	panel.Visible = true
	updateOdds()
	refresh()
	local screen = gui.AbsoluteSize
	local fit = math.min(1, (screen.X - 16) / 400, (screen.Y - 16) / 630)
	scale.Scale = fit * 0.75
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fit }):Play()
end

open.Activated:Connect(function()
	if panel.Visible then panel.Visible = false else show() end
end)
quick.Activated:Connect(function()
	local hatch = byKey.hatch
	if hatch.id > 0 then buy(hatch) else show() end
end)

for _, name in ipairs({ "PassVIP", "PassAuto", "StarterBought" }) do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end

-- таймеры бустов и инкубатора
while true do
	refresh()
	task.wait(1)
end