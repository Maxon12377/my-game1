--==================================================
-- PREMIUM PURCHASE EFFECTS V1
--==================================================

local Players = game:GetService("Players")

local RS = game:GetService("ReplicatedStorage")

local TweenService = game:GetService("TweenService")

local Debris = game:GetService("Debris")

local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local remote = RS:WaitForChild("Remotes")
	:WaitForChild("ProductGranted")

local queue = {}

local playing = false

local random = Random.new()

local function new(className, parent, properties)

	local object = Instance.new(className)

	for key, value in pairs(properties or {}) do

		object[key] = value

	end

	object.Parent = parent

	return object

end

local function tween(object, duration, properties, style)

	local animation = TweenService:Create(

		object,

		TweenInfo.new(

			duration,

			style or Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	)

	animation:Play()

	return animation

end

local function corner(parent, radius)

	new("UICorner", parent, {

		CornerRadius = UDim.new(0, radius),

	})

end

local function label(parent, content, y, height, size, color)

	return new("TextLabel", parent, {

		Position = UDim2.fromOffset(12, y),

		Size = UDim2.new(1, -24, 0, height),

		BackgroundTransparency = 1,

		Text = content,

		TextColor3 = color,

		TextSize = size,

		TextWrapped = true,

		Font = Enum.Font.GothamBlack,

	})

end

local function formatMoney(amount)

	local result = tostring(math.floor(amount))

	while true do

		local updated, count = result:gsub(

			"^(%d+)(%d%d%d)",

			"%1,%2"

		)

		result = updated

		if count == 0 then
			break
		end

	end

	return "$" .. result

end

local screen = new("ScreenGui", playerGui, {

	Name = "PremiumPurchaseEffects",

	DisplayOrder = 120,

	ResetOnSpawn = false,

	IgnoreGuiInset = true,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

local colors = {

	Color3.fromRGB(255, 208, 49),

	Color3.fromRGB(255, 241, 143),

	Color3.fromRGB(105, 244, 164),

	Color3.fromRGB(87, 198, 255),

	Color3.fromRGB(213, 119, 255),

}

--==================================================
-- ЗВУК
--==================================================

local function playSound(speed)

	if player:GetAttribute("EffectsEnabled") == false then
		return
	end

	local sound = Instance.new("Sound")

	sound.SoundId =
		"rbxasset://sounds/electronicpingshort.wav"

	sound.Volume = math.clamp(

		player:GetAttribute("EffectsVolume") or 0.65,

		0,

		1

	) * 0.6

	sound.PlaybackSpeed = speed

	sound.Parent = SoundService

	sound:Play()

	Debris:AddItem(sound, 3)

end

--==================================================
-- КОНФЕТТИ
--==================================================

local function confetti()

	for i = 1, 42 do

		local x = random:NextNumber(0.25, 0.75)

		local item = new("Frame", screen, {

			AnchorPoint = Vector2.new(0.5, 0.5),

			Position = UDim2.fromScale(x, 0.32),

			Size = UDim2.fromOffset(

				random:NextInteger(5, 11),

				random:NextInteger(8, 16)

			),

			BackgroundColor3 =
				colors[random:NextInteger(1, #colors)],

			BorderSizePixel = 0,

			Rotation = random:NextInteger(0, 180),

			ZIndex = 10,

		})

		corner(item, 2)

		local duration = random:NextNumber(1.4, 2.5)

		tween(

			item,

			duration,

			{

				Position = UDim2.fromScale(

					math.clamp(

						x + random:NextNumber(-0.32, 0.32),

						0.02,

						0.98

					),

					random:NextNumber(0.85, 1.15)

				),

				Rotation = random:NextInteger(390, 900),

				BackgroundTransparency = 1,

			},

			Enum.EasingStyle.Quad

		)

		Debris:AddItem(item, duration + 0.2)

	end

end

--==================================================
-- УВЕДОМЛЕНИЕ
--==================================================

local function showPurchase(purchase)

	local group = new("CanvasGroup", screen, {

		AnchorPoint = Vector2.new(0.5, 0.5),

		Position = UDim2.fromScale(0.5, 0.47),

		Size = UDim2.fromOffset(450, 252),

		BackgroundColor3 = Color3.fromRGB(
			21,
			27,
			46
		),

		BorderSizePixel = 0,

		GroupTransparency = 0,

		ZIndex = 5,

	})

	corner(group, 25)

	local border = new("UIStroke", group, {

		Thickness = 3,

		Color = Color3.fromRGB(255, 213, 67),

	})

	local scale = new("UIScale", group, {

		Scale = 0.15,

	})

	local size = screen.AbsoluteSize

	local target = math.clamp(

		math.min(

			(size.X - 26) / 450,

			(size.Y - 26) / 252,

			1

		),

		0.25,

		1

	)

	local header = new("Frame", group, {

		Position = UDim2.fromOffset(10, 10),

		Size = UDim2.fromOffset(430, 58),

		BackgroundColor3 = Color3.new(1, 1, 1),

		BorderSizePixel = 0,

	})

	corner(header, 17)

	new("UIGradient", header, {

		Color = ColorSequence.new(

			Color3.fromRGB(167, 80, 246),

			Color3.fromRGB(79, 48, 164)

		),

		Rotation = 12,

	})

	label(

		header,

		"ПОКУПКА ПОЛУЧЕНА!",

		0,

		58,

		23,

		Color3.fromRGB(255, 226, 103)

	)

	label(

		group,

		purchase.Name,

		78,

		37,

		23,

		Color3.fromRGB(255, 255, 255)

	)

	local reward = label(

		group,

		"",

		112,

		76,

		36,

		Color3.fromRGB(75, 245, 145)

	)

	local footer = label(

		group,

		"СПАСИБО ЗА ПОКУПКУ!",

		200,

		30,

		15,

		Color3.fromRGB(184, 196, 229)

	)

	tween(

		scale,

		0.45,

		{Scale = target},

		Enum.EasingStyle.Back

	)

	confetti()

	playSound(1.15)

	task.delay(0.14, function()

		playSound(1.4)

	end)

	task.delay(0.3, function()

		playSound(1.65)

	end)

	if purchase.Money > 0 then

		local value = new("NumberValue", group, {

			Value = 0,

		})

		value.Changed:Connect(function(amount)

			reward.Text =
				"+" .. formatMoney(amount + 0.5)

		end)

		tween(

			value,

			1.1,

			{Value = purchase.Money}

		)

	else

		reward.Text =
			"5 БАНАНОВ  •  2 ЧАСОВ\n1 ЭНЕРГЕТИК"

		reward.TextSize = 22

		reward.TextColor3 = Color3.fromRGB(
			255,
			211,
			80
		)

	end

	task.wait(3.25)

	tween(

		group,

		0.35,

		{

			GroupTransparency = 1,

			Position = UDim2.fromScale(0.5, 0.39),

		}

	)

	tween(

		scale,

		0.35,

		{Scale = target * 0.85}

	)

	task.wait(0.4)

	group:Destroy()

end

--==================================================
-- ОЧЕРЕДЬ УВЕДОМЛЕНИЙ
--==================================================

local function processQueue()

	if playing then
		return
	end

	playing = true

	while #queue > 0 do

		local purchase = table.remove(queue, 1)

		local success, err = pcall(

			showPurchase,

			purchase

		)

		if not success then

			warn("[PurchaseEffects]", err)

		end

	end

	playing = false

end

remote.OnClientEvent:Connect(

	function(productId, name, money)

		table.insert(queue, {

			Id = productId,

			Name = name,

			Money = money,

		})

		task.spawn(processQueue)

	end

)

print("✅ Эффекты донатных покупок готовы")