local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local PhysicsService = game:GetService("PhysicsService")
local StarterPlayer = game:GetService("StarterPlayer")

-- Пока стандартное тело не готово (пункт 6), никого не выпускаем,
-- иначе первые игроки успеют появиться со своим аватаром
Players.CharacterAutoLoads = false

-- 1. Настройка времени возрождения (быстрый бесконечный дезматч)
Players.RespawnTime = 2

-- 2. Отключаем столкновение игроков друг с другом (чтобы не застревать на мостике)
local PLAYER_GROUP = "PlayersNoCollide"
PhysicsService:RegisterCollisionGroup(PLAYER_GROUP)
PhysicsService:CollisionGroupSetCollidable(PLAYER_GROUP, PLAYER_GROUP, false)

-- 3. Создаём две команды (Red и Blue), если их ещё нет
local function setupTeams()
	local redTeam = Teams:FindFirstChild("Red")
	if not redTeam then
		redTeam = Instance.new("Team")
		redTeam.Name = "Red"
		redTeam.TeamColor = BrickColor.new("Bright red")
		redTeam.AutoAssignable = false
		redTeam.Parent = Teams
	end

	local blueTeam = Teams:FindFirstChild("Blue")
	if not blueTeam then
		blueTeam = Instance.new("Team")
		blueTeam.Name = "Blue"
		blueTeam.TeamColor = BrickColor.new("Bright blue")
		blueTeam.AutoAssignable = false
		blueTeam.Parent = Teams
	end

	return redTeam, blueTeam
end

local redTeam, blueTeam = setupTeams()

-- 4. Автобаланс при входе игрока
local function assignBalancedTeam(player)
	local redCount = #redTeam:GetPlayers()
	local blueCount = #blueTeam:GetPlayers()

	if redCount <= blueCount then
		player.Team = redTeam
	else
		player.Team = blueTeam
	end
end

-- ===== Модели команд: снаряжение из деталей поверх квадратного тела =====
local SKIN_COLOR = Color3.fromRGB(234, 184, 146)

local BLACK = Color3.fromRGB(30, 31, 34)
local STEEL = Color3.fromRGB(96, 100, 108)

local RED = Color3.fromRGB(176, 36, 32)
local JACKET = Color3.fromRGB(128, 108, 72)
local JACKET_DARK = Color3.fromRGB(104, 86, 56)
local JEANS = Color3.fromRGB(78, 84, 96)
local JEANS_DARK = Color3.fromRGB(62, 67, 78)
local LEATHER = Color3.fromRGB(98, 68, 46)
local LEATHER_DARK = Color3.fromRGB(64, 46, 35)

local BLUE = Color3.fromRGB(52, 122, 220)
local NAVY = Color3.fromRGB(50, 70, 116)
local ARMOR = Color3.fromRGB(43, 51, 69)
local ARMOR_LIGHT = Color3.fromRGB(76, 88, 113)

-- body — цвета самого тела, gear — детали снаряжения:
-- { к чему крепится, размер, где стоит относительно центра этой части тела, цвет, дополнительно }
-- X — вправо, Y — вверх, минус Z — вперёд. "Arms" и "Legs" ставят деталь зеркально на обе стороны
local TEAM_MODELS = {
	Red = { -- Террорист: маска, красная повязка, разгрузка с магазинами, рюкзак
		body = { Head = SKIN_COLOR, Torso = JACKET, Arm = SKIN_COLOR, Leg = JEANS },
		gear = {
			-- Маска с прорезью для глаз
			{ "Head", Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, 0, 0), BLACK },
			{ "Head", Vector3.new(1.02, 0.3, 0.04), Vector3.new(0, 0.1, -0.65), SKIN_COLOR },
			{ "Head", Vector3.new(0.17, 0.2, 0.04), Vector3.new(0.25, 0.08, -0.67), BLACK },
			{ "Head", Vector3.new(0.17, 0.2, 0.04), Vector3.new(-0.25, 0.08, -0.67), BLACK },
			-- Повязка с узлом на затылке
			{ "Head", Vector3.new(1.4, 0.28, 1.4), Vector3.new(0, 0.42, 0), RED },
			{ "Head", Vector3.new(0.3, 0.24, 0.16), Vector3.new(0, 0.42, 0.76), RED },
			{ "Head", Vector3.new(0.2, 0.75, 0.07), Vector3.new(0.16, 0.05, 0.84), RED, { rotation = Vector3.new(-14, 0, 14) } },
			{ "Head", Vector3.new(0.2, 0.6, 0.07), Vector3.new(-0.16, 0.12, 0.84), RED, { rotation = Vector3.new(-18, 0, -16) } },

			-- Разгрузка с тремя магазинами
			{ "Torso", Vector3.new(2.08, 1.1, 1.12), Vector3.new(0, -0.25, 0), LEATHER },
			{ "Torso", Vector3.new(0.34, 0.76, 1.12), Vector3.new(0.62, 0.65, 0), LEATHER },
			{ "Torso", Vector3.new(0.34, 0.76, 1.12), Vector3.new(-0.62, 0.65, 0), LEATHER },
			{ "Torso", Vector3.new(0.46, 0.62, 0.26), Vector3.new(0.58, -0.28, -0.66), LEATHER_DARK },
			{ "Torso", Vector3.new(0.46, 0.62, 0.26), Vector3.new(0, -0.28, -0.66), LEATHER_DARK },
			{ "Torso", Vector3.new(0.46, 0.62, 0.26), Vector3.new(-0.58, -0.28, -0.66), LEATHER_DARK },
			{ "Torso", Vector3.new(0.34, 0.24, 0.16), Vector3.new(0.58, 0.14, -0.66), STEEL },
			{ "Torso", Vector3.new(0.34, 0.24, 0.16), Vector3.new(0, 0.14, -0.66), STEEL },
			{ "Torso", Vector3.new(0.34, 0.24, 0.16), Vector3.new(-0.58, 0.14, -0.66), STEEL },
			{ "Torso", Vector3.new(2.12, 0.2, 1.16), Vector3.new(0, -0.86, 0), BLACK },
			{ "Torso", Vector3.new(0.3, 0.24, 0.06), Vector3.new(0, -0.86, -0.6), STEEL },
			-- Рюкзак и скатка
			{ "Torso", Vector3.new(1.3, 1.15, 0.45), Vector3.new(0, 0, 0.76), JACKET_DARK },
			{ "Torso", Vector3.new(0.9, 0.5, 0.18), Vector3.new(0, -0.2, 1.05), LEATHER },
			{ "Torso", Vector3.new(1.6, 0.42, 0.42), Vector3.new(0, 0.74, 0.78), LEATHER_DARK, { shape = "Cylinder" } },

			-- Закатанные рукава, перчатки, красная повязка на плече
			{ "Arms", Vector3.new(1.06, 0.9, 1.06), Vector3.new(0, 0.58, 0), JACKET },
			{ "Arms", Vector3.new(1.14, 0.2, 1.14), Vector3.new(0, 0.12, 0), JACKET_DARK },
			{ "Arms", Vector3.new(1.08, 0.5, 1.08), Vector3.new(0, -0.77, 0), LEATHER_DARK },
			{ "Arms", Vector3.new(1.12, 0.12, 1.12), Vector3.new(0, -0.5, 0), LEATHER },
			{ "Left Arm", Vector3.new(1.12, 0.28, 1.12), Vector3.new(0, 0.62, 0), RED },

			-- Карманы и ботинки
			{ "Legs", Vector3.new(0.12, 0.5, 0.62), Vector3.new(0.54, 0.25, 0), JEANS_DARK },
			{ "Legs", Vector3.new(1.06, 0.62, 1.06), Vector3.new(0, -0.66, 0), LEATHER_DARK },
			{ "Legs", Vector3.new(1.06, 0.3, 0.24), Vector3.new(0, -0.8, -0.62), LEATHER_DARK },
			{ "Legs", Vector3.new(1.1, 0.1, 1.34), Vector3.new(0, -0.95, -0.1), BLACK },
		},
	},
	Blue = { -- Спецназ: шлем с очками, бронежилет, щитки, кобура
		body = { Head = SKIN_COLOR, Torso = NAVY, Arm = NAVY, Leg = NAVY },
		gear = {
			-- Маска, шлем и очки
			{ "Head", Vector3.new(1.3, 1.3, 1.3), Vector3.new(0, 0, 0), BLACK },
			{ "Head", Vector3.new(1.52, 0.5, 1.52), Vector3.new(0, 0.5, 0), ARMOR },
			{ "Head", Vector3.new(1.3, 0.14, 1.3), Vector3.new(0, 0.8, 0), ARMOR },
			{ "Head", Vector3.new(0.3, 0.12, 1.36), Vector3.new(0, 0.84, 0), ARMOR_LIGHT },
			{ "Head", Vector3.new(1.52, 0.6, 0.5), Vector3.new(0, 0, 0.51), ARMOR },
			{ "Head", Vector3.new(0.14, 0.42, 0.46), Vector3.new(0.72, 0.02, 0), ARMOR_LIGHT },
			{ "Head", Vector3.new(0.14, 0.42, 0.46), Vector3.new(-0.72, 0.02, 0), ARMOR_LIGHT },
			{ "Head", Vector3.new(1.36, 0.42, 0.14), Vector3.new(0, 0.08, -0.68), ARMOR_LIGHT },
			{ "Head", Vector3.new(1.16, 0.26, 0.06), Vector3.new(0, 0.08, -0.74), BLUE, { reflectance = 0.15 } },
			{ "Head", Vector3.new(0.5, 0.24, 0.1), Vector3.new(0, -0.38, -0.68), ARMOR_LIGHT },

			-- Бронежилет: подсумки, рация с антенной, надпись на спине
			{ "Torso", Vector3.new(2.1, 1.54, 1.2), Vector3.new(0, 0.01, 0), ARMOR },
			{ "Torso", Vector3.new(0.5, 0.24, 1.2), Vector3.new(0.68, 0.9, 0), ARMOR },
			{ "Torso", Vector3.new(0.5, 0.24, 1.2), Vector3.new(-0.68, 0.9, 0), ARMOR },
			{ "Torso", Vector3.new(0.46, 0.56, 0.24), Vector3.new(0.58, -0.26, -0.7), ARMOR_LIGHT },
			{ "Torso", Vector3.new(0.46, 0.56, 0.24), Vector3.new(0, -0.26, -0.7), ARMOR_LIGHT },
			{ "Torso", Vector3.new(0.46, 0.56, 0.24), Vector3.new(-0.58, -0.26, -0.7), ARMOR_LIGHT },
			{ "Torso", Vector3.new(0.3, 0.46, 0.2), Vector3.new(-0.66, 0.44, -0.68), BLACK },
			{ "Torso", Vector3.new(0.07, 0.5, 0.07), Vector3.new(-0.74, 0.9, -0.68), BLACK },
			{ "Torso", Vector3.new(0.56, 0.2, 0.06), Vector3.new(0.5, 0.45, -0.62), BLUE },
			{ "Torso", Vector3.new(2.14, 0.2, 1.24), Vector3.new(0, -0.82, 0), BLACK },
			{ "Torso", Vector3.new(1.5, 0.5, 0.1), Vector3.new(0, 0.38, 0.63), BLUE, { text = "SWAT" } },
			{ "Torso", Vector3.new(1.3, 0.46, 0.22), Vector3.new(0, -0.26, 0.69), ARMOR_LIGHT },

			-- Наплечники, синяя полоса, налокотники, перчатки с накладкой
			{ "Arms", Vector3.new(1.14, 0.56, 1.14), Vector3.new(0, 0.76, 0), ARMOR },
			{ "Arms", Vector3.new(1.1, 0.16, 1.1), Vector3.new(0, 0.42, 0), BLUE },
			{ "Arms", Vector3.new(0.8, 0.4, 0.16), Vector3.new(0, 0, 0.56), ARMOR },
			{ "Arms", Vector3.new(1.08, 0.5, 1.08), Vector3.new(0, -0.77, 0), BLACK },
			{ "Arms", Vector3.new(1.12, 0.12, 1.12), Vector3.new(0, -0.5, 0), ARMOR_LIGHT },
			{ "Arms", Vector3.new(0.8, 0.26, 0.1), Vector3.new(0, -0.78, -0.56), ARMOR_LIGHT },

			-- Наколенники, ботинки, кобура на правом бедре
			{ "Legs", Vector3.new(0.84, 0.44, 0.18), Vector3.new(0, 0, -0.56), ARMOR },
			{ "Legs", Vector3.new(1.06, 0.12, 1.06), Vector3.new(0, 0, 0), ARMOR },
			{ "Legs", Vector3.new(1.06, 0.62, 1.06), Vector3.new(0, -0.66, 0), BLACK },
			{ "Legs", Vector3.new(1.06, 0.3, 0.24), Vector3.new(0, -0.8, -0.62), BLACK },
			{ "Legs", Vector3.new(1.1, 0.1, 1.34), Vector3.new(0, -0.95, -0.1), ARMOR_LIGHT },
			{ "Right Leg", Vector3.new(0.22, 0.62, 0.44), Vector3.new(0.6, 0.42, 0), BLACK },
			{ "Right Leg", Vector3.new(0.18, 0.24, 0.24), Vector3.new(0.6, 0.8, 0.08), STEEL },
		},
	},
}

-- Надпись видна только снаружи, поэтому хозяину от первого лица она не мешает
local function addLabel(part, text)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = 1

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = gui

	gui.Parent = part
end

local function attachGear(limb, folder, size, offset, color, options)
	local part = Instance.new("Part")
	part.Name = "Gear"
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Reflectance = options.reflectance or 0
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if options.shape then
		part.Shape = Enum.PartType[options.shape]
	end

	-- Только для вида: удары и столкновения считаются по самому телу
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.CFrame = limb.CFrame * offset

	-- RigidConstraint, а не Weld: сварку Roblox рвёт при смерти, и снаряжение
	-- провалилось бы сквозь пол, а так оно остаётся на теле
	local limbAttachment = limb:FindFirstChild("GearAttachment")
	if not limbAttachment then
		limbAttachment = Instance.new("Attachment")
		limbAttachment.Name = "GearAttachment"
		limbAttachment.Parent = limb
	end
	local gearAttachment = Instance.new("Attachment")
	gearAttachment.Name = "GearAttachment"
	gearAttachment.CFrame = offset:Inverse()
	gearAttachment.Parent = part

	local joint = Instance.new("RigidConstraint")
	joint.Attachment0 = limbAttachment
	joint.Attachment1 = gearAttachment
	joint.Parent = part

	if options.text then
		addLabel(part, options.text)
	end
	part.Parent = folder
end

-- Одеваем персонажа в модель его команды
local function wearTeamModel(character)
	local player = Players:GetPlayerFromCharacter(character)
	local model = player and player.Team and TEAM_MODELS[player.Team.Name]
	local bodyColors = character:FindFirstChildOfClass("BodyColors")
	if not model or not bodyColors then return end

	bodyColors.HeadColor3 = model.body.Head
	bodyColors.TorsoColor3 = model.body.Torso
	bodyColors.LeftArmColor3 = model.body.Arm
	bodyColors.RightArmColor3 = model.body.Arm
	bodyColors.LeftLegColor3 = model.body.Leg
	bodyColors.RightLegColor3 = model.body.Leg

	-- Внутри Gear отдельная папка на каждую часть тела: по ней KnifeClient
	-- находит рукава и перчатки для рук от первого лица
	local gear = Instance.new("Folder")
	gear.Name = "Gear"

	local function add(limbName, size, position, color, options)
		local limb = character:FindFirstChild(limbName)
		if not limb then return end

		local folder = gear:FindFirstChild(limbName)
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = limbName
			folder.Parent = gear
		end

		local rotation = options.rotation or Vector3.zero
		local offset = CFrame.new(position)
			* CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
		attachGear(limb, folder, size, offset, color, options)
	end

	for _, item in ipairs(model.gear) do
		local limbName, size, position, color, options = item[1], item[2], item[3], item[4], item[5] or {}
		if limbName == "Arms" or limbName == "Legs" then
			local limb = limbName == "Arms" and "Arm" or "Leg"
			add("Right " .. limb, size, position, color, options)
			add("Left " .. limb, size, position * Vector3.new(-1, 1, 1), color, options)
		else
			add(limbName, size, position, color, options)
		end
	end

	gear.Parent = character
end

-- 5. Настройка персонажа при каждом спавне: модель команды, ровно 35 HP, без авторегена и без коллизий
local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")
	wearTeamModel(character)

	-- Ставим ровно 35 HP
	humanoid.MaxHealth = 35
	humanoid.Health = 35
	humanoid.WalkSpeed = 18 -- Чуть бодрее стандартного бега (16), как в CS 1.6

	-- Удаляем стандартный скрипт авторегенерации здоровья Roblox
	local healthScript = character:FindFirstChild("Health")
	if healthScript then
		healthScript:Destroy()
	end

	-- Назначаем группу коллизий всем частям тела персонажа
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			part.CollisionGroup = PLAYER_GROUP
		end
	end

	character.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("BasePart") then
			descendant.CollisionGroup = PLAYER_GROUP
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	assignBalancedTeam(player)
	player.CharacterAdded:Connect(onCharacterAdded)
end)

for _, player in ipairs(Players:GetPlayers()) do
	if not player.Team then
		assignBalancedTeam(player)
	end
	if player.Character then
		onCharacterAdded(player.Character)
	end
	player.CharacterAdded:Connect(onCharacterAdded)
end

-- 6. Одинаковое квадратное тело R6 у всех, какой бы аватар ни был у игрока.
-- Модель с именем StarterCharacter Roblox использует вместо аватара
local function createBlockyBody()
	-- Части тела в описании не указаны, поэтому берутся стандартные квадратные
	local description = Instance.new("HumanoidDescription")
	for _, partName in ipairs({ "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }) do
		description[partName .. "Color"] = SKIN_COLOR
	end

	local body = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R6)
	body.Name = "StarterCharacter"

	-- Прыжок берём из настроек StarterPlayer
	local humanoid = body:FindFirstChildOfClass("Humanoid")
	humanoid.UseJumpPower = StarterPlayer.CharacterUseJumpPower
	humanoid.JumpPower = StarterPlayer.CharacterJumpPower
	humanoid.JumpHeight = StarterPlayer.CharacterJumpHeight

	-- Через BodyColors потом красим тело под модель команды
	if not body:FindFirstChildOfClass("BodyColors") then
		local bodyColors = Instance.new("BodyColors")
		for _, partName in ipairs({ "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" }) do
			bodyColors[partName .. "Color3"] = SKIN_COLOR
		end
		bodyColors.Parent = body
	end

	body.Parent = StarterPlayer
end

if not StarterPlayer:FindFirstChild("StarterCharacter") then
	local ok, message = pcall(createBlockyBody)
	if not ok then
		warn("[Матч] Не удалось создать квадратное тело, игроки появятся со своими аватарами: " .. tostring(message))
	end
end

-- Теперь можно выпускать: новые игроки появятся сами, а тех, кто уже ждёт, выпускаем вручную
Players.CharacterAutoLoads = true
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		player:LoadCharacterAsync()
	end)
end
