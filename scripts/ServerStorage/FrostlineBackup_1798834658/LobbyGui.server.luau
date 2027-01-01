-- LobbyGui (LocalScript): StarterPlayerScripts. Лобби, магазин и боевой HUD. M: выход из матча в лобби.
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

local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local playerGui = player:WaitForChild("PlayerGui")
local function screen(name, order)
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = order
	g.Parent = playerGui
	return g
end
local gui = screen("LobbyGui", 10)
local hudGui = screen("HudGui", 5)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local backdrop = Instance.new("Frame") -- закрывает весь экран, включая поля вокруг 16:9
backdrop.Size = S(1, 1)
backdrop.BackgroundColor3 = C.Inset
backdrop.BorderSizePixel = 0
backdrop.Active = true
backdrop.Parent = gui
local root = UI.root(gui)
local hudRoot = UI.root(hudGui)
hudRoot.BackgroundTransparency = 1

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

-- Верхняя строка
local top = UI.panel(root, "Top", S(0.18, 0.015), S(0.81, 0.08))
local levelText = UI.label(top, "", S(0.015, 0.1), S(0.2, 0.5), C.Frost)
local xpBack = UI.panel(top, "Xp", S(0.015, 0.68), S(0.2, 0.18), C.Inset)
local xpFill = Instance.new("Frame")
xpFill.BackgroundColor3 = C.Teal
xpFill.BorderSizePixel = 0
xpFill.Parent = xpBack
local coinText = UI.label(top, "", S(0.27, 0.22), S(0.19, 0.56), C.Coin)
local cashText = UI.label(top, "", S(0.53, 0.22), S(0.14, 0.56), C.Violet)
UI.label(top, "Server: Europe A", S(0.76, 0.25), S(0.22, 0.5), C.Muted)

-- Страницы
local pages, navButtons = {}, {}
function page(name)
	local p = UI.panel(root, name, S(0.18, 0.11), S(0.59, 0.875))
	p.Visible = false
	pages[name] = p
	return p
end
local function open(name)
	for key, p in pairs(pages) do
		p.Visible = key == name
		if navButtons[key] then navButtons[key]:SetAttribute("Selected", key == name) end
	end
end

-- Левая навигация
local rail = UI.panel(root, "Rail", S(0.01, 0.015), S(0.16, 0.97))
UI.label(rail, "FROSTLINE", S(0.08, 0.02), S(0.84, 0.06), C.Teal, UI.Fonts.Title)
local play = UI.button(rail, "Battlezone", S(0.06, 0.1), S(0.88, 0.11))
play.Caption.TextColor3 = C.Gold
play.Activated:Connect(function() Action:FireServer("deploy") end)
for i, name in ipairs({ "Shop", "Arsenal", "Profile", "Bank", "Leaders", "Settings" }) do
	local b = UI.button(rail, name, S(0.06, 0.25 + (i - 1) * 0.085), S(0.88, 0.07))
	navButtons[name] = b
	b.Activated:Connect(function() open(name) end)
end
for _, x in ipairs({ 0.47, 0.68 }) do
	local plus = UI.button(top, "+", S(x, 0.18), S(0.035, 0.64))
	plus.Activated:Connect(function() open("Bank") end)
end

-- Комната: вкладка «Основное» 7×7 и «Тяжёлое» (SheetB)
local roomPanel = page("Arsenal")
local tabCore = UI.button(roomPanel, "Core 7×7", S(0.02, 0.02), S(0.22, 0.08))
local tabHeavy = UI.button(roomPanel, "Heavy & Gadgets", S(0.25, 0.02), S(0.26, 0.08))
local all = UI.button(roomPanel, "Select / Deselect All", S(0.68, 0.89), S(0.3, 0.09))
local hostLabel = UI.label(roomPanel, "", S(0.02, 0.9), S(0.6, 0.07), C.Muted)
local checks = {}

local tooltip = UI.label(gui, "", S(0, 0), UDim2.fromOffset(220, 26), C.Frost)
tooltip.BackgroundTransparency = 0
tooltip.BackgroundColor3 = C.Hull
tooltip.TextXAlignment = Enum.TextXAlignment.Center
tooltip.ZIndex = 500
tooltip.Visible = false
UI.stroke(tooltip)
local hovered = nil
local function moveTooltip()
	local mouse = UIS:GetMouseLocation()
	local x = math.min(mouse.X + 14, gui.AbsoluteSize.X - 224)
	tooltip.Position = UDim2.fromOffset(x, mouse.Y + 16)
end
UIS.InputChanged:Connect(function(input)
	if tooltip.Visible and input.UserInputType == Enum.UserInputType.MouseMovement then
		moveTooltip()
	end
end)
roomPanel:GetPropertyChangedSignal("Visible"):Connect(function()
	tooltip.Visible = false
end)

local function grid(ids)
	local frame = scroller(roomPanel, S(0.02, 0.12), S(0.96, 0.75))
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(1 / 7, -8, 1, 0)
	local cellRatio = Instance.new("UIAspectRatioConstraint")
	cellRatio.AspectRatio = 2.4 -- высота ячейки следует за шириной
	cellRatio.Parent = layout
	layout.CellPadding = UDim2.fromOffset(4, 3)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = frame
	for order, id in ipairs(ids) do
		local cell = UI.button(frame, "", S(0, 0), S(0, 0))
		cell.LayoutOrder = order
		icon(cell, id, S(0.22, 0.05), S(0.76, 0.9))
		local mark = UI.label(cell, "", S(0.02, 0.2), S(0.2, 0.6), C.Lime)
		checks[id] = mark
		cell.MouseEnter:Connect(function()
			hovered = id
			tooltip.Text = Config.Weapons[id].displayName
			moveTooltip()
			tooltip.Visible = true
		end)
		cell.MouseLeave:Connect(function()
			if hovered == id then
				tooltip.Visible = false
			end
		end)
		cell.Activated:Connect(function()
			Action:FireServer("allow", id, not decode(room, "Allowed")[id])
		end)
	end
	return frame
end

local heavy = {}
for _, id in ipairs(Sheets.Order) do
	if Sheets.Sprites[id].sheet == "B" then table.insert(heavy, id) end
end
local coreGrid, heavyGrid = grid(Sheets.RoomGrid49), grid(heavy)
heavyGrid.Visible = false
local function showTab(core)
	coreGrid.Visible, heavyGrid.Visible = core, not core
	tabCore:SetAttribute("Selected", core)
	tabHeavy:SetAttribute("Selected", not core)
end
tabCore.Activated:Connect(function() showTab(true) end)
tabHeavy.Activated:Connect(function() showTab(false) end)
showTab(true)
all.Activated:Connect(function()
	local allowed = decode(room, "Allowed")
	local every = true
	for _, id in ipairs(Sheets.Order) do
		every = every and allowed[id] == true
	end
	Action:FireServer("allowAll", not every)
end)

local function renderRoom()
	local allowed = decode(room, "Allowed")
	for id, mark in pairs(checks) do
		mark.Text = allowed[id] and "✓" or "✕"
		mark.TextColor3 = allowed[id] and C.Lime or C.Coral
	end
	hostLabel.Text = room:GetAttribute("HostId") == player.UserId and "You are the room host" or "Only the host can change this list"
end
room.AttributeChanged:Connect(renderRoom)
renderRoom()

-- Профиль, банк, лидеры, настройки
local profile = page("Profile")
local profileText = UI.label(profile, "", S(0.05, 0.05), S(0.9, 0.35))
for i, skill in ipairs({ "Accuracy", "Strength", "Explosions" }) do
	local b = UI.button(profile, "+ " .. skill, S(0.05, 0.45 + (i - 1) * 0.11), S(0.4, 0.085))
	b.Activated:Connect(function() Action:FireServer("skill", skill) end)
end

local bank = page("Bank")
UI.label(bank, "Exchange game coins for cash", S(0.05, 0.08), S(0.9, 0.08))
local exchange = UI.button(bank, "1000 coins → 5 cash", S(0.05, 0.22), S(0.45, 0.1))
exchange.Activated:Connect(function() Action:FireServer("exchange") end)

local leaders = page("Leaders")
local leaderText = UI.label(leaders, "", S(0.05, 0.04), S(0.9, 0.9))
leaderText.TextYAlignment = Enum.TextYAlignment.Top

local settings = page("Settings")
UI.label(settings, "Camera distance in battle", S(0.05, 0.08), S(0.9, 0.08))
for i, option in ipairs({ { "Near", 42 }, { "Normal", 55 }, { "Far", 70 } }) do
	local b = UI.button(settings, option[1], S(0.05 + (i - 1) * 0.22, 0.2), S(0.2, 0.09))
	b.Activated:Connect(function() player:SetAttribute("CamDistance", option[2]) end)
end

-- Правая колонка: игроки и общий чат
local online = UI.panel(root, "Online", S(0.78, 0.11), S(0.21, 0.4))
UI.label(online, "Players online", S(0.05, 0.02), S(0.9, 0.09), C.Teal)
local onlineText = UI.label(online, "", S(0.05, 0.13), S(0.9, 0.84))
onlineText.TextYAlignment = Enum.TextYAlignment.Top

local chat = UI.panel(root, "Chat", S(0.78, 0.52), S(0.21, 0.465))
UI.label(chat, "General chat", S(0.05, 0.02), S(0.9, 0.08), C.Teal)
local log = scroller(chat, S(0.03, 0.12), S(0.94, 0.74))
local logLayout = Instance.new("UIListLayout")
logLayout.SortOrder = Enum.SortOrder.LayoutOrder
logLayout.Parent = log
local input = UI.textBox(chat, "Message", S(0.03, 0.88), S(0.68, 0.1))
local send = UI.button(chat, "Send", S(0.73, 0.88), S(0.24, 0.1))
local function submit()
	local text = input.Text
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if text ~= "" and general then
		input.Text = ""
		general:SendAsync(text)
	end
end
send.Activated:Connect(submit)
input.FocusLost:Connect(function(enter) if enter then submit() end end)
local lines = 0
TextChatService.MessageReceived:Connect(function(message)
	lines += 1
	local line = UI.label(log, "", S(0, 0), UDim2.new(1, -8, 0, 0))
	line.TextScaled = false
	line.TextSize = 14
	line.TextWrapped = true
	line.RichText = true
	line.AutomaticSize = Enum.AutomaticSize.Y
	line.Text = (message.PrefixText or "") .. " " .. message.Text
	line.LayoutOrder = lines
	local old = log:GetChildren()
	if #old > 60 then
		for _, child in ipairs(old) do
			if child:IsA("TextLabel") then child:Destroy() break end
		end
	end
	log.CanvasPosition = Vector2.new(0, 1e5)
end)

-- Боевой HUD
local hud = UI.panel(hudRoot, "Hud", S(0.01, 0.8), S(0.46, 0.185), C.Hull)
local weaponIcon = icon(hud, nil, S(0.01, 0.04), S(0.28, 0.58))
local title = UI.label(hud, "", S(0.31, 0.03), S(0.67, 0.2), C.Gold)
local info = UI.label(hud, "", S(0.31, 0.24), S(0.67, 0.17))
local function bar(y, color)
	local back = UI.panel(hud, "Bar", S(0.31, y), S(0.66, 0.1), C.Inset)
	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = back
	return fill
end
local ammoFill = bar(0.44, C.Gold)
local hpFill = bar(0.57, C.Coral)
local counters = {}
for i, item in ipairs({ { "grenade", "Grenades" }, { "gas_grenade", "GasGrenades" }, { "mine", "Mines" } }) do
	local x = 0.02 + (i - 1) * 0.17
	icon(hud, item[1], S(x, 0.7), S(0.07, 0.27))
	counters[item[2]] = UI.label(hud, "0", S(x + 0.08, 0.7), S(0.07, 0.27))
end
local hpText = UI.label(hud, "", S(0.56, 0.72), S(0.4, 0.22), C.Coral)
local menu = UI.button(hudRoot, "Menu (M)", S(0.87, 0.02), S(0.11, 0.055))
menu.Activated:Connect(function() Action:FireServer("leave") end)
UIS.InputBegan:Connect(function(key, processed)
	if not processed and key.KeyCode == Enum.KeyCode.M and player:GetAttribute("InMatch") then
		Action:FireServer("leave")
	end
end)
game:GetService("RunService").Heartbeat:Connect(function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		hpFill.Size = S(math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1), 1)
		hpText.Text = string.format("HP %d / %d", math.floor(humanoid.Health), math.floor(humanoid.MaxHealth))
	end
end)

local function refresh()
	local get = function(key) return player:GetAttribute(key) or 0 end
	local inMatch = player:GetAttribute("InMatch") == true
	gui.Enabled, hudGui.Enabled = not inMatch, inMatch
	levelText.Text = string.format("Level %d   EXP %d / 1000", math.max(get("Level"), 1), get("XP") % 1000)
	xpFill.Size = S((get("XP") % 1000) / 1000, 1)
	coinText.Text = "Coins " .. get("Coins")
	cashText.Text = "Cash " .. get("Cash")
	profileText.Text = string.format("%s\nKills: %d\nDeaths: %d\nSkill points: %d\nAccuracy %d, Strength %d, Explosions %d",
		player.DisplayName, get("Kills"), get("Deaths"), get("SkillPoints"), get("Accuracy"), get("Strength"), get("Explosions"))

	local slot = player:GetAttribute("Slot") or 1
	local id = decode(player, "Loadout")[slot]
	local w = id and Config.Weapons[id]
	weaponIcon.Visible = w ~= nil
	if w then
		Sheets.Apply(weaponIcon, id)
		title.Text = w.displayName
		local ammo = get("Ammo")
		local state = player:GetAttribute("Reloading") and "reloading" or string.format("ammo %d / %d", ammo, w.ammo)
		info.Text = string.format("[%d] damage %d–%d, %s", slot, w.minDmg, w.maxDmg, state)
		ammoFill.Size = S(math.clamp(ammo / w.ammo, 0, 1), 1)
	end
	for key, label in pairs(counters) do
		label.Text = tostring(get(key))
	end
end
player.AttributeChanged:Connect(refresh)

page("Shop") -- содержимое строит ShopUI
open("Shop")
refresh()

while true do
	local all = Players:GetPlayers()
	table.sort(all, function(x, y) return (x:GetAttribute("Kills") or 0) > (y:GetAttribute("Kills") or 0) end)
	local names, scores = {}, {}
	for i, p in ipairs(all) do
		if i > 12 then break end
		table.insert(names, string.format("%s  (lv %d)", p.DisplayName, p:GetAttribute("Level") or 1))
		table.insert(scores, string.format("%d. %s — %d kills", i, p.DisplayName, p:GetAttribute("Kills") or 0))
	end
	onlineText.Text = table.concat(names, "\n")
	leaderText.Text = table.concat(scores, "\n")
	task.wait(1)
end
