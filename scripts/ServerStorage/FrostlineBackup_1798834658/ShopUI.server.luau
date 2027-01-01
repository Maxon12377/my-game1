-- ShopUI (LocalScript): StarterPlayerScripts. Заполняет страницу Shop внутри LobbyGui.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Sheets = require(RS:WaitForChild("WeaponSheets"))
local Config = require(RS:WaitForChild("ShopConfig"))
local UI = require(RS:WaitForChild("ThemeTokens"))
local remotes = RS:WaitForChild("WeaponRemotes")
local Action = remotes:WaitForChild("Action")
local room = RS:WaitForChild("RoomState")
local player = Players.LocalPlayer
local C = UI.Colors
local S = UDim2.fromScale

local function decode(instance, name)
	return HttpService:JSONDecode(instance:GetAttribute(name) or "{}")
end

local function icon(parent, id, pos, size)
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Position, image.Size = pos, size
	image.ScaleType = Enum.ScaleType.Fit
	if id then Sheets.Apply(image, id) end
	image.Parent = parent
	return image
end

local function scroller(parent, pos, size)
	local s = Instance.new("ScrollingFrame")
	s.Position, s.Size = pos, size
	s.BackgroundColor3 = C.Inset
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 6
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.CanvasSize = S(0, 0)
	s.Parent = parent
	return s
end

local lobby = player:WaitForChild("PlayerGui"):WaitForChild("LobbyGui")
local shopPage = lobby:WaitForChild("Root"):WaitForChild("Shop")
-- Магазин: категории сверху, карточки в две колонки
local shop = shopPage
local tabWeapons = UI.button(shop, "Weapons", S(0.01, 0.01), S(0.2, 0.055))
local tabItems = UI.button(shop, "Items", S(0.22, 0.01), S(0.2, 0.055))
local strip = UI.panel(shop, "Categories", S(0.01, 0.075), S(0.98, 0.17), C.Hull)
local cards = scroller(shop, S(0.01, 0.255), S(0.98, 0.735))
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.new(0.5, -8, 0, 170)
layout.CellPadding = UDim2.fromOffset(6, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = cards
local currentCategory, items = "sidearm", false

local function renderShop()
	for _, child in ipairs(cards:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	local owned = decode(player, "Owned")
	strip.Visible = not items
	tabWeapons:SetAttribute("Selected", not items)
	tabItems:SetAttribute("Selected", items)
	for order, id in ipairs(Sheets.Order) do
		local w = Config.Weapons[id]
		local gadget = w.slotType == "Throwable" or w.slotType == "Mine"
		if (items and gadget) or (not items and not gadget and w.category == currentCategory) then
			local card = UI.panel(cards, id, S(0, 0), S(0, 0))
			card.LayoutOrder = order
			UI.label(card, w.displayName, S(0.03, 0.03), S(0.6, 0.15), C.Gold)
			icon(card, id, S(0.03, 0.2), S(0.44, 0.42))
			UI.label(card, string.format("Specifications\nMin. Damage: %d\nMax. Damage: %d\nAmmo: %d\nReload time: %.1fs\nShot interval: %.2fs\nSpread: %d°",
				w.minDmg, w.maxDmg, w.ammo, w.reload, w.interval, w.spread), S(0.5, 0.18), S(0.27, 0.6))
			UI.label(card, string.format("Need skills\nAccuracy: %d\nStrength: %d\nExplosions: %d", w.accuracy, w.strength, w.explosions), S(0.78, 0.18), S(0.21, 0.4), C.Muted)
			UI.label(card, w.coins .. " coins / " .. w.cash .. " cash", S(0.03, 0.66), S(0.44, 0.13), C.Coin)
			local has = owned[id] and not gadget
			local skilled = (player:GetAttribute("Accuracy") or 0) >= w.accuracy and (player:GetAttribute("Strength") or 0) >= w.strength and (player:GetAttribute("Explosions") or 0) >= w.explosions
			local caption = has and "Equip" or (not skilled and "Need skills") or (gadget and "Buy ×3" or "Buy")
			local button = UI.button(card, caption, S(0.03, 0.8), S(0.94, 0.17))
			button.Caption.TextColor3 = (has or skilled) and Color3.new(1, 1, 1) or C.Coral
			button:SetAttribute("Action", true)
			button.Activated:Connect(function()
				Action:FireServer(has and "equip" or "buy", id)
			end)
		end
	end
end
tabWeapons.Activated:Connect(function() items = false renderShop() end)
tabItems.Activated:Connect(function() items = true renderShop() end)

local categoryButtons = {}
for i, category in ipairs(Config.Categories) do
	local b = UI.button(strip, category.name, S(0.005 + ((i - 1) % 5) * 0.199, i > 5 and 0.52 or 0.04), S(0.194, 0.44))
	b.Caption.Size = S(0.6, 0.6)
	icon(b, category.icon, S(0.66, 0.1), S(0.32, 0.8))
	categoryButtons[category.id] = b
	b.Activated:Connect(function()
		currentCategory = category.id
		for id, other in pairs(categoryButtons) do
			other:SetAttribute("Selected", id == currentCategory)
		end
		renderShop()
	end)
end
categoryButtons.sidearm:SetAttribute("Selected", true)

player.AttributeChanged:Connect(function(name)
	if name == "Owned" or name == "Accuracy" or name == "Strength" or name == "Explosions" then
		renderShop()
	end
end)
renderShop()
