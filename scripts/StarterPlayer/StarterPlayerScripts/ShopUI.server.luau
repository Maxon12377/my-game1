-- ShopUI (LocalScript): StarterPlayer/StarterPlayerScripts
-- Наполняет LobbyGui.Root.Body.Pages.Shop: категории слева, карточки по центру.
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")

local Sheets = require(RS:WaitForChild("WeaponSheets"))
local Config = require(RS:WaitForChild("ShopConfig"))
local Artifacts = require(RS:WaitForChild("ArtifactConfig"))
local UI = require(RS:WaitForChild("ThemeTokens"))
local Action = RS:WaitForChild("WeaponRemotes"):WaitForChild("Action")
local room = RS:WaitForChild("RoomState")
local player = Players.LocalPlayer

local C = UI.Colors
local Center = Enum.TextXAlignment.Center
local Right = Enum.TextXAlignment.Right
local at, xy, new = UDim2.fromScale, UDim2.fromOffset, UDim2.new
local CARD_HEIGHT, MAX_GADGETS = 164, 9
local GADGET_ATTRIBUTES = {
	grenade = "Grenades", gas_grenade = "GasGrenades", smoke_grenade = "SmokeGrenades",
	dynamite = "Dynamite", mine = "Mines",
}

local function decode(instance, name)
	return HttpService:JSONDecode(instance:GetAttribute(name) or "{}")
end
local function num(name)
	return player:GetAttribute(name) or 0
end

local shop = player:WaitForChild("PlayerGui"):WaitForChild("LobbyGui")
	:WaitForChild("Root"):WaitForChild("Body"):WaitForChild("Pages"):WaitForChild("Shop")

-- ===== Левая колонка: категории (18% экрана) =====
local SPLIT = 18 / 76
local left = UI.frame(shop, "panel", at(0, 0), new(SPLIT, -3, 1, 0), "Categories")
local center = UI.frame(shop, "panel", new(SPLIT, 3, 0, 0), new(1 - SPLIT, -3, 1, 0), "Catalog")

local section, category = "Weapons", "sidearm"
local categoryButtons, subTabs = {}, {}
local render, queueRender

for i, entry in ipairs(Config.Categories) do
	local count = #Config.Categories
	local b = UI.button(left, "", new(0, 6, (i - 1) / count, 4), new(1, -12, 1 / count, -5))
	b.Name = entry.id
	b.Caption.Text = entry.name
	b.Caption.TextXAlignment = Enum.TextXAlignment.Left
	b.Caption.Position, b.Caption.Size = xy(8, 0), new(0.65, -8, 1, 0)
	b.Caption.TextWrapped = true
	b.Caption.TextSize = 13
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Position, image.Size = at(0.66, 0.12), at(0.32, 0.76)
	image.ScaleType = Enum.ScaleType.Fit
	Sheets.Apply(image, entry.icon)
	image.Parent = b
	categoryButtons[entry.id] = b
	b.Activated:Connect(function()
		section, category = "Weapons", entry.id
		queueRender(true)
	end)
end

-- ===== Центр: подвкладки, заголовок, список =====
for i, name in ipairs({ "Weapons", "Artifacts", "Items" }) do
	local b = UI.button(center, name, new((i - 1) / 3, 6, 0, 6), new(1 / 3, -10, 0, 28), 15)
	subTabs[name] = b
	b.Activated:Connect(function()
		section = name
		queueRender(true)
	end)
end
local header = UI.frame(center, "card", xy(6, 38), new(1, -12, 0, 28), "Header")
local headerText = UI.label(header, "", xy(10, 0), new(1, -20, 1, 0), C.White, 16)
local cards = UI.scroller(center, xy(6, 70), new(1, -12, 1, -76))

local function newCard(order, id)
	local card = UI.frame(cards, "card", xy(0, 0), new(1, -10, 0, CARD_HEIGHT), id)
	card.LayoutOrder = order
	return card
end

local function sprite(parent, id, pos, size)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Position, image.Size = pos, size
	image.ScaleType = Enum.ScaleType.Fit
	Sheets.Apply(image, id)
	image.Parent = parent
end

-- строки "название: значение" с выравниванием значений по правому краю
local function block(card, heading, x, width, rows)
	UI.label(card, heading, new(x, 0, 0, 6), new(width, -8, 0, 18), C.White, 14, nil, UI.Fonts.Title)
	for i, row in ipairs(rows) do
		local y = 8 + i * 17
		UI.label(card, row[1], new(x, 0, 0, y), new(width, -8, 0, 16), C.Text, 13)
		UI.label(card, tostring(row[2]), new(x, 0, 0, y), new(width, -10, 0, 16), row[3] or C.White, 13, Right)
	end
end

local function priceBox(card, x, value, caption, color, enough)
	local box = UI.frame(card, "sunken", new(0.4, x, 1, -34), xy(104, 26))
	UI.label(box, caption, xy(6, 0), xy(40, 26), color, 12, nil, UI.Fonts.Title)
	UI.label(box, tostring(value), xy(44, 0), new(1, -50, 1, 0), enough and C.White or C.Danger, 14, Right)
end

local function buyButton(card, caption, enabled, onClick)
	local b = UI.button(card, caption, new(1, -126, 1, -36), xy(118, 30), 14)
	b:SetAttribute("Action", true)
	b:SetAttribute("Disabled", not enabled)
	if enabled then
		b.Activated:Connect(onClick)
	end
end

local function weaponCard(order, id, owned, allowed, equipped)
	local w = Config.Weapons[id]
	local gadget = w.slotType == "Throwable" or w.slotType == "Mine"
	local card = newCard(order, id)

	local art = UI.frame(card, "sunken", xy(6, 6), new(0.4, -14, 1, -12), "Art")
	sprite(art, id, at(0.04, 0.2), at(0.92, 0.6))
	UI.label(art, w.displayName, new(0, 6, 1, -24), new(1, -12, 0, 20), C.White, 15, Right, UI.Fonts.Title)
	-- акция показывается только при настоящей скидке: oldCoins задаётся в ConfirmedStats
	if w.oldCoins and w.oldCoins > w.coins then
		UI.label(art, "SPECIAL PRICE!", xy(8, 4), new(1, -16, 0, 20), C.Promo, 16, nil, UI.Fonts.Title)
	end
	if not allowed[id] then
		UI.label(art, "Disabled by host", xy(8, 24), new(1, -16, 0, 16), C.Danger, 12)
	end

	local specs = {
		{ "Min. Damage:", w.minDmg },
		{ "Max. Damage:", w.maxDmg },
		{ gadget and "Per purchase:" or "Ammo:", gadget and 3 or w.ammo },
	}
	if gadget then
		table.insert(specs, { "Blast radius:", w.radius })
		if w.fuse then table.insert(specs, { "Fuse:", w.fuse .. "s" }) end
	else
		table.insert(specs, { "Reload time:", string.format("%.1fs", w.reload) })
		table.insert(specs, { "Shot interval:", string.format("%.2fs", w.interval) })
		if w.pellets > 1 then table.insert(specs, { "Pellets:", w.pellets }) end
	end
	block(card, "Specifications", 0.4, 0.35, specs)

	local skilled = true
	local needs = {}
	for _, skill in ipairs({ { "Accuracy", w.accuracy }, { "Strength", w.strength }, { "Explosions", w.explosions } }) do
		local met = num(skill[1]) >= skill[2]
		skilled = skilled and met
		table.insert(needs, { skill[1], skill[2], met and C.White or C.Danger })
	end
	block(card, "Need skills", 0.76, 0.24, needs)

	local coins, cash = num("Coins") >= w.coins, num("Cash") >= w.cash
	local count = gadget and num(GADGET_ATTRIBUTES[id]) or 0
	local has = owned[id] and not gadget
	if has then
		UI.label(card, "Owned", new(0.4, 0, 1, -34), xy(150, 26), C.Promo, 14, nil, UI.Fonts.Title)
	else
		priceBox(card, 0, w.coins, "Coins", C.Coin, coins)
		priceBox(card, 110, w.cash, "Cash", C.Cash, cash)
	end
	if gadget then
		UI.label(card, "You have " .. count, new(0.76, 0, 0, 82), new(0.24, -8, 0, 18), C.Lavender, 13)
	end

	local caption, enabled = gadget and "Buy ×3" or "Buy", true
	if has then
		caption, enabled = id == equipped and "Equipped" or "Equip", id ~= equipped
	elseif gadget and count >= MAX_GADGETS then
		caption, enabled = "Max " .. MAX_GADGETS, false
	elseif not skilled then
		caption, enabled = "Need skills", false
	elseif not (coins and cash) then
		caption, enabled = "Not enough", false
	end
	buyButton(card, caption, enabled, function()
		Action:FireServer(has and "equip" or "buy", id)
	end)
end

local function artifactCard(order, artifact, owned)
	local card = newCard(order, artifact.id)
	local art = UI.frame(card, "sunken", xy(6, 6), new(0.4, -14, 1, -12), "Art")
	UI.label(art, artifact.symbol, at(0, 0.1), at(1, 0.6), C.Lavender, 56, Center)
	UI.label(art, artifact.name, new(0, 6, 1, -24), new(1, -12, 0, 20), C.White, 15, Right, UI.Fonts.Title)
	UI.label(card, artifact.description, new(0.4, 0, 0, 12), new(0.6, -12, 0, 22), C.White, 15)
	UI.label(card, "Permanent while you stay on this server. Applies at next spawn.",
		new(0.4, 0, 0, 40), new(0.6, -12, 0, 18), C.Muted, 12)
	local coins, cash = num("Coins") >= artifact.coins, num("Cash") >= artifact.cash
	if owned[artifact.id] then
		buyButton(card, "Owned", false)
	else
		priceBox(card, 0, artifact.coins, "Coins", C.Coin, coins)
		priceBox(card, 110, artifact.cash, "Cash", C.Cash, cash)
		buyButton(card, (coins and cash) and "Buy" or "Not enough", coins and cash, function()
			Action:FireServer("buyArtifact", artifact.id)
		end)
	end
end

function render()
	for _, child in ipairs(cards:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for name, b in pairs(subTabs) do
		b:SetAttribute("Selected", name == section)
	end
	for id, b in pairs(categoryButtons) do
		b:SetAttribute("Selected", section == "Weapons" and id == category)
	end

	if section == "Artifacts" then
		headerText.Text = "Artifacts"
		local owned = decode(player, "Artifacts")
		for order, artifact in ipairs(Artifacts.List) do
			artifactCard(order, artifact, owned)
		end
		return
	end

	headerText.Text = "Grenades and mines"
	if section == "Weapons" then
		for _, entry in ipairs(Config.Categories) do
			if entry.id == category then headerText.Text = entry.name end
		end
	end
	local owned, allowed = decode(player, "Owned"), decode(room, "Allowed")
	local equipped = decode(player, "Loadout")[player:GetAttribute("Slot") or 1]
	for order, id in ipairs(Sheets.Order) do
		local w = Config.Weapons[id]
		local gadget = w.slotType == "Throwable" or w.slotType == "Mine"
		if (section == "Items" and gadget) or (section == "Weapons" and not gadget and w.category == category) then
			weaponCard(order, id, owned, allowed, equipped)
		end
	end
end

-- несколько атрибутов меняются разом: перерисовываем один раз за кадр
local queued, scrollToTop = false, false
function queueRender(reset)
	scrollToTop = scrollToTop or reset == true
	if queued then return end
	queued = true
	task.defer(function()
		queued = false
		if player:GetAttribute("InMatch") then return end
		render()
		if scrollToTop then
			cards.CanvasPosition = Vector2.zero
			scrollToTop = false
		end
	end)
end

local WATCHED = {
	Owned = true, Artifacts = true, Loadout = true, Slot = true, Coins = true, Cash = true, InMatch = true,
	Accuracy = true, Strength = true, Explosions = true,
}
for _, attribute in pairs(GADGET_ATTRIBUTES) do
	WATCHED[attribute] = true
end
player.AttributeChanged:Connect(function(name)
	if WATCHED[name] then queueRender() end
end)
room:GetAttributeChangedSignal("Allowed"):Connect(function() queueRender() end)
queueRender(true)
