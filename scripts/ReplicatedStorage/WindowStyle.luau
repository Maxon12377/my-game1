-- ModuleScript с именем WindowStyle -> ReplicatedStorage
-- Оформление всех окон: у каждого свой образ. Всё нарисовано деталями интерфейса,
-- картинки загружать не нужно. Украшения не перехватывают клики.
local TweenService = game:GetService("TweenService")

local Style = {}

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- top/bottom - фон окна, edge - рамка, plate - вывеска под заголовком, card - карточки внутри
Style.THEMES = {
	crate    = { top = rgb(176, 112, 58),  bottom = rgb(98, 56, 30),  edge = rgb(66, 36, 18),   plate = rgb(214, 152, 82),  card = rgb(92, 60, 36),   accent = rgb(255, 214, 120) },
	forge    = { top = rgb(78, 82, 96),    bottom = rgb(28, 28, 36),  edge = rgb(150, 158, 175), plate = rgb(240, 112, 40),  card = rgb(52, 54, 68),   accent = rgb(255, 150, 50) },
	casino   = { top = rgb(30, 130, 86),   bottom = rgb(10, 62, 46),  edge = rgb(132, 82, 42),  plate = rgb(190, 45, 55),   card = rgb(14, 66, 50),   accent = rgb(255, 222, 130) },
	market   = { top = rgb(150, 98, 58),   bottom = rgb(82, 50, 30),  edge = rgb(70, 40, 22),   plate = rgb(46, 76, 66),    card = rgb(36, 60, 52),   accent = rgb(255, 210, 90) },
	magic    = { top = rgb(66, 34, 128),   bottom = rgb(10, 8, 34),   edge = rgb(178, 118, 255), plate = rgb(122, 62, 196), card = rgb(42, 30, 86),   accent = rgb(255, 228, 140) },
	calendar = { top = rgb(255, 250, 236), bottom = rgb(242, 228, 200), edge = rgb(178, 62, 52), plate = rgb(214, 70, 62),  card = rgb(255, 255, 250), accent = rgb(214, 70, 62) },
	pets     = { top = rgb(122, 198, 236), bottom = rgb(62, 140, 80), edge = rgb(255, 246, 226), plate = rgb(236, 110, 160), card = rgb(38, 88, 74),  accent = rgb(255, 180, 206) },
	machine  = { top = rgb(196, 208, 214), bottom = rgb(98, 112, 128), edge = rgb(64, 74, 90),  plate = rgb(232, 126, 48),  card = rgb(46, 56, 74),   accent = rgb(255, 170, 70) },
	treasure = { top = rgb(122, 26, 96),   bottom = rgb(34, 10, 46),  edge = rgb(255, 200, 70), plate = rgb(178, 40, 122),  card = rgb(60, 24, 70),   accent = rgb(255, 214, 90) },
	hall     = { top = rgb(138, 30, 48),   bottom = rgb(48, 10, 24),  edge = rgb(240, 190, 60), plate = rgb(190, 136, 36),  card = rgb(84, 28, 46),   accent = rgb(255, 220, 110) },
	passport = { top = rgb(38, 86, 112),   bottom = rgb(14, 34, 52),  edge = rgb(232, 214, 160), plate = rgb(44, 118, 132), card = rgb(32, 66, 90),   accent = rgb(232, 214, 160) },
	space    = { top = rgb(34, 52, 120),   bottom = rgb(6, 8, 28),    edge = rgb(120, 190, 255), plate = rgb(60, 104, 204), card = rgb(30, 40, 88),   accent = rgb(255, 228, 120) },
	terminal = { top = rgb(20, 34, 30),    bottom = rgb(8, 14, 14),   edge = rgb(80, 230, 140), plate = rgb(24, 80, 52),    card = rgb(24, 48, 40),   accent = rgb(80, 230, 140) },
	tag      = { top = rgb(204, 148, 84),  bottom = rgb(128, 80, 44),  edge = rgb(255, 232, 186), plate = rgb(46, 76, 66),    card = rgb(92, 60, 36),   accent = rgb(255, 220, 120) },
	showcase = { top = rgb(70, 52, 112),   bottom = rgb(10, 8, 22),    edge = rgb(236, 110, 160), plate = rgb(96, 66, 150),   card = rgb(36, 26, 62),   accent = rgb(255, 244, 200) },
}

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function clear(object, class)
	for _, child in ipairs(object:GetChildren()) do
		if child:IsA(class) then child:Destroy() end
	end
end

local function corner(object, radius)
	clear(object, "UICorner")
	make("UICorner", object, { CornerRadius = radius })
end

local function stroke(object, color, thickness, transparency)
	return make("UIStroke", object, {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Thickness = thickness, Transparency = transparency or 0,
	})
end

local function gradient(object, top, bottom, rotation)
	return make("UIGradient", object, { Rotation = rotation or 90, Color = ColorSequence.new(top, bottom) })
end

local function loop(object, time, goal, delay)
	TweenService:Create(object,
		TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0), goal):Play()
end

local function spin(object, time, to)
	TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
		{ Rotation = to or 360 }):Play()
end

-- ===== ФИГУРЫ =====
-- x, y - центр фигуры. x может быть UDim (например от правого края)
local function udim(value)
	return type(value) == "number" and UDim.new(0, value) or value
end

local function shape(parent, x, y, w, h, color, extra)
	local object = make("Frame", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(udim(x), udim(y)),
		Size = UDim2.new(udim(w), udim(h)), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 0,
	})
	if extra then
		if extra.round then make("UICorner", object, { CornerRadius = UDim.new(extra.round, 0) }) end
		if extra.radius then make("UICorner", object, { CornerRadius = UDim.new(0, extra.radius) }) end
		if extra.stroke then stroke(object, extra.stroke, extra.thickness or 2) end
		if extra.rotation then object.Rotation = extra.rotation end
		if extra.alpha then object.BackgroundTransparency = extra.alpha end
		if extra.z then object.ZIndex = extra.z end
	end
	return object
end

local function glyph(parent, x, y, size, value, color, alpha, rotation)
	return make("TextLabel", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(udim(x), udim(y)), Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = 1, Text = value, Font = Enum.Font.FredokaOne, TextScaled = true,
		TextColor3 = color, TextTransparency = alpha or 0, Rotation = rotation or 0, ZIndex = 0,
	})
end

local function right(offset) return UDim.new(1, offset) end
local function mid(offset) return UDim.new(0.5, offset or 0) end

local function twinkles(layer, color, count)
	for i = 1, count do
		-- псевдослучайно, но одинаково при каждом запуске
		local x, y = (i * 0.618) % 1, (i * 0.377 + 0.13) % 1
		local star = glyph(layer, UDim.new(0.04 + x * 0.92, 0), UDim.new(0.03 + y * 0.94, 0), 8 + i % 4 * 4,
			i % 3 == 0 and "✦" or "•", color, 0.75)
		loop(star, 0.8 + i % 5 * 0.3, { TextTransparency = 0.1 }, i % 7 * 0.2)
	end
end

local function rivets(layer, color, dark)
	for _, x in ipairs({ UDim.new(0, 12), right(-12) }) do
		for _, y in ipairs({ UDim.new(0, 12), UDim.new(0.5, 0), right(-12) }) do
			shape(layer, x, y, 10, 10, color, { round = 1, stroke = dark, thickness = 1.5 })
		end
	end
end

local function gear(parent, x, y, size, color, time, direction)
	local holder = shape(parent, x, y, size, size, color, { alpha = 1 })
	for i = 0, 3 do
		shape(holder, mid(), mid(), size, size * 0.22, color, { radius = 2, rotation = i * 45 })
	end
	shape(holder, mid(), mid(), size * 0.68, size * 0.68, color, { round = 1 })
	shape(holder, mid(), mid(), size * 0.26, size * 0.26, rgb(40, 40, 50), { round = 1 })
	spin(holder, time, direction)
end

-- ===== УКРАШЕНИЯ ОКОН =====
-- layer - фон внутри окна (обрезается), top - то, что выступает за края
local DECOR = {}

function DECOR.crate(layer, top, theme)
	for i = 1, 9 do -- доски
		shape(layer, mid(), UDim.new(i / 10, 0), UDim.new(1, 0), 3, theme.edge, { alpha = 0.55 })
		shape(layer, UDim.new((i * 0.37) % 1, 0), UDim.new(i / 10 - 0.05, 0), 26 + i * 3, 2, theme.edge, { alpha = 0.7 })
	end
	rivets(layer, rgb(190, 190, 200), theme.edge)
	-- верёвочная ручка корзины
	for i = 0, 16 do
		local a = math.pi * i / 16
		shape(top, mid(-math.cos(a) * 92), 2 - math.sin(a) * 30, 13, 13,
			i % 2 == 0 and rgb(214, 170, 100) or rgb(168, 124, 68), { round = 1, stroke = theme.edge, thickness = 1.5 })
	end
	for _, side in ipairs({ -1, 1 }) do
		shape(top, mid(side * 92), 2, 20, 20, rgb(90, 90, 104), { round = 1, stroke = theme.edge })
	end
end

function DECOR.forge(layer, top, theme)
	rivets(layer, rgb(180, 188, 204), rgb(30, 30, 40))
	for i = 1, 14 do -- искры летят вверх
		local x = (i * 0.618) % 1
		local ember = shape(layer, UDim.new(0.04 + x * 0.92, 0), right(8), 3 + i % 4, 3 + i % 4,
			i % 2 == 0 and theme.accent or rgb(255, 220, 90), { round = 1 })
		TweenService:Create(ember, TweenInfo.new(2.5 + i % 5 * 0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, i * 0.23),
			{ Position = UDim2.new(0.04 + x * 0.92, (i % 3 - 1) * 24, 0.25, 0), BackgroundTransparency = 1 }):Play()
	end
	gear(top, 18, 2, 46, rgb(160, 168, 186), 7)
	gear(top, 49, -12, 28, theme.accent, 4.3, -360)
	gear(top, right(-30), -8, 34, rgb(160, 168, 186), 5.5, -360)
end

function DECOR.casino(layer, top, theme)
	local suits = { "♠", "♥", "♣", "♦" }
	for i = 1, 16 do
		glyph(layer, UDim.new(((i - 1) % 4) * 0.27 + 0.1 + ((i - 1) // 4) % 2 * 0.07, 0), UDim.new(((i - 1) // 4) * 0.25 + 0.14, 0),
			34, suits[i % 4 + 1], WHITE, 0.9, (i % 2 == 0 and 1 or -1) * 16)
	end
	local line = shape(layer, mid(), mid(), UDim.new(1, -14), UDim.new(1, -14), WHITE, { alpha = 1, radius = 10 })
	stroke(line, theme.accent, 1.5, 0.35)
	-- два кубика на углу
	local function die(x, y, size, rotation, dots)
		local cube = shape(top, x, y, size, size, WHITE, { radius = 8, rotation = rotation, stroke = rgb(60, 30, 30) })
		for _, dot in ipairs(dots) do
			shape(cube, UDim.new(dot[1], 0), UDim.new(dot[2], 0), size * 0.18, size * 0.18, theme.plate, { round = 1 })
		end
		loop(cube, 1.6, { Rotation = rotation + 9 })
	end
	die(20, -4, 40, -16, { { 0.25, 0.25 }, { 0.5, 0.5 }, { 0.75, 0.75 } })
	die(55, -12, 30, 18, { { 0.3, 0.3 }, { 0.7, 0.3 }, { 0.3, 0.7 }, { 0.7, 0.7 }, { 0.5, 0.5 } })
end

function DECOR.market(layer, top, theme)
	for i = 1, 7 do
		shape(layer, UDim.new(i / 8, 0), mid(), 2, UDim.new(1, 0), theme.edge, { alpha = 0.6 })
	end
	-- полосатый навес с фестонами, как на кнопке рынка
	local RED, PALE, COUNT = rgb(228, 68, 66), rgb(255, 243, 216), 12
	for i = 0, COUNT - 1 do
		local color = i % 2 == 0 and RED or PALE
		local x = UDim.new((i + 0.5) / COUNT, 0)
		shape(top, x, -26, UDim.new(1 / COUNT, 1), 24, color)
		shape(top, x, -13, UDim.new(1 / COUNT, 0), 18, color, { radius = 9 })
	end
	shape(top, mid(), -41, UDim.new(1, 14), 10, theme.edge, { round = 1, stroke = theme.accent, thickness = 1.5 })
end

function DECOR.magic(layer, top, theme)
	twinkles(layer, theme.accent, 30)
	-- полумесяц
	local moon = glyph(top, 18, -2, 52, "🌙", WHITE, 0, -12)
	loop(moon, 2.4, { Rotation = 8 })
	-- звёзды кружат на орбите
	for i, spot in ipairs({ { right(-78), -18, 24 }, { 64, -16, 16 }, { right(2), 70, 20 }, { 0, 250, 16 } }) do
		local star = glyph(top, spot[1], spot[2], spot[3], "★", theme.accent)
		spin(star, 4 + i, i % 2 == 0 and -360 or 360)
	end
end

function DECOR.calendar(layer, top, theme)
	for i = 1, 14 do
		shape(layer, mid(), UDim.new(i / 15, 0), UDim.new(1, -20), 1, rgb(160, 190, 220), { alpha = 0.55 })
	end
	shape(layer, 16, mid(), 2, UDim.new(1, 0), theme.accent, { alpha = 0.5 })
	for i = 1, 6 do -- кольца переплёта
		local x = UDim.new(i / 7, 0)
		shape(top, x, 4, 14, 14, rgb(90, 40, 36), { round = 1 })
		shape(top, x, -9, 9, 30, rgb(214, 218, 228), { round = 1, stroke = rgb(96, 100, 116), thickness = 1.5 })
	end
end

function DECOR.pets(layer, top, theme)
	for i = 1, 12 do -- следы лапок
		local x, y = 0.1 + (i * 0.618) % 0.8, i / 13
		local paw = shape(layer, UDim.new(x, 0), UDim.new(y, 0), 36, 36, WHITE, { alpha = 1, rotation = i * 47 % 70 - 35 })
		shape(paw, 18, 23, 17, 14, WHITE, { round = 0.5, alpha = 0.84 })
		for k, toe in ipairs({ { 7, 14 }, { 13, 7 }, { 23, 7 }, { 29, 14 } }) do
			shape(paw, toe[1], toe[2], 7, 8, WHITE, { round = 1, alpha = 0.84 })
		end
	end
	-- кошачьи ушки
	for _, side in ipairs({ -1, 1 }) do
		local x = side < 0 and 40 or right(-40)
		shape(top, x, 0, 48, 48, theme.edge, { radius = 8, rotation = 45 })
		shape(top, x, -3, 28, 28, theme.accent, { radius = 5, rotation = 45 })
	end
	shape(top, mid(), 3, UDim.new(1, -20), 8, theme.edge, { round = 1 })
end

function DECOR.machine(layer, top, theme)
	rivets(layer, rgb(226, 232, 240), theme.edge)
	for i = 1, 5 do -- решётка обогрева
		shape(layer, mid(), right(-4 - i * 7), 120, 3, theme.edge, { round = 1, alpha = 0.3 })
	end
	for i, info in ipairs({ { 34, rgb(255, 84, 70) }, { 64, rgb(255, 200, 60) }, { 94, rgb(90, 230, 110) } }) do
		shape(top, info[1], -2, 8, 14, theme.edge)
		local lamp = shape(top, info[1], -14, 20, 20, info[2], { round = 1, stroke = theme.edge })
		loop(lamp, 0.5, { BackgroundTransparency = 0.6 }, i * 0.3)
		shape(lamp, 7, 7, 6, 6, WHITE, { round = 1 })
	end
	-- труба с паром
	shape(top, right(-78), -10, 22, 26, rgb(120, 132, 148), { radius = 3, stroke = theme.edge })
	shape(top, right(-78), -24, 32, 8, rgb(150, 160, 176), { radius = 3, stroke = theme.edge })
	for i = 1, 3 do
		local puff = shape(top, right(-78), -30, 12, 12, WHITE, { round = 1, alpha = 0.2 })
		TweenService:Create(puff, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, i * 0.6),
			{ Position = UDim2.new(1, -78 + i * 8, 0, -66), Size = UDim2.fromOffset(28, 28), BackgroundTransparency = 1 }):Play()
	end
end

local function gem(parent, x, y, size, color)
	local stone = shape(parent, x, y, size, size, color, { radius = 4, rotation = 45, stroke = WHITE })
	gradient(stone, WHITE, rgb(140, 140, 170), 45)
	return stone
end

function DECOR.treasure(layer, top, theme)
	twinkles(layer, theme.accent, 22)
	for i = -2, 2 do
		local size = 30 - math.abs(i) * 6
		local colors = { rgb(80, 220, 255), rgb(120, 255, 150), rgb(255, 90, 180) }
		local stone = gem(top, mid(i * 34), -8 + math.abs(i) * 5, size, colors[(i % 3) + 1])
		loop(stone, 1.2 + math.abs(i) * 0.3, { Size = UDim2.fromOffset(size + 5, size + 5) })
	end
	for _, spot in ipairs({ { 4, 4 }, { right(-4), 4 }, { 4, right(-4) }, { right(-4), right(-4) } }) do
		gem(top, spot[1], spot[2], 18, theme.accent)
	end
end

function DECOR.hall(layer, top, theme)
	for i = 1, 9 do -- складки бархата
		local fold = shape(layer, UDim.new((i - 0.5) / 9, 0), mid(), UDim.new(1 / 18, 0), UDim.new(1, 0), BLACK, { alpha = 0.82 })
		fold.Name = "Fold"
	end
	-- корона
	for i = -2, 2 do
		local height = 30 - math.abs(i) * 5
		shape(top, mid(i * 19), -10 - height / 2 + 6, 17, 17, theme.accent, { radius = 3, rotation = 45, stroke = rgb(120, 76, 10) })
		shape(top, mid(i * 19), -10 - height / 2 - 4, 8, 8, rgb(255, 90, 110), { round = 1, stroke = WHITE, thickness = 1 })
	end
	local band = shape(top, mid(), -6, 104, 16, theme.accent, { radius = 4, stroke = rgb(120, 76, 10) })
	for i = -1, 1 do
		shape(band, mid(i * 30), mid(), 8, 8, i == 0 and rgb(90, 200, 255) or rgb(255, 90, 110), { round = 1 })
	end
	for _, x in ipairs({ 6, right(-6) }) do
		shape(top, x, 6, 24, 24, theme.accent, { round = 1, stroke = rgb(120, 76, 10) })
	end
end

function DECOR.passport(layer, top, theme)
	for i = 1, 7 do -- защитные волны, как в документе
		local ring = shape(layer, right(-40), right(-60), i * 56, i * 56, WHITE, { round = 1, alpha = 1 })
		stroke(ring, theme.accent, 1, 0.82)
	end
	-- шнурок и зажим бейджа
	shape(top, mid(-20), -30, 10, 46, rgb(226, 84, 80), { rotation = -28 })
	shape(top, mid(20), -30, 10, 46, rgb(226, 84, 80), { rotation = 28 })
	shape(top, mid(), -4, 44, 24, rgb(214, 220, 232), { radius = 6, stroke = rgb(90, 96, 112) })
	shape(top, mid(), -4, 22, 6, rgb(90, 96, 112), { round = 1 })
end

function DECOR.space(layer, top, theme)
	twinkles(layer, WHITE, 34)
	local planet = shape(top, 24, -2, 46, 46, rgb(255, 150, 90), { round = 1 })
	gradient(planet, WHITE, rgb(150, 90, 160), 40)
	local orbit = shape(top, 24, -2, 72, 18, WHITE, { round = 0.5, alpha = 1, rotation = -18 })
	stroke(orbit, theme.accent, 2.5)
	-- ракета облетает верх окна
	local rocket = glyph(top, 70, -22, 26, "🚀", WHITE, 0, 45)
	loop(rocket, 3.5, { Position = UDim2.new(1, -80, 0, -22) })
end

function DECOR.terminal(layer, _, theme)
	for i = 1, 24 do
		shape(layer, mid(), UDim.new(i / 25, 0), UDim.new(1, 0), 1, theme.accent, { alpha = 0.9 })
	end
end

function DECOR.tag(layer, top, theme) -- ценник на верёвочке
	local line = shape(layer, mid(), mid(), UDim.new(1, -14), UDim.new(1, -14), WHITE, { alpha = 1, radius = 12 })
	stroke(line, theme.edge, 1.5, 0.45)
	shape(top, mid(), -40, 4, 56, rgb(236, 224, 196))
	shape(top, mid(), -66, 16, 16, rgb(190, 196, 210), { round = 1, stroke = rgb(90, 96, 112) })
	shape(top, mid(), -6, 26, 26, theme.edge, { round = 1, stroke = theme.plate })
	shape(top, mid(), -6, 9, 9, rgb(50, 30, 20), { round = 1 })
end

function DECOR.showcase(layer, top, theme) -- витрина под прожекторами
	for _, side in ipairs({ -1, 1 }) do
		local beam = shape(layer, mid(side * 80), UDim.new(0.4, 0), 90, UDim.new(1, 0), theme.accent, { rotation = side * 18 })
		make("UIGradient", beam, { Rotation = 90, Transparency = NumberSequence.new(0.72, 1) })
		local x = mid(side * 130)
		shape(top, x, -6, 30, 22, rgb(70, 74, 90), { radius = 7, rotation = side * -24, stroke = BLACK })
		local bulb = shape(top, x, 5, 18, 8, theme.accent, { round = 1, rotation = side * -24 })
		loop(bulb, 0.9, { BackgroundTransparency = 0.45 }, side > 0 and 0.45 or 0)
	end
	twinkles(layer, theme.accent, 14)
end

-- ===== ПРИМЕНЕНИЕ =====
-- panel - рамка окна; options.radius - скругление, options.plate = false - без вывески
function Style.window(panel, name, options)
	options = options or {}
	local theme = Style.THEMES[name]
	clear(panel, "UIGradient")
	clear(panel, "UIStroke")
	corner(panel, UDim.new(0, options.radius or 22))
	panel.BackgroundColor3 = WHITE
	gradient(panel, theme.top, theme.bottom)
	stroke(panel, theme.edge, 5)

	local layer = make("Frame", panel, {
		Name = "Decor", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8),
		BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 0,
	})
	local top = make("Frame", panel, {
		Name = "Ornament", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0,
	})
	DECOR[name](layer, top, theme)

	-- вывеска под заголовком: белый текст читается на любом фоне
	if options.plate ~= false then
		local plate = make("Frame", panel, {
			Name = "Plate", Position = UDim2.fromOffset(52, 7), Size = UDim2.new(1, -104, 0, 42),
			BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 0,
		})
		make("UICorner", plate, { CornerRadius = UDim.new(0, 14) })
		gradient(plate, theme.plate:Lerp(WHITE, 0.18), theme.plate:Lerp(BLACK, 0.28))
		stroke(plate, theme.plate:Lerp(BLACK, 0.55), 2.5)
	end
	return theme
end

-- вывеска для окон, где шапка уже есть отдельной рамкой
function Style.banner(banner, name)
	local theme = Style.THEMES[name]
	clear(banner, "UIGradient")
	clear(banner, "UIStroke")
	corner(banner, UDim.new(0, 14))
	if banner:IsA("TextLabel") then -- градиент перекрасил бы и сам текст
		banner.BackgroundColor3 = theme.plate
	else
		banner.BackgroundColor3 = WHITE
		gradient(banner, theme.plate:Lerp(WHITE, 0.18), theme.plate:Lerp(BLACK, 0.28))
	end
	stroke(banner, theme.plate:Lerp(BLACK, 0.55), 2.5)
end

-- объёмная "конфетная" кнопка. Цвет по-прежнему меняется через BackgroundColor3
function Style.button(button)
	clear(button, "UIGradient")
	corner(button, UDim.new(0, 12))
	button.TextStrokeTransparency = 0.45
	make("UIGradient", button, {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE),
			ColorSequenceKeypoint.new(0.46, rgb(232, 232, 236)),
			ColorSequenceKeypoint.new(0.5, rgb(208, 208, 214)),
			ColorSequenceKeypoint.new(0.84, rgb(196, 196, 204)),
			ColorSequenceKeypoint.new(0.86, rgb(128, 128, 140)),
			ColorSequenceKeypoint.new(1, rgb(128, 128, 140)),
		}),
	})
end

-- круглый красный крестик
function Style.close(button)
	Style.button(button)
	corner(button, UDim.new(1, 0))
	button.BackgroundColor3 = rgb(232, 70, 70)
	button.Size = UDim2.fromOffset(38, 38)
	clear(button, "UIStroke")
	stroke(button, WHITE, 2.5)
end

return Style