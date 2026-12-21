--==================================================
-- CRAZY NEIGHBOR
-- PREMIUM COSMETICS V1
--==================================================

local Players = game:GetService("Players")

local connections = {}

--==================================================
-- РАДУЖНЫЕ ЦВЕТА
--==================================================

local RAINBOW = ColorSequence.new({

	ColorSequenceKeypoint.new(
		0,
		Color3.fromRGB(255, 54, 78)
	),

	ColorSequenceKeypoint.new(
		0.16,
		Color3.fromRGB(255, 147, 42)
	),

	ColorSequenceKeypoint.new(
		0.32,
		Color3.fromRGB(255, 238, 52)
	),

	ColorSequenceKeypoint.new(
		0.48,
		Color3.fromRGB(57, 255, 126)
	),

	ColorSequenceKeypoint.new(
		0.64,
		Color3.fromRGB(45, 213, 255)
	),

	ColorSequenceKeypoint.new(
		0.8,
		Color3.fromRGB(119, 86, 255)
	),

	ColorSequenceKeypoint.new(
		1,
		Color3.fromRGB(255, 64, 222)
	),

})

--==================================================
-- СОЗДАНИЕ ATTACHMENT
--==================================================

local function attachment(root, name, position)

	local object = root:FindFirstChild(name)

	if not object then

		object = Instance.new("Attachment")

		object.Name = name

		object.Parent = root

	end

	object.Position = position

	return object

end

--==================================================
-- СОЗДАНИЕ СЛЕДА
--==================================================

local function createTrail(
	root,
	name,
	a0,
	a1,
	lifetime,
	transparency
)

	local trail = root:FindFirstChild(name)

	if trail then

		return trail

	end

	trail = Instance.new("Trail")

	trail.Name = name

	trail.Attachment0 = a0

	trail.Attachment1 = a1

	trail.Color = RAINBOW

	trail.Lifetime = lifetime

	trail.MinLength = 0.12

	trail.FaceCamera = true

	trail.LightEmission = 0.85

	trail.LightInfluence = 0

	trail.Transparency = NumberSequence.new({

		NumberSequenceKeypoint.new(

			0,

			transparency

		),

		NumberSequenceKeypoint.new(

			0.65,

			math.min(1, transparency + 0.25)

		),

		NumberSequenceKeypoint.new(

			1,

			1

		),

	})

	trail.WidthScale = NumberSequence.new({

		NumberSequenceKeypoint.new(0, 1),

		NumberSequenceKeypoint.new(0.65, 0.7),

		NumberSequenceKeypoint.new(1, 0),

	})

	trail.Enabled = false

	trail.Parent = root

	return trail

end

--==================================================
-- ОБНОВЛЕНИЕ ЭФФЕКТА
--==================================================

local function updateTrail(player)

	local character = player.Character

	if not character then

		return

	end

	local root = character:FindFirstChild(
		"HumanoidRootPart"
	)

	local humanoid = character:FindFirstChildOfClass(
		"Humanoid"
	)

	if not root or not humanoid then

		return

	end

	local owned = player:GetAttribute(
		"Premium_RainbowTrail"
	) == true

	local enabled = owned
		and player:GetAttribute(
			"RainbowTrailEnabled"
		) == true

		and player:GetAttribute("IsHidden") ~= true

		and player:GetAttribute("IsCaught") ~= true

		and humanoid.Health > 0

	local main = root:FindFirstChild(
		"PremiumRainbowMain"
	)

	local detail = root:FindFirstChild(
		"PremiumRainbowDetail"
	)

	if owned and (not main or not detail) then

		local a0 = attachment(

			root,

			"PremiumRainbowA0",

			Vector3.new(0, 0.75, 0.65)

		)

		local a1 = attachment(

			root,

			"PremiumRainbowA1",

			Vector3.new(0, -1.15, 0.65)

		)

		local a2 = attachment(

			root,

			"PremiumRainbowA2",

			Vector3.new(0, 0.14, 0.7)

		)

		local a3 = attachment(

			root,

			"PremiumRainbowA3",

			Vector3.new(0, -0.38, 0.7)

		)

		main = createTrail(

			root,

			"PremiumRainbowMain",

			a0,

			a1,

			0.78,

			0.25

		)

		detail = createTrail(

			root,

			"PremiumRainbowDetail",

			a2,

			a3,

			1,

			0.08

		)

	end

	if main then

		main.Enabled = enabled

		if not enabled then

			main:Clear()

		end

	end

	if detail then

		detail.Enabled = enabled

		if not enabled then

			detail:Clear()

		end

	end

end

--==================================================
-- ПЕРСОНАЖ
--==================================================

local function setupCharacter(player, character)

	local root = character:WaitForChild(

		"HumanoidRootPart",

		10

	)

	local humanoid = character:WaitForChild(

		"Humanoid",

		10

	)

	if not root or not humanoid then

		return

	end

	if player.Character ~= character then

		return

	end

	if not connections[player] then

		return

	end

	humanoid.Died:Once(function()

		if player.Character == character then

			updateTrail(player)

		end

	end)

	updateTrail(player)

end

--==================================================
-- ПОДКЛЮЧЕНИЕ ИГРОКА
--==================================================

local function setupPlayer(player)

	if connections[player] then

		return

	end

	local list = {}

	connections[player] = list

	table.insert(

		list,

		player.CharacterAdded:Connect(

			function(character)

				setupCharacter(player, character)

			end

		)

	)

	local attributes = {

		"Premium_RainbowTrail",

		"RainbowTrailEnabled",

		"IsHidden",

		"IsCaught",

	}

	for _, attribute in ipairs(attributes) do

		table.insert(

			list,

			player:GetAttributeChangedSignal(
				attribute
			):Connect(function()

				task.defer(updateTrail, player)

			end)

		)

	end

	if player.Character then

		task.spawn(

			setupCharacter,

			player,

			player.Character

		)

	end

end

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)

	local list = connections[player]

	if list then

		for _, connection in ipairs(list) do

			connection:Disconnect()

		end

	end

	connections[player] = nil

end)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

print("[PremiumCosmetics] Косметические эффекты готовы")