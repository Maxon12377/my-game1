-- LocalScript с именем RouletteClient -> StarterPlayer -> StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Windows = require(ReplicatedStorage:WaitForChild("Windows"))
local Style = require(ReplicatedStorage:WaitForChild("WindowStyle"))
local remote = ReplicatedStorage:WaitForChild("EggRoulette")
local eggs = player:WaitForChild("Eggs")

local GOLD = Color3.fromRGB(240, 180, 45)
local BLUE = Color3.fromRGB(70, 140, 230)
local GREEN = Color3.fromRGB(70, 190, 90)
local RED = Color3.fromRGB(150, 55, 70)
local GRAY = Color3.fromRGB(95, 90, 110)
local DARK = Color3.fromRGB(22, 16, 52)
local CARD = Color3.fromRGB(48, 36, 92)
local SEGMENTS = 120

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function round(object, radius)
	make("UICorner", object, { CornerRadius = radius or UDim.new(0, 10) })
end

local function label(parent, text, position, size)
	return make("TextLabel", parent, {
		Text = text, Position = position, Size = size, BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.new(1, 1, 1),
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

local function screen(name, order)
	return make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = name, ResetOnSpawn = false, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
end

-- кнопка ниже окон (слой 5), само окно выше них (слой 9)
local open = button(screen("RouletteButtonGui", 5), "🔮 УЛУЧШИТЕЛЬ", UDim2.new(1, -12, 0, 156), UDim2.fromOffset(170, 46), Color3.fromRGB(150, 80, 220))
open.AnchorPoint = Vector2.new(1, 0)
make("UIStroke", open, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(0, 0, 0), Thickness = 3 })

local gui = screen("RouletteGui", 9)
local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(400, 570), BackgroundColor3 = Color3.new(1, 1, 1), Visible = false, Active = true,
})
Style.window(panel, "magic")
local border = panel:FindFirstChildOfClass("UIStroke")
local panelScale = make("UIScale", panel, {})
Windows.add(panel)

local function fit()
	local size = gui.AbsoluteSize
	panelScale.Scale = math.min(1, (size.X - 16) / 400, (size.Y - 16) / 640)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

label(panel, "🔮 УЛУЧШИТЕЛЬ", UDim2.fromOffset(56, 10), UDim2.fromOffset(288, 34))
local close = button(panel, "X", UDim2.fromOffset(350, 8), UDim2.fromOffset(40, 36), Color3.fromRGB(200, 60, 60))
Style.close(close)

-- два слота: что кладём и что хотим
local function slot(x, caption)
	local frame = button(panel, "", UDim2.fromOffset(x, 54), UDim2.fromOffset(180, 150), CARD)
	label(frame, caption, UDim2.fromOffset(0, 6), UDim2.new(1, 0, 0, 18))
	local stroke = make("UIStroke", frame, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GRAY, Thickness = 3 })
	local halo = make("Frame", frame, {
		Position = UDim2.fromOffset(46, 24), Size = UDim2.fromOffset(88, 88), BorderSizePixel = 0,
		BackgroundColor3 = GRAY, BackgroundTransparency = 0.75,
	})
	round(halo, UDim.new(1, 0))
	local image = make("ImageLabel", frame, {
		Position = UDim2.fromOffset(50, 26), Size = UDim2.fromOffset(80, 80), BackgroundTransparency = 1,
	})
	local plus = label(frame, "+", UDim2.fromOffset(60, 36), UDim2.fromOffset(60, 60))
	local name = label(frame, "Выбрать", UDim2.fromOffset(6, 112), UDim2.new(1, -12, 0, 30))
	return { frame = frame, image = image, plus = plus, name = name, stroke = stroke, halo = halo }
end

local betSlot = slot(12, "Кладу")
local targetSlot = slot(208, "Хочу")
local arrowBadge = label(panel, "➜", UDim2.fromOffset(182, 111), UDim2.fromOffset(36, 36))
arrowBadge.BackgroundTransparency = 0
arrowBadge.BackgroundColor3 = Color3.fromRGB(150, 80, 220)
arrowBadge.ZIndex = 2
round(arrowBadge, UDim.new(1, 0))

local minus = button(panel, "−", UDim2.fromOffset(12, 212), UDim2.fromOffset(50, 34), BLUE)
local countLabel = label(panel, "", UDim2.fromOffset(70, 216), UDim2.fromOffset(180, 26))
local plus = button(panel, "+", UDim2.fromOffset(258, 212), UDim2.fromOffset(50, 34), BLUE)
local maximum = button(panel, "МАКС", UDim2.fromOffset(316, 212), UDim2.fromOffset(72, 34), GRAY)

-- колесо из маленьких сегментов
local wheel = make("Frame", panel, {
	Position = UDim2.fromOffset(75, 254), Size = UDim2.fromOffset(250, 250), BackgroundTransparency = 1,
})
local segments = {}
for i = 1, SEGMENTS do
	local angle = (i - 0.5) * 360 / SEGMENTS
	segments[i] = make("Frame", wheel, {
		AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Rotation = angle,
		Position = UDim2.fromScale(0.5 + math.sin(math.rad(angle)) * 0.45, 0.5 - math.cos(math.rad(angle)) * 0.45),
		Size = UDim2.fromOffset(7, 24),
	})
end

local needle = make("Frame", wheel, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
local arrow = make("Frame", needle, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.02),
	Size = UDim2.fromOffset(6, 46), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
})
round(arrow, UDim.new(1, 0))
make("UIStroke", arrow, { Color = GOLD, Thickness = 2 })

local orb = make("Frame", wheel, {
	Position = UDim2.fromOffset(50, 50), Size = UDim2.fromOffset(150, 150),
	BackgroundColor3 = Color3.fromRGB(30, 20, 60), BorderSizePixel = 0,
})
round(orb, UDim.new(1, 0))
-- блики хрустального шара
for _, glint in ipairs({ { 24, 22, 34, 18 }, { 20, 46, 10, 10 } }) do
	round(make("Frame", orb, {
		Position = UDim2.fromOffset(glint[1], glint[2]), Size = UDim2.fromOffset(glint[3], glint[4]), Rotation = -38,
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, BorderSizePixel = 0,
	}), UDim.new(1, 0))
end
local orbStroke = make("UIStroke", orb, { Color = GRAY, Thickness = 4 })
local chanceLabel = label(orb, "", UDim2.fromOffset(20, 40), UDim2.fromOffset(110, 46))
local moodLabel = label(orb, "", UDim2.fromOffset(15, 92), UDim2.fromOffset(120, 20))
local prize = make("ImageLabel", orb, {
	Position = UDim2.fromOffset(20, 20), Size = UDim2.fromOffset(110, 110),
	BackgroundTransparency = 1, Visible = false, ZIndex = 2,
})

local spin = button(panel, "КРУТИТЬ", UDim2.fromOffset(12, 514), UDim2.fromOffset(376, 44), GRAY)

-- мягкие щелчки, пока стрелка крутится
-- свой звук: впиши сюда ID (только цифры)
local SPIN_SOUND_ID = 105197101727313 -- твой звук кнопок
local SoundService = game:GetService("SoundService")
local tick = make("Sound", SoundService, {
	SoundId = "rbxassetid://" .. string.format("%.0f", SPIN_SOUND_ID), Volume = 0.18,
})
local lastStep, lastTime = 0, 0
needle:GetPropertyChangedSignal("Rotation"):Connect(function()
	local step = math.floor(needle.Rotation / 30)
	if step == lastStep then return end
	lastStep = step
	if os.clock() - lastTime < 0.09 then return end -- на скорости не трещит
	lastTime = os.clock()
	-- тон плавно опускается, пока колесо замедляется
	tick.PlaybackSpeed = 1.35 - 0.35 * math.clamp(needle.Rotation / 2160, 0, 1)
	SoundService:PlayLocalSound(tick)
end)

-- звёзды из центра колеса при выигрыше
local function burst(color)
	for i = 1, 30 do
		local star = label(panel, "★", UDim2.fromOffset(188, 367), UDim2.fromOffset(24, 24))
		star.TextColor3 = i % 3 == 0 and Color3.new(1, 1, 1) or color
		star.ZIndex = 8
		local angle = i / 30 * math.pi * 2
		local distance = math.random(90, 180)
		local fly = TweenService:Create(star, TweenInfo.new(1, Enum.EasingStyle.Quad), {
			Position = UDim2.fromOffset(188 + math.cos(angle) * distance, 367 + math.sin(angle) * distance),
			Rotation = math.random(-360, 360), TextTransparency = 1,
		})
		fly.Completed:Connect(function() star:Destroy() end)
		fly:Play()
	end
end

-- список выбора поверх окна
local picker = make("Frame", panel, {
	Position = UDim2.fromOffset(8, 50), Size = UDim2.fromOffset(384, 512),
	BackgroundColor3 = DARK, Visible = false, Active = true, ZIndex = 10,
})
local pickerTitle = label(picker, "", UDim2.fromOffset(0, 4), UDim2.fromOffset(300, 30))
local back = button(picker, "← Назад", UDim2.fromOffset(300, 2), UDim2.fromOffset(80, 34), BLUE)
local grid = make("ScrollingFrame", picker, {
	Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 5, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
})
make("UIGridLayout", grid, {
	CellSize = UDim2.fromOffset(88, 112), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder,
})

local betId, targetId
local count = 1
local spinning = false

local function owned(id)
	return eggs[tostring(id)].Value
end

-- сколько яиц можно положить прямо сейчас
local function limit()
	if not betId or not targetId then return 0 end
	local total = 0
	for _, value in ipairs(eggs:GetChildren()) do
		total += value.Value
	end
	return math.min(owned(betId), total - 1, Config.rouletteMaxCount(betId, targetId))
end

local function showSlot(view, id)
	view.plus.Visible = id == nil
	view.image.Visible = id ~= nil
	local color = id and Config.EGGS[id].rarity.color or GRAY
	view.stroke.Color = color
	view.halo.BackgroundColor3 = color
	view.frame.BackgroundColor3 = color:Lerp(DARK, 0.7)
	if id then
		Config.apply(view.image, id)
		view.name.Text = Config.EGGS[id].name
		view.name.TextColor3 = Config.EGGS[id].rarity.color
	else
		view.name.Text = "Выбрать"
		view.name.TextColor3 = Color3.new(1, 1, 1)
	end
end

local function update()
	if spinning then return end
	if betId and owned(betId) == 0 then betId = nil end
	if betId and targetId and Config.EGGS[targetId].price <= Config.EGGS[betId].price then targetId = nil end
	showSlot(betSlot, betId)
	showSlot(targetSlot, targetId)

	local most = limit()
	count = math.clamp(count, 1, math.max(1, most))
	countLabel.Text = betId and ("Штук: " .. count .. " из " .. owned(betId)) or "Штук: —"
	local ready = most >= 1
	local chance = ready and Config.rouletteChance(betId, targetId, count) or 0
	chanceLabel.Text = ready and string.format("%.2f%%", chance * 100) or "?"
	local mood, color = "выбери яйца", GRAY
	if chance >= 0.5 then
		mood, color = "отличный шанс", GREEN
	elseif chance >= 0.2 then
		mood, color = "рискованно", GOLD
	elseif chance > 0 then
		mood, color = "на удачу!", Color3.fromRGB(255, 90, 90)
	end
	moodLabel.Text = mood
	moodLabel.TextColor3 = color
	orbStroke.Color = color
	prize.Visible = false
	chanceLabel.Visible = true
	moodLabel.Visible = true
	border.Color = Color3.fromRGB(190, 120, 255)
	local green = chance > 0 and math.max(1, math.floor(chance * SEGMENTS + 0.5)) or 0
	for i, segment in ipairs(segments) do
		segment.BackgroundColor3 = i <= green and GREEN or RED
	end
	spin.BackgroundColor3 = ready and GREEN or GRAY
	spin.Text = "КРУТИТЬ"
end

local function pick(forBet)
	if spinning then return end
	if not forBet and not betId then
		spin.Text = "Сначала выбери, что кладёшь"
		return
	end
	for _, child in ipairs(grid:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
	pickerTitle.Text = forBet and "Что кладёшь?" or "Что хочешь получить?"
	for id, egg in ipairs(Config.EGGS) do
		local fits
		if forBet then
			fits = owned(id) > 0
		else
			fits = egg.price > Config.EGGS[betId].price
		end
		if fits and not egg.secret then
			local card = button(grid, "", UDim2.new(), UDim2.new(), CARD)
			card.LayoutOrder = id
			make("UIStroke", card, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = egg.rarity.color, Thickness = 2 })
			local image = make("ImageLabel", card, {
				Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 1,
			})
			Config.apply(image, id)
			label(card, egg.name, UDim2.fromOffset(4, 70), UDim2.fromOffset(80, 18))
			local percent = forBet and ("x" .. owned(id)) or string.format("%.2f%%", Config.rouletteChance(betId, id, count) * 100)
			label(card, percent, UDim2.fromOffset(4, 90), UDim2.fromOffset(80, 18)).TextColor3 = Color3.fromRGB(255, 225, 120)
			card.Activated:Connect(function()
				if forBet then
					betId, count = id, 1
				else
					targetId = id
				end
				picker.Visible = false
				update()
			end)
		end
	end
	grid.CanvasPosition = Vector2.zero
	picker.Visible = true
end

betSlot.frame.Activated:Connect(function() pick(true) end)
targetSlot.frame.Activated:Connect(function() pick(false) end)
back.Activated:Connect(function() picker.Visible = false end)
minus.Activated:Connect(function() count -= 1; update() end)
plus.Activated:Connect(function() count += 1; update() end)
maximum.Activated:Connect(function() count = limit(); update() end)

spin.Activated:Connect(function()
	if spinning or limit() < 1 then return end
	spinning = true
	spin.BackgroundColor3 = GRAY
	spin.Text = "Крутим..."
	local bet, target, amount = betId, targetId, count
	local chance = Config.rouletteChance(bet, target, amount)
	local ok, result = pcall(remote.InvokeServer, remote, bet, target, amount)
	if not ok or not result then
		spinning = false
		update()
		spin.Text = "Подожди пару секунд и нажми снова"
		return
	end

	-- результат уже решил сервер, стрелка только показывает его
	local green = math.max(1, math.floor(chance * SEGMENTS + 0.5)) * 360 / SEGMENTS
	local angle
	if result.win then
		angle = green * (0.1 + math.random() * 0.8)
	else
		angle = green + (360 - green) * (0.02 + math.random() * 0.96)
	end
	needle.Rotation = 0
	local move = TweenService:Create(needle, TweenInfo.new(3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Rotation = 360 * 5 + angle })
	move:Play()
	move.Completed:Wait()

	spin.Text = result.win and ("УДАЧА! " .. Config.EGGS[target].name) or "Мимо, яйца сгорели"
	spin.BackgroundColor3 = result.win and GREEN or RED
	border.Color = result.win and GREEN or Color3.fromRGB(230, 70, 70)
	chanceLabel.Visible = false
	moodLabel.Visible = false
	Config.apply(prize, result.win and target or bet)
	prize.ImageColor3 = result.win and Color3.new(1, 1, 1) or Color3.fromRGB(90, 40, 40)
	prize.Size = UDim2.fromOffset(20, 20)
	prize.Position = UDim2.fromOffset(65, 65)
	prize.Visible = true
	TweenService:Create(prize, TweenInfo.new(0.5, Enum.EasingStyle.Back), {
		Size = UDim2.fromOffset(110, 110), Position = UDim2.fromOffset(20, 20),
	}):Play()
	if result.win then burst(Config.EGGS[target].rarity.color) end
	task.wait(2)
	spinning = false
	update()
end)

open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	picker.Visible = false
	update()
end)
close.Activated:Connect(function() panel.Visible = false end)

for _, value in ipairs(eggs:GetChildren()) do
	value.Changed:Connect(update)
end
update()