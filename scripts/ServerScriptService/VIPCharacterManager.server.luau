--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- VIP CHARACTER MANAGER V1
--==================================================

local Players = game:GetService("Players")

local connections = {}
local characterSettings = {}

local GOLD = Color3.fromRGB(255, 188, 36)

local LIGHT_GOLD = Color3.fromRGB(255, 220, 85)

local DARK_GOLD = Color3.fromRGB(183, 112, 24)

local GEMS = {

	Color3.fromRGB(255, 54, 84),

	Color3.fromRGB(55, 200, 255),

	Color3.fromRGB(176, 72, 255),

	Color3.fromRGB(51, 245, 151),

}

--==================================================
-- СОЗДАНИЕ ДЕТАЛИ КОРОНЫ
--==================================================

local function crownPart(
	model,
	head,
	name,
	size,
	offset,
	color,
	material,
	shape
)

	local part = Instance.new("Part")

	part.Name = name

	part.Size = size

	part.Color = color

	part.Material = material or Enum.Material.Metal

	part.Shape = shape or Enum.PartType.Block

	part.Anchored = false

	part.CanCollide = false

	part.CanTouch = false

	part.CanQuery = false

	part.Massless = true

	part.CastShadow = false

	part.TopSurface = Enum.SurfaceType.Smooth

	part.BottomSurface = Enum.SurfaceType.Smooth

	part.CFrame = head.CFrame * offset

	part.Parent = model

	local weld = Instance.new("WeldConstraint")

	weld.Name = "CrownWeld"

	weld.Part0 = head

	weld.Part1 = part

	weld.Parent = part

	return part

end

--==================================================
-- ОБЪЁМНАЯ КОРОНА
--==================================================

local function createCrown(character, head)

	if character:FindFirstChild("VIPCrown") then
		return
	end

	local crown = Instance.new("Model")

	crown.Name = "VIPCrown"

	crown.Parent = character

	local radius = math.clamp(
		head.Size.X * 0.39,
		0.64,
		1.05
	)

	local baseHeight = head.Size.Y * 0.5 + 0.25

	local segments = 12

	local segmentWidth =
		2 * radius * math.tan(math.pi / segments)

	for i = 1, segments do

		local angle = (i - 1)
			* math.pi
			* 2
			/ segments

		local direction = CFrame.Angles(
			0,
			angle,
			0
		)

		local baseCF = direction
			* CFrame.new(0, baseHeight, -radius)

		-- Золотое основание

		crownPart(

			crown,

			head,

			"GoldBand_" .. i,

			Vector3.new(
				segmentWidth + 0.025,
				0.25,
				0.115
			),

			baseCF,

			GOLD,

			Enum.Material.Metal

		)

		-- Нижняя окантовка

		crownPart(

			crown,

			head,

			"BottomTrim_" .. i,

			Vector3.new(
				segmentWidth + 0.04,
				0.055,
				0.145
			),

			baseCF * CFrame.new(0, -0.115, 0),

			DARK_GOLD,

			Enum.Material.Metal

		)

		-- Верхняя окантовка

		crownPart(

			crown,

			head,

			"TopTrim_" .. i,

			Vector3.new(
				segmentWidth + 0.04,
				0.055,
				0.145
			),

			baseCF * CFrame.new(0, 0.115, 0),

			LIGHT_GOLD,

			Enum.Material.Metal

		)

		if i % 2 == 1 then

			local height = i == 1 and 0.58 or 0.43

			local gemColor =
				GEMS[((i - 1) / 2) % #GEMS + 1]

			-- Зубец короны

			crownPart(

				crown,

				head,

				"Spike_" .. i,

				Vector3.new(
					0.21,
					height,
					0.13
				),

				baseCF
					* CFrame.new(
						0,
						0.12 + height / 2,
						0
					),

				GOLD,

				Enum.Material.Metal

			)

			-- Верхний золотой шар

			crownPart(

				crown,

				head,

				"Tip_" .. i,

				Vector3.new(
					0.18,
					0.18,
					0.18
				),

				baseCF
					* CFrame.new(
						0,
						0.12 + height,
						0
					),

				LIGHT_GOLD,

				Enum.Material.Metal,

				Enum.PartType.Ball

			)

			-- Драгоценный камень

			crownPart(

				crown,

				head,

				"Gem_" .. i,

				Vector3.new(
					0.14,
					0.14,
					0.09
				),

				baseCF
					* CFrame.new(0, 0, -0.09)
					* CFrame.Angles(
						0,
						0,
						math.rad(45)
					),

				gemColor,

				Enum.Material.Neon

			)

		end

	end

end

--==================================================
-- VIP ТИТУЛ
--==================================================

local function createTitle(player, head)

	if head:FindFirstChild("VIPNameTag") then
		return
	end

	local gui = Instance.new("BillboardGui")

	gui.Name = "VIPNameTag"

	gui.Adornee = head

	gui.Size = UDim2.fromOffset(180, 56)

	gui.StudsOffsetWorldSpace = Vector3.new(
		0,
		2.75,
		0
	)

	gui.AlwaysOnTop = false

	gui.LightInfluence = 0

	gui.MaxDistance = 55

	gui.Parent = head

	local titleBackground = Instance.new("Frame")

	titleBackground.Name = "TitleBackground"

	titleBackground.AnchorPoint =
		Vector2.new(0.5, 0)

	titleBackground.Position =
		UDim2.fromScale(0.5, 0)

	titleBackground.Size =
		UDim2.fromOffset(115, 24)

	titleBackground.BackgroundColor3 =
		Color3.fromRGB(255, 189, 37)

	titleBackground.BorderSizePixel = 0

	titleBackground.Parent = gui

	local corner = Instance.new("UICorner")

	corner.CornerRadius = UDim.new(0, 8)

	corner.Parent = titleBackground

	local stroke = Instance.new("UIStroke")

	stroke.Color = Color3.fromRGB(255, 235, 148)

	stroke.Thickness = 1.7

	stroke.Parent = titleBackground

	local gradient = Instance.new("UIGradient")

	gradient.Color = ColorSequence.new(

		Color3.fromRGB(255, 239, 164),

		Color3.fromRGB(255, 157, 31)

	)

	gradient.Rotation = 90

	gradient.Parent = titleBackground

	local title = Instance.new("TextLabel")

	title.Name = "Title"

	title.Size = UDim2.fromScale(1, 1)

	title.BackgroundTransparency = 1

	title.Text = "VIP THIEF"

	title.Font = Enum.Font.GothamBlack

	title.TextSize = 15

	title.TextColor3 = Color3.fromRGB(95, 50, 10)

	title.Parent = titleBackground

	local name = Instance.new("TextLabel")

	name.Name = "VIPPlayerName"

	name.Size = UDim2.fromOffset(180, 27)

	name.Position = UDim2.fromOffset(0, 27)

	name.BackgroundTransparency = 1

	name.Text = player.DisplayName

	name.TextColor3 = Color3.fromRGB(
		255,
		220,
		88
	)

	name.TextStrokeColor3 =
		Color3.fromRGB(41, 23, 5)

	name.TextStrokeTransparency = 0.1

	name.Font = Enum.Font.GothamBlack

	name.TextScaled = true

	name.Parent = gui

	local constraint =
		Instance.new("UITextSizeConstraint")

	constraint.MinTextSize = 10

	constraint.MaxTextSize = 19

	constraint.Parent = name

end

--==================================================
-- ОБНОВЛЕНИЕ VIP
--==================================================

local function refreshVIP(player)

	local character = player.Character

	if not character then
		return
	end

	local head = character:FindFirstChild("Head")

	local humanoid =
		character:FindFirstChildOfClass("Humanoid")

	if not head or not humanoid then
		return
	end

	local vip =
		player:GetAttribute("Premium_VIP") == true

	local hidden =
		player:GetAttribute("IsHidden") == true

	local alive = humanoid.Health > 0

	local carrying =
		(player:GetAttribute("CarryCount") or 0) > 0

	local crown = character:FindFirstChild(
		"VIPCrown"
	)

	local tag = head:FindFirstChild(
		"VIPNameTag"
	)

	if not vip or hidden or not alive then

		if crown then
			crown:Destroy()
		end

		if tag then
			tag:Destroy()
		end

		local saved = characterSettings[player]

		if saved
			and saved.Character == character
			and not hidden then

			humanoid.DisplayDistanceType =
				saved.DisplayDistanceType

		end

		return

	end

	local saved = characterSettings[player]

	if not saved or saved.Character ~= character then

		characterSettings[player] = {

			Character = character,

			DisplayDistanceType =
				humanoid.DisplayDistanceType,

		}

	end

	humanoid.DisplayDistanceType =
		Enum.HumanoidDisplayDistanceType.None

	createCrown(character, head)

	createTitle(player, head)

	tag = head:FindFirstChild("VIPNameTag")

	if tag then

		-- Не перекрываем украденные предметы.

		tag.Enabled = not carrying

	end

end

--==================================================
-- ПОДКЛЮЧЕНИЕ ИГРОКОВ
--==================================================

local function setupPlayer(player)

	if connections[player] then
		return
	end

	local list = {}

	connections[player] = list

	local function connect(signal, callback)

		table.insert(
			list,
			signal:Connect(callback)
		)

	end

	local function characterAdded(character)

		local head = character:WaitForChild(
			"Head",
			10
		)

		local humanoid = character:WaitForChild(
			"Humanoid",
			10
		)

		if not head or not humanoid then
			return
		end

		if player.Character ~= character then
			return
		end

		if not connections[player] then
			return
		end

		characterSettings[player] = {

			Character = character,

			DisplayDistanceType =
				humanoid.DisplayDistanceType,

		}

		humanoid.Died:Once(function()

			if player.Character == character then

				refreshVIP(player)

			end

		end)

		refreshVIP(player)

	end

	connect(
		player.CharacterAdded,
		characterAdded
	)

	for _, attribute in ipairs({

		"Premium_VIP",

		"IsHidden",

		"CarryCount",

		}) do

		connect(

			player:GetAttributeChangedSignal(
				attribute
			),

			function()

				task.defer(refreshVIP, player)

			end

		)

	end

	if player.Character then

		task.spawn(
			characterAdded,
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

	characterSettings[player] = nil

end)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

print("[VIPCharacterManager] VIP-система запущена")