--==================================================
-- CRAZY NEIGHBOR
-- ЭФФЕКТ ПОИМКИ
--==================================================

local Players = game:GetService("Players")

local RS = game:GetService("ReplicatedStorage")

local TweenService = game:GetService("TweenService")

local RunService = game:GetService("RunService")

local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local remote = RS
	:WaitForChild("Remotes")
	:WaitForChild("CaughtEffect")

local random = Random.new()

--==================================================
-- СЛУЧАЙНЫЕ ФРАЗЫ
--==================================================

local phrases = {

	"Это вообще-то мой унитаз!",

	"Ты что, совсем обнаглел?!",

	"А ну верни мою лейку!",

	"Я тебя предупреждал!",

	"Опять ты?!",

	"Попался, воришка!",

	"У меня всё под контролем!",

	"Даже не думай возвращаться!",

	"Куда ты понёс мой телевизор?!",

	"Борис всё видит!",

	"Я за тобой наблюдаю!",

	"Иди уже домой!",

}

--==================================================
-- ЗВУК
--==================================================

local sound = Instance.new("Sound")

sound.Name = "FunnyCaughtSound"

sound.SoundId = "rbxasset://sounds/uuhhh.mp3"

sound.Volume = 0.9

sound.PlaybackSpeed = 1.45

sound.Parent = SoundService

--==================================================
-- ПОЛНОЭКРАННЫЙ GUI
--==================================================

local screen = Instance.new("ScreenGui")

screen.Name = "CaughtScreen"

screen.IgnoreGuiInset = true

screen.ResetOnSpawn = false

screen.DisplayOrder = 100

screen.Parent = playerGui

local overlay = Instance.new("Frame")

overlay.Name = "RedOverlay"

overlay.Size = UDim2.fromScale(1, 1)

overlay.BackgroundColor3 = Color3.fromRGB(
	233, 25, 33
)

overlay.BackgroundTransparency = 1

overlay.BorderSizePixel = 0

overlay.Visible = false

overlay.Parent = screen

local container = Instance.new("Frame")

container.Name = "Container"

container.AnchorPoint = Vector2.new(0.5, 0.5)

container.Position = UDim2.fromScale(0.5, 0.43)

container.Size = UDim2.fromScale(0.8, 0.33)

container.BackgroundTransparency = 1

container.Parent = overlay

local sizeConstraint = Instance.new("UISizeConstraint")

sizeConstraint.MaxSize = Vector2.new(650, 230)

sizeConstraint.Parent = container

local scale = Instance.new("UIScale")

scale.Scale = 0.1

scale.Parent = container

--==================================================
-- ОСНОВНОЙ ЗАГОЛОВОК
--==================================================

local title = Instance.new("TextLabel")

title.Name = "Title"

title.Size = UDim2.fromScale(1, 0.57)

title.BackgroundTransparency = 1

title.Text = "CAUGHT!"

title.TextColor3 = Color3.fromRGB(255, 69, 69)

title.TextScaled = true

title.Font = Enum.Font.GothamBlack

title.Parent = container

local titleStroke = Instance.new("UIStroke")

titleStroke.Color = Color3.fromRGB(81, 12, 22)

titleStroke.Thickness = 5

titleStroke.Parent = title

--==================================================
-- ФРАЗА СОСЕДА
--==================================================

local phrase = Instance.new("TextLabel")

phrase.Name = "NeighborPhrase"

phrase.Position = UDim2.fromScale(0, 0.61)

phrase.Size = UDim2.fromScale(1, 0.24)

phrase.BackgroundTransparency = 1

phrase.TextColor3 = Color3.fromRGB(255, 255, 255)

phrase.TextScaled = true

phrase.Font = Enum.Font.GothamBlack

phrase.Parent = container

local phraseStroke = Instance.new("UIStroke")

phraseStroke.Color = Color3.fromRGB(31, 16, 22)

phraseStroke.Thickness = 3

phraseStroke.Parent = phrase

--==================================================
-- ТРЯСКА КАМЕРЫ
--==================================================

local shakeName = "BorisCatchShake"

local function shakeCamera(duration, strength)

	RunService:UnbindFromRenderStep(shakeName)

	local start = os.clock()

	RunService:BindToRenderStep(

		shakeName,

		Enum.RenderPriority.Camera.Value + 1,

		function()

			local elapsed = os.clock() - start

			if elapsed >= duration then

				RunService:UnbindFromRenderStep(shakeName)

				return

			end

			local camera = workspace.CurrentCamera

			if not camera then
				return
			end

			local power = strength
				* (1 - elapsed / duration)

			local x = random:NextNumber(-power, power)

			local y = random:NextNumber(-power, power)

			local rotation = random:NextNumber(
				-power,
				power
			)

			camera.CFrame =
				camera.CFrame
				* CFrame.new(x, y, 0)
				* CFrame.Angles(0, 0, rotation * 0.06)

		end

	)

end

--==================================================
-- ВОСПРОИЗВЕДЕНИЕ ЭФФЕКТА
--==================================================

local generation = 0

local function showCaught()

	generation += 1

	local current = generation

	overlay.Visible = true

	overlay.BackgroundTransparency = 0.36

	container.Position = UDim2.fromScale(0.5, 0.43)

	container.Rotation = random:NextInteger(-6, 6)

	scale.Scale = 0.1

	phrase.Text = phrases[
	random:NextInteger(1, #phrases)
	]

	title.TextTransparency = 0

	phrase.TextTransparency = 0

	titleStroke.Transparency = 0

	phraseStroke.Transparency = 0

	sound.PlaybackSpeed = random:NextNumber(
		1.15,
		1.7
	)

	sound:Play()

	shakeCamera(0.45, 0.28)

	-- Появление надписи

	TweenService:Create(

		scale,

		TweenInfo.new(
			0.38,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out
		),

		{
			Scale = 1
		}

	):Play()

	-- Красная вспышка

	TweenService:Create(

		overlay,

		TweenInfo.new(
			0.9,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),

		{
			BackgroundTransparency = 0.76
		}

	):Play()

	task.delay(1.4, function()

		if generation ~= current then
			return
		end

		local fade = TweenInfo.new(
			0.45,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)

		TweenService:Create(
			overlay,
			fade,
			{
				BackgroundTransparency = 1
			}
		):Play()

		TweenService:Create(
			title,
			fade,
			{
				TextTransparency = 1
			}
		):Play()

		TweenService:Create(
			phrase,
			fade,
			{
				TextTransparency = 1
			}
		):Play()

		TweenService:Create(
			titleStroke,
			fade,
			{
				Transparency = 1
			}
		):Play()

		TweenService:Create(
			phraseStroke,
			fade,
			{
				Transparency = 1
			}
		):Play()

		TweenService:Create(
			scale,
			fade,
			{
				Scale = 0.75
			}
		):Play()

		task.wait(0.46)

		if generation == current then

			overlay.Visible = false

		end

	end)

end

remote.OnClientEvent:Connect(showCaught)

print("✅ Эффекты поимки загружены!")