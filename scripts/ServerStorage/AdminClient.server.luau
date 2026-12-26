-- LocalScript с именем AdminClient -> ServerStorage (сервер сам выдаёт его только админам)
-- открыть/закрыть: клавиша F2; на телефоне - невидимая кнопка в левом нижнем углу
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local PetConfig = require(ReplicatedStorage:WaitForChild("PetConfig"))
local Style = require(ReplicatedStorage:WaitForChild("WindowStyle"))
local remote = ReplicatedStorage:WaitForChild("AdminPanel")
local player = Players.LocalPlayer
local gui = script.Parent
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local function make(class, parent, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do object[key] = value end
	object.Parent = parent
	return object
end

local function item(class, parent, text, x, y, w, h, color)
	local object = make(class, parent, {
		Text = text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or Color3.fromRGB(55, 45, 90), TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.FredokaOne, TextSize = 15, TextWrapped = true, BorderSizePixel = 0,
	})
	make("UICorner", object, {})
	return object
end

local RED, GREEN, BLUE = Color3.fromRGB(190, 55, 65), Color3.fromRGB(60, 150, 80), Color3.fromRGB(60, 110, 200)

local toggle = item("TextButton", gui, "🛠", 12, 0, 44, 44, RED)
toggle.Position = UDim2.new(0, 0, 1, -44)
toggle.Text, toggle.BackgroundTransparency = "", 1
toggle.Visible = not UserInputService.KeyboardEnabled
local panel = make("Frame", gui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(380, 434),
	BackgroundColor3 = Color3.fromRGB(22, 17, 40), Visible = false, Active = true,
})
Style.window(panel, "terminal", { plate = false, radius = 12 })
local scale = make("UIScale", panel, {})

local function flip()
	local screen = gui.AbsoluteSize
	scale.Scale = math.min(1, (screen.X - 16) / 380, (screen.Y - 16) / 434)
	panel.Visible = not panel.Visible
end
toggle.Activated:Connect(flip)
UserInputService.InputBegan:Connect(function(input, typing)
	if not typing and input.KeyCode == Enum.KeyCode.F2 then flip() end
end)

local status = item("TextLabel", panel, "Админ-панель", 10, 8, 324, 30, RED)
item("TextButton", panel, "X", 340, 8, 30, 30, RED).Activated:Connect(flip)

-- переключатель  <  значение  >
local function selector(y, list, label)
	local index = 1
	local left = item("TextButton", panel, "<", 10, y, 36, 32)
	local middle = item("TextButton", panel, "", 50, y, 280, 32)
	local right = item("TextButton", panel, ">", 334, y, 36, 32)
	local function move(step)
		local values = list()
		index = (index - 1 + step) % #values + 1
		middle.Text = label(values[index])
	end
	left.Activated:Connect(function() move(-1) end)
	right.Activated:Connect(function() move(1) end)
	middle.Activated:Connect(function() move(0) end)
	move(0)
	return function()
		local values = list()
		return values[math.min(index, #values)]
	end
end

local egg = selector(122, function() return Config.EGGS end, function(e) return e.id .. ". " .. e.name .. " · " .. e.rarity.name end)
local pet = selector(196, function() return PetConfig.PETS end, function(p)
	return p.id .. ". " .. p.name .. (p.exclusive and " ✨" or "") .. (p.secret and " 🔥" or "")
end)

local box = item("TextBox", panel, "1", 10, 80, 360, 32, Color3.fromRGB(10, 8, 22))
box.ClearTextOnFocus = false
box.PlaceholderText = "Количество"

local function send(action, value)
	local amount = tonumber(box.Text)
	if not amount or amount ~= math.floor(amount) then
		status.Text = "Впиши целое число"
		return
	end
	local done, message = remote:InvokeServer(action, value or 0, amount)
	status.Text = message or (done and "Готово ✔" or "Отказано")
end

local function button(text, column, y, color, action, value)
	local b = item("TextButton", panel, text, 10 + column * 121, y, 118, 32, color)
	b.Activated:Connect(function()
		send(action, value and value())
	end)
end

local function eggId() return egg().id end
local function petId() return pet().id end

button("Дать яйцо", 0, 158, GREEN, "egg", eggId)
button("Забрать яйцо", 1, 158, RED, "takeEgg", eggId)
button("Выпадет следующим", 2, 158, BLUE, "nextEgg", eggId)
button("Дать питомца", 0, 232, GREEN, "pet", petId)
button("Забрать питомца", 1, 232, RED, "takePet", petId)
button("Готовый инкубатор", 2, 232, BLUE, "hatch")

button("+ Монеты", 0, 274, GREEN, "coins")
button("Монеты =", 1, 274, BLUE, "setCoins")
button("Удача = (0-5)", 2, 274, BLUE, "luck")
button("+ Тапы", 0, 312, GREEN, "taps")
button("Тапы =", 1, 312, BLUE, "setTaps")
button("Шанс яиц x", 2, 312, BLUE, "chance")

for i, boost in ipairs(Config.BOOSTS) do
	button(boost.name, i - 1, 350, BLUE, "boost", function() return boost.id end)
end

-- удача и отмена
local function wide(text, x, y, w, color, action)
	item("TextButton", panel, text, x, y, w, 32, color).Activated:Connect(function() send(action) end)
end
wide("🍀 МАКСИМАЛЬНАЯ УДАЧА", 10, 44, 360, Color3.fromRGB(40, 165, 80), "maxLuck")
wide("↩ Отменить последнее", 10, 390, 178, Color3.fromRGB(200, 130, 40), "undo")
wide("✖ Отменить всё", 192, 390, 178, RED, "undoAll")