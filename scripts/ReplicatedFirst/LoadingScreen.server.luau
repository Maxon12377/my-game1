-- LocalScript в ReplicatedFirst
-- Короткий экран загрузки: покачивающееся яйцо, название и полоска
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local MIN_TIME = 3.5 -- сколько секунд загрузка видна минимум
local MAX_TIME = 10 -- дольше этого не держим игрока ни при каких условиях

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local BROWN = Color3.fromRGB(84, 50, 24)

local function make(class, props, parent)
	local object = Instance.new(class)
	for key, value in pairs(props) do object[key] = value end
	object.Parent = parent
	return object
end

local function round(object)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, object)
end

local gui = make("ScreenGui", { Name = "LoadingGui", DisplayOrder = 1000,
	IgnoreGuiInset = true, ResetOnSpawn = false }, nil)
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)

local screen = make("Frame", { ClipsDescendants = true, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0,
	BackgroundColor3 = Color3.fromRGB(255, 225, 140) }, gui)
local center = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(320, 320), BackgroundTransparency = 1 }, screen)

local glow = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 95),
	Size = UDim2.fromOffset(170, 170), BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.6, BorderSizePixel = 0 }, center)
round(glow)
local egg = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 95),
	Size = UDim2.fromOffset(160, 160), BackgroundTransparency = 1, ZIndex = 2 }, center)

make("TextLabel", { Position = UDim2.fromOffset(0, 195), Size = UDim2.new(1, 0, 0, 46),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextSize = 40,
	TextColor3 = BROWN, Text = "ТАПАЙ ЯЙЦА!" }, center)

local bar = make("Frame", { Position = UDim2.fromOffset(30, 260), Size = UDim2.fromOffset(260, 18),
	BackgroundColor3 = BROWN, BorderSizePixel = 0 }, center)
round(bar)
local fill = make("Frame", { Size = UDim2.fromScale(0.05, 1),
	BackgroundColor3 = Color3.fromRGB(90, 200, 80), BorderSizePixel = 0 }, bar)
round(fill)

local scale = make("UIScale", {}, center)
local function fit()
	local height = gui.AbsoluteSize.Y
	scale.Scale = height > 100 and math.min(1.2, height / 420) or 1
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

-- крутящиеся лучи позади яйца
local rays = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 95),
	Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, center)
for i = 1, 8 do
	local ray = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(16, 300), Rotation = i * 22.5, BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 0 }, rays)
	make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.4),
		NumberSequenceKeypoint.new(1, 1) }) }, ray)
end
TweenService:Create(rays, TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
	{ Rotation = 360 }):Play()

local percent = make("TextLabel", { Position = UDim2.fromOffset(0, 284), Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextSize = 22,
	TextColor3 = BROWN, Text = "0%" }, center)

gui.Parent = playerGui
fit()
ReplicatedFirst:RemoveDefaultLoadingScreen()

egg.Rotation = -9
TweenService:Create(egg, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
	{ Rotation = 9 }):Play()
TweenService:Create(fill, TweenInfo.new(MIN_TIME, Enum.EasingStyle.Sine), { Size = UDim2.fromScale(0.9, 1) }):Play()

local started = os.clock()
local ready = false
task.spawn(function()
	local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
	Config.apply(egg, 1)

	-- яйцо "тапают": подпрыгивает, меняется на следующее и вылетает +1
	task.spawn(function()
		local ids = { 1, 9, 17, 25, 32 }
		local index = 0
		while gui.Parent do
			index = index % #ids + 1
			Config.apply(egg, ids[index])
			egg.Size = UDim2.fromOffset(190, 130)
			TweenService:Create(egg, TweenInfo.new(0.4, Enum.EasingStyle.Elastic),
				{ Size = UDim2.fromOffset(160, 160) }):Play()
			local plus = make("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, math.random(-90, 90), 0, 70), Size = UDim2.fromOffset(70, 40),
				BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextSize = 34,
				TextColor3 = BROWN, Text = "+1", ZIndex = 3 }, center)
			TweenService:Create(plus, TweenInfo.new(0.6),
				{ Position = plus.Position - UDim2.fromOffset(0, 80), TextTransparency = 1 }):Play()
			game:GetService("Debris"):AddItem(plus, 0.7)
			task.wait(0.55)
		end
	end)

	-- маленькие яйца падают на фоне
	task.spawn(function()
		while gui.Parent do
			local x = math.random()
			local small = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1,
				Position = UDim2.fromScale(x, 0), Size = UDim2.fromOffset(44, 44),
				Rotation = math.random(-40, 40), ZIndex = 0 }, screen)
			Config.apply(small, math.random(1, 24))
			small.ImageTransparency = 0.25
			TweenService:Create(small, TweenInfo.new(2.2, Enum.EasingStyle.Linear),
				{ Position = UDim2.new(x, 0, 1, 60), Rotation = math.random(-180, 180) }):Play()
			game:GetService("Debris"):AddItem(small, 2.3)
			task.wait(0.18)
		end
	end)
	if not game:IsLoaded() then game.Loaded:Wait() end
	local main = playerGui:WaitForChild("EggGui")
	-- подгружаем картинки главного экрана, чтобы они не появлялись на глазах
	pcall(function() ContentProvider:PreloadAsync({ egg, main }) end)
	ready = true
end)

while os.clock() - started < MAX_TIME and not (ready and os.clock() - started >= MIN_TIME) do
	percent.Text = math.floor(math.min(0.9, (os.clock() - started) / MIN_TIME) * 100) .. "%"
	task.wait(0.1)
end
percent.Text = "100%"

local finish = TweenService:Create(fill, TweenInfo.new(0.2), { Size = UDim2.fromScale(1, 1) })
finish:Play()
finish.Completed:Wait()
-- экран уезжает вверх и открывает игру
local fade = TweenService:Create(screen, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.In),
	{ Position = UDim2.fromScale(0, -1.1) })
fade:Play()
fade.Completed:Wait()
gui:Destroy()