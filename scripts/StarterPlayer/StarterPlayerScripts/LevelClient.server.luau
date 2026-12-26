-- LocalScript с именем LevelClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local levelRemote = ReplicatedStorage:WaitForChild("EggLevelUp")
local taps = player:WaitForChild("leaderstats"):WaitForChild("Тапы")

local GOLD = Color3.fromRGB(240, 180, 45)
local DARK = Color3.fromRGB(45, 40, 66)
local CARD = Color3.fromRGB(48, 40, 82)
local YELLOW = Color3.fromRGB(255, 225, 120)
local BLACK = Color3.new(0, 0, 0)

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function round(object, radius)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius or 10) })
end

local function stroke(object, color, thickness)
	make("UIStroke", object, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = thickness })
end

local function text(parent, value, x, y, w, h, align)
	return make("TextLabel", parent, {
		Text = value, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = align or Enum.TextXAlignment.Center,
	})
end

local function screen(name, order)
	return make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = name, ResetOnSpawn = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
end

-- ===== плашка уровня под кнопкой рынка =====
local badgeGui = screen("LevelBadgeGui", 5)
local badge = make("TextButton", badgeGui, {
	Text = "", Position = UDim2.fromOffset(12, 156), Size = UDim2.fromOffset(170, 52), BackgroundColor3 = DARK,
})
round(badge)
stroke(badge, BLACK, 3)
local levelText = text(badge, "", 10, 5, 90, 20, Enum.TextXAlignment.Left)
local rewardText = text(badge, "", 100, 7, 60, 16, Enum.TextXAlignment.Right)
rewardText.TextColor3 = YELLOW

local function bar(parent, x, y, w, h)
	local back = make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = Color3.fromRGB(18, 14, 36), BorderSizePixel = 0,
	})
	round(back, h // 2)
	local fill = make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 })
	round(fill, h // 2)
	local caption = text(back, "", 0, 0, w, h)
	caption.ZIndex = 2
	caption.TextStrokeTransparency = 0.3
	return fill, caption
end

local badgeFill, badgeCaption = bar(badge, 10, 30, 150, 15)

-- ===== окно уровней =====
local gui = screen("LevelGui", 9)
local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(400, 570), BackgroundColor3 = Color3.fromRGB(30, 24, 58), Visible = false, Active = true,
})
round(panel, 18)
stroke(panel, GOLD, 4)
local panelScale = make("UIScale", panel, {})
Windows.add(panel)

local function fit()
	local size = gui.AbsoluteSize
	return math.min(1, (size.X - 16) / 400, (size.Y - 16) / 570)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() panelScale.Scale = fit() end)

text(panel, "⭐ УРОВЕНЬ", 56, 12, 288, 32)
local close = make("TextButton", panel, {
	Text = "X", Position = UDim2.fromOffset(350, 8), Size = UDim2.fromOffset(40, 36),
	BackgroundColor3 = Color3.fromRGB(200, 60, 60), TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.FredokaOne, TextScaled = true,
})
round(close)

local circle = make("Frame", panel, {
	Position = UDim2.fromOffset(155, 56), Size = UDim2.fromOffset(90, 90), BackgroundColor3 = CARD,
})
round(circle, 45)
stroke(circle, GOLD, 5)
local bigLevel = text(circle, "", 15, 20, 60, 50)
local mainFill, mainCaption = bar(panel, 20, 158, 360, 24)
local nextText = text(panel, "", 20, 190, 360, 22)
nextText.TextColor3 = YELLOW
text(panel, "Следующие уровни", 20, 224, 360, 20)

local list = make("ScrollingFrame", panel, {
	Position = UDim2.fromOffset(12, 252), Size = UDim2.fromOffset(376, 306), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })

local listLevel = 0
local function fillList(level)
	if listLevel == level then return end
	listLevel = level
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for n = level + 1, math.min(Config.MAX_LEVEL, level + 15) do
		local row = make("Frame", list, { Size = UDim2.fromOffset(364, 40), LayoutOrder = n, BackgroundColor3 = CARD })
		round(row)
		text(row, "Уровень " .. n, 12, 10, 120, 20, Enum.TextXAlignment.Left)
		text(row, Config.levelStart(n) .. " тапов", 135, 12, 130, 16).TextTransparency = 0.3
		text(row, "+" .. Config.levelReward(n) .. " 💰", 270, 9, 82, 22, Enum.TextXAlignment.Right).TextColor3 = YELLOW
	end
end

local function update()
	local level = Config.levelOf(taps.Value)
	local maxed = level >= Config.MAX_LEVEL
	local start = Config.levelStart(level)
	local need = Config.levelStart(level + 1) - start
	local done = maxed and need or taps.Value - start

	levelText.Text = "⭐ Ур. " .. level
	rewardText.Text = maxed and "МАКС" or ("+" .. Config.levelReward(level + 1) .. " 💰")
	bigLevel.Text = tostring(level)
	for _, fill in ipairs({ badgeFill, mainFill }) do
		fill.Size = UDim2.fromScale(done / need, 1)
	end
	badgeCaption.Text = maxed and "" or (done .. " / " .. need)
	mainCaption.Text = badgeCaption.Text
	nextText.Text = maxed and "Максимальный уровень!"
		or ("За уровень " .. (level + 1) .. ": +" .. Config.levelReward(level + 1) .. " монет")
	if panel.Visible then fillList(level) end
end

badge.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		update()
		panelScale.Scale = fit() * 0.75
		TweenService:Create(panelScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = fit() }):Play()
	end
end)
close.Activated:Connect(function() panel.Visible = false end)

-- всплывающее сообщение о новом уровне
local toastGui = screen("LevelToastGui", 11)
levelRemote.OnClientEvent:Connect(function(level, coins)
	local toast = make("Frame", toastGui, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -90),
		Size = UDim2.fromOffset(280, 68), BackgroundColor3 = DARK,
	})
	round(toast, 14)
	stroke(toast, GOLD, 3)
	text(toast, "⭐ Уровень " .. level .. "!", 10, 8, 260, 28)
	text(toast, "+" .. coins .. " монет", 10, 40, 260, 20).TextColor3 = YELLOW
	TweenService:Create(toast, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 60) }):Play()
	task.delay(2.5, function() toast:Destroy() end)
end)

taps.Changed:Connect(update)
update()