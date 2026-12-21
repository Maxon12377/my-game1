--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- GARAGE TIER VISUALS V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_14
-- Визуальное развитие гаражей по TotalStolen:
--   0    — коробки и базовые декорации
--   10   — полки и инструменты
--   25   — верстак и ящики
--   50   — сейф и мешки с деньгами
--   100  — компьютер и камеры наблюдения
--   250  — освещение, монеты, неоновая вывеска
--   500  — элитное оформление
--   1000 — трофей золотого унитаза
--==================================================
-- Декор строится на СЕРВЕРЕ — виден всем игрокам.
-- Не трогает GarageVisuals, PremiumGarageVisuals
-- и GarageStyleManager (отдельная папка TierDecor).
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Bases = workspace:WaitForChild("Map")
	:WaitForChild("PlayerBases")

local PlayerData = SS:WaitForChild("PlayerData")

local Models = RS:WaitForChild("LootModels")

--==================================================
-- НАСТРОЙКИ
--==================================================

local THRESHOLDS = { 0, 10, 25, 50, 100, 250, 500, 1000 }

local REFRESH_SECONDS = 10

--==================================================
-- ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
--==================================================

local function makePart(parent, props)

	local p = Instance.new("Part")

	p.Name = props.Name or "TierPart"

	p.Size = props.Size

	p.CFrame = props.CFrame

	p.Anchored = true

	p.Color = props.Color or Color3.fromRGB(90, 90, 100)

	p.Material = props.Material
		or Enum.Material.SmoothPlastic

	p.CanCollide = props.CanCollide == true

	p.Transparency = props.Transparency or 0

	p.Parent = parent

	return p

end

local function tierLevel(stolen)

	local level = 0

	for index, minimum in ipairs(THRESHOLDS) do

		if stolen >= minimum then

			level = index - 1

		end

	end

	return level

end

-- Уровень декора по базе (кэш для перестроек)

local state = {}

--==================================================
-- ЭЛЕМЕНТЫ ДЕКОРА
--==================================================

-- Все позиции считаются от центра базы (XZ)
-- и высоты пола (по SellZone). Перед базы — на -Z
-- (со стороны дороги).

local function addBoxes(folder, fx, fz, floorY)

	makePart(folder, {

		Size = Vector3.new(2.4, 2.4, 2.4),

		CFrame = CFrame.new(
			fx - 8, floorY + 1.2, fz + 4
		),

		Color = Color3.fromRGB(150, 115, 75),

		Material = Enum.Material.WoodPlanks,

		CanCollide = true,

	})

	makePart(folder, {

		Size = Vector3.new(2, 2, 2),

		CFrame = CFrame.new(
			fx - 5.5, floorY + 1, fz + 5.5
		) * CFrame.Angles(0, math.rad(20), 0),

		Color = Color3.fromRGB(135, 102, 66),

		Material = Enum.Material.WoodPlanks,

		CanCollide = true,

	})

	makePart(folder, {

		Size = Vector3.new(2.6, 1.8, 2.6),

		CFrame = CFrame.new(
			fx + 4.5, floorY + 0.9, fz + 6
		),

		Color = Color3.fromRGB(160, 125, 82),

		Material = Enum.Material.WoodPlanks,

		CanCollide = true,

	})

	-- Покрышка

	local tire = makePart(folder, {

		Name = "Tire",

		Shape = Enum.PartType.Cylinder,

		Size = Vector3.new(1.1, 2.6, 2.6),

		CFrame = CFrame.new(
			fx + 6, floorY + 1.3, fz + 1.5
		) * CFrame.Angles(0, 0, math.rad(90)),

		Color = Color3.fromRGB(35, 35, 38),

		Material = Enum.Material.Rubber,

		CanCollide = true,

	})

end

local function addShelf(folder, fx, fz, floorY)

	-- Стеллаж

	makePart(folder, {

		Size = Vector3.new(5, 6, 1.4),

		CFrame = CFrame.new(
			fx - 10.5, floorY + 3, fz + 1.5
		),

		Color = Color3.fromRGB(100, 72, 45),

		Material = Enum.Material.Wood,

		CanCollide = true,

	})

	makePart(folder, {

		Size = Vector3.new(5.2, 0.3, 1.6),

		CFrame = CFrame.new(
			fx - 10.5, floorY + 4.6, fz + 1.5
		),

		Color = Color3.fromRGB(120, 90, 58),

		Material = Enum.Material.Wood,

		CanCollide = true,

	})

	-- Ящик с инструментами

	makePart(folder, {

		Size = Vector3.new(2.4, 1.1, 1.6),

		CFrame = CFrame.new(
			fx - 5.5, floorY + 0.55, fz + 2.3
		),

		Color = Color3.fromRGB(190, 70, 60),

		Material = Enum.Material.Metal,

		CanCollide = true,

	})

	-- Вторая покрышка

	makePart(folder, {

		Shape = Enum.PartType.Cylinder,

		Size = Vector3.new(1, 2.4, 2.4),

		CFrame = CFrame.new(
			fx + 9.5, floorY + 1.2, fz + 2
		) * CFrame.Angles(0, 0, math.rad(90)),

		Color = Color3.fromRGB(35, 35, 38),

		Material = Enum.Material.Rubber,

		CanCollide = true,

	})

end

local function addWorkbench(folder, fx, fz, floorY)

	makePart(folder, {

		Size = Vector3.new(6, 2.8, 2.6),

		CFrame = CFrame.new(
			fx + 8.5, floorY + 1.4, fz + 7.8
		),

		Color = Color3.fromRGB(110, 80, 50),

		Material = Enum.Material.Wood,

		CanCollide = true,

	})

	makePart(folder, {

		Size = Vector3.new(6.2, 0.35, 2.8),

		CFrame = CFrame.new(
			fx + 8.5, floorY + 2.95, fz + 7.8
		),

		Color = Color3.fromRGB(70, 72, 80),

		Material = Enum.Material.Metal,

		CanCollide = true,

	})

	-- Ящики

	makePart(folder, {

		Size = Vector3.new(2.6, 2.6, 2.6),

		CFrame = CFrame.new(
			fx + 12.5, floorY + 1.3, fz + 4
		),

		Color = Color3.fromRGB(145, 112, 72),

		Material = Enum.Material.WoodPlanks,

		CanCollide = true,

	})

	-- Бочка

	makePart(folder, {

		Shape = Enum.PartType.Cylinder,

		Size = Vector3.new(3.4, 2.4, 2.4),

		CFrame = CFrame.new(
			fx - 9.3, floorY + 1.7, fz + 6.6
		) * CFrame.Angles(0, 0, math.rad(90)),

		Color = Color3.fromRGB(60, 110, 140),

		Material = Enum.Material.Metal,

		CanCollide = true,

	})

end

local function addSafeTier(folder, fx, fz, floorY)

	-- Разметка пола

	makePart(folder, {

		Name = "FloorMark",

		Size = Vector3.new(0.5, 0.06, 12),

		CFrame = CFrame.new(
			fx - 4, floorY + 0.05, fz - 1
		),

		Color = Color3.fromRGB(57, 226, 130),

		Material = Enum.Material.Neon,

		CanCollide = false,

	})

	makePart(folder, {

		Name = "FloorMark2",

		Size = Vector3.new(0.5, 0.06, 12),

		CFrame = CFrame.new(
			fx + 4, floorY + 0.05, fz - 1
		),

		Color = Color3.fromRGB(57, 226, 130),

		Material = Enum.Material.Neon,

		CanCollide = false,

	})

	-- Сейф

	makePart(folder, {

		Size = Vector3.new(2.8, 3, 2.2),

		CFrame = CFrame.new(
			fx - 13, floorY + 1.5, fz + 3.5
		),

		Color = Color3.fromRGB(64, 68, 80),

		Material = Enum.Material.Metal,

		CanCollide = true,

	})

	-- Мешки с деньгами

	makePart(folder, {

		Shape = Enum.PartType.Ball,

		Size = Vector3.new(1.4, 1.4, 1.4),

		CFrame = CFrame.new(
			fx - 12, floorY + 0.7, fz + 5.5
		),

		Color = Color3.fromRGB(180, 150, 80),

		Material = Enum.Material.Fabric,

		CanCollide = true,

	})

	makePart(folder, {

		Shape = Enum.PartType.Ball,

		Size = Vector3.new(1.1, 1.1, 1.1),

		CFrame = CFrame.new(
			fx - 11.3, floorY + 0.55, fz + 6.3
		),

		Color = Color3.fromRGB(165, 138, 72),

		Material = Enum.Material.Fabric,

		CanCollide = true,

	})

end

local function addTech(folder, fx, fz, floorY)

	-- Стол с компьютером

	makePart(folder, {

		Size = Vector3.new(4.6, 2.7, 2.4),

		CFrame = CFrame.new(
			fx + 9, floorY + 1.35, fz + 5
		),

		Color = Color3.fromRGB(95, 98, 110),

		Material = Enum.Material.Metal,

		CanCollide = true,

	})

	makePart(folder, {

		Size = Vector3.new(2.6, 1.6, 0.25),

		CFrame = CFrame.new(
			fx + 9, floorY + 3.5, fz + 5.6
		),

		Color = Color3.fromRGB(20, 24, 34),

	})

	makePart(folder, {

		Size = Vector3.new(2.2, 0.15, 1),

		CFrame = CFrame.new(
			fx + 9, floorY + 2.8, fz + 4.6
		),

		Color = Color3.fromRGB(40, 44, 56),

	})

	-- Столб с камерой наблюдения

	makePart(folder, {

		Size = Vector3.new(0.5, 6, 0.5),

		CFrame = CFrame.new(
			fx - 11, floorY + 3, fz + 7
		),

		Color = Color3.fromRGB(60, 62, 70),

		Material = Enum.Material.Metal,

		CanCollide = true,

	})

	makePart(folder, {

		Size = Vector3.new(1.6, 0.7, 0.9),

		CFrame = CFrame.new(
			fx - 11, floorY + 6.2, fz + 6.6
		) * CFrame.Angles(math.rad(20), 0, 0),

		Color = Color3.fromRGB(45, 48, 58),

		Material = Enum.Material.Metal,

		CanCollide = false,

	})

	-- Вентиляция

	makePart(folder, {

		Size = Vector3.new(3, 2, 2),

		CFrame = CFrame.new(
			fx + 2, floorY + 1, fz + 9
		),

		Color = Color3.fromRGB(120, 124, 134),

		Material = Enum.Material.Metal,

		CanCollide = true,

	})

end

local function addLuxuryLights(folder, fx, fz, floorY)

	-- Напольные светильники

	for _, offset in ipairs({ -8, 5 }) do

		local lamp = makePart(folder, {

			Name = "TierLamp",

			Size = Vector3.new(0.5, 7, 0.5),

			CFrame = CFrame.new(
				fx + offset, floorY + 3.5, fz + 8.5
			),

			Color = Color3.fromRGB(55, 58, 68),

			Material = Enum.Material.Metal,

			CanCollide = true,

		})

		makePart(folder, {

			Name = "TierLampHead",

			Size = Vector3.new(1.4, 0.6, 1.4),

			CFrame = CFrame.new(
				fx + offset, floorY + 7.2, fz + 8.5
			),

			Color = Color3.fromRGB(255, 230, 170),

			Material = Enum.Material.Neon,

			CanCollide = false,

		})

		local light = Instance.new("PointLight")

		light.Color = Color3.fromRGB(255, 226, 170)

		light.Range = 16

		light.Brightness = 1.3

		light.Parent = lamp

	end

	-- Монеты

	for index = 1, 5 do

		makePart(folder, {

			Name = "Coin",

			Shape = Enum.PartType.Cylinder,

			Size = Vector3.new(0.22, 0.9, 0.9),

			CFrame = CFrame.new(
				fx - 1 + (index % 3) * 1.1,

				floorY + 0.12 + index * 0.04,

				fz + 7.2 + (index % 2) * 0.9

			) * CFrame.Angles(0, 0, math.rad(90)),

			Color = Color3.fromRGB(255, 200, 60),

			Material = Enum.Material.Metal,

			CanCollide = false,

		})

	end

end

local function addNeonSign(folder, fx, fz, floorY, ownerName, vip)

	-- Стойки

	for _, offset in ipairs({ -3, 3 }) do

		makePart(folder, {

			Size = Vector3.new(0.5, 6.4, 0.5),

			CFrame = CFrame.new(
				fx + offset, floorY + 3.2, fz + 8.5
			),

			Color = Color3.fromRGB(55, 58, 68),

			Material = Enum.Material.Metal,

			CanCollide = true,

		})

	end

	local board = makePart(folder, {

		Name = "NeonSign",

		Size = Vector3.new(7, 1.9, 0.4),

		CFrame = CFrame.new(
			fx, floorY + 7, fz + 8.5
		),

		Color = vip
			and Color3.fromRGB(60, 45, 10)
			or Color3.fromRGB(18, 22, 38),

		Material = Enum.Material.Metal,

		CanCollide = false,

	})

	local gui = Instance.new("SurfaceGui")

	gui.Name = "SignGui"

	gui.Face = Enum.NormalId.Front

	gui.CanvasSize = Vector2.new(700, 190)

	gui.LightInfluence = 0

	gui.Parent = board

	local title = Instance.new("TextLabel")

	title.Name = "Title"

	title.Size = UDim2.fromScale(1, 1)

	title.BackgroundTransparency = 1

	title.Text = vip
		and ("VIP · " .. (ownerName ~= "" and ownerName or "ГАРАЖ"))
		or (ownerName ~= "" and ownerName or "ГАРАЖ")

	title.TextColor3 = vip
		and Color3.fromRGB(255, 214, 68)
		or Color3.fromRGB(130, 240, 255)

	title.TextScaled = true

	title.Font = Enum.Font.GothamBlack

	title.Parent = gui

	-- Неоновая полоса под вывеской

	makePart(folder, {

		Name = "NeonStrip",

		Size = Vector3.new(7, 0.3, 0.3),

		CFrame = CFrame.new(
			fx, floorY + 5.9, fz + 8.5
		),

		Color = vip
			and Color3.fromRGB(255, 214, 68)
			or Color3.fromRGB(130, 240, 255),

		Material = Enum.Material.Neon,

		CanCollide = false,

	})

end

local function addElite(folder, fx, fz, floorY)

	-- Ковёр

	makePart(folder, {

		Name = "EliteRug",

		Size = Vector3.new(7, 0.07, 9),

		CFrame = CFrame.new(
			fx, floorY + 0.05, fz + 1
		),

		Color = Color3.fromRGB(140, 40, 60),

		Material = Enum.Material.Fabric,

		CanCollide = false,

	})

	-- Растение в кадке

	makePart(folder, {

		Size = Vector3.new(1.6, 1.4, 1.6),

		CFrame = CFrame.new(
			fx + 12.5, floorY + 0.7, fz + 1
		),

		Color = Color3.fromRGB(120, 80, 50),

		Material = Enum.Material.Concrete,

		CanCollide = true,

	})

	makePart(folder, {

		Shape = Enum.PartType.Ball,

		Size = Vector3.new(2.6, 2.6, 2.6),

		CFrame = CFrame.new(
			fx + 12.5, floorY + 2.9, fz + 1
		),

		Color = Color3.fromRGB(55, 140, 70),

		Material = Enum.Material.Grass,

		CanCollide = false,

	})

	-- Золотой трим (полоса)

	makePart(folder, {

		Name = "GoldTrim",

		Size = Vector3.new(10, 0.25, 0.3),

		CFrame = CFrame.new(
			fx - 1.5, floorY + 0.15, fz + 6.2
		),

		Color = Color3.fromRGB(255, 200, 60),

		Material = Enum.Material.Metal,

		CanCollide = false,

	})

end

local function addTrophy(folder, fx, fz, floorY)

	-- Постамент

	local pedestal = makePart(folder, {

		Size = Vector3.new(3, 1.6, 3),

		CFrame = CFrame.new(
			fx - 7.5, floorY + 0.8, fz - 0.8
		),

		Color = Color3.fromRGB(50, 52, 62),

		Material = Enum.Material.Marble,

		CanCollide = true,

	})

	-- Трофей: клон золотого унитаза

	local golden = Models:FindFirstChild("GoldenToilet")

	if golden then

		local trophy = golden:Clone()

		trophy.Name = "TierTrophy"

		for _, d in ipairs(trophy:GetDescendants()) do

			if d:IsA("BasePart") then

				d.Anchored = true

			end

		end

		if not trophy.PrimaryPart then

			trophy.PrimaryPart = trophy:FindFirstChildWhichIsA(
				"BasePart"
			)

		end

		trophy:PivotTo(
			CFrame.new(fx - 7.5, floorY + 1.65, fz - 0.8)
		)

		trophy.Parent = folder

	else

		-- Запасной вариант, если модели нет

		makePart(folder, {

			Size = Vector3.new(1.6, 1.6, 2),

			CFrame = CFrame.new(
				fx - 7.5, floorY + 2.4, fz - 0.8
			),

			Color = Color3.fromRGB(255, 205, 70),

			Material = Enum.Material.Metal,

			CanCollide = true,

		})

	end

	-- Подсветка трофея (на постаменте — Light
	-- работает только внутри BasePart)

	local spotlight = Instance.new("PointLight")

	spotlight.Color = Color3.fromRGB(255, 214, 68)

	spotlight.Range = 12

	spotlight.Brightness = 1.6

	spotlight.Parent = pedestal

end

--==================================================
-- ПЕРЕСТРОЙКА ДЕКОРА БАЗЫ
--==================================================

local function rebuild(base, level, vip, ownerName)

	local existing = base:FindFirstChild("TierDecor")

	if existing then

		existing:Destroy()

	end

	if level < 0 then

		return

	end

	local folder = Instance.new("Folder")

	folder.Name = "TierDecor"

	folder.Parent = base

	-- Якорь: зелёная площадка SELL (открытая
	-- зона перед гаражом) — по ней же высота пола.
	-- Если площадки нет, берём центр базы.

	local sell = base:FindFirstChild("SellZone")

	local fx

	local fz

	local floorY

	if sell then

		fx = sell.Position.X

		fz = sell.Position.Z

		floorY = sell.Position.Y + sell.Size.Y / 2

	else

		local cf, size = base:GetBoundingBox()

		fx = cf.Position.X

		fz = cf.Position.Z

		floorY = cf.Position.Y - size.Y / 2 + 0.5

	end

	-- Уровень 0: коробки и базовые декорации

	addBoxes(folder, fx, fz, floorY)

	if level >= 1 then

		addShelf(folder, fx, fz, floorY)

	end

	if level >= 2 then

		addWorkbench(folder, fx, fz, floorY)

	end

	if level >= 3 then

		addSafeTier(folder, fx, fz, floorY)

	end

	if level >= 4 then

		addTech(folder, fx, fz, floorY)

	end

	if level >= 5 then

		addLuxuryLights(folder, fx, fz, floorY)

		addNeonSign(
			folder, fx, fz, floorY, ownerName or "", vip
		)

	end

	if level >= 6 then

		addElite(folder, fx, fz, floorY)

	end

	if level >= 7 then

		addTrophy(folder, fx, fz, floorY)

	end

end

--==================================================
-- ПРОВЕРКА ВСЕХ БАЗ
--==================================================

local function refreshBase(base)

	local uid = base:GetAttribute("OwnerUserId") or 0

	if uid <= 0 then

		-- База никем не занята

		if state[base] then

			state[base] = nil

			rebuild(base, -1, false, "")

		end

		return

	end

	local folder = PlayerData:FindFirstChild(
		tostring(uid)
	)

	local stolen = folder
		and folder:FindFirstChild("TotalStolen")

	if not stolen then

		-- Владелец офлайн: оставляем прежний декор

		return

	end

	local level = tierLevel(stolen.Value)

	local player = Players:GetPlayerByUserId(uid)

	local vip = player ~= nil
		and player:GetAttribute("Premium_VIP") == true

	local ownerName = base:GetAttribute("OwnerName")
		or (player and player.Name)
		or ""

	local key = level

		.. "|"

		.. (vip and 1 or 0)

		.. "|"

		.. ownerName

	if state[base] == key then

		return

	end

	state[base] = key

	rebuild(base, level, vip, ownerName)

end

local function refreshAll()

	for _, base in ipairs(Bases:GetChildren()) do

		if base:IsA("Model") then

			refreshBase(base)

		end

	end

end

-- Первый запуск — после назначения баз

task.delay(6, refreshAll)

task.spawn(function()

	while true do

		task.wait(REFRESH_SECONDS)

		refreshAll()

	end

end)

--==================================================
-- ЗАПУСК
--==================================================

print("==========================================")

print("✅ GARAGE TIER VISUALS ЗАПУЩЕН")

print("✅ Пороги уровней:",
	table.concat(THRESHOLDS, " / "))

print("✅ Обновление каждые", REFRESH_SECONDS, "с")

print("==========================================")