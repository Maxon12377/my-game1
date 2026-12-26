-- LocalScript с именем LevelClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local PetConfig = require(ReplicatedStorage:WaitForChild("PetConfig"))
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
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(80, 200, 110)
local PURPLE = Color3.fromRGB(170, 110, 240)
local INCUBATOR = PetConfig.INCUBATOR_LEVEL
local EVERY = PetConfig.GIFT_EVERY

local function gradient(object, top, bottom)
	return make("UIGradient", object, { Rotation = 90, Color = ColorSequence.new(top, bottom) })
end

local function card(parent, y, h, border)
	local frame = make("Frame", parent, { Position = UDim2.fromOffset(12, y), Size = UDim2.fromOffset(376, h), BackgroundColor3 = CARD })
	round(frame, 12)
	stroke(frame, border, 2)
	return frame
end

local gui = screen("LevelGui", 9)
local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(400, 570), BackgroundColor3 = WHITE, Visible = false, Active = true,
})
round(panel, 18)
gradient(panel, Color3.fromRGB(94, 58, 140), Color3.fromRGB(18, 13, 40))
stroke(panel, GOLD, 4)
local panelScale = make("UIScale", panel, {})
Windows.add(panel)

local function fit()
	local size = gui.AbsoluteSize
	return math.min(1, (size.X - 16) / 400, (size.Y - 16) / 570)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() panelScale.Scale = fit() end)

text(panel, "⭐ УРОВЕНЬ", 56, 12, 288, 34).TextStrokeTransparency = 0.3
local close = make("TextButton", panel, {
	Text = "X", Position = UDim2.fromOffset(350, 8), Size = UDim2.fromOffset(40, 36),
	BackgroundColor3 = Color3.fromRGB(215, 55, 55), TextColor3 = WHITE,
	Font = Enum.Font.FredokaOne, TextScaled = true,
})
round(close)

local circle = make("Frame", panel, {
	Position = UDim2.fromOffset(162, 54), Size = UDim2.fromOffset(76, 76), BackgroundColor3 = CARD,
})
round(circle, 38)
-- переливающееся золотое кольцо вокруг уровня
local ring = make("UIStroke", circle, { Color = WHITE, Thickness = 5 })
local shimmer = make("UIGradient", ring, {
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, GOLD),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 250, 200)),
		ColorSequenceKeypoint.new(1, GOLD),
	}),
})
TweenService:Create(shimmer, TweenInfo.new(3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play()
local bigLevel = text(circle, "", 10, 14, 56, 48)

local mainFill, mainCaption = bar(panel, 20, 140, 360, 22)
local nextText = text(panel, "", 20, 166, 360, 18)
nextText.TextColor3 = YELLOW

-- что может выпасть за 5-й уровень
local giftCard = card(panel, 190, 110, PURPLE)
local giftTitle = text(giftCard, "", 10, 6, 356, 20)
local eggRow = make("ScrollingFrame", giftCard, {
	Position = UDim2.fromOffset(8, 30), Size = UDim2.fromOffset(360, 76), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 4, ScrollingDirection = Enum.ScrollingDirection.X,
	AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(),
})
make("UIListLayout", eggRow, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
for i, gift in ipairs(PetConfig.GIFTS) do
	local egg = Config.EGGS[gift.eggId]
	local cell = make("Frame", eggRow, { Size = UDim2.fromOffset(58, 62), LayoutOrder = i, BackgroundColor3 = egg.rarity.color:Lerp(CARD, 0.7) })
	round(cell, 8)
	stroke(cell, egg.rarity.color, 2)
	local image = make("ImageLabel", cell, { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(50, 50), BackgroundTransparency = 1 })
	Config.apply(image, gift.eggId)
end

local incCard = card(panel, 308, 34, Color3.fromRGB(255, 160, 70))
local incText = text(incCard, "", 10, 7, 356, 20)

text(panel, "Следующие уровни", 20, 348, 360, 18)

local list = make("ScrollingFrame", panel, {
	Position = UDim2.fromOffset(12, 372), Size = UDim2.fromOffset(376, 186), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIListLayout", list, { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", list, { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2) })

local listLevel = 0
local function fillList(level)
	if listLevel == level then return end
	listLevel = level
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end
	for n = level + 1, math.min(Config.MAX_LEVEL, level + 15) do
		local extra = {}
		if n % EVERY == 0 then table.insert(extra, "🎁 зелёное или синее яйцо") end
		if n == INCUBATOR then table.insert(extra, "🔓 инкубатор") end
		local special = #extra > 0
		local row = make("Frame", list, {
			Size = UDim2.fromOffset(362, special and 58 or 40), LayoutOrder = n,
			BackgroundColor3 = special and Color3.fromRGB(84, 52, 130) or CARD,
		})
		round(row)
		if special then
			stroke(row, n % EVERY == 0 and PURPLE or GREEN, 2)
			text(row, table.concat(extra, " + "), 12, 34, 338, 18, Enum.TextXAlignment.Left).TextColor3 = Color3.fromRGB(190, 255, 210)
		end
		text(row, "Уровень " .. n, 12, 10, 120, 20, Enum.TextXAlignment.Left)
		text(row, Config.levelStart(n) .. " тапов", 135, 12, 130, 16).TextTransparency = 0.3
		text(row, "+" .. Config.levelReward(n) .. " 💰", 268, 9, 82, 22, Enum.TextXAlignment.Right).TextColor3 = YELLOW
	end
	list.CanvasPosition = Vector2.zero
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
	local giftLevel = (level // EVERY + 1) * EVERY
	giftTitle.Text = giftLevel <= Config.MAX_LEVEL and ("🎁 Случайное яйцо на " .. giftLevel .. " уровне") or "🎁 Все яйца получены"
	incText.Text = level >= INCUBATOR and "🥚 Инкубатор открыт ✔" or ("🔒 Инкубатор откроется на " .. INCUBATOR .. " уровне")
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
levelRemote.OnClientEvent:Connect(function(level, coins, gift)
	local toast = make("Frame", toastGui, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -160),
		Size = UDim2.fromOffset(280, gift and 140 or 68), BackgroundColor3 = DARK,
	})
	round(toast, 14)
	stroke(toast, gift and PURPLE or GOLD, 3)
	text(toast, "⭐ Уровень " .. level .. "!", 10, 8, 260, 28)
	text(toast, "+" .. coins .. " монет", 10, 40, 260, 20).TextColor3 = YELLOW
	if gift then
		local egg = Config.EGGS[gift]
		local image = make("ImageLabel", toast, { Position = UDim2.fromOffset(14, 66), Size = UDim2.fromOffset(66, 66), BackgroundTransparency = 1 })
		Config.apply(image, gift)
		text(toast, "🎁 Ты получил яйцо:", 88, 76, 180, 18, Enum.TextXAlignment.Left)
		text(toast, egg.name, 88, 100, 180, 24, Enum.TextXAlignment.Left).TextColor3 = egg.rarity.color
	end
	TweenService:Create(toast, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Position = UDim2.new(0.5, 0, 0, 60) }):Play()
	task.delay(gift and 4 or 2.5, function() toast:Destroy() end)
end)

taps.Changed:Connect(update)
update()