-- LocalScript с именем DailyClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local Style = require(ReplicatedStorage:WaitForChild("WindowStyle"))
local remote = ReplicatedStorage:WaitForChild("EggDaily")

local GOLD = Color3.fromRGB(240, 180, 45)
local GREEN = Color3.fromRGB(70, 190, 90)
local GRAY = Color3.fromRGB(95, 90, 110)
local CARD = Color3.fromRGB(255, 255, 250)
local INK = Color3.fromRGB(74, 44, 40) -- "чернила" на бумаге
local ORANGE_INK = Color3.fromRGB(196, 104, 16)
local TAN = Color3.fromRGB(198, 176, 148)
local BLACK = Color3.new(0, 0, 0)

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
	return b
end

local function screen(name, order)
	return make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = name, ResetOnSpawn = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
end

local open = button(screen("DailyButtonGui", 5), "📅 ЗАДАНИЯ", UDim2.new(1, -12, 0, 210), UDim2.fromOffset(170, 46), Color3.fromRGB(60, 150, 90))
open.AnchorPoint = Vector2.new(1, 0)
make("UIStroke", open, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = BLACK, Thickness = 3 })

-- красный значок: есть что забрать
local badge = label(open, "!", UDim2.fromOffset(-10, -10), UDim2.fromOffset(24, 24))
badge.BackgroundTransparency = 0
badge.BackgroundColor3 = Color3.fromRGB(230, 55, 55)
badge.Visible = false
round(badge)

local W, H = 320, 456
local gui = screen("DailyGui", 9)
local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromOffset(W, H), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, Active = true,
})

local function corner(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
end

local function gradient(object, top, bottom)
	make("UIGradient", object, { Rotation = 90, Color = ColorSequence.new(top, bottom) })
end

local function stroke(object, color, thickness)
	return make("UIStroke", object, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = thickness })
end

-- подпись с ограничением размера, чтобы текст не раздувался
local function text(parent, value, x, y, w, h, size, align)
	local object = label(parent, value, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), align)
	make("UITextSizeConstraint", object, { MaxTextSize = size })
	return object
end

local function pill(parent, x, y, w, h, size)
	local b = button(parent, "", UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), GRAY)
	corner(b, h // 2)
	make("UIPadding", b, { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
	make("UITextSizeConstraint", b, { MaxTextSize = size })
	Style.button(b)
	corner(b, h // 2)
	return b
end

Style.window(panel, "calendar", { plate = false })
local panelScale = make("UIScale", panel, {})
Windows.add(panel)

local function fit()
	local size = gui.AbsoluteSize
	return math.min(1.25, (size.X - 16) / W, (size.Y - 16) / (H + 64)) -- 320x456 * 1.25 = 400x570, как у улучшителя
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() panelScale.Scale = fit() end)

-- шапка
local banner = make("Frame", panel, {
	Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(W - 16, 52), BackgroundColor3 = Color3.new(1, 1, 1),
})
Style.banner(banner, "calendar")
text(banner, "ЕЖЕДНЕВКИ", 44, 5, W - 104, 26, 24).TextStrokeTransparency = 0.3
local timer = text(banner, "", 44, 32, W - 104, 15, 13)
local close = pill(banner, W - 56, 10, 32, 32, 20)
close.Text = "X"
Style.close(close)
close.Size = UDim2.fromOffset(32, 32)

-- семь дней серии
local days = {}
for i, coins in ipairs(Config.DAILY_REWARDS) do
	local box = make("Frame", panel, {
		Position = UDim2.fromOffset(10 + (i - 1) * 43, 68), Size = UDim2.fromOffset(40, 58), BackgroundColor3 = CARD,
	})
	corner(box, 8)
	text(box, "Д" .. i, 0, 3, 40, 12, 12).TextColor3 = INK
	text(box, i == Config.DAILY_CHEST_DAY and "🎁" or "💰", 6, 17, 28, 22, 22)
	text(box, tostring(coins), 0, 41, 40, 14, 14).TextColor3 = ORANGE_INK
	days[i] = { box = box, stroke = stroke(box, TAN, 1.5) }
end

local rewardButton = pill(panel, 10, 134, W - 20, 36, 19)

local ICONS = { "👆", "🔥", "🥚", "🔮" }
local rows = {}
for i, info in ipairs(Config.TASKS) do
	local box = make("Frame", panel, {
		Position = UDim2.fromOffset(10, 178 + (i - 1) * 58), Size = UDim2.fromOffset(W - 20, 52), BackgroundColor3 = CARD,
	})
	corner(box, 12)
	stroke(box, TAN, 1.5)
	local icon = make("Frame", box, {
		Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = Color3.fromRGB(255, 222, 196),
	})
	corner(icon, 17)
	text(icon, ICONS[i] or "⭐", 6, 6, 22, 22, 20)
	text(box, info.name, 50, 8, 168, 17, 14, Enum.TextXAlignment.Left).TextColor3 = INK
	local back = make("Frame", box, {
		Position = UDim2.fromOffset(50, 31), Size = UDim2.fromOffset(168, 13),
		BackgroundColor3 = Color3.fromRGB(232, 220, 196), BorderSizePixel = 0,
	})
	corner(back, 7)
	local fill = make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GREEN, BorderSizePixel = 0 })
	corner(fill, 7)
	local progress = text(back, "", 0, 0, 168, 13, 12)
	progress.ZIndex = 2
	progress.TextColor3 = INK
	local claim = pill(box, 226, 11, 66, 30, 17)
	rows[i] = { info = info, fill = fill, progress = progress, claim = claim }
end

local bonus = pill(panel, 10, 180 + #Config.TASKS * 58, W - 20, 34, 17)

local busy = false
local function request(action, id)
	-- пропускаем только фоновое обновление, нажатия игрока не теряются
	if busy and not action then return end
	busy = true
	local ok, data = pcall(remote.InvokeServer, remote, action, id)
	busy = false
	if not ok or not data then return end

	local ready = false
	for i, day in ipairs(days) do
		local done = i < data.slot or (i == data.slot and data.taken)
		day.box.BackgroundColor3 = done and Color3.fromRGB(188, 234, 178) or CARD
		day.stroke.Color = i == data.slot and GOLD or TAN
		day.stroke.Thickness = i == data.slot and 3 or 1.5
	end

	if data.taken then
		rewardButton.Text = "Награда получена ✔"
		rewardButton.BackgroundColor3 = GRAY
	elseif data.taps < Config.DAILY_REWARD_TAPS then
		rewardButton.Text = "Для награды: тапы " .. data.taps .. " / " .. Config.DAILY_REWARD_TAPS
		rewardButton.BackgroundColor3 = GRAY
	else
		rewardButton.Text = "ЗАБРАТЬ +" .. Config.DAILY_REWARDS[data.slot]
		rewardButton.BackgroundColor3 = GREEN
		ready = true
	end

	local claimedCount = 0
	for _, row in ipairs(rows) do
		local info = row.info
		local value = math.min(data[info.stat], info.goal)
		row.fill.Size = UDim2.fromScale(value / info.goal, 1)
		row.progress.Text = value .. " / " .. info.goal
		if data.claimed[info.id] then
			claimedCount += 1
			row.claim.Text = "✔"
			row.claim.BackgroundColor3 = GRAY
		else
			row.claim.Text = "+" .. info.reward
			row.claim.BackgroundColor3 = value >= info.goal and GREEN or GRAY
			ready = ready or value >= info.goal
		end
	end

	if data.claimed.bonus then
		bonus.Text = "Бонус получен ✔"
		bonus.BackgroundColor3 = GRAY
	else
		bonus.Text = "Все задания: +" .. Config.ALL_TASKS_BONUS .. " (" .. claimedCount .. "/" .. #rows .. ")"
		bonus.BackgroundColor3 = claimedCount == #rows and GREEN or GRAY
		ready = ready or claimedCount == #rows
	end

	badge.Visible = ready
	timer.Text = string.format("Обновление через %d ч %d мин", data.left // 3600, data.left % 3600 // 60)
end

rewardButton.Activated:Connect(function() request("reward") end)
bonus.Activated:Connect(function() request("bonus") end)
for _, row in ipairs(rows) do
	row.claim.Activated:Connect(function() request("task", row.info.id) end)
end

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		panelScale.Scale = fit() * 0.75
		game:GetService("TweenService"):Create(panelScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fit() }):Play()
		request()
	end
end)
close.Activated:Connect(function() panel.Visible = false end)

task.spawn(function()
	while true do
		request()
		task.wait(panel.Visible and 1 or 5)
	end
end)