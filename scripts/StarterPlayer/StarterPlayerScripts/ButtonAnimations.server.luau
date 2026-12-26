-- LocalScript с именем ButtonAnimations -> StarterPlayer -> StarterPlayerScripts
-- Анимации боковых и нижних кнопок: блик, подпрыгивание, свечение рамки, наведение и нажатие
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")

-- тот же звук клика, что и на рынке
local click = Instance.new("Sound")
click.SoundId = "rbxassetid://105197101727313"
click.Volume = 0.5
click.Parent = SoundService

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local function tween(object, time, goal, style, direction)
	local result = TweenService:Create(object,
		TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	result:Play()
	return result
end

local buttons = {}

local function setup(button, withSound)
	if withSound then
		button.Activated:Connect(function()
			SoundService:PlayLocalSound(click)
		end)
	end

	-- у части кнопок уже есть свой UIScale с наведением и нажатием
	local scale = button:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = button
		local function to(value)
			tween(scale, 0.18, { Scale = value }, Enum.EasingStyle.Back)
		end
		button.MouseEnter:Connect(function() to(1.08) end)
		button.MouseLeave:Connect(function() to(1) end)
		button.MouseButton1Down:Connect(function() to(0.9) end)
		button.MouseButton1Up:Connect(function() to(1.08) end)
		button.Activated:Connect(function()
			scale.Scale = 0.88
			to(1)
		end)
	end

	-- блик, пробегающий по кнопке
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.Size = UDim2.fromScale(1, 1)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BorderSizePixel = 0
	shine.ZIndex = button.ZIndex
	shine.Parent = button

	local corner = Instance.new("UICorner")
	local own = button:FindFirstChildOfClass("UICorner")
	corner.CornerRadius = own and own.CornerRadius or UDim.new(0, 10)
	corner.Parent = shine

	local light = Instance.new("UIGradient")
	light.Rotation = 20
	light.Offset = Vector2.new(-1, 0)
	light.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.38, 1),
		NumberSequenceKeypoint.new(0.5, 0.4),
		NumberSequenceKeypoint.new(0.62, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	light.Parent = shine

	-- рамка мягко мерцает золотом
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		TweenService:Create(stroke,
			TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Color = Color3.fromRGB(255, 240, 160) }):Play()
	end

	table.insert(buttons, { button = button, scale = scale, light = light })
end

-- боковые кнопки
for _, name in ipairs({ "TopButtonGui", "RouletteButtonGui", "DailyButtonGui", "IncubatorButtonGui" }) do
	task.spawn(function()
		local gui = playerGui:WaitForChild(name)
		-- кнопка может появиться чуть позже самого ScreenGui
		local button = gui:FindFirstChildWhichIsA("TextButton")
		while not button do
			gui.ChildAdded:Wait()
			button = gui:FindFirstChildWhichIsA("TextButton")
		end
		setup(button, true)
	end)
end

-- нижние кнопки (у самого яйца текста нет, поэтому оно не попадает)
local main = playerGui:WaitForChild("EggGui"):WaitForChild("Frame")
local function bottom(child)
	task.defer(function()
		if child:IsA("TextButton") and child.Text ~= "" then
			-- у "Инвентаря", "Апгрейда" и "Шансов" звук уже есть
			setup(child, child.Text:find("Питомцы") ~= nil)
		end
	end)
end
main.ChildAdded:Connect(bottom)
for _, child in ipairs(main:GetChildren()) do
	bottom(child)
end

-- по очереди: блик и лёгкий прыжок с покачиванием
while true do
	task.wait(2.5)
	for _, item in ipairs(buttons) do
		local button = item.button
		item.light.Offset = Vector2.new(-1, 0)
		tween(item.light, 0.7, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine)
		task.spawn(function()
			tween(item.scale, 0.15, { Scale = 1.08 })
			tween(button, 0.1, { Rotation = -4 }).Completed:Wait()
			tween(button, 0.12, { Rotation = 4 }).Completed:Wait()
			tween(button, 0.35, { Rotation = 0 }, Enum.EasingStyle.Elastic)
			tween(item.scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
		task.wait(0.15)
	end
end