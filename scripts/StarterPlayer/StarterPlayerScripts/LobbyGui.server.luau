-- LobbyGui (LocalScript): StarterPlayer/StarterPlayerScripts
-- Каркас лобби, вкладки, игроки, чат и боевой HUD. Страницу Shop наполняет ShopUI.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local SoundService = game:GetService("SoundService")
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")
local RS = game:GetService("ReplicatedStorage")

local Sheets = require(RS:WaitForChild("WeaponSheets"))
local Config = require(RS:WaitForChild("ShopConfig"))
local Artifacts = require(RS:WaitForChild("ArtifactConfig"))
local UI = require(RS:WaitForChild("ThemeTokens"))
local remotes = RS:WaitForChild("WeaponRemotes")
local Action = remotes:WaitForChild("Action")
local Social = RS:WaitForChild("SocialRemotes"):WaitForChild("Social")
local room = RS:WaitForChild("RoomState")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local C = UI.Colors
local Center = Enum.TextXAlignment.Center
local Right = Enum.TextXAlignment.Right
local at, xy, new = UDim2.fromScale, UDim2.fromOffset, UDim2.new

local function decode(instance, name)
	return HttpService:JSONDecode(instance:GetAttribute(name) or "{}")
end
local function num(who, name)
	return who:GetAttribute(name) or 0
end

local function screen(name, order, inset)
	local old = playerGui:FindFirstChild(name)
	if old then old:Destroy() end
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ResetOnSpawn = false
	g.DisplayOrder = order
	g.IgnoreGuiInset = inset
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = playerGui
	return g
end

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local backGui = screen("LobbyBackdrop", 9, true)
local backdrop = UI.frame(backGui, "hull", UDim2.new(), at(1, 1))
backdrop.Active = true
local gui = screen("LobbyGui", 10, false) -- ниже кнопок Roblox
local hudGui = screen("HudGui", 5, false)
local root = UI.root(gui)
local hudRoot = UI.root(hudGui)

-- ===== Верхний бар, строка 1 =====
local top = UI.frame(root, "panel", xy(0, 0), new(1, 0, 0, 36), "TopBar")
local levelText = UI.label(top, "", xy(10, 0), xy(70, 36), C.Lavender, 18, nil, UI.Fonts.Title)
UI.label(top, "EXP", xy(84, 0), xy(34, 36), C.Promo, 13, nil, UI.Fonts.Title)
local xpBack = UI.frame(top, "sunken", xy(122, 8), xy(170, 20))
local xpFill = UI.frame(xpBack, nil, xy(0, 0), at(0, 1))
xpFill.BackgroundTransparency = 0
xpFill.BackgroundColor3 = C.Active
local xpText = UI.label(xpBack, "", xy(0, 0), at(1, 1), C.White, 12, Center)
xpText.ZIndex = 2

local function currency(x, caption, color)
	UI.label(top, caption, xy(x, 0), xy(52, 36), color, 13, nil, UI.Fonts.Title)
	local box = UI.frame(top, "sunken", xy(x + 56, 6), xy(100, 24))
	local value = UI.label(box, "0", xy(0, 0), new(1, -8, 1, 0), color, 15, Right)
	local plus = UI.button(top, "+", xy(x + 162, 6), xy(26, 24), 18)
	return value, plus
end
local coinText, coinPlus = currency(320, "Coins", C.Coin)
local cashText, cashPlus = currency(536, "Cash", C.Cash)

local regionText = UI.label(top, "", new(1, -400, 0, 0), xy(230, 36), C.Coin, 13, Right)
local soundButton = UI.button(top, "🔊", new(1, -160, 0, 5), xy(34, 26), 16)
local helpButton = UI.button(top, "?", new(1, -120, 0, 5), xy(34, 26), 16)

local function showRegion()
	regionText.Text = "Server: " .. (workspace:GetAttribute("ServerRegion") or "—")
end
workspace:GetAttributeChangedSignal("ServerRegion"):Connect(showRegion)
showRegion()

-- ===== Звук =====
local muted = false
local function applyMute(sound)
	if not sound:IsA("Sound") then return end
	if muted and sound:GetAttribute("OldVolume") == nil then
		sound:SetAttribute("OldVolume", sound.Volume)
		sound.Volume = 0
	elseif not muted and sound:GetAttribute("OldVolume") ~= nil then
		sound.Volume = sound:GetAttribute("OldVolume")
		sound:SetAttribute("OldVolume", nil)
	end
end
for _, container in ipairs({ workspace, SoundService }) do
	container.DescendantAdded:Connect(applyMute)
end
local function toggleSound()
	muted = not muted
	soundButton.Caption.Text = muted and "🔇" or "🔊"
	for _, container in ipairs({ workspace, SoundService }) do
		for _, item in ipairs(container:GetDescendants()) do
			applyMute(item)
		end
	end
end
soundButton.Activated:Connect(toggleSound)

-- ===== Тело: страницы (76%) и игроки (24%) =====
local body = UI.frame(root, nil, xy(6, 78), new(1, -12, 1, -274), "Body")
local pagesHolder = UI.frame(body, nil, at(0, 0), new(0.76, -4, 1, 0), "Pages")

local pages, tabs = {}, {}
local function open(name)
	for key, page in pairs(pages) do
		page.Visible = key == name
		tabs[key]:SetAttribute("Selected", key == name)
	end
end

-- строка 2: горизонтальные вкладки
local TABS = { "Battlezone", "Profile", "Settings", "Shop", "Bank", "Map", "Clans", "Leaders" }
local tabRow = UI.frame(root, nil, xy(0, 40), new(1, 0, 0, 34), "Tabs")
for i, name in ipairs(TABS) do
	local tab = UI.button(tabRow, name, at((i - 1) / #TABS, 0), new(1 / #TABS, -2, 1, 0), 15)
	tabs[name] = tab
	if name == "Battlezone" then
		tab.Caption.TextColor3 = C.Coin
		tab.Activated:Connect(function() Action:FireServer("deploy") end)
	else
		pages[name] = UI.frame(pagesHolder, name ~= "Shop" and "panel" or nil, at(0, 0), at(1, 1), name)
		tab.Activated:Connect(function() open(name) end)
	end
end
coinPlus.Activated:Connect(function() open("Bank") end)
cashPlus.Activated:Connect(function() open("Bank") end)

local function title(page, text)
	UI.label(page, text, xy(16, 8), new(1, -32, 0, 28), C.Lavender, 20, nil, UI.Fonts.Title)
end

-- Profile
title(pages.Profile, "Profile")
local profileText = UI.label(pages.Profile, "", xy(16, 46), xy(380, 140), C.Text, 16)
profileText.TextYAlignment = Enum.TextYAlignment.Top
local skillButtons = {}
for i, skill in ipairs({ "Accuracy", "Strength", "Explosions" }) do
	local b = UI.button(pages.Profile, "+ " .. skill, xy(16, 190 + (i - 1) * 40), xy(220, 34))
	b.Activated:Connect(function() Action:FireServer("skill", skill) end)
	skillButtons[skill] = b
end
local artifactText = UI.label(pages.Profile, "", new(0.55, 0, 0, 46), new(0.45, -16, 0, 200), C.Text, 15)
artifactText.TextYAlignment = Enum.TextYAlignment.Top

-- Settings
title(pages.Settings, "Settings")
UI.label(pages.Settings, "Camera distance in battle", xy(16, 48), xy(300, 24))
local cameraButtons = {}
for i, option in ipairs({ { "Near", 42 }, { "Normal", 55 }, { "Far", 70 } }) do
	local b = UI.button(pages.Settings, option[1], xy(16 + (i - 1) * 124, 78), xy(116, 34))
	b:SetAttribute("Selected", option[2] == (player:GetAttribute("CamDistance") or 55))
	b.Activated:Connect(function()
		player:SetAttribute("CamDistance", option[2])
		for _, other in ipairs(cameraButtons) do
			other:SetAttribute("Selected", other == b)
		end
	end)
	table.insert(cameraButtons, b)
end
UI.button(pages.Settings, "Sound on / off", xy(16, 132), xy(240, 34)).Activated:Connect(toggleSound)

-- Bank
title(pages.Bank, "Bank")
UI.label(pages.Bank, "Exchange game coins for cash", xy(16, 48), xy(400, 24))
local exchange = UI.button(pages.Bank, "1000 coins → 5 cash", xy(16, 80), xy(260, 40), 16)
exchange.Activated:Connect(function() Action:FireServer("exchange") end)

-- Map: настройка комнаты (список разрешённого оружия)
local map = pages.Map
title(map, "Room weapons")
local coreTab = UI.button(map, "Core 7×7", xy(16, 42), xy(150, 28))
local heavyTab = UI.button(map, "Heavy & Gadgets", xy(172, 42), xy(170, 28))
local allButton = UI.button(map, "Select / deselect all", new(1, -206, 1, -38), xy(190, 30))
local hostLabel = UI.label(map, "", new(0, 16, 1, -38), new(1, -240, 0, 30), C.Muted, 13)
local checks = {}

local function weaponGrid(ids)
	local frame, layout = UI.scroller(map, xy(16, 78), new(1, -32, 1, -124), true)
	layout.CellSize = new(1 / 7, -6, 0, 46)
	layout.CellPadding = xy(4, 4)
	for order, id in ipairs(ids) do
		local cell = UI.button(frame, "", xy(0, 0), xy(0, 0))
		cell.LayoutOrder = order
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Position, image.Size = at(0.2, 0.08), at(0.78, 0.84)
		image.ScaleType = Enum.ScaleType.Fit
		Sheets.Apply(image, id)
		image.Parent = cell
		checks[id] = UI.label(cell, "", xy(4, 0), new(0, 18, 1, 0), C.Promo, 16)
		cell.MouseEnter:Connect(function() hostLabel.Text = Config.Weapons[id].displayName end)
		cell.Activated:Connect(function()
			Action:FireServer("allow", id, not decode(room, "Allowed")[id])
		end)
	end
	return frame
end
local heavyIds = {}
for _, id in ipairs(Sheets.Order) do
	if Sheets.Sprites[id].sheet == "B" then table.insert(heavyIds, id) end
end
local coreGrid, heavyGrid = weaponGrid(Sheets.RoomGrid49), weaponGrid(heavyIds)
local function showGrid(core)
	coreGrid.Visible, heavyGrid.Visible = core, not core
	coreTab:SetAttribute("Selected", core)
	heavyTab:SetAttribute("Selected", not core)
end
coreTab.Activated:Connect(function() showGrid(true) end)
heavyTab.Activated:Connect(function() showGrid(false) end)
showGrid(true)
allButton.Activated:Connect(function()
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
		mark.TextColor3 = allowed[id] and C.Promo or C.Danger
	end
	hostLabel.Text = room:GetAttribute("HostId") == player.UserId and "You are the room host" or "Only the host can change this list"
end
room.AttributeChanged:Connect(renderRoom)
renderRoom()

-- Clans
title(pages.Clans, "Clans on this server")
local clanInput = UI.textBox(pages.Clans, "Tag: 2–5 latin letters or digits", xy(16, 46), xy(280, 32))
local clanJoin = UI.button(pages.Clans, "Join / create", xy(304, 46), xy(140, 32))
local clanLeave = UI.button(pages.Clans, "Leave", xy(452, 46), xy(90, 32))
local clanStatus = UI.label(pages.Clans, "", xy(16, 84), new(1, -32, 0, 20), C.Danger, 13)
local clanList = UI.label(pages.Clans, "", xy(16, 110), new(1, -32, 1, -120), C.Text, 15)
clanList.TextYAlignment = Enum.TextYAlignment.Top
clanList.TextWrapped = true
clanJoin.Activated:Connect(function()
	clanStatus.Text = ""
	Social:FireServer("clan", clanInput.Text)
end)
clanLeave.Activated:Connect(function() Social:FireServer("clan", "") end)

-- Leaders
title(pages.Leaders, "Leaders")
local leaderText = UI.label(pages.Leaders, "", xy(16, 46), new(1, -32, 1, -56), C.Text, 15)
leaderText.TextYAlignment = Enum.TextYAlignment.Top

-- ===== Игроки онлайн =====
local online = UI.frame(body, "panel", new(0.76, 2, 0, 0), new(0.24, -2, 1, 0), "Players")
UI.label(online, "Players online", xy(10, 2), new(1, -20, 0, 26), C.Lavender, 15, nil, UI.Fonts.Title)
local playerList = UI.scroller(online, xy(4, 30), new(1, -8, 1, -34))

-- ===== Чат =====
local chat = UI.frame(root, "panel", new(0, 6, 1, -190), new(1, -12, 0, 186), "Chat")
local log = UI.scroller(chat, xy(6, 6), new(1, -166, 1, -48))
local input = UI.textBox(chat, "Message", new(0, 6, 1, -36), new(1, -166, 0, 30))
local side = UI.frame(chat, nil, new(1, -152, 0, 6), new(0, 146, 1, -12))
local privateTab = UI.button(side, "Private", xy(0, 0), new(1, 0, 0, 26))
local generalTab = UI.button(side, "General", xy(0, 29), new(1, 0, 0, 26))
local send = UI.button(side, "Send", new(0, 0, 1, -30), new(1, 0, 0, 30))

local chatTab, target, targetName = "General", nil, nil
local channels = {} -- [userId собеседника] = имя приватного канала
local messageLines, order = {}, 0

local function addLine(tab, text, color)
	order += 1
	local line = UI.label(log, text, xy(0, 0), new(1, -12, 0, 0), color, 14)
	line.TextTruncate = Enum.TextTruncate.None
	line.TextWrapped = true
	line.RichText = true
	line.AutomaticSize = Enum.AutomaticSize.Y
	line.LayoutOrder = order
	line:SetAttribute("Tab", tab)
	line.Visible = tab == chatTab
	local lines = {}
	for _, item in ipairs(log:GetChildren()) do
		if item:IsA("TextLabel") then table.insert(lines, item) end
	end
	if #lines > 80 then
		table.sort(lines, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		lines[1]:Destroy()
	end
	task.defer(function() log.CanvasPosition = Vector2.new(0, 1e5) end)
	return line
end

local function showChat(tab)
	chatTab = tab
	privateTab:SetAttribute("Selected", tab == "Private")
	generalTab:SetAttribute("Selected", tab == "General")
	if tab == "Private" then privateTab.Caption.Text = "Private" end
	input.PlaceholderText = tab == "General" and "Message"
		or targetName and ("Private message to " .. targetName)
		or "Click a player in the list first"
	for _, item in ipairs(log:GetChildren()) do
		if item:IsA("TextLabel") then item.Visible = item:GetAttribute("Tab") == tab end
	end
end
privateTab.Activated:Connect(function() showChat("Private") end)
generalTab.Activated:Connect(function() showChat("General") end)
showChat("General")

local function selectTarget(who)
	target, targetName = who.UserId, who.DisplayName
	showChat("Private")
	if not channels[target] then
		Social:FireServer("whisper", target)
	end
end

local function submit()
	local text = input.Text
	if text == "" then return end
	local channel
	if chatTab == "General" then
		local folder = TextChatService:FindFirstChild("TextChannels")
		channel = folder and folder:FindFirstChild("RBXGeneral")
	elseif target and channels[target] then
		channel = TextChatService:FindFirstChild(channels[target])
	end
	if not channel then
		addLine(chatTab, "This chat is not ready. Pick a player or try again.", C.Danger)
		return
	end
	input.Text = ""
	task.spawn(function()
		local ok = pcall(channel.SendAsync, channel, text)
		if not ok then addLine(chatTab, "Message was not sent.", C.Danger) end
	end)
end
send.Activated:Connect(submit)
input.FocusLost:Connect(function(enter) if enter then submit() end end)

for i, emoji in ipairs({ "🙂", "☹️", "😁", "😉", "😡", "😢", "😜", "😮", "🤔", "😎", "😱", "🤬" }) do
	local b = UI.button(side, emoji, xy((i - 1) % 4 * 37, 58 + (i - 1) // 4 * 27), xy(34, 25), 16)
	b.Activated:Connect(function() input.Text ..= emoji end)
end

TextChatService.MessageReceived:Connect(function(message)
	local channel = message.TextChannel
	local private = channel ~= nil and string.sub(channel.Name, 1, 3) == "PM_"
	local text = (message.PrefixText or "") .. " " .. message.Text
	if private then text = "[PM] " .. text end
	-- отправитель получает своё сообщение дважды (отправка и подтверждение)
	local key = message.MessageId
	if key ~= "" and messageLines[key] then
		messageLines[key].Text = text
		return
	end
	local line = addLine(private and "Private" or "General", text, private and C.Lavender or C.Text)
	if key ~= "" then messageLines[key] = line end
	local source = message.TextSource
	if private and source and source.UserId ~= player.UserId then
		if not target then
			local who = Players:GetPlayerByUserId(source.UserId)
			if who then target, targetName = who.UserId, who.DisplayName end
		end
		if chatTab ~= "Private" then privateTab.Caption.Text = "Private ●" end
	end
end)

Social.OnClientEvent:Connect(function(kind, a, b)
	if kind == "channel" then
		channels[b] = a
	elseif kind == "clanError" then
		clanStatus.Text = a
	elseif kind == "chatError" then
		addLine("Private", a, C.Danger)
	end
end)

-- ===== Списки игроков =====
local lastSignature
local function renderPlayers()
	local all = Players:GetPlayers()
	table.sort(all, function(x, y)
		if num(x, "Kills") ~= num(y, "Kills") then return num(x, "Kills") > num(y, "Kills") end
		return x.UserId < y.UserId
	end)
	local signature, scores, clans = {}, {}, {}
	for i, p in ipairs(all) do
		local tag = p:GetAttribute("ClanTag") or ""
		table.insert(signature, p.UserId .. tag .. num(p, "Level"))
		table.insert(scores, string.format("%d.  %s — %d kills, %d deaths", i, p.DisplayName, num(p, "Kills"), num(p, "Deaths")))
		if tag ~= "" then
			clans[tag] = clans[tag] or {}
			table.insert(clans[tag], p.DisplayName)
		end
	end
	leaderText.Text = table.concat(scores, "\n", 1, math.min(#scores, 18))
	local rows = {}
	for tag, members in pairs(clans) do
		table.insert(rows, string.format("[%s]  %s", tag, table.concat(members, ", ")))
	end
	table.sort(rows)
	clanList.Text = #rows > 0 and table.concat(rows, "\n") or "No clans yet. Type a tag above to start one."

	signature = table.concat(signature, "|")
	if signature == lastSignature then return end
	lastSignature = signature
	for _, item in ipairs(playerList:GetChildren()) do
		if item:IsA("TextButton") then item:Destroy() end
	end
	for i, p in ipairs(all) do
		local row = UI.button(playerList, "", xy(0, 0), new(1, -10, 0, 24))
		row.LayoutOrder = i
		local tag = p:GetAttribute("ClanTag")
		row.Caption.RichText = true
		row.Caption.TextXAlignment = Enum.TextXAlignment.Left
		row.Caption.Size = new(1, -54, 1, 0)
		row.Caption.Text = (tag and tag ~= "" and string.format('<font color="#4CE87A">[%s]</font> ', tag) or "") .. p.DisplayName
		UI.label(row, "★ " .. math.max(num(p, "Level"), 1), new(1, -52, 0, 0), new(0, 46, 1, 0), C.Lavender, 13, Right)
		if p ~= player then
			row.Activated:Connect(function() selectTarget(p) end)
		end
	end
end
Players.PlayerRemoving:Connect(function(p)
	channels[p.UserId] = nil
	if target == p.UserId then
		target, targetName = nil, nil
		showChat(chatTab)
	end
end)

-- ===== Справка =====
local help = UI.frame(root, "card", new(0.5, -210, 0.5, -130), xy(420, 260), "Help")
help.Visible, help.ZIndex, help.Active = false, 20, true
local helpText = UI.label(help, "Left mouse — fire\nR — reload\n1–9 — weapon slot\nG — throw grenade\nH — change grenade type\nF — place mine\nM — back to lobby",
	xy(20, 12), new(1, -40, 1, -60), C.Text, 16)
helpText.TextYAlignment = Enum.TextYAlignment.Top
UI.button(help, "Close", new(0.5, -60, 1, -42), xy(120, 30)).Activated:Connect(function() help.Visible = false end)
helpButton.Activated:Connect(function() help.Visible = not help.Visible end)

-- ===== Боевой HUD =====
local hud = UI.frame(hudRoot, "panel", new(0, 10, 1, -150), xy(520, 140), "Hud")
local weaponIcon = Instance.new("ImageLabel")
weaponIcon.BackgroundTransparency = 1
weaponIcon.Position, weaponIcon.Size = xy(8, 8), xy(150, 78)
weaponIcon.ScaleType = Enum.ScaleType.Fit
weaponIcon.Parent = hud
local weaponName = UI.label(hud, "", xy(168, 6), xy(340, 24), C.Lavender, 18, nil, UI.Fonts.Title)
local weaponInfo = UI.label(hud, "", xy(168, 30), xy(340, 20), C.Text, 14)
local function bar(y, color)
	local back = UI.frame(hud, "sunken", xy(168, y), xy(340, 14))
	local fill = UI.frame(back, nil, xy(0, 0), at(1, 1))
	fill.BackgroundTransparency = 0
	fill.BackgroundColor3 = color
	return fill
end
local ammoFill = bar(56, C.Coin)
local hpFill = bar(74, C.Danger)
local hpText = UI.label(hud, "", xy(8, 88), xy(150, 20), C.Danger, 14)

local GADGETS = {
	{ id = "grenade", attr = "Grenades" }, { id = "gas_grenade", attr = "GasGrenades" },
	{ id = "smoke_grenade", attr = "SmokeGrenades" }, { id = "dynamite", attr = "Dynamite" },
	{ id = "mine", attr = "Mines" },
}
for i, gadget in ipairs(GADGETS) do
	gadget.box = UI.frame(hud, "card", xy(168 + (i - 1) * 69, 98), xy(64, 34))
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Position, image.Size = xy(4, 3), xy(28, 28)
	image.ScaleType = Enum.ScaleType.Fit
	Sheets.Apply(image, gadget.id)
	image.Parent = gadget.box
	gadget.count = UI.label(gadget.box, "0", xy(34, 0), xy(24, 34), C.White, 15, Center)
end
UI.button(hudRoot, "Menu (M)", new(1, -130, 0, 10), xy(120, 32)).Activated:Connect(function()
	Action:FireServer("leave")
end)
UIS.InputBegan:Connect(function(key, processed)
	if not processed and key.KeyCode == Enum.KeyCode.M and player:GetAttribute("InMatch") then
		Action:FireServer("leave")
	end
end)
RunService.Heartbeat:Connect(function()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		hpFill.Size = at(math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1), 1)
		hpText.Text = string.format("HP %d / %d", math.floor(humanoid.Health), math.floor(humanoid.MaxHealth))
	end
end)

-- ===== Обновление по атрибутам игрока; здесь же переключение Lobby <-> Match =====
local function refresh()
	local inMatch = player:GetAttribute("InMatch") == true
	gui.Enabled, backGui.Enabled, hudGui.Enabled = not inMatch, not inMatch, inMatch
	pcall(function() -- в лобби свой чат, в бою стандартный
		TextChatService.ChatWindowConfiguration.Enabled = inMatch
		TextChatService.ChatInputBarConfiguration.Enabled = inMatch
	end)

	local xp = num(player, "XP") % 1000
	levelText.Text = "★ " .. math.max(num(player, "Level"), 1)
	xpText.Text = xp .. " / 1000"
	xpFill.Size = at(xp / 1000, 1)
	coinText.Text = tostring(num(player, "Coins"))
	cashText.Text = tostring(num(player, "Cash"))

	profileText.Text = string.format("%s\nKills: %d\nDeaths: %d\nSkill points: %d\nAccuracy %d · Strength %d · Explosions %d",
		player.DisplayName, num(player, "Kills"), num(player, "Deaths"), num(player, "SkillPoints"),
		num(player, "Accuracy"), num(player, "Strength"), num(player, "Explosions"))
	for _, b in pairs(skillButtons) do
		b:SetAttribute("Disabled", num(player, "SkillPoints") <= 0)
	end
	local owned = decode(player, "Artifacts")
	local names = {}
	for _, artifact in ipairs(Artifacts.List) do
		if owned[artifact.id] then table.insert(names, artifact.name) end
	end
	artifactText.Text = "Artifacts\n" .. (#names > 0 and table.concat(names, "\n") or "None yet. See Shop → Artifacts.")

	local slot = player:GetAttribute("Slot") or 1
	local id = decode(player, "Loadout")[slot]
	local w = id and Config.Weapons[id]
	weaponIcon.Visible = w ~= nil
	if w then
		Sheets.Apply(weaponIcon, id)
		local ammo = num(player, "Ammo")
		weaponName.Text = w.displayName
		weaponInfo.Text = string.format("[%d] damage %d–%d, %s", slot, w.minDmg, w.maxDmg,
			player:GetAttribute("Reloading") and "reloading" or string.format("ammo %d / %d", ammo, w.ammo))
		ammoFill.Size = at(math.clamp(ammo / w.ammo, 0, 1), 1)
	end
	local selected = player:GetAttribute("ThrowType") or "grenade"
	for _, gadget in ipairs(GADGETS) do
		gadget.count.Text = tostring(num(player, gadget.attr))
		UI.stroke(gadget.box, gadget.id == selected and C.Promo or C.Edge, 2)
	end
end
player.AttributeChanged:Connect(refresh)

open("Shop")
refresh()
while true do
	renderPlayers()
	task.wait(1)
end
