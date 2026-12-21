--==================================================
-- CRAZY NEIGHBOR
-- VISUAL EFFECTS V1
-- Локальные визуальные эффекты
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local Remotes = RS:WaitForChild("Remotes")

local SellNotification = Remotes:WaitForChild(
	"SellNotification"
)

local LootConfig = require(
	RS:WaitForChild("Modules"):WaitForChild("LootConfig")
)

local ActiveLoot = workspace:WaitForChild("ActiveLoot")

local random = Random.new()

local old = workspace:FindFirstChild(
	"LocalCrazyEffects"
)

if old then
	old:Destroy()
end

local effects = Instance.new("Folder")

effects.Name = "LocalCrazyEffects"

effects.Parent = workspace

local GOLD = Color3.fromRGB(255, 214, 46)

local GREEN = Color3.fromRGB(75, 255, 137)

local BLUE = Color3.fromRGB(65, 200, 255)

local PURPLE = Color3.fromRGB(212, 89, 255)

local MAX_EFFECTS = 100

local activeCount = 0

--==================================================
-- БАЗОВАЯ ДЕТАЛЬ ЭФФЕКТА
--==================================================

local function effectPart(position, color, size)

	if activeCount >= MAX_EFFECTS then
		return nil
	end

	local part = Instance.new("Part")

	part.Name = "Effect"

	part.Anchored = true

	part.CanCollide = false

	part.CanTouch = false

	part.CanQuery = false

	part.CastShadow = false

	part.Material = Enum.Material.Neon

	part.Color = color

	part.Size = size

	part.Position = position

	part.Parent = effects

	activeCount += 1

	part.Destroying:Connect(function()

		activeCount = math.max(0, activeCount - 1)

	end)

	return part

end

local function getRoot()

	local character = player.Character

	return character
		and character:FindFirstChild("HumanoidRootPart")

end

local function isNear(position, radius)

	local camera = workspace.CurrentCamera

	if not camera then
		return false
	end

	return (
		camera.CFrame.Position - position
	).Magnitude <= radius

end

--==================================================
-- РАСШИРЯЮЩАЯСЯ ВСПЫШКА
--==================================================

local function pulse(position, color, size)

	local part = effectPart(

		position,

		color,

		Vector3.new(0.3, 0.3, 0.3)

	)

	if not part then
		return
	end

	part.Shape = Enum.PartType.Ball

	part.Transparency = 0.48

	TweenService:Create(

		part,

		TweenInfo.new(

			0.55,

			Enum.EasingStyle.Quad,

			Enum.EasingDirection.Out

		),

		{

			Size = Vector3.new(size, size, size),

			Transparency = 1,

		}

	):Play()

	Debris:AddItem(part, 0.6)

end

--==================================================
-- ИСКРЫ
--==================================================

local function sparkBurst(position, color, count, force)

	if not isNear(position, 100) then
		return
	end

	for _ = 1, count do

		local size = random:NextNumber(0.08, 0.22)

		local part = effectPart(

			position,

			color,

			Vector3.new(size, size, size * 2.2)

		)

		if not part then
			break
		end

		local direction = Vector3.new(

			random:NextNumber(-1, 1),

			random:NextNumber(0.2, 1.5),

			random:NextNumber(-1, 1)

		).Unit

		local target = position
			+ direction * random:NextNumber(
				force * 0.4,
				force
			)

		local duration = random:NextNumber(0.35, 0.75)

		part.CFrame = CFrame.lookAt(
			position,
			position + direction
		)

		TweenService:Create(

			part,

			TweenInfo.new(

				duration,

				Enum.EasingStyle.Quad,

				Enum.EasingDirection.Out

			),

			{

				Position = target,

				Transparency = 1,

				Size = Vector3.new(0.03, 0.03, 0.03),

			}

		):Play()

		Debris:AddItem(part, duration + 0.1)

	end

end

--==================================================
-- МОНЕТЫ ПРИ ПРОДАЖЕ
--==================================================

local function coinExplosion(position, amount)

	local count = math.clamp(

		10 + math.floor(amount / 80),

		10,

		28

	)

	for _ = 1, count do

		local coin = effectPart(

			position,

			GOLD,

			Vector3.new(0.13, 0.63, 0.63)

		)

		if not coin then
			break
		end

		coin.Shape = Enum.PartType.Cylinder

		coin.Material = Enum.Material.Metal

		coin.Reflectance = 0.12

		local angle = random:NextNumber(0, math.pi * 2)

		local radius = random:NextNumber(1.5, 5.5)

		local high = position + Vector3.new(

			math.cos(angle) * radius,

			random:NextNumber(3.5, 7),

			math.sin(angle) * radius

		)

		local finish = high - Vector3.new(
			0,
			random:NextNumber(4, 7),
			0
		)

		coin.CFrame = CFrame.new(position)
			* CFrame.Angles(
				angle,
				angle * 0.5,
				0
			)

		local rotation = CFrame.Angles(

			random:NextNumber(0, 6),

			random:NextNumber(0, 6),

			random:NextNumber(0, 6)

		)

		local upTween = TweenService:Create(

			coin,

			TweenInfo.new(

				random:NextNumber(0.28, 0.5),

				Enum.EasingStyle.Quad,

				Enum.EasingDirection.Out

			),

			{

				CFrame = CFrame.new(high) * rotation,

			}

		)

		upTween.Completed:Connect(function()

			if not coin.Parent then
				return
			end

			TweenService:Create(

				coin,

				TweenInfo.new(

					0.48,

					Enum.EasingStyle.Quad,

					Enum.EasingDirection.In

				),

				{

					CFrame = CFrame.new(finish)
						* CFrame.Angles(2, 1, 3),

					Transparency = 1,

				}

			):Play()

		end)

		upTween:Play()

		Debris:AddItem(coin, 1.2)

	end

end

SellNotification.OnClientEvent:Connect(function(total)

	local root = getRoot()

	if not root or typeof(total) ~= "number" then
		return
	end

	local position = root.Position

	coinExplosion(position, total)

	pulse(position, GREEN, 8)

	sparkBurst(position, GOLD, 14, 5)

end)

--==================================================
-- РЕДКАЯ ДОБЫЧА
--==================================================

local rareLoot = {}

local raritySettings = {

	Rare = {

		Color = BLUE,

		Range = 4,

		Brightness = 0.3,

		Interval = 1.7,

	},

	Epic = {

		Color = PURPLE,

		Range = 6,

		Brightness = 0.6,

		Interval = 0.95,

	},

	Legendary = {

		Color = GOLD,

		Range = 8,

		Brightness = 1.1,

		Interval = 0.55,

	},

}

local function removeLootEffect(model)

	local record = rareLoot[model]

	if not record then
		return
	end

	if record.Light and record.Light.Parent then

		record.Light:Destroy()

	end

	rareLoot[model] = nil

end

local function setupLoot(model, newlyAdded)

	if not model:IsA("Model") then
		return
	end

	if rareLoot[model] then
		return
	end

	local item = LootConfig.Items[model.Name]

	if not item then
		return
	end

	local root = model.PrimaryPart
		or model:FindFirstChild("Root")

	if not root then
		return
	end

	if model.Parent ~= ActiveLoot then
		return
	end

	local rarity = LootConfig.Rarities[item.Rarity]

	if newlyAdded and isNear(root.Position, 65) then

		local color = rarity and rarity.Color or GREEN

		sparkBurst(

			root.Position + Vector3.new(0, 1, 0),

			color,

			6,

			2.2

		)

	end

	local settings = raritySettings[item.Rarity]

	if not settings then
		return
	end

	local light = Instance.new("PointLight")

	light.Name = "LocalRarityGlow"

	light.Color = settings.Color

	light.Range = settings.Range

	light.Brightness = settings.Brightness

	light.Shadows = false

	light.Enabled = false

	light.Parent = root

	rareLoot[model] = {

		Root = root,

		Light = light,

		Settings = settings,

		NextSpark = os.clock()
			+ random:NextNumber(0, 2),

		Height = model:GetAttribute(
			"ModelHeight"
		) or 2,

	}

end

for _, model in ipairs(ActiveLoot:GetChildren()) do

	setupLoot(model, false)

end

ActiveLoot.ChildAdded:Connect(function(model)

	task.delay(0.12, function()

		if model.Parent == ActiveLoot then

			setupLoot(model, true)

		end

	end)

end)

ActiveLoot.ChildRemoved:Connect(removeLootEffect)

task.spawn(function()

	while effects.Parent do

		task.wait(0.25)

		local now = os.clock()

		for model, record in pairs(rareLoot) do

			if model.Parent ~= ActiveLoot
				or not record.Root.Parent then

				removeLootEffect(model)

				continue

			end

			local position = record.Root.Position

			local nearby = isNear(position, 65)

			record.Light.Enabled = nearby

			if not nearby then
				continue
			end

			if now >= record.NextSpark then

				record.NextSpark = now
					+ record.Settings.Interval

				local start = position + Vector3.new(

					random:NextNumber(-0.85, 0.85),

					random:NextNumber(
						0.2,
						math.max(0.3, record.Height)
					),

					random:NextNumber(-0.85, 0.85)

				)

				local sparkle = effectPart(

					start,

					record.Settings.Color,

					Vector3.new(0.12, 0.12, 0.12)

				)

				if sparkle then

					sparkle.Shape = Enum.PartType.Ball

					TweenService:Create(

						sparkle,

						TweenInfo.new(0.85),

						{

							Position = start
								+ Vector3.new(0, 1.4, 0),

							Transparency = 1,

						}

					):Play()

					Debris:AddItem(sparkle, 0.95)

				end

			end

		end

	end

end)

--==================================================
-- ВСПЫШКА ПРИ ОТКРЫТИИ ДВЕРЕЙ
--==================================================

task.spawn(function()

	local map = workspace:WaitForChild("Map")

	local house = map:WaitForChild("NeighborHouse")

	local doors = house:WaitForChild("Doors")

	local function setupDoor(door)

		if not door:IsA("BasePart") then
			return
		end

		if not door:GetAttribute("RequiredLockpickLevel") then
			return
		end

		door:GetAttributeChangedSignal(
			"IsOpen"
		):Connect(function()

			if door:GetAttribute("IsOpen") ~= true then
				return
			end

			local attachment = door:FindFirstChild(
				"LockInteraction"
			)

			local position = attachment
				and attachment.WorldPosition
				or door.Position

			if isNear(position, 65) then

				sparkBurst(position, GOLD, 14, 3.5)

				pulse(position, GOLD, 3.8)

			end

		end)

	end

	for _, door in ipairs(doors:GetChildren()) do

		setupDoor(door)

	end

	doors.ChildAdded:Connect(setupDoor)

end)

--==================================================
-- УЛУЧШЕНИЯ
--==================================================

local upgradeColors = {

	Speed = BLUE,

	Strength = Color3.fromRGB(255, 143, 55),

	Capacity = PURPLE,

	Lockpick = GOLD,

}

for id, color in pairs(upgradeColors) do

	local attribute = "HUD_" .. id

	local previous = player:GetAttribute(attribute)

	player:GetAttributeChangedSignal(
		attribute
	):Connect(function()

		local level = player:GetAttribute(attribute)

		if typeof(level) == "number"
			and typeof(previous) == "number"
			and level > previous then

			local root = getRoot()

			if root then

				sparkBurst(root.Position, color, 18, 5)

				pulse(root.Position, color, 6)

			end

		end

		previous = level

	end)

end

--==================================================
-- ЗВЁЗДОЧКИ НАД ОГЛУШЁННЫМ БОРИСОМ
--==================================================

local stars = {}

local starNPC = nil

local function clearStars()

	for _, star in ipairs(stars) do

		if star.Parent then

			star:Destroy()

		end

	end

	table.clear(stars)

	starNPC = nil

end

local function createStars(npc)

	clearStars()

	starNPC = npc

	for index = 1, 4 do

		local anchor = effectPart(

			npc.Head.Position,

			GOLD,

			Vector3.new(0.1, 0.1, 0.1)

		)

		if not anchor then
			break
		end

		anchor.Transparency = 1

		local gui = Instance.new("BillboardGui")

		gui.Size = UDim2.fromOffset(30, 30)

		gui.AlwaysOnTop = false

		gui.MaxDistance = 65

		gui.Parent = anchor

		local label = Instance.new("TextLabel")

		label.Size = UDim2.fromScale(1, 1)

		label.BackgroundTransparency = 1

		label.Text = "★"

		label.TextScaled = true

		label.Font = Enum.Font.GothamBlack

		label.TextColor3 = GOLD

		label.TextStrokeTransparency = 0.2

		label.Parent = gui

		table.insert(stars, anchor)

	end

end

local accumulated = 0

RunService.Heartbeat:Connect(function(dt)

	accumulated += dt

	if accumulated < 1 / 30 then
		return
	end

	accumulated = 0

	local npc = workspace:FindFirstChild("Neighbor")

	local head = npc and npc:FindFirstChild("Head")

	if not npc
		or not head
		or not npc:GetAttribute("IsStunned")
		or not isNear(head.Position, 75) then

		if #stars > 0 then

			clearStars()

		end

		return

	end

	if starNPC ~= npc or #stars == 0 then

		createStars(npc)

	end

	local now = os.clock()

	for index, star in ipairs(stars) do

		local angle = now * 4
			+ index * math.pi * 0.5

		star.Position = head.Position + Vector3.new(

			math.cos(angle) * 1.55,

			1.1 + math.sin(now * 5 + index) * 0.22,

			math.sin(angle) * 1.55

		)

	end

end)

print("[VisualEffects] Визуальные эффекты готовы")