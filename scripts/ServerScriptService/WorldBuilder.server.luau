--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- WORLD BUILDER V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_14
-- Строительство нового контента на карте:
--   детализация дома соседа
--   дополнительные укрытия
--   арки над проходами
--   секретный подвал (геометрия)
--   3D-модели новых предметов
--   точки спавна подвала
--   уличные фонари
--==================================================
-- Карта НЕ пересоздаётся и НЕ удаляется.
-- Скрипт только ДОБАВЛЯЕТ объекты и работает
-- повторно без дублей (идемпотентен).
--==================================================
-- Декор размещается лучами (raycast) по реальным
-- стенам и полу — координаты в CONFIG можно
-- подстроить под вашу карту.
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local workspace = game:GetService("Workspace")

local House = workspace:WaitForChild("Map")
	:WaitForChild("NeighborHouse")

local SpawnFolder = workspace:WaitForChild("LootSpawns")

local Models = RS:WaitForChild("LootModels")

--==================================================
-- НАСТРОЙКИ
--==================================================

local CONFIG = {

	-- Границы первого этажа (внутренние, с запасом
	-- от стен дома X -48..32, Z -94..--26)

	Floor1 = {
		MinX = -45,
		MaxX = 29,
		MinZ = -91,
		MaxZ = -29,
		Y = 1.15,
	},

	-- Шаг расстановки предметов вдоль стен (студы)

	WallStride = 9,

	-- Шаг расстановки ковров по полу (студы)

	CarpetStride = 14,

	-- Секретная дверь: точка поиска стены и радиус

	SecretDoor = {
		SearchPoint = Vector3.new(-42, 5.4, -80),
		SearchRadius = 14,
		Size = Vector3.new(5, 8.5, 0.7),
	},

	-- Подвал: комната ПОД домом (пол подвал на
	-- C.Y - Size.Y/2, потолок на C.Y + Size.Y/2)

	Basement = {
		Center = Vector3.new(-36, -9, -78),
		Size = Vector3.new(26, 10, 20),
	},

	-- Уличные фонари: вдоль дороги (Z = 44)

	Lamps = {
		Z = 36,
		X = { -90, -54, -18, 18, 54, 90 },
	},

	-- Точки спавна предметов подвала
	-- (перед сейфами, вписываем в комнату)

	BasementSpawns = {
		Vector3.new(-6, -6),
		Vector3.new(6, -6),
		Vector3.new(-6, 6),
		Vector3.new(6, 6),
		Vector3.new(0, 0),
	},

}

-- Отверстия проходов, рядом с которыми НЕ ставим
-- мебель (чтобы не перекрывать путь Бориса)

local PROTECTED = {}

local function buildProtected()

	PROTECTED = {}

	-- Этап 14: точка секретной двери — интерьер/декор не должны её занимать.
	table.insert(PROTECTED, CONFIG.SecretDoor.SearchPoint)

	local doors = House:FindFirstChild("Doors")

	if doors then

		for _, door in ipairs(doors:GetChildren()) do

			if door:IsA("BasePart") then

				table.insert(PROTECTED, door.Position)

			end

		end

	end

	local waypoints = House:FindFirstChild("Waypoints")

	if waypoints then

		for _, wp in ipairs(waypoints:GetChildren()) do

			if wp:IsA("BasePart") then

				table.insert(PROTECTED, wp.Position)

			end

		end

	end

end

local function nearProtected(position, radius)

	for _, point in ipairs(PROTECTED) do

		if (position - point).Magnitude < radius then

			return true

		end

	end

	return false

end

--==================================================
-- ОЧИСТКА ПРЕДЫДУЩЕГО ЗАПУСКА
--==================================================

local old = workspace:FindFirstChild("Stage14")

if old then

	old:Destroy()

end

local stage14 = Instance.new("Folder")

stage14.Name = "Stage14"

stage14.Parent = workspace

local decorFolder = Instance.new("Folder")

decorFolder.Name = "Decor"

decorFolder.Parent = stage14

local archesFolder = Instance.new("Folder")

archesFolder.Name = "Arches"

archesFolder.Parent = stage14

local lampsFolder = Instance.new("Folder")

lampsFolder.Name = "Lamps"

lampsFolder.Parent = stage14

local basementFolder = Instance.new("Folder")

basementFolder.Name = "Basement"

basementFolder.Parent = stage14

local secretFolder = Instance.new("Folder")

secretFolder.Name = "SecretDoor"

secretFolder.Parent = stage14

-- XZ люка: заполняет buildSecretDoor, использует
-- buildBasement для выравнивания лестницы и входа.
local secretHatchXZ = nil

-- Старые укрытия и спавны этапа 14

local spotsFolder = House:WaitForChild("HidingSpots")

for _, child in ipairs(spotsFolder:GetChildren()) do

	if child.Name:sub(1, 7) == "Stage14" then

		child:Destroy()

	end

end

for _, child in ipairs(SpawnFolder:GetChildren()) do

	if child.Name:sub(1, 14) == "Stage14_Spawn_" then

		child:Destroy()

	end

end

--==================================================
-- ЛУЧИ (RAYCAST)
--==================================================

local rayParams = RaycastParams.new()

rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function refreshFilter()

	local list = {
		stage14,
		SpawnFolder,
	}

	local active = workspace:FindFirstChild("ActiveLoot")

	if active then

		table.insert(list, active)

	end

	for _, player in ipairs(Players:GetPlayers()) do

		if player.Character then

			table.insert(list, player.Character)

		end

	end

	rayParams.FilterDescendantsInstances = list

end

local function rayDown(origin, maxDist)

	refreshFilter()

	return workspace:Raycast(
		origin,
		Vector3.new(0, -(maxDist or 40), 0),
		rayParams
	)

end

local function rayHoriz(origin, direction, maxDist)

	refreshFilter()

	return workspace:Raycast(
		origin,
		direction.Unit * (maxDist or 12),
		rayParams
	)

end

local function part(props)

	local p = Instance.new("Part")

	p.Anchored = true

	p.TopSurface = Enum.SurfaceType.Smooth

	p.BottomSurface = Enum.SurfaceType.Smooth

	p.Color = props.Color or Color3.fromRGB(90, 90, 100)

	p.Material = props.Material
		or Enum.Material.SmoothPlastic

	p.Size = props.Size

	p.CFrame = props.CFrame

	p.CanCollide = props.CanCollide == true

	p.Name = props.Name or "Stage14Part"

	p.Transparency = props.Transparency or 0

	p.Parent = props.Parent or decorFolder

	return p

end

--==================================================
-- 1. 3D-МОДЕЛИ ПРЕДМЕТОВ
--==================================================

local function makeBase(model, w, d)

	local base = Instance.new("Part")

	base.Name = "Base"

	base.Size = Vector3.new(w, 0.4, d)

	base.CFrame = CFrame.new(0, 0.2, 0)

	base.Color = Color3.fromRGB(40, 40, 48)

	base.Material = Enum.Material.Metal

	base.Anchored = true

	base.Parent = model

	return base

end

local function buildLootModels()

	-- 1. Старинный сейф

	if not Models:FindFirstChild("AntiqueSafe") then

		local model = Instance.new("Model")

		model.Name = "AntiqueSafe"

		local base = makeBase(model, 3.2, 2.2)

		local body = Instance.new("Part")

		body.Name = "Body"

		body.Size = Vector3.new(3, 3, 2)

		body.CFrame = CFrame.new(0, 1.9, 0)

		body.Color = Color3.fromRGB(78, 84, 96)

		body.Material = Enum.Material.Metal

		body.Anchored = true

		body.Parent = model

		local door = Instance.new("Part")

		door.Name = "Door"

		door.Size = Vector3.new(2.4, 2.4, 0.2)

		door.CFrame = CFrame.new(0, 1.9, -1.05)

		door.Color = Color3.fromRGB(96, 102, 116)

		door.Material = Enum.Material.Metal

		door.Anchored = true

		door.Parent = model

		local dial = Instance.new("Part")

		dial.Name = "Dial"

		dial.Shape = Enum.PartType.Cylinder

		dial.Size = Vector3.new(0.3, 0.9, 0.9)

		dial.CFrame = CFrame.new(0, 1.9, -1.25)

			* CFrame.Angles(0, math.rad(90), 0)

		dial.Color = Color3.fromRGB(212, 175, 55)

		dial.Material = Enum.Material.Metal

		dial.Anchored = true

		dial.Parent = model

		model.PrimaryPart = base

		model:SetAttribute("ModelHeight", 3.4)

		model.Parent = Models

	end

	-- 2. Чемодан с золотом

	if not Models:FindFirstChild("GoldSuitcase") then

		local model = Instance.new("Model")

		model.Name = "GoldSuitcase"

		local base = makeBase(model, 2.8, 1.8)

		local body = Instance.new("Part")

		body.Name = "Body"

		body.Size = Vector3.new(2.6, 1.4, 1.6)

		body.CFrame = CFrame.new(0, 1.1, 0)

		body.Color = Color3.fromRGB(235, 190, 60)

		body.Material = Enum.Material.Metal

		body.Anchored = true

		body.Parent = model

		local band = Instance.new("Part")

		band.Name = "Band"

		band.Size = Vector3.new(0.4, 1.45, 1.65)

		band.CFrame = CFrame.new(0, 1.1, 0)

		band.Color = Color3.fromRGB(120, 85, 20)

		band.Material = Enum.Material.Metal

		band.Anchored = true

		band.Parent = model

		local handle = Instance.new("Part")

		handle.Name = "Handle"

		handle.Size = Vector3.new(0.9, 0.25, 0.25)

		handle.CFrame = CFrame.new(0, 1.95, 0)

		handle.Color = Color3.fromRGB(90, 65, 15)

		handle.Material = Enum.Material.Metal

		handle.Anchored = true

		handle.Parent = model

		model.PrimaryPart = base

		model:SetAttribute("ModelHeight", 2.1)

		model.Parent = Models

	end

	-- 3. Алмазная статуя Бориса

	if not Models:FindFirstChild("DiamondBoris") then

		local model = Instance.new("Model")

		model.Name = "DiamondBoris"

		local base = makeBase(model, 2.2, 2.2)

		local pedestal = Instance.new("Part")

		pedestal.Name = "Pedestal"

		pedestal.Size = Vector3.new(1.6, 1, 1.6)

		pedestal.CFrame = CFrame.new(0, 0.9, 0)

		pedestal.Color = Color3.fromRGB(160, 200, 230)

		pedestal.Material = Enum.Material.Glass

		pedestal.Anchored = true

		pedestal.Parent = model

		local torso = Instance.new("Part")

		torso.Name = "Torso"

		torso.Size = Vector3.new(1.3, 1.5, 1)

		torso.CFrame = CFrame.new(0, 2.15, 0)

		torso.Color = Color3.fromRGB(205, 240, 255)

		torso.Material = Enum.Material.Glass

		torso.Anchored = true

		torso.Parent = model

		local head = Instance.new("Part")

		head.Name = "Head"

		head.Shape = Enum.PartType.Ball

		head.Size = Vector3.new(1.1, 1.1, 1.1)

		head.CFrame = CFrame.new(0, 3.3, 0)

		head.Color = Color3.fromRGB(220, 245, 255)

		head.Material = Enum.Material.Glass

		head.Anchored = true

		head.Parent = model

		local snout = Instance.new("Part")

		snout.Name = "Snout"

		snout.Size = Vector3.new(0.5, 0.4, 0.5)

		snout.CFrame = CFrame.new(0, 3.15, -0.6)

		snout.Color = Color3.fromRGB(235, 250, 255)

		snout.Material = Enum.Material.Glass

		snout.Anchored = true

		snout.Parent = model

		model.PrimaryPart = base

		model:SetAttribute("ModelHeight", 3.9)

		model.Parent = Models

	end

	-- 4. Ракетный двигатель

	if not Models:FindFirstChild("RocketEngine") then

		local model = Instance.new("Model")

		model.Name = "RocketEngine"

		local base = makeBase(model, 3.6, 2.4)

		local body = Instance.new("Part")

		body.Name = "Body"

		body.Shape = Enum.PartType.Cylinder

		body.Size = Vector3.new(2.8, 2.2, 2.2)

		body.CFrame = CFrame.new(0, 1.5, 0)

		body.Color = Color3.fromRGB(130, 132, 140)

		body.Material = Enum.Material.Metal

		body.Anchored = true

		body.Parent = model

		local nozzle = Instance.new("Part")

		nozzle.Name = "Nozzle"

		nozzle.Shape = Enum.PartType.Cylinder

		nozzle.Size = Vector3.new(1, 1.5, 1.5)

		nozzle.CFrame = CFrame.new(1.9, 1.5, 0)

		nozzle.Color = Color3.fromRGB(60, 58, 64)

		nozzle.Material = Enum.Material.Metal

		nozzle.Anchored = true

		nozzle.Parent = model

		local band = Instance.new("Part")

		band.Name = "Band"

		band.Shape = Enum.PartType.Cylinder

		band.Size = Vector3.new(0.4, 2.35, 2.35)

		band.CFrame = CFrame.new(-0.6, 1.5, 0)

		band.Color = Color3.fromRGB(200, 80, 60)

		band.Material = Enum.Material.Metal

		band.Anchored = true

		band.Parent = model

		model.PrimaryPart = base

		model:SetAttribute("ModelHeight", 2.7)

		model.Parent = Models

	end

	-- 5. Алмазный унитаз (клон золотого, перекраска)

	if not Models:FindFirstChild("DiamondToilet") then

		local golden = Models:FindFirstChild(
			"GoldenToilet"
		)

		if golden then

			local model = golden:Clone()

			model.Name = "DiamondToilet"

			for _, d in ipairs(model:GetDescendants()) do

				if d:IsA("BasePart") then

					d.Color = Color3.fromRGB(
						205, 240, 255
					)

					d.Material = Enum.Material.Glass

					d.Anchored = true

				end

			end

			if not model.PrimaryPart then

				local first = model:FindFirstChildWhichIsA(
					"BasePart"
				)

				model.PrimaryPart = first

			end

			model:SetAttribute("ModelHeight", 2.4)

			model.Parent = Models

		else

			-- Запасной вариант: собираем простой унитаз

			local model = Instance.new("Model")

			model.Name = "DiamondToilet"

			local base = makeBase(model, 2, 2.4)

			local bowl = Instance.new("Part")

			bowl.Name = "Bowl"

			bowl.Size = Vector3.new(1.6, 1.2, 2)

			bowl.CFrame = CFrame.new(0, 1, -0.2)

			bowl.Color = Color3.fromRGB(205, 240, 255)

			bowl.Material = Enum.Material.Glass

			bowl.Anchored = true

			bowl.Parent = model

			local tank = Instance.new("Part")

			tank.Name = "Tank"

			tank.Size = Vector3.new(1.6, 1.6, 0.7)

			tank.CFrame = CFrame.new(0, 1.9, 0.85)

			tank.Color = Color3.fromRGB(205, 240, 255)

			tank.Material = Enum.Material.Glass

			tank.Anchored = true

			tank.Parent = model

			model.PrimaryPart = base

			model:SetAttribute("ModelHeight", 2.6)

			model.Parent = Models

		end

	end

	-- 6. Лунный кристалл (ТОЛЬКО НОЧЬЮ)

	if not Models:FindFirstChild("MoonCrystal") then

		local model = Instance.new("Model")

		model.Name = "MoonCrystal"

		local base = makeBase(model, 2, 2)

		local crystal = Instance.new("Part")

		crystal.Name = "Crystal"

		crystal.Size = Vector3.new(0.9, 2.2, 0.9)

		crystal.CFrame = CFrame.new(0, 1.5, 0)

			* CFrame.Angles(0, math.rad(30), math.rad(12))

		crystal.Color = Color3.fromRGB(130, 240, 255)

		crystal.Material = Enum.Material.Neon

		crystal.Anchored = true

		crystal.Parent = model

		local shard1 = Instance.new("Part")

		shard1.Name = "Shard1"

		shard1.Size = Vector3.new(0.5, 1.4, 0.5)

		shard1.CFrame = CFrame.new(-0.6, 1, 0.3)
			* CFrame.Angles(math.rad(18), 0, math.rad(-24))

		shard1.Color = Color3.fromRGB(170, 150, 255)

		shard1.Material = Enum.Material.Neon

		shard1.Anchored = true

		shard1.Parent = model

		local shard2 = Instance.new("Part")

		shard2.Name = "Shard2"

		shard2.Size = Vector3.new(0.45, 1.1, 0.45)

		shard2.CFrame = CFrame.new(0.6, 0.85, -0.3)
			* CFrame.Angles(math.rad(-15), math.rad(40), math.rad(20))

		shard2.Color = Color3.fromRGB(130, 240, 255)

		shard2.Material = Enum.Material.Neon

		shard2.Anchored = true

		shard2.Parent = model

		local glow = Instance.new("PointLight")

		glow.Name = "Glow"

		glow.Color = Color3.fromRGB(130, 240, 255)

		glow.Range = 9

		glow.Brightness = 1.4

		glow.Parent = crystal

		model.PrimaryPart = base

		model:SetAttribute("ModelHeight", 2.7)

		model.Parent = Models

	end

end

--==================================================
-- 2. УЛИЧНЫЕ ФОНАРИ
--==================================================

local function buildLamps()

	for index, x in ipairs(CONFIG.Lamps.X) do

		local lamp = Instance.new("Model")

		lamp.Name = "Lamp_" .. index

		local pole = Instance.new("Part")

		pole.Name = "Pole"

		pole.Size = Vector3.new(0.7, 11, 0.7)

		pole.CFrame = CFrame.new(
			x,
			5.5,
			CONFIG.Lamps.Z
		)

		pole.Color = Color3.fromRGB(48, 54, 66)

		pole.Material = Enum.Material.Metal

		pole.Anchored = true

		pole.Parent = lamp

		local arm = Instance.new("Part")

		arm.Name = "Arm"

		arm.Size = Vector3.new(0.4, 0.4, 3)

		arm.CFrame = CFrame.new(
			x,
			10.8,
			CONFIG.Lamps.Z + 1.6
		)

		arm.Color = Color3.fromRGB(48, 54, 66)

		arm.Material = Enum.Material.Metal

		arm.Anchored = true

		arm.Parent = lamp

		local bulb = Instance.new("Part")

		bulb.Name = "Bulb"

		bulb.Size = Vector3.new(1.6, 0.5, 1.1)

		bulb.CFrame = CFrame.new(
			x,
			10.4,
			CONFIG.Lamps.Z + 3
		)

		bulb.Color = Color3.fromRGB(230, 230, 210)

		bulb.Material = Enum.Material.Plastic

		bulb.Anchored = true

		bulb.Parent = lamp

		local light = Instance.new("PointLight")

		light.Name = "LampLight"

		light.Color = Color3.fromRGB(255, 224, 160)

		light.Range = 30

		light.Brightness = 1.8

		light.Enabled = false

		light.Parent = bulb

		lamp.Parent = lampsFolder

	end

end

--==================================================
-- 3. ДЕТАЛИЗАЦИЯ ДОМА (СТЕНЫ)
--==================================================

local PAINTING_COLORS = {
	Color3.fromRGB(120, 150, 120),
	Color3.fromRGB(170, 130, 110),
	Color3.fromRGB(110, 130, 170),
	Color3.fromRGB(180, 160, 100),
	Color3.fromRGB(150, 110, 140),
}

local WALL_KINDS = {
	"Painting",
	"Appliance",
	"Shelf",
	"Painting",
	"Cabinet",
	"Box",
	"Painting",
	"Shelf",
	"Appliance",
	"Painting",
}

local APPLIANCE_KINDS = {
	"Fridge",
	"Stove",
	"Washer",
	"Desk",
	"Bookshelf",
}

local applianceIndex = 0

local paintingIndex = 0

local function placeWallItem(kind, wallPos, normal, floorY)

	-- Высота предмета над полом: смещение от точки
	-- луча (луч приходит на фиксированной высоте)

	local function dy(desired)

		return floorY + desired - wallPos.Y

	end

	local baseCF = CFrame.lookAt(
		wallPos + normal * 0.2,
		wallPos + normal * 0.2 + normal
	)

	if kind == "Painting" then

		paintingIndex += 1

		local frame = part({
			Size = Vector3.new(3.2, 2.3, 0.2),
			CFrame = baseCF
				* CFrame.new(0, dy(4.7), 0)
				* CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(70, 50, 35),
			Material = Enum.Material.Wood,
		})

		local canvas = part({
			Size = Vector3.new(2.7, 1.8, 0.14),
			CFrame = frame.CFrame * CFrame.new(0, 0, -0.1),
			Color = PAINTING_COLORS[
			(paintingIndex - 1) % #PAINTING_COLORS + 1
			],
		})

	elseif kind == "Shelf" then

		local plank = part({
			Size = Vector3.new(4.2, 0.25, 1.3),
			CFrame = baseCF
				* CFrame.new(0, dy(4.1), 0.5)
				* CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(110, 78, 48),
			Material = Enum.Material.Wood,
		})

		part({
			Size = Vector3.new(0.9, 1, 0.9),
			CFrame = plank.CFrame
				* CFrame.new(-1.2, 0.6, 0),
			Color = Color3.fromRGB(150, 90, 70),
		})

		part({
			Size = Vector3.new(0.7, 1.4, 0.7),
			CFrame = plank.CFrame
				* CFrame.new(0.6, 0.8, 0.1),
			Color = Color3.fromRGB(90, 120, 150),
		})

	elseif kind == "Box" then

		part({
			Size = Vector3.new(2.2, 2.2, 2.2),
			CFrame = baseCF
				* CFrame.new(0, dy(1.1), 1.3)
				* CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(150, 115, 75),
			Material = Enum.Material.WoodPlanks,
		})

	elseif kind == "Cabinet" then

		part({
			Size = Vector3.new(4, 6, 1.5),
			CFrame = baseCF
				* CFrame.new(0, dy(3), 0.8)
				* CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(95, 68, 42),
			Material = Enum.Material.Wood,
		})

	elseif kind == "Appliance" then

		applianceIndex += 1

		local aKind = APPLIANCE_KINDS[
		(applianceIndex - 1) % #APPLIANCE_KINDS + 1
		]

		if aKind == "Fridge" then

			part({
				Size = Vector3.new(2.6, 7, 2.4),
				CFrame = baseCF
					* CFrame.new(0, dy(3.5), 1.3)
					* CFrame.Angles(0, math.pi, 0),
				Color = Color3.fromRGB(210, 214, 220),
				Material = Enum.Material.Metal,
			})

		elseif aKind == "Stove" then

			local stove = part({
				Size = Vector3.new(2.8, 3.4, 2.6),
				CFrame = baseCF
					* CFrame.new(0, dy(1.7), 1.4)
					* CFrame.Angles(0, math.pi, 0),
				Color = Color3.fromRGB(60, 62, 70),
				Material = Enum.Material.Metal,
			})

			for i = -1, 1, 2 do

				part({
					Size = Vector3.new(0.8, 0.12, 0.8),
					CFrame = stove.CFrame
						* CFrame.new(i * 0.6, 1.75, -0.5),
					Color = Color3.fromRGB(30, 30, 34),
				})

			end

		elseif aKind == "Washer" then

			local washer = part({
				Size = Vector3.new(2.6, 3.4, 2.6),
				CFrame = baseCF
					* CFrame.new(0, dy(1.7), 1.4)
					* CFrame.Angles(0, math.pi, 0),
				Color = Color3.fromRGB(225, 228, 232),
				Material = Enum.Material.Metal,
			})

			part({
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.3, 1.7, 1.7),
				CFrame = washer.CFrame
					* CFrame.new(0, 0, -1.35)
					* CFrame.Angles(0, math.rad(90), 0),
				Color = Color3.fromRGB(40, 50, 60),
				Material = Enum.Material.Glass,
			})

		elseif aKind == "Desk" then

			local desk = part({
				Size = Vector3.new(5, 2.7, 2.6),
				CFrame = baseCF
					* CFrame.new(0, dy(1.35), 1.4)
					* CFrame.Angles(0, math.pi, 0),
				Color = Color3.fromRGB(120, 88, 55),
				Material = Enum.Material.Wood,
			})

			part({
				Size = Vector3.new(2.4, 1.5, 0.2),
				CFrame = desk.CFrame
					* CFrame.new(0, 1.9, -0.6),
				Color = Color3.fromRGB(25, 28, 36),
			})

		elseif aKind == "Bookshelf" then

			part({
				Size = Vector3.new(5, 7, 1.4),
				CFrame = baseCF
					* CFrame.new(0, dy(3.5), 0.8)
					* CFrame.Angles(0, math.pi, 0),
				Color = Color3.fromRGB(100, 72, 45),
				Material = Enum.Material.Wood,
			})

		end

	end

end

local function buildInterior()

	local cfg = CONFIG.Floor1

	local kinds = WALL_KINDS

	-- Четыре стены: обходим периметр со стороны
	-- комнаты и ищем стену лучом

	local sides = {
		{ -- север (MinZ)
			along = "X", from = cfg.MinX + 4,
			to = cfg.MaxX - 4, fixed = cfg.MinZ + 7,
			dir = Vector3.new(0, 0, -1),
		},
		{ -- юг (MaxZ)
			along = "X", from = cfg.MinX + 4,
			to = cfg.MaxX - 4, fixed = cfg.MaxZ - 7,
			dir = Vector3.new(0, 0, 1),
		},
		{ -- запад (MinX)
			along = "Z", from = cfg.MinZ + 4,
			to = cfg.MaxZ - 4, fixed = cfg.MinX + 7,
			dir = Vector3.new(-1, 0, 0),
		},
		{ -- восток (MaxX)
			along = "Z", from = cfg.MinZ + 4,
			to = cfg.MaxZ - 4, fixed = cfg.MaxX - 7,
			dir = Vector3.new(1, 0, 0),
		},
	}

	local kindIndex = 0

	for _, side in ipairs(sides) do

		local t = side.from

		while t <= side.to do

			local origin

			if side.along == "X" then

				origin = Vector3.new(
					t, cfg.Y + 4.5, side.fixed
				)

			else

				origin = Vector3.new(
					side.fixed, cfg.Y + 4.5, t
				)

			end

			-- Стена ищется на уровне4.5 и на уровне
			-- 1.8 (для напольной техники)

			local hitHigh = rayHoriz(
				origin, side.dir, 10
			)

			local hitLow = rayHoriz(
				origin - Vector3.new(0, 2.7, 0),
				side.dir,
				10
			)

			if hitHigh and not nearProtected(
				hitHigh.Position, 5.5
				) then

				kindIndex += 1

				local kind = kinds[
				(kindIndex - 1) % #kinds + 1
				]

				-- Напольные предметы ставим по низкому
				-- лучу, настенные — по высокому

				local useHit = kind == "Appliance"
					or kind == "Box"
					or kind == "Cabinet"

				local hit = useHit and (hitLow or hitHigh)
					or hitHigh

				if hit then

					placeWallItem(
						kind,
						hit.Position,
						hit.Normal,
						cfg.Y
					)

				end

			end

			t += CONFIG.WallStride

		end

	end

	-- Ковры по полу (сетка)

	local x = cfg.MinX + 6

	while x <= cfg.MaxX - 6 do

		local z = cfg.MinZ + 6

		while z <= cfg.MaxZ - 6 do

			local hit = rayDown(
				Vector3.new(x, cfg.Y + 6, z), 14
			)

			if hit
				and hit.Normal.Y > 0.7
				and math.abs(hit.Position.Y - cfg.Y) < 1.6
				and not nearProtected(hit.Position, 4)
			then

				if (x + z) % 3 ~= 0 then

					part({
						Size = Vector3.new(8, 0.08, 6),
						CFrame = CFrame.new(
							x,
							hit.Position.Y + 0.06,
							z
						) * CFrame.Angles(
							0,
							math.rad(
								((x * 7 + z * 13) % 4) * 15
							),
							0
						),
						Color = Color3.fromRGB(
							140 + ((x * 31) % 60),
							70 + ((z * 17) % 50),
							80
						),
						Material = Enum.Material.Fabric,
					})

				end

			end

			z += CONFIG.CarpetStride

		end

		x += CONFIG.CarpetStride

	end

end

--==================================================
-- 4. ДОПОЛНИТЕЛЬНЫЕ УКРЫТИЯ
--==================================================

local function nearestWallHit(origin, maxDist)

	local best = nil

	for _, dir in ipairs({
		Vector3.new(1, 0, 0),
		Vector3.new(-1, 0, 0),
		Vector3.new(0, 0, 1),
		Vector3.new(0, 0, -1),
		}) do

		local hit = rayHoriz(origin, dir, maxDist or 9)

		if hit and (not best or hit.Distance < best.Distance) then

			best = hit

		end

	end

	return best

end

local function makeSpot(name, hideType, size, cf, color, material)

	local spot = Instance.new("Part")

	spot.Name = name

	spot.Size = size

	spot.CFrame = cf

	spot.Color = color

	spot.Material = material

	spot.Anchored = true

	spot.CanCollide = false

	spot:SetAttribute("HideType", hideType)

	spot.Parent = spotsFolder

	return spot

end

local function buildHidingSpots()

	local cfg = CONFIG.Floor1

	-- Два шкафа и две коробки внутри дома

	local inside = {
		Vector3.new(cfg.MinX + 5, cfg.Y + 3, cfg.MinZ + 5),
		Vector3.new(cfg.MaxX - 5, cfg.Y + 3, cfg.MinZ + 5),
		Vector3.new(cfg.MinX + 5, cfg.Y + 1.6, cfg.MaxZ - 5),
		Vector3.new(cfg.MaxX - 6, cfg.Y + 1.6, cfg.MaxZ - 6),
	}

	for index, point in ipairs(inside) do

		local hit = nearestWallHit(point, 10)

		if hit then

			local normal = hit.Normal

			local isWardrobe = index <= 2

			local size = isWardrobe
				and Vector3.new(4, 7, 2)
				or Vector3.new(3, 3, 3)

			local y = isWardrobe and 3.5 or 1.5

			local spotPos = hit.Position + normal * 1.2
				+ Vector3.new(
					0, y - (hit.Position.Y - cfg.Y), 0
				)

			local cf = CFrame.lookAt(
				spotPos,
				spotPos - normal
			)

			makeSpot(
				"Stage14_Spot_" .. index,
				isWardrobe and "Wardrobe" or "Box",
				size,
				cf,
				isWardrobe
					and Color3.fromRGB(88, 62, 38)
					or Color3.fromRGB(150, 115, 75),
				isWardrobe and Enum.Material.Wood
					or Enum.Material.WoodPlanks
			)

		end

	end

	-- Два куста во дворе (между домом и дорогой)

	local bushes = {
		Vector3.new(-28, 0, -16),
		Vector3.new(18, 0, -14),
	}

	for index, pos in ipairs(bushes) do

		local hit = rayDown(
			Vector3.new(pos.X, 8, pos.Z), 20
		)

		if hit then

			makeSpot(
				"Stage14_Bush_" .. index,
				"Bush",
				Vector3.new(3.6, 3, 3.6),
				CFrame.new(
					hit.Position + Vector3.new(0, 1.3, 0)
				),
				Color3.fromRGB(52, 130, 62),
				Enum.Material.Grass
			)

		end

	end

end

--==================================================
-- 5. АРКИ НАД ПРОХОДАМИ
--==================================================

local function buildArches()

	local doors = House:FindFirstChild("Doors")

	if not doors then

		warn("[WorldBuilder] Папка Doors не найдена")

		return

	end

	local index = 0

	for _, door in ipairs(doors:GetChildren()) do

		if door:IsA("BasePart") then

			index += 1

			local cf = door.CFrame

			local size = door.Size

			-- Стойки по бокам + перемычка сверху.
			-- Родитель — Stage14, а НЕ дверь, чтобы
			-- дверь могла открываться.

			part({
				Size = Vector3.new(
					0.7, size.Y + 1, size.Z + 0.5
				),
				CFrame = cf
					* CFrame.new(
						-(size.X / 2 + 0.35), 0.5, 0
					),
				Color = Color3.fromRGB(95, 66, 40),
				Material = Enum.Material.Wood,
				Parent = archesFolder,
				Name = "ArchL_" .. index,
			})

			part({
				Size = Vector3.new(
					0.7, size.Y + 1, size.Z + 0.5
				),
				CFrame = cf
					* CFrame.new(
						size.X / 2 + 0.35, 0.5, 0
					),
				Color = Color3.fromRGB(95, 66, 40),
				Material = Enum.Material.Wood,
				Parent = archesFolder,
				Name = "ArchR_" .. index,
			})

			part({
				Size = Vector3.new(
					size.X + 1.4, 0.8, size.Z + 0.5
				),
				CFrame = cf
					* CFrame.new(0, size.Y / 2 + 0.6, 0),
				Color = Color3.fromRGB(95, 66, 40),
				Material = Enum.Material.Wood,
				Parent = archesFolder,
				Name = "ArchTop_" .. index,
			})

		end

	end

end

--==================================================
-- 6. СЕКРЕТНАЯ ДВЕРЬ И ЛЮК
--==================================================

local function buildSecretDoor()

	local cfg = CONFIG.SecretDoor

	-- Ищем ближайшую стену от точки поиска

	local best = nil

	for _, dir in ipairs({
		Vector3.new(1, 0, 0),
		Vector3.new(-1, 0, 0),
		Vector3.new(0, 0, 1),
		Vector3.new(0, 0, -1),
		}) do

		-- Ищем стену на высоте ~13: выше любой мебели,
		-- но ещё ниже потолка — луч гарантированно
		-- заденет именно стену дома, а не шкаф.
		local hit = rayHoriz(
			cfg.SearchPoint + Vector3.new(0, 7.6, 0),
			dir, cfg.SearchRadius
		)

		if hit and (not best or hit.Distance < best.Distance) then

			best = hit

		end

	end

	local doorCF

	local normal

	if best then

		normal = best.Normal

		doorCF = CFrame.lookAt(
			best.Position + normal * 0.18,
			best.Position + normal * 0.18 + normal
		)

	else

		-- Запасной вариант: свободно стоящая дверь

		warn("[WorldBuilder] Стена под дверь не найдена")

		normal = Vector3.new(1, 0, 0)

		doorCF = CFrame.lookAt(
			cfg.SearchPoint,
			cfg.SearchPoint + normal
		)

	end

	local floorHit = rayDown(
		doorCF.Position + Vector3.new(0, 4, 0)
			+ normal * 3,
		14
	)

	-- Берём высоту пола только если попали в уровень пола 1 этажа;
	-- иначе рейкаст мог задеть мебель/декор и дверь повисла бы.
	local floorY = CONFIG.Floor1.Y
	if floorHit and math.abs(floorHit.Position.Y - CONFIG.Floor1.Y) <= 2 then
		floorY = floorHit.Position.Y
	end

	local size = cfg.Size

	doorCF = CFrame.new(
		doorCF.Position.X,
		floorY + size.Y / 2,
		doorCF.Position.Z
	) * (doorCF - doorCF.Position)

	-- Рама (статичная)

	part({
		Name = "FrameL",
		Size = Vector3.new(0.6, size.Y + 0.6, size.Z + 0.4),
		CFrame = doorCF * CFrame.new(
			-(size.X / 2 + 0.3), 0.3, 0
		),
		Color = Color3.fromRGB(70, 48, 30),
		Material = Enum.Material.Wood,
		Parent = secretFolder,
		CanCollide = false,
	})

	part({
		Name = "FrameR",
		Size = Vector3.new(0.6, size.Y + 0.6, size.Z + 0.4),
		CFrame = doorCF * CFrame.new(
			size.X / 2 + 0.3, 0.3, 0
		),
		Color = Color3.fromRGB(70, 48, 30),
		Material = Enum.Material.Wood,
		Parent = secretFolder,
		CanCollide = false,
	})

	part({
		Name = "FrameTop",
		Size = Vector3.new(size.X + 1.2, 0.6, size.Z + 0.4),
		CFrame = doorCF * CFrame.new(0, size.Y / 2 + 0.6, 0),
		Color = Color3.fromRGB(70, 48, 30),
		Material = Enum.Material.Wood,
		Parent = secretFolder,
		CanCollide = false,
	})

	-- Створка (открывается в BasementManager).
	-- Створка и замок — одна Model, чтобы двигались
	-- вместе через PivotTo.

	local leaf = Instance.new("Model")

	leaf.Name = "DoorLeaf"

	leaf.Parent = secretFolder

	local panel = part({
		Name = "Panel",
		Size = size,
		CFrame = doorCF,
		Color = Color3.fromRGB(82, 56, 34),
		Material = Enum.Material.WoodPlanks,
		Parent = leaf,
		CanCollide = true,
	})

	-- Замок (металлическая накладка)

	part({
		Name = "Lock",
		Size = Vector3.new(0.7, 1.2, 0.3),
		CFrame = doorCF * CFrame.new(
			size.X / 2 - 0.8, 0, -size.Z / 2 - 0.1
		),
		Color = Color3.fromRGB(200, 170, 60),
		Material = Enum.Material.Metal,
		Parent = leaf,
		CanCollide = false,
	})

	-- Накладка и с обратной стороны — видна
	-- с любой стороны двери.
	part({
		Name = "Lock2",
		Size = Vector3.new(0.7, 1.2, 0.3),
		CFrame = doorCF * CFrame.new(
			size.X / 2 - 0.8, 0, size.Z / 2 + 0.1
		),
		Color = Color3.fromRGB(200, 170, 60),
		Material = Enum.Material.Metal,
		Parent = leaf,
		CanCollide = false,
	})

	leaf.PrimaryPart = panel

	-- Люк в полу перед дверью (светящаяся красным)

	local hatchPos = doorCF.Position
		+ normal * 3.2

	local hatchFloor = rayDown(
		Vector3.new(hatchPos.X, floorY + 3, hatchPos.Z),
		10
	)

	local hatchY = hatchFloor
		and hatchFloor.Position.Y + 0.16
		or floorY + 0.16

	local hatchCF = CFrame.lookAt(
		Vector3.new(hatchPos.X, hatchY, hatchPos.Z),
		Vector3.new(hatchPos.X, hatchY, hatchPos.Z)
			+ normal
	)

	local hatch = part({
		Name = "Hatch",
		Size = Vector3.new(4.6, 0.3, 4.6),
		CFrame = hatchCF,
		Color = Color3.fromRGB(40, 42, 50),
		Material = Enum.Material.Metal,
		Parent = secretFolder,
		CanCollide = true,
	})

	part({
		Name = "HatchGlow",
		Size = Vector3.new(5.0, 0.14, 3.4),
		CFrame = hatchCF * CFrame.new(0, 0.23, 0),
		Color = Color3.fromRGB(255, 60, 50),
		Material = Enum.Material.Neon,
		Parent = secretFolder,
		CanCollide = false,
	})

	-- Дверь и люк — запрет для интерьера и укрытий
	-- (buildInterior/buildHidingSpots выполняются после).
	table.insert(PROTECTED, doorCF.Position)
	table.insert(
		PROTECTED,
		Vector3.new(hatchPos.X, doorCF.Position.Y, hatchPos.Z)
	)

	-- Запоминаем XZ люка — подвал построит
	-- лестницу и точку входа строго под ним.
	secretHatchXZ = Vector3.new(hatchPos.X, 0, hatchPos.Z)

	-- Сохраняем точки телепорта (для BasementManager)

	stage14:SetAttribute(
		"ExitPos",
		Vector3.new(
			hatchPos.X + normal.X * 3.4,
			hatchY + 2.6,
			hatchPos.Z + normal.Z * 3.4
		)
	)

	stage14:SetAttribute(
		"ExitYaw",
		math.atan2(-normal.X, -normal.Z)
	)

end

--==================================================
-- 7. ГЕОМЕТРИЯ ПОДВАЛА
--==================================================

local function buildBasement()

	local cfg = CONFIG.Basement

	local c = cfg.Center

	local s = cfg.Size

	local floorTop = c.Y - s.Y / 2

	local wallColor = Color3.fromRGB(38, 40, 48)

	local concrete = Enum.Material.Concrete

	-- Пол

	part({
		Name = "Floor",
		Size = Vector3.new(s.X, 1, s.Z),
		CFrame = CFrame.new(c.X, floorTop - 0.5, c.Z),
		Color = wallColor,
		Material = concrete,
		Parent = basementFolder,
		CanCollide = true,
	})

	-- Потолок

	part({
		Name = "Ceiling",
		Size = Vector3.new(s.X, 1, s.Z),
		CFrame = CFrame.new(c.X, c.Y + s.Y / 2 + 0.5, c.Z),
		Color = wallColor,
		Material = concrete,
		Parent = basementFolder,
		CanCollide = true,
	})

	-- Стены (север/юг/запад/восток)

	part({
		Name = "WallN",
		Size = Vector3.new(s.X + 2, s.Y + 2, 1),
		CFrame = CFrame.new(
			c.X, c.Y, c.Z - s.Z / 2 - 0.5
		),
		Color = wallColor,
		Material = concrete,
		Parent = basementFolder,
		CanCollide = true,
	})

	part({
		Name = "WallS",
		Size = Vector3.new(s.X + 2, s.Y + 2, 1),
		CFrame = CFrame.new(
			c.X, c.Y, c.Z + s.Z / 2 + 0.5
		),
		Color = wallColor,
		Material = concrete,
		Parent = basementFolder,
		CanCollide = true,
	})

	part({
		Name = "WallW",
		Size = Vector3.new(1, s.Y + 2, s.Z),
		CFrame = CFrame.new(
			c.X - s.X / 2 - 0.5, c.Y, c.Z
		),
		Color = wallColor,
		Material = concrete,
		Parent = basementFolder,
		CanCollide = true,
	})

	part({
		Name = "WallE",
		Size = Vector3.new(1, s.Y + 2, s.Z),
		CFrame = CFrame.new(
			c.X + s.X / 2 + 0.5, c.Y, c.Z
		),
		Color = wallColor,
		Material = concrete,
		Parent = basementFolder,
		CanCollide = true,
	})

	-- Лестница-люк: строго под люком секретной двери
	-- (иначе — прежняя привязка к центру подвала).
	local entryX = c.X - s.X / 2 + 5
	local entryZ = c.Z
	if secretHatchXZ then
		entryX = math.clamp(
			secretHatchXZ.X,
			c.X - s.X / 2 + 2,
			c.X + s.X / 2 - 2
		)
		entryZ = math.clamp(
			secretHatchXZ.Z,
			c.Z - s.Z / 2 + 3,
			c.Z + s.Z / 2 - 3
		)
	end

	local ladderX = c.X - s.X / 2 + 1.6

	part({
		Name = "Ladder",
		Size = Vector3.new(2.4, 7, 0.5),
		CFrame = CFrame.lookAt(
			Vector3.new(ladderX, floorTop + 3.5, entryZ),
			Vector3.new(ladderX, floorTop + 3.5, entryZ)
				+ Vector3.new(1, 0, 0)
		),
		Color = Color3.fromRGB(140, 145, 155),
		Material = Enum.Material.Metal,
		Parent = basementFolder,
		CanCollide = false,
		Name = "Ladder",
	})

	for rung = 1, 5 do

		part({
			Name = "Rung_" .. rung,
			Size = Vector3.new(0.3, 0.3, 2),
			CFrame = CFrame.new(
				ladderX + 0.1,
				floorTop + 1 + rung * 1.2,
				entryZ
			),
			Color = Color3.fromRGB(160, 165, 175),
			Material = Enum.Material.Metal,
			Parent = basementFolder,
			CanCollide = false,
		})

	end

	-- Точка телепорта В ПОДВАЛ

	local entryPos = Vector3.new(
		entryX,
		floorTop + 3,
		entryZ
	)

	stage14:SetAttribute("EntryPos", entryPos)

	stage14:SetAttribute(
		"EntryYaw",
		math.atan2(-1, 0)
	)

	-- Красное аварийное освещение

	local emergency = Instance.new("Folder")

	emergency.Name = "Emergency"

	emergency.Parent = basementFolder

	for index = 1, 3 do

		local panelX = c.X + (index - 2) * 7

		local lampPart = part({
			Name = "EmerPanel_" .. index,
			Size = Vector3.new(3, 0.3, 1),
			CFrame = CFrame.new(
				panelX,
				c.Y + s.Y / 2 - 0.4,
				c.Z
			),
			Color = Color3.fromRGB(255, 60, 50),
			Material = Enum.Material.Neon,
			Parent = emergency,
			CanCollide = false,
		})

		local light = Instance.new("PointLight")

		light.Name = "EmerLight"

		light.Color = Color3.fromRGB(255, 55, 45)

		light.Range = 20

		light.Brightness = 0.9

		light.Parent = lampPart

	end

	-- Сейфы у стен + кровати-подставки

	local safes = Instance.new("Folder")

	safes.Name = "Safes"

	safes.Parent = basementFolder

	local safePositions = {
		Vector3.new(c.X - 6, c.Z - s.Z / 2 + 1.4),
		Vector3.new(c.X + 6, c.Z - s.Z / 2 + 1.4),
		Vector3.new(c.X - 6, c.Z + s.Z / 2 - 1.4),
		Vector3.new(c.X + 6, c.Z + s.Z / 2 - 1.4),
	}

	for index, pos in ipairs(safePositions) do

		local faceNorth = pos.Z < c.Z

		local cf = CFrame.lookAt(
			Vector3.new(pos.X, floorTop + 1.9, pos.Z),
			Vector3.new(
				pos.X, floorTop + 1.9, pos.Z
			) + Vector3.new(
				0, 0, faceNorth and 1 or -1
			)
		)

		local safe = part({
			Name = "Safe_" .. index,
			Size = Vector3.new(3, 3.4, 1.6),
			CFrame = cf,
			Color = Color3.fromRGB(64, 68, 80),
			Material = Enum.Material.Metal,
			Parent = safes,
			CanCollide = true,
		})

		part({
			Name = "SafeDial_" .. index,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.3, 0.9, 0.9),
			CFrame = cf * CFrame.new(
				0, 0.3, -0.9
			) * CFrame.Angles(0, math.rad(90), 0),
			Color = Color3.fromRGB(210, 175, 60),
			Material = Enum.Material.Metal,
			Parent = safe,
			CanCollide = false,
		})

	end

	-- ЛАЗЕРЫ: три луча, качаются вдоль Z

	local lasers = Instance.new("Folder")

	lasers.Name = "Lasers"

	lasers.Parent = basementFolder

	local laserSetup = {
		{ z = c.Z - 5, y = floorTop + 2.6,
			amp = s.Z / 2 - 3, speed = 1.1, phase = 0 },
		{ z = c.Z, y = floorTop + 4.2,
			amp = s.Z / 2 - 3, speed = 0.8, phase = 2.1 },
		{ z = c.Z + 5, y = floorTop + 3.2,
			amp = s.Z / 2 - 3, speed = 1.4, phase = 4.2 },
	}

	for index, setup in ipairs(laserSetup) do

		local beam = part({
			Name = "Laser_" .. index,
			Size = Vector3.new(s.X - 3, 0.35, 0.35),
			CFrame = CFrame.new(c.X, setup.y, setup.z),
			Color = Color3.fromRGB(255, 40, 40),
			Material = Enum.Material.Neon,
			Parent = lasers,
			CanCollide = false,
		})

		beam:SetAttribute("Amp", setup.amp)

		beam:SetAttribute("Speed", setup.speed)

		beam:SetAttribute("Phase", setup.phase)

		-- Источники луча по краям

		for _, side in ipairs({ -1, 1 }) do

			part({
				Name = "LaserSrc_" .. index .. "_" .. side,
				Size = Vector3.new(0.8, 1, 1),
				CFrame = CFrame.new(
					c.X + side * (s.X / 2 - 1.2),
					setup.y,
					setup.z
				),
				Color = Color3.fromRGB(70, 30, 30),
				Material = Enum.Material.Metal,
				Parent = lasers,
				CanCollide = false,
			})

		end

	end

end

--==================================================
-- 8. ТОЧКИ СПАВНА ПОДВАЛА
--==================================================

local function buildBasementSpawns()

	local cfg = CONFIG.Basement

	local c = cfg.Center

	local s = cfg.Size

	local floorTop = c.Y - s.Y / 2

	for index, offset in ipairs(CONFIG.BasementSpawns) do

		local point = Instance.new("Part")

		point.Name = "Stage14_Spawn_" .. index

		point.Size = Vector3.new(2, 0.4, 2)

		point.Anchored = true

		point.CanCollide = false

		point.CanQuery = false

		point.CanTouch = false

		point.Transparency = 1

		point.Position = Vector3.new(
			c.X + offset.X,
			floorTop + 0.3,
			c.Z + offset.Y
		)

		point:SetAttribute("Zone", "Basement")

		point:SetAttribute("RespawnTime", 45)

		point.Parent = SpawnFolder

	end

end

--==================================================
-- ЗАПУСК
--==================================================

buildProtected()

buildLootModels()

buildLamps()

-- Дверь строится ДО интерьера: её лучи должны
-- видеть только исходные стены дома, а позиции
-- двери/люка уходят в PROTECTED для мебели.
buildSecretDoor()

buildInterior()

buildHidingSpots()

buildArches()

buildBasement()

buildBasementSpawns()

print("==========================================")

print("✅ WORLD BUILDER ЗАПУЩЕН (ЭТАП 14)")

print("✅ Детализация дома: готово")

print("✅ Укрытия: 6 новых")

print("✅ Арки над проходами:", #archesFolder:GetChildren() // 3)

print("✅ Секретная дверь и люк: готовы")

print("✅ Подвал:", basementFolder:GetFullName())

print("✅ Модели предметов в LootModels")

print("✅ Точек спавна подвала:",
	#CONFIG.BasementSpawns)

print("✅ Уличных фонарей:", #CONFIG.Lamps.X)

print("==========================================")