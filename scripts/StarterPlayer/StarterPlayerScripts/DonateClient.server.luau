-- LocalScript с именем DonateClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local PolicyService = game:GetService("PolicyService")
local TweenService = game:GetService("TweenService")

local Donate = require(ReplicatedStorage:WaitForChild("DonateConfig"))
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local player = Players.LocalPlayer

-- бусты влияют на шансы: где платные случайные предметы запрещены, магазина нет
local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
if not ok or policy.ArePaidRandomItemsRestricted then return end

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do object[key] = value end
	object.Parent = parent
	return object
end

local function text(class, parent, value, x, y, w, h, color)
	local object = make(class, parent, {
		Text = value, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = color and 0 or 1, BackgroundColor3 = color or Color3.new(), BorderSizePixel = 0,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5,
	})
	make("UICorner", object, {})
	return object
end

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), { Name = "DonateGui", ResetOnSpawn = false, DisplayOrder = 8 })

-- кнопка магазина пульсирует и блестит
local open = text("TextButton", gui, "💎 МАГАЗИН", 0, 0, 170, 46, Color3.fromRGB(230, 60, 140))
open.AnchorPoint, open.Position = Vector2.new(1, 0), UDim2.new(1, -12, 0, 320)
local openScale = make("UIScale", open, {})
TweenService:Create(openScale, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.08 }):Play()
local shine = make("UIGradient", open, { Rotation = 20, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(210, 210, 210)), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(210, 210, 210)),
}), Offset = Vector2.new(-1, 0) })
TweenService:Create(shine, TweenInfo.new(1.6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 1), { Offset = Vector2.new(1, 0) }):Play()

local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 560),
	BackgroundColor3 = Color3.fromRGB(30, 22, 55), Visible = false, Active = true,
})
make("UICorner", panel, { CornerRadius = UDim.new(0, 18) })
make("UIStroke", panel, { Color = Color3.fromRGB(255, 90, 170), Thickness = 4 })
local scale = make("UIScale", panel, {})
Windows.add(panel)
text("TextLabel", panel, "💎 МАГАЗИН", 60, 10, 280, 36)
text("TextButton", panel, "X", 350, 8, 40, 38, Color3.fromRGB(215, 55, 55)).Activated:Connect(function() panel.Visible = false end)

local list = make("ScrollingFrame", panel, {
	Position = UDim2.fromOffset(8, 54), Size = UDim2.fromOffset(384, 498), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIListLayout", list, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })

local prices, buttons = {}, {}

local function owned(offer)
	if offer.kind == "pass" then return player:GetAttribute(offer.key == "vip" and "PassVIP" or "PassAuto") end
	return offer.key == "starter" and player:GetAttribute("StarterBought")
end

local function incubating()
	for slot = 1, 3 do
		if (player:GetAttribute("IncReady" .. slot) or 0) > workspace:GetServerTimeNow() then return true end
	end
	return false
end

local starterNote

local function refresh()
	for offer, button in pairs(buttons) do
		button.Text = owned(offer) and "✔ Куплено" or (prices[offer.key] and (prices[offer.key] .. " R$") or "...")
	end
	-- выгода считается из настоящих цен, а не придумывается
	if starterNote and prices.starter and prices.double and prices.magnet then
		local separate = (prices.double + prices.magnet) * 2
		starterNote.Visible = prices.starter < separate
		starterNote.Text = "ВЫГОДА " .. math.floor((1 - prices.starter / separate) * 100) .. "% ⭐"
	end
end

for order, offer in ipairs(Donate.OFFERS) do
	if offer.id <= 0 then continue end
	local card = make("Frame", list, { LayoutOrder = order, Size = UDim2.fromOffset(372, offer.key == "starter" and 118 or 92), BackgroundColor3 = offer.color })
	make("UICorner", card, {})
	make("UIGradient", card, { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(130, 130, 130)) })
	text("TextLabel", card, offer.title, 10, 8, 250, 26).TextXAlignment = Enum.TextXAlignment.Left
	local info = text("TextLabel", card, offer.info, 10, 40, 240, 44)
	info.TextXAlignment = Enum.TextXAlignment.Left
	if offer.key == "starter" then
		starterNote = text("TextLabel", card, "", 10, 90, 160, 22, Color3.fromRGB(255, 190, 30))
		starterNote.Visible = false
	end
	local buy = text("TextButton", card, "...", 262, 28, 100, 40, Color3.fromRGB(40, 190, 80))
	buttons[offer] = buy
	buy.Activated:Connect(function()
		if owned(offer) or (offer.key == "hatch" and not incubating()) then
			if offer.key == "hatch" then info.Text = "Сначала положи яйцо в инкубатор" end
			return
		end
		if offer.kind == "pass" then
			MarketplaceService:PromptGamePassPurchase(player, offer.id)
		else
			MarketplaceService:PromptProductPurchase(player, offer.id)
		end
	end)
	task.spawn(function()
		local infoType = offer.kind == "pass" and Enum.InfoType.GamePass or Enum.InfoType.Product
		local found, data = pcall(MarketplaceService.GetProductInfo, MarketplaceService, offer.id, infoType)
		if found then
			prices[offer.key] = data.PriceInRobux
			refresh()
		end
	end)
end

-- настоящие шансы, которые меняют покупки
local odds = make("TextLabel", list, {
	LayoutOrder = 100, Size = UDim2.fromOffset(372, 150), BackgroundColor3 = Color3.fromRGB(18, 13, 35),
	Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), TextWrapped = true,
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

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		updateOdds()
		refresh()
		local screen = gui.AbsoluteSize
		local fit = math.min(1, (screen.X - 16) / 400, (screen.Y - 16) / 560)
		scale.Scale = fit * 0.75
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fit }):Play()
	end
end)

for _, name in ipairs({ "PassVIP", "PassAuto", "StarterBought" }) do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end