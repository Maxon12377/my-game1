-- LocalScript с именем LeaderboardClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("EggTopGet")
local profileRemote = ReplicatedStorage:WaitForChild("EggProfileGet")
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local PetConfig = require(ReplicatedStorage:WaitForChild("PetConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local Style = require(ReplicatedStorage:WaitForChild("WindowStyle"))

-- стандартный список игроков занимает правый верхний угол, убираем его
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local GOLD = Color3.fromRGB(240, 180, 45)
local BLUE = Color3.fromRGB(70, 140, 230)
local GRAY = Color3.fromRGB(95, 90, 110)
local ROW = Style.THEMES.hall.card
local PAGE = Style.THEMES.passport.card
local GREEN = Color3.fromRGB(70, 190, 90)
local DARK_BG = Style.THEMES.passport.bottom
local MEDALS = { "🥇", "🥈", "🥉" }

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

local function label(parent, text, position, size, align)
	return make("TextLabel", parent, {
		Text = text, Position = position, Size = size, BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = align or Enum.TextXAlignment.Center,
	})
end

local function button(parent, text, position, size, color)
	local b = make("TextButton", parent, {
		Text = text, Position = position, Size = size, BackgroundColor3 = color,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
	})
	round(b)
	if text ~= "" then Style.button(b) end
	return b
end

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "TopGui", ResetOnSpawn = false, DisplayOrder = 9, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

-- кнопка справа, на одной высоте с кнопкой рынка
-- отдельный слой ниже окон (у них 8), чтобы кнопка не лезла поверх
local buttonGui = make("ScreenGui", player.PlayerGui, {
	Name = "TopButtonGui", ResetOnSpawn = false, DisplayOrder = 5,
})
local open = button(buttonGui, "🏆 ТОП ЛИДЕРОВ", UDim2.new(1, -12, 0, 102), UDim2.fromOffset(170, 46), Color3.fromRGB(200, 140, 30))
open.AnchorPoint = Vector2.new(1, 0)
make("UIStroke", open, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(80, 50, 20), Thickness = 3 })

local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.92, 0.8), BackgroundColor3 = Color3.fromRGB(30, 24, 58),
	Visible = false, Active = true,
})
make("UISizeConstraint", panel, { MaxSize = Vector2.new(460, 640) })
Style.window(panel, "hall")
local panelScale = make("UIScale", panel, {})

label(panel, "🏆 ТОП ЛИДЕРОВ", UDim2.fromOffset(56, 10), UDim2.new(1, -112, 0, 34))
local close = button(panel, "X", UDim2.new(1, -48, 0, 8), UDim2.fromOffset(40, 36), Color3.fromRGB(200, 60, 60))
Style.close(close)

local list = make("ScrollingFrame", panel, {
	Position = UDim2.fromOffset(8, 100), Size = UDim2.new(1, -16, 1, -154),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

local mineLabel = label(panel, "", UDim2.new(0, 8, 1, -46), UDim2.new(1, -16, 0, 38))
mineLabel.BackgroundColor3 = BLUE
mineLabel.BackgroundTransparency = 0
round(mineLabel)
-- нажатие на свою строку открывает свой профиль
local mineButton = make("TextButton", mineLabel, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" })

local current = "taps"
local tabs = {}
local request = 0

local openProfile -- описана ниже

local function addRow(rank, entry)
	local row = make("TextButton", list, {
		Text = "",
		Size = UDim2.new(1, -8, 0, 40), LayoutOrder = rank,
		BackgroundColor3 = entry.userId == player.UserId and BLUE or ROW,
	})
	round(row)
	if rank <= 3 then
		make("UIStroke", row, { Color = GOLD, Thickness = 1.5 })
	end
	label(row, MEDALS[rank] or tostring(rank), UDim2.fromOffset(6, 8), UDim2.fromOffset(34, 24))
	label(row, entry.name, UDim2.fromOffset(78, 9), UDim2.new(0.62, -78, 0, 22), Enum.TextXAlignment.Left)
	local value = label(row, tostring(entry.value), UDim2.new(0.62, 0, 0, 9), UDim2.new(0.38, -10, 0, 22), Enum.TextXAlignment.Right)
	value.TextColor3 = Color3.fromRGB(255, 225, 120)
	local face = make("ImageLabel", row, {
		Position = UDim2.fromOffset(42, 5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = GRAY,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. entry.userId .. "&w=150&h=150",
	})
	make("UICorner", face, { CornerRadius = UDim.new(1, 0) })
	row.Activated:Connect(function()
		openProfile(entry.userId)
	end)
end

local function load()
	request += 1
	local mine = request
	local ok, data = pcall(remote.InvokeServer, remote, current)
	if mine ~= request or not ok or not data then return end -- уже открыли другую вкладку
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	for rank, entry in ipairs(data.list) do
		addRow(rank, entry)
	end
	mineLabel.Text = "Мой профиль · " .. (data.myRank and ("#" .. data.myRank) or (data.below and (data.size .. "+") or "—")) .. " · " .. data.myValue
end

for i, info in ipairs({ { "level", "⭐ Уровень" }, { "taps", "👆 Тапы" }, { "coins", "💰 Монеты" }, { "eggs", "🥚 Яйца" } }) do
	local tab = button(panel, info[2], UDim2.new((i - 1) / 4, 5, 0, 54), UDim2.new(1 / 4, -7, 0, 36), info[1] == current and BLUE or GRAY)
	tabs[info[1]] = tab
	tab.Activated:Connect(function()
		current = info[1]
		for key, b in pairs(tabs) do
			b.BackgroundColor3 = key == current and BLUE or GRAY
		end
		list.CanvasPosition = Vector2.zero
		load()
	end)
end

Windows.add(panel)

-- ===== ОКНО ПРОФИЛЯ =====
local profile = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.92, 0.8), BackgroundColor3 = Color3.fromRGB(30, 24, 58),
	Visible = false, Active = true,
})
make("UISizeConstraint", profile, { MaxSize = Vector2.new(460, 640) })
Style.window(profile, "passport")
local profileScale = make("UIScale", profile, {})
Windows.add(profile)

local back = button(profile, "←", UDim2.fromOffset(8, 8), UDim2.fromOffset(40, 36), BLUE)
label(profile, "ПРОФИЛЬ", UDim2.fromOffset(56, 10), UDim2.new(1, -112, 0, 34))
local profileClose = button(profile, "X", UDim2.new(1, -48, 0, 8), UDim2.fromOffset(40, 36), Color3.fromRGB(200, 60, 60))
Style.close(profileClose)

local body = make("ScrollingFrame", profile, {
	Position = UDim2.fromOffset(8, 52), Size = UDim2.new(1, -16, 1, -60),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIListLayout", body, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })

local function card(parent, order, height, color)
	local frame = make("Frame", parent, {
		Size = UDim2.new(1, -8, 0, height), LayoutOrder = order, BackgroundColor3 = color or PAGE,
	})
	round(frame)
	return frame
end

local function eggImage(parent, id, position, size)
	local image = make("ImageLabel", parent, { Position = position, Size = size, BackgroundTransparency = 1 })
	Config.apply(image, id)
	return image
end

local TITLES = { { 50000, "👑 Легенда тапа" }, { 10000, "💎 Мастер" }, { 2000, "🔥 Опытный тапер" }, { 0, "🌱 Новичок" } }

local function pop(object, delay)
	local scale = make("UIScale", object, { Scale = 0 })
	task.delay(delay, function()
		TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
end

local function bar(parent, position, size, part, color)
	local back = make("Frame", parent, {
		Position = position, Size = size, BackgroundColor3 = Color3.fromRGB(20, 16, 40), BorderSizePixel = 0,
	})
	round(back)
	local fill = make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = color, BorderSizePixel = 0 })
	round(fill)
	TweenService:Create(fill, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(part, 1) }):Play()
end

local function fillProfile(data)
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end

	-- самое редкое яйцо = с наименьшим шансом выпадения
	local total, found, best = 0, 0, nil
	local byRarity = { 0, 0, 0, 0, 0 }
	for id, count in ipairs(data.eggs) do
		if count > 0 then
			total += count
			found += 1
			local row = math.min(5, math.floor((id - 1) / 8) + 1)
			byRarity[row] += 1
			if not best or Config.EGGS[id].weight < Config.EGGS[best].weight then best = id end
		end
	end
	local accent = best and Config.EGGS[best].rarity.color or GOLD

	-- шапка в цвете лучшей редкости игрока
	local header = card(body, 1, 118, Color3.new(1, 1, 1))
	make("UIGradient", header, { Rotation = 35, Color = ColorSequence.new(accent:Lerp(DARK_BG, 0.25), DARK_BG) })
	make("UIStroke", header, { Color = accent, Thickness = 2 })
	local face = make("ImageLabel", header, {
		Position = UDim2.fromOffset(12, 17), Size = UDim2.fromOffset(84, 84), BackgroundColor3 = GRAY,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. data.userId .. "&w=150&h=150",
	})
	make("UICorner", face, { CornerRadius = UDim.new(1, 0) })
	make("UIStroke", face, { Color = accent, Thickness = 4 })
	pop(face, 0)
	if data.vip then -- золотой значок VIP на аватарке
		local badge = label(header, "👑 VIP", UDim2.fromOffset(19, 86), UDim2.fromOffset(70, 25))
		badge.BackgroundColor3, badge.BackgroundTransparency, badge.ZIndex = Color3.fromRGB(230, 170, 30), 0, 3
		round(badge)
		make("UIStroke", badge, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.fromRGB(255, 240, 150), Thickness = 2 })
		pop(badge, 0.15)
	end
	label(header, data.name, UDim2.fromOffset(110, 18), UDim2.new(1, -122, 0, 30), Enum.TextXAlignment.Left)
	for _, title in ipairs(TITLES) do
		if data.taps >= title[1] then
			local rank = label(header, title[2], UDim2.fromOffset(110, 54), UDim2.new(1, -122, 0, 22), Enum.TextXAlignment.Left)
			rank.TextColor3 = Color3.fromRGB(255, 225, 120)
			break
		end
	end
	label(header, "Уровень " .. Config.levelOf(data.taps) .. " · ⭐ Удача " .. data.luck, UDim2.fromOffset(110, 82), UDim2.new(1, -122, 0, 18), Enum.TextXAlignment.Left)

	local stats = make("Frame", body, { Size = UDim2.new(1, -8, 0, 74), LayoutOrder = 3, BackgroundTransparency = 1 })
	make("UIGridLayout", stats, {
		CellSize = UDim2.new(1 / 3, -6, 1, 0), CellPadding = UDim2.fromOffset(8, 0), SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for i, info in ipairs({ { "👆 Тапы", data.taps, BLUE }, { "💰 Монеты", data.coins, GOLD }, { "🥚 Яиц", total, Color3.fromRGB(150, 80, 220) } }) do
		local box = card(stats, i, 74, info[3]:Lerp(DARK_BG, 0.55))
		make("UIStroke", box, { Color = info[3], Thickness = 2 })
		label(box, info[1], UDim2.fromOffset(6, 8), UDim2.new(1, -12, 0, 18))
		label(box, tostring(info[2]), UDim2.fromOffset(6, 34), UDim2.new(1, -12, 0, 30))
		pop(box, i * 0.08)
	end

	-- питомец-аксессуар
	local pet = PetConfig.PETS[data.pet or 0]
	if pet then
		local rarity = Config.EGGS[pet.eggId].rarity
		local box = card(body, 2, 100, rarity.color:Lerp(DARK_BG, 0.7))
		make("UIStroke", box, { Color = rarity.color, Thickness = 2 })
		local image = make("ImageLabel", box, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(92, 92), BackgroundTransparency = 1 })
		PetConfig.apply(image, pet.id)
		local kind = label(box, pet.exclusive and "✨ Эксклюзив" or "ПИТОМЕЦ", UDim2.fromOffset(112, 20), UDim2.new(1, -122, 0, 18), Enum.TextXAlignment.Left)
		if pet.exclusive then
			PetConfig.paint(kind, pet.eggId, 0.15)
			local frame = box:FindFirstChildOfClass("UIStroke")
			frame.Color = Color3.new(1, 1, 1)
			PetConfig.paint(frame, pet.eggId)
			kind.TextStrokeTransparency = 0
		end
		label(box, pet.name, UDim2.fromOffset(112, 48), UDim2.new(1, -122, 0, 30), Enum.TextXAlignment.Left).TextColor3 = rarity.color
	end

	-- витрина лучшего яйца с крутящимися лучами
	if best then
		local info = Config.EGGS[best]
		local box = card(body, 4, 130, info.rarity.color:Lerp(DARK_BG, 0.7))
		make("UIStroke", box, { Color = info.rarity.color, Thickness = 3 })
		local rays = make("Frame", box, {
			Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(106, 106), BackgroundTransparency = 1,
		})
		for i = 1, 6 do
			make("Frame", rays, {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Rotation = i * 30,
				Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = info.rarity.color,
				BackgroundTransparency = 0.6, BorderSizePixel = 0,
			})
		end
		TweenService:Create(rays, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play()
		pop(eggImage(box, best, UDim2.fromOffset(17, 17), UDim2.fromOffset(96, 96)), 0.2)
		label(box, "ГОРДОСТЬ КОЛЛЕКЦИИ", UDim2.fromOffset(134, 20), UDim2.new(1, -144, 0, 18), Enum.TextXAlignment.Left)
		label(box, info.name, UDim2.fromOffset(134, 48), UDim2.new(1, -144, 0, 32), Enum.TextXAlignment.Left)
		local odds = math.floor(Config.TOTAL_WEIGHT / info.weight + 0.5)
		local rarity = label(box, info.rarity.name .. " · 1 из " .. odds, UDim2.fromOffset(134, 90), UDim2.new(1, -144, 0, 20), Enum.TextXAlignment.Left)
		rarity.TextColor3 = info.rarity.color
	end

	local progress = card(body, 5, 178)
	label(progress, "Коллекция: " .. found .. " / " .. #Config.EGGS, UDim2.fromOffset(10, 8), UDim2.new(1, -20, 0, 22))
	bar(progress, UDim2.fromOffset(12, 36), UDim2.new(1, -24, 0, 14), found / #Config.EGGS, GREEN)
	for i, rarity in ipairs(Config.RARITIES) do
		local y = 36 + i * 24
		local name = label(progress, rarity.name, UDim2.fromOffset(12, y), UDim2.fromOffset(100, 18), Enum.TextXAlignment.Left)
		name.TextColor3 = rarity.color
		bar(progress, UDim2.fromOffset(120, y + 3), UDim2.new(1, -176, 0, 12), byRarity[i] / (i == 5 and 10 or 8), rarity.color)
		label(progress, byRarity[i] .. "/" .. (i == 5 and 10 or 8), UDim2.new(1, -48, 0, y), UDim2.fromOffset(36, 18))
	end

	local hint = label(card(body, 6, 30), "Нажми на яйцо, чтобы узнать название", UDim2.fromOffset(6, 5), UDim2.new(1, -12, 0, 20))

	local grid = make("Frame", body, {
		Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 7, BackgroundTransparency = 1,
	})
	make("UIGridLayout", grid, {
		CellSize = UDim2.fromOffset(62, 74), CellPadding = UDim2.fromOffset(6, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
	})
	for id, count in ipairs(data.eggs) do
		local info = Config.EGGS[id]
		local box = button(grid, "", UDim2.new(), UDim2.new(), count > 0 and info.rarity.color:Lerp(DARK_BG, 0.7) or PAGE)
		box.LayoutOrder = id
		make("UIStroke", box, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = count > 0 and info.rarity.color or GRAY, Thickness = 2 })
		local image = eggImage(box, id, UDim2.fromOffset(4, 2), UDim2.fromOffset(54, 54))
		if count == 0 then
			image.ImageColor3 = Color3.new(0, 0, 0) -- ещё не открыто: силуэт
			image.ImageTransparency = 0.4
		end
		label(box, count > 0 and ("x" .. count) or "?", UDim2.fromOffset(2, 56), UDim2.new(1, -4, 0, 16))
		box.Activated:Connect(function()
			hint.Text = count > 0 and (info.name .. " · " .. info.rarity.name) or "??? ещё не открыто"
			hint.TextColor3 = info.rarity.color
		end)
	end
end

-- закрытый профиль очищаем, чтобы 3D питомец не анимировался впустую
profile:GetPropertyChangedSignal("Visible"):Connect(function()
	if profile.Visible then return end
	for _, child in ipairs(body:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
end)

local asking = false
function openProfile(userId)
	if asking then return end
	asking = true
	local ok, data = pcall(profileRemote.InvokeServer, profileRemote, userId)
	asking = false
	if not ok or not data or not panel.Visible then return end
	fillProfile(data)
	body.CanvasPosition = Vector2.zero
	panel.Visible = false
	profile.Visible = true
	profileScale.Scale = 0.7
	TweenService:Create(profileScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end

mineButton.Activated:Connect(function()
	openProfile(player.UserId)
end)

back.Activated:Connect(function()
	profile.Visible = false
	panel.Visible = true
	load()
end)

profileClose.Activated:Connect(function()
	profile.Visible = false
end)

open.Activated:Connect(function()
	if profile.Visible then
		profile.Visible = false
		return
	end
	panel.Visible = not panel.Visible
	if panel.Visible then
		panelScale.Scale = 0.7
		TweenService:Create(panelScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		load()
	end
end)

close.Activated:Connect(function()
	panel.Visible = false
end)

-- пока окно открыто, числа обновляются
task.spawn(function()
	while true do
		task.wait(5)
		if panel.Visible then load() end
	end
end)