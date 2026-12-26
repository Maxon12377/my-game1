-- LocalScript с именем FeedClient -> StarterPlayer -> StarterPlayerScripts
-- Лента находок слева: яйцо выкатывается из-за края, за ним разворачивается ленточка
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local feedRemote = ReplicatedStorage:WaitForChild("EggFeed")
local player = Players.LocalPlayer

local TOP, STEP, MAX_ROWS = 236, 54, 4 -- выше стоят монеты и уровень
local LIFETIME, RARE_LIFETIME = 9, 18 -- секунд на экране
local DARK, WHITE, GOLD = Color3.fromRGB(28, 20, 48), Color3.new(1, 1, 1), Color3.fromRGB(255, 215, 70)

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do object[key] = value end
	object.Parent = parent
	return object
end

local function tween(object, time, goal, style)
	TweenService:Create(object, TweenInfo.new(time, style or Enum.EasingStyle.Quad), goal):Play()
end

local function circle(object, color, thickness)
	make("UICorner", object, { CornerRadius = UDim.new(1, 0) })
	return make("UIStroke", object, { Color = color, Thickness = thickness })
end

local gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
	Name = "FeedGui", ResetOnSpawn = false, DisplayOrder = 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local title = make("TextLabel", gui, {
	Position = UDim2.fromOffset(14, TOP - 22), Size = UDim2.fromOffset(160, 18), BackgroundTransparency = 1,
	Text = "✨ НАХОДКИ", Font = Enum.Font.FredokaOne, TextSize = 15, TextColor3 = GOLD,
	TextStrokeTransparency = 0, TextXAlignment = Enum.TextXAlignment.Left, Visible = false,
})

local rows = {} -- сверху самые новые

local function reflow()
	for i, row in ipairs(rows) do
		tween(row, 0.25, { Position = UDim2.fromOffset(12, TOP + (i - 1) * STEP) })
	end
	title.Visible = #rows > 0
end

local function remove(row)
	local index = table.find(rows, row)
	if not index then return end
	table.remove(rows, index)
	tween(row.Ribbon, 0.25, { Size = UDim2.fromOffset(0, 38) })
	tween(row.Medal, 0.4, { Position = UDim2.fromOffset(-90, 0) })
	task.delay(0.42, function() row:Destroy() end)
	reflow()
end

feedRemote.OnClientEvent:Connect(function(userId, name, id)
	local egg = Config.EGGS[id]
	if not egg then return end
	local color, mine, rare = egg.rarity.color, userId == player.UserId, id > 16

	local row = make("Frame", gui, {
		Position = UDim2.fromOffset(12, TOP), Size = UDim2.fromOffset(230, 48), BackgroundTransparency = 1,
	})

	local ribbon = make("Frame", row, {
		Name = "Ribbon", Position = UDim2.fromOffset(24, 5), Size = UDim2.fromOffset(0, 38),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true,
	})
	make("UICorner", ribbon, { CornerRadius = UDim.new(0, 10) })
	make("UIGradient", ribbon, {
		Color = ColorSequence.new(color:Lerp(DARK, 0.55), DARK),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0.15), NumberSequenceKeypoint.new(1, 0.8),
		}),
	})
	local function line(value, y, size, textColor)
		make("TextLabel", ribbon, {
			Position = UDim2.fromOffset(30, y), Size = UDim2.fromOffset(166, 16), BackgroundTransparency = 1,
			Text = value, Font = Enum.Font.FredokaOne, TextSize = size, TextColor3 = textColor,
			TextStrokeTransparency = 0.4, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		})
	end
	line(mine and "Ты!" or name, 3, 15, mine and GOLD or WHITE)
	line(egg.name .. " · " .. egg.rarity.name, 20, 12, color)

	local medal = make("Frame", row, {
		Name = "Medal", Position = UDim2.fromOffset(-90, 0), Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = DARK, BorderSizePixel = 0, ZIndex = 2,
	})
	local ring = circle(medal, color, 3)
	local image = make("ImageLabel", medal, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1, Rotation = -360,
	})
	Config.apply(image, id)
	local face = make("ImageLabel", medal, {
		Position = UDim2.fromOffset(30, 30), Size = UDim2.fromOffset(21, 21), BackgroundColor3 = DARK, ZIndex = 2,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=48&h=48",
	})
	circle(face, WHITE, 1.5)

	table.insert(rows, 1, row)
	-- на низком экране строк меньше
	local limit = math.clamp((gui.AbsoluteSize.Y - TOP) // STEP, 1, MAX_ROWS)
	while #rows > limit do remove(rows[#rows]) end
	reflow()

	tween(medal, 0.5, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
	tween(image, 0.6, { Rotation = 0 })
	task.delay(0.3, function()
		if table.find(rows, row) then tween(ribbon, 0.35, { Size = UDim2.fromOffset(200, 38) }) end
	end)
	if rare then -- редкие находки мерцают и висят дольше
		TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Color = WHITE, Thickness = 5 }):Play()
	end
	task.delay(rare and RARE_LIFETIME or LIFETIME, remove, row)
end)