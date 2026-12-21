--==================================================
-- PREMIUM SHOP EFFECTS V1
--==================================================

local Players = game:GetService("Players")

local TweenService = game:GetService("TweenService")

local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local records = {}

local currentScreen = nil

local currentWindow = nil

local function tween(object, properties)

	TweenService:Create(

		object,

		TweenInfo.new(

			0.22,

			Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	):Play()

end

--==================================================
-- ОФОРМЛЕНИЕ КАРТОЧЕК
--==================================================

local function setupCard(card)

	if records[card] then
		return
	end

	local key = card.Name:match("^Card_(.+)$")

	if not key then
		return
	end

	local border = card:FindFirstChildOfClass(
		"UIStroke"
	)

	if not border then
		return
	end

	local record = {

		Card = card,

		Border = border,

		Key = key,

		Hover = false,

		OriginalBackground = card.BackgroundColor3,

		OriginalColor = border.Color,

		OriginalThickness = border.Thickness,

	}

	records[card] = record

	if key == "VIP" then

		card.BackgroundColor3 =
			Color3.fromRGB(57, 44, 36)

		record.OriginalBackground =
			card.BackgroundColor3

		border.Thickness = 3

		border.Transparency = 0

		border.Color = Color3.new(1, 1, 1)

		local gradient = Instance.new("UIGradient")

		gradient.Name = "VIPGoldGradient"

		gradient.Color = ColorSequence.new({

			ColorSequenceKeypoint.new(

				0,

				Color3.fromRGB(255, 155, 32)

			),

			ColorSequenceKeypoint.new(

				0.35,

				Color3.fromRGB(255, 229, 104)

			),

			ColorSequenceKeypoint.new(

				0.5,

				Color3.fromRGB(255, 255, 219)

			),

			ColorSequenceKeypoint.new(

				0.75,

				Color3.fromRGB(255, 195, 52)

			),

			ColorSequenceKeypoint.new(

				1,

				Color3.fromRGB(255, 133, 28)

			),

		})

		gradient.Parent = border

		record.Gradient = gradient

		record.OriginalThickness = 3

	elseif key == "RainbowTrail" then

		border.Color = Color3.new(1, 1, 1)

		border.Thickness = 2.5

		border.Transparency = 0

		local gradient = Instance.new("UIGradient")

		gradient.Name = "RainbowBorder"

		gradient.Color = ColorSequence.new({

			ColorSequenceKeypoint.new(

				0,

				Color3.fromRGB(255, 64, 89)

			),

			ColorSequenceKeypoint.new(

				0.2,

				Color3.fromRGB(255, 218, 66)

			),

			ColorSequenceKeypoint.new(

				0.4,

				Color3.fromRGB(61, 255, 143)

			),

			ColorSequenceKeypoint.new(

				0.6,

				Color3.fromRGB(70, 203, 255)

			),

			ColorSequenceKeypoint.new(

				0.8,

				Color3.fromRGB(160, 95, 255)

			),

			ColorSequenceKeypoint.new(

				1,

				Color3.fromRGB(255, 83, 188)

			),

		})

		gradient.Parent = border

		record.Gradient = gradient

		record.OriginalThickness = 2.5

	elseif key == "BigCash" then

		border.Thickness = 2.5

		border.Transparency = 0.08

		record.OriginalThickness = 2.5

	else

		border.Transparency = 0.18

	end

	--==================================================
	-- НАВЕДЕНИЕ
	--==================================================

	card.MouseEnter:Connect(function()

		if UIS.TouchEnabled then
			return
		end

		record.Hover = true

		tween(

			border,

			{

				Thickness =
					record.OriginalThickness + 1,

				Transparency = 0,

			}

		)

		tween(

			card,

			{

				BackgroundColor3 =
					record.OriginalBackground:Lerp(

						Color3.fromRGB(
							99,
							111,
							153
						),

						0.22

					),

			}

		)

	end)

	card.MouseLeave:Connect(function()

		record.Hover = false

		tween(

			border,

			{

				Thickness =
					record.OriginalThickness,

				Transparency =
					record.Gradient and 0 or 0.18,

			}

		)

		tween(

			card,

			{

				BackgroundColor3 =
					record.OriginalBackground,

			}

		)

	end)

	card.Destroying:Connect(function()

		records[card] = nil

	end)

end

--==================================================
-- НАБЛЮДЕНИЕ ЗА МАГАЗИНОМ
--==================================================

local function setupShop(screen)

	if currentScreen == screen then
		return
	end

	local window = screen:WaitForChild(
		"PremiumWindow",
		15
	)

	if not window then
		return
	end

	local products = window:WaitForChild(
		"Products",
		15
	)

	if not products then
		return
	end

	currentScreen = screen

	currentWindow = window

	local function register(card)

		if not card:IsA("Frame") then
			return
		end

		if not card.Name:match("^Card_") then
			return
		end

		task.defer(function()

			if card.Parent then

				setupCard(card)

			end

		end)

	end

	for _, card in ipairs(products:GetChildren()) do

		register(card)

	end

	products.ChildAdded:Connect(register)

	screen.Destroying:Connect(function()

		if currentScreen == screen then

			currentScreen = nil

			currentWindow = nil

		end

	end)

end

playerGui.ChildAdded:Connect(function(child)

	if child.Name == "PremiumShopInterface" then

		task.spawn(setupShop, child)

	end

end)

local existing = playerGui:FindFirstChild(
	"PremiumShopInterface"
)

if existing then

	task.spawn(setupShop, existing)

end

--==================================================
-- АНИМАЦИЯ РАМОК
--==================================================

task.spawn(function()

	while true do

		task.wait(0.05)

		if not currentScreen
			or not currentScreen.Enabled
			or not currentWindow
			or not currentWindow.Visible then

			continue

		end

		local now = os.clock()

		for _, record in pairs(records) do

			if record.Gradient
				and record.Gradient.Parent then

				if record.Key == "VIP" then

					record.Gradient.Rotation =
						(now * 38) % 360

				elseif record.Key == "RainbowTrail" then

					record.Gradient.Rotation =
						(now * 62) % 360

				end

			end

		end

	end

end)

print("✅ PremiumShopEffects запущен")