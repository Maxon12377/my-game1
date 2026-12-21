--==================================================
-- CRAZY NEIGHBOR
-- АНИМАЦИЯ ПРОДАЖИ
--==================================================

local RS = game:GetService("ReplicatedStorage")

local TweenService = game:GetService("TweenService")

local gui = script.Parent

local remote = RS
	:WaitForChild("Remotes")
	:WaitForChild("SellNotification")

--==================================================
-- СОЗДАНИЕ УВЕДОМЛЕНИЯ
--==================================================

local function showSale(amount, count)

	local frame = Instance.new("Frame")

	frame.Name = "SalePopup"

	frame.AnchorPoint = Vector2.new(0.5, 0.5)

	frame.Position = UDim2.fromScale(0.5, 0.45)

	frame.Size = UDim2.fromOffset(330, 115)

	frame.BackgroundTransparency = 1

	frame.ZIndex = 50

	frame.Parent = gui

	local scale = Instance.new("UIScale")

	scale.Scale = 0.1

	scale.Parent = frame

	-- Полученные деньги

	local money = Instance.new("TextLabel")

	money.Name = "Money"

	money.Size = UDim2.fromScale(1, 0.67)

	money.BackgroundTransparency = 1

	money.Text = "+$" .. tostring(amount)

	money.TextColor3 = Color3.fromRGB(77, 255, 120)

	money.TextScaled = true

	money.Font = Enum.Font.GothamBlack

	money.ZIndex = 51

	money.Parent = frame

	local stroke = Instance.new("UIStroke")

	stroke.Color = Color3.fromRGB(16, 79, 39)

	stroke.Thickness = 4

	stroke.Parent = money

	-- Количество предметов

	local description = Instance.new("TextLabel")

	description.Name = "Description"

	description.Position = UDim2.fromScale(0, 0.7)

	description.Size = UDim2.fromScale(1, 0.25)

	description.BackgroundTransparency = 1

	description.Text = "ПРОДАНО ПРЕДМЕТОВ: " .. tostring(count)

	description.TextColor3 = Color3.fromRGB(255, 255, 255)

	description.TextScaled = true

	description.Font = Enum.Font.GothamBlack

	description.ZIndex = 51

	description.Parent = frame

	local descriptionStroke = Instance.new("UIStroke")

	descriptionStroke.Color = Color3.fromRGB(25, 39, 31)

	descriptionStroke.Thickness = 2.5

	descriptionStroke.Parent = description

	-- Появление

	TweenService:Create(

		scale,

		TweenInfo.new(
			0.35,
			Enum.EasingStyle.Back,
			Enum.EasingDirection.Out
		),

		{
			Scale = 1
		}

	):Play()

	TweenService:Create(

		frame,

		TweenInfo.new(
			0.4,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),

		{
			Position = UDim2.fromScale(0.5, 0.35)
		}

	):Play()

	-- Исчезновение

	task.delay(1.35, function()

		if not frame.Parent then
			return
		end

		local fade = TweenInfo.new(
			0.45,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)

		TweenService:Create(
			frame,
			fade,
			{
				Position = UDim2.fromScale(0.5, 0.25)
			}
		):Play()

		TweenService:Create(
			money,
			fade,
			{TextTransparency = 1}
		):Play()

		TweenService:Create(
			description,
			fade,
			{TextTransparency = 1}
		):Play()

		TweenService:Create(
			stroke,
			fade,
			{Transparency = 1}
		):Play()

		TweenService:Create(
			descriptionStroke,
			fade,
			{Transparency = 1}
		):Play()

		task.wait(0.5)

		frame:Destroy()

	end)

end

remote.OnClientEvent:Connect(showSale)

print("✅ Эффект продажи загружен!")