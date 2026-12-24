local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

local knifeFolder = ReplicatedStorage:WaitForChild("KnifeSystem")
local attackEvent = knifeFolder:WaitForChild("AttackEvent")
local hitEffectEvent = knifeFolder:WaitForChild("HitEffectEvent")

local LMB_RANGE = 6.8
local RMB_RANGE = 5.8
local LMB_CD = 0.42
local RMB_CD = 0.90
local SWEEP_RADIUS = 0.85

local nextSwingTime = 0

-- Создаём минималистичный прицел по центру экрана (как в CS)
local function createCrosshair()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CSCrosshairGui"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = player:WaitForChild("PlayerGui")

	local center = Instance.new("Frame")
	center.Name = "Crosshair"
	center.Size = UDim2.new(0, 20, 0, 20)
	center.Position = UDim2.new(0.5, -10, 0.5, -10)
	center.BackgroundTransparency = 1
	center.Parent = gui

	local color = Color3.fromRGB(80, 255, 110)

	local function makeLine(size, pos)
		local f = Instance.new("Frame")
		f.Size = size
		f.Position = pos
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Parent = center
		return f
	end

	makeLine(UDim2.new(0, 2, 0, 6), UDim2.new(0.5, -1, 0, 0))   -- Верх
	makeLine(UDim2.new(0, 2, 0, 6), UDim2.new(0.5, -1, 1, -6))  -- Низ
	makeLine(UDim2.new(0, 6, 0, 2), UDim2.new(0, 0, 0.5, -1))   -- Лево
	makeLine(UDim2.new(0, 6, 0, 2), UDim2.new(1, -6, 0.5, -1))  -- Право

	return center
end

local crosshair = createCrosshair()

-- ===== Руки и нож от первого лица (как в CS) =====
-- Все позы заданы относительно камеры: X — вправо, Y — вверх, минус Z — вперёд.
-- pose(где кулак, куда смотрит лезвие, куда смотрит режущая кромка)
local function pose(position, blade, edge)
	blade = blade.Unit
	return CFrame.fromMatrix(position, edge:Cross(blade).Unit, blade)
end

local KNIFE_SCALE = 0.7 -- Размер ножа от первого лица относительно ножа в руке персонажа
local ARM_SIZE = Vector3.new(0.4, 1.12, 0.4) -- Квадратная рука: толщина и длина
local FIST_DEPTH = 0.15 -- Насколько рукоять утоплена в кулак

-- Стойка из CS: остриё к центру экрана, кромка вверх, нож повёрнут к игроку плоскостью
local RIGHT_IDLE = pose(Vector3.new(0.62, -0.36, -1.2), Vector3.new(-0.87, 0.4, -0.25), Vector3.yAxis)
local LEFT_FIST = Vector3.new(-0.68, -0.6, -1.15)
local LEFT_AWAY = Vector3.new(-1.5, -1.3, -0.9) -- Куда левая рука уходит на время удара
-- Локти остаются внизу за краем экрана, руки тянутся от них к кулакам
local RIGHT_ELBOW = Vector3.new(0.85, -1.35, -0.3)
local LEFT_ELBOW = Vector3.new(-0.95, -1.45, -0.3)

-- ===== Анимации ножа по образцу бабочки из CS:GO =====
-- Кадр: { время, кулак, куда лезвие, куда кромка, локоть, поворот ножа в пальцах в градусах }.
-- Последний кадр у всех анимаций — стойка. leftBack — когда возвращается левая рука
local IDLE_FIST, IDLE_BLADE, IDLE_EDGE = RIGHT_IDLE.Position, RIGHT_IDLE.UpVector, RIGHT_IDLE.LookVector

local DRAW = {
	leftBack = 0.15,
	{ 0, Vector3.new(0.75, -1.3, -1), Vector3.new(-0.6, 0.7, -0.25), Vector3.yAxis, RIGHT_ELBOW, -540 },
	{ 0.22, Vector3.new(0.58, -0.3, -1.2), Vector3.new(-0.8, 0.5, -0.25), Vector3.yAxis, RIGHT_ELBOW, -300 },
	{ 0.5, IDLE_FIST, IDLE_BLADE, IDLE_EDGE, RIGHT_ELBOW, 0 },
}

local SLASHES = {
	{ -- ЛКМ, первый удар: справа налево, нож улетает за левый нижний угол
		leftBack = 0.8,
		{ 0, Vector3.new(1.5, 0.1, -1.05), Vector3.new(0.75, 0.6, 0.3), Vector3.new(-0.35, 0.6, -0.7), Vector3.new(1.3, -1.1, -0.1), 0 },
		{ 0.035, Vector3.new(1, -0.1, -1.3), Vector3.new(0.7, 0.65, -0.3), Vector3.new(-0.5, 0.2, -0.85), Vector3.new(1.1, -1.2, -0.3), 0 },
		{ 0.07, Vector3.new(0.4, -0.3, -1.4), Vector3.new(0.55, 0.7, -0.45), Vector3.new(-0.6, -0.1, -0.8), Vector3.new(0.9, -1.3, -0.4), 0 },
		{ 0.1, Vector3.new(-0.25, -0.5, -1.3), Vector3.new(0.25, 0.6, -0.75), Vector3.new(-0.9, -0.2, -0.4), Vector3.new(0.6, -1.4, -0.4), 0 },
		{ 0.135, Vector3.new(-0.85, -0.8, -1.1), Vector3.new(-0.2, 0.55, -0.8), Vector3.new(-0.95, -0.2, 0.2), Vector3.new(0, -1.6, -0.3), 0 },
		{ 0.18, Vector3.new(-1.7, -1.4, -0.9), Vector3.new(-0.45, 0.45, -0.75), Vector3.new(-0.9, -0.4, 0.2), Vector3.new(-0.8, -2, -0.2), 0 },
		{ 0.5, Vector3.new(-0.3, -2, -1), Vector3.new(-0.85, 0.3, -0.4), Vector3.new(0.1, -0.2, -0.9), Vector3.new(0.4, -2.6, -0.3), 0 },
		{ 0.75, Vector3.new(0.3, -0.95, -1.25), Vector3.new(-0.95, 0.15, -0.25), Vector3.new(0.2, 0.3, -0.9), Vector3.new(0.8, -1.8, -0.3), 0 },
		{ 0.95, Vector3.new(0.5, -0.45, -1.2), Vector3.new(-0.9, 0.35, -0.15), Vector3.new(0.1, 0.8, -0.4), RIGHT_ELBOW, 0 },
		{ 1.15, IDLE_FIST, IDLE_BLADE, IDLE_EDGE, RIGHT_ELBOW, 0 },
	},
	{ -- ЛКМ, второй удар: обратным движением слева направо
		leftBack = 0.8,
		{ 0, Vector3.new(-1.6, -0.9, -1.1), Vector3.new(-0.8, 0, 0.6), Vector3.new(-0.6, 0.1, -0.75), Vector3.new(-0.5, -1.8, -0.2), 0 },
		{ 0.035, Vector3.new(-0.95, -0.6, -1.35), Vector3.new(-0.95, 0.1, 0.25), Vector3.new(-0.2, 0.4, -0.9), Vector3.new(0, -1.5, -0.4), 0 },
		{ 0.07, Vector3.new(-0.3, -0.4, -1.5), Vector3.new(-0.95, 0.2, 0.05), Vector3.new(0.05, 0.5, -0.85), Vector3.new(0.4, -1.4, -0.5), 0 },
		{ 0.1, Vector3.new(0.35, -0.35, -1.5), Vector3.new(-0.9, 0.4, -0.1), Vector3.new(0.2, 0.5, -0.85), Vector3.new(0.75, -1.35, -0.5), 0 },
		{ 0.135, Vector3.new(1, -0.45, -1.35), Vector3.new(-0.8, 0.4, -0.4), Vector3.new(0.5, 0.4, -0.75), Vector3.new(1.1, -1.35, -0.4), 0 },
		{ 0.18, Vector3.new(2.6, -1.1, -0.9), Vector3.new(-0.55, 0.3, -0.7), Vector3.new(0.7, 0, -0.7), Vector3.new(1.8, -1.6, -0.1), 0 },
		{ 0.5, Vector3.new(1.9, -2.3, -0.9), Vector3.new(-0.6, 0.2, -0.75), Vector3.new(0.6, 0, -0.75), Vector3.new(1.6, -2.6, -0.2), 0 },
		{ 0.75, Vector3.new(0.75, -0.95, -1.15), Vector3.new(-0.75, 0.65, 0.05), Vector3.new(0, 0.4, -0.9), Vector3.new(1.1, -1.9, -0.3), 0 },
		{ 0.95, Vector3.new(0.62, -0.48, -1.2), Vector3.new(-0.85, 0.5, -0.1), Vector3.new(0.1, 0.8, -0.4), RIGHT_ELBOW, 0 },
		{ 1.15, IDLE_FIST, IDLE_BLADE, IDLE_EDGE, RIGHT_ELBOW, 0 },
	},
}

-- ПКМ: размашистый удар снизу справа, нож замирает на мгновение и уходит вниз
local STAB = {
	leftBack = 0.75,
	{ 0, Vector3.new(1.7, -1.1, -1), Vector3.new(0.75, -0.2, 0.6), Vector3.new(0.6, 0.3, -0.7), Vector3.new(1.4, -1.8, -0.1), 0 },
	{ 0.035, Vector3.new(1, -0.7, -1.45), Vector3.new(0.8, -0.4, 0.35), Vector3.new(0.55, 0.4, -0.75), Vector3.new(1.1, -1.5, -0.4), 0 },
	{ 0.07, Vector3.new(0.2, -0.3, -1.55), Vector3.new(0.9, -0.35, 0), Vector3.new(0.3, 0.7, -0.65), Vector3.new(0.7, -1.4, -0.5), 0 },
	{ 0.105, Vector3.new(-0.5, -0.2, -1.55), Vector3.new(0.95, 0.1, -0.3), Vector3.new(-0.2, 0.85, -0.45), Vector3.new(0.3, -1.35, -0.6), 0 },
	{ 0.15, Vector3.new(-0.75, -0.22, -1.5), Vector3.new(0.75, 0.45, -0.5), Vector3.new(-0.6, 0.7, -0.35), Vector3.new(0.05, -1.35, -0.6), 0 },
	{ 0.34, Vector3.new(-0.85, -0.28, -1.47), Vector3.new(0.6, 0.6, -0.55), Vector3.new(-0.8, 0.5, -0.3), Vector3.new(0, -1.4, -0.6), 0 },
	{ 0.42, Vector3.new(-1.3, -1.1, -1.1), Vector3.new(0.5, 0.45, -0.75), Vector3.new(-0.85, 0, -0.5), Vector3.new(-0.5, -1.9, -0.3), 0 },
	{ 0.56, Vector3.new(-0.4, -1.9, -0.95), Vector3.new(-0.7, -0.3, 0.3), Vector3.new(-0.2, -0.3, -0.9), Vector3.new(0.3, -2.6, -0.3), 0 },
	{ 0.74, Vector3.new(0.35, -1.05, -1.2), Vector3.new(-0.85, -0.45, -0.1), Vector3.new(0, 0.3, -0.95), Vector3.new(0.8, -1.9, -0.3), 0 },
	{ 0.92, Vector3.new(0.6, -0.45, -1.2), Vector3.new(-0.9, 0.15, -0.35), Vector3.new(0.05, 0.9, -0.3), RIGHT_ELBOW, 0 },
	{ 1.1, IDLE_FIST, IDLE_BLADE, IDLE_EDGE, RIGHT_ELBOW, 0 },
}

-- ПКМ в спину: удар сверху, затем нож прокручивается в пальцах
local BACKSTAB = {
	leftBack = 0.75,
	{ 0, Vector3.new(1.7, 0.9, -0.7), Vector3.new(-0.4, -0.3, -0.85), Vector3.new(0, 0.9, -0.4), Vector3.new(1.9, -0.6, 0), 0 },
	{ 0.07, Vector3.new(1.05, 0.4, -0.95), Vector3.new(-0.65, -0.15, -0.75), Vector3.new(0.2, 0.9, -0.4), Vector3.new(1.4, -0.9, -0.2), 0 },
	{ 0.13, Vector3.new(0.42, 0.02, -1.35), Vector3.new(-0.8, -0.25, -0.55), Vector3.new(-0.2, 0.95, -0.15), Vector3.new(0.9, -1.1, -0.4), 0 },
	{ 0.2, Vector3.new(0.4, -0.1, -1.4), Vector3.new(-0.82, -0.12, -0.55), Vector3.new(-0.1, 1, -0.05), Vector3.new(0.9, -1.2, -0.4), 0 },
	{ 0.33, Vector3.new(0.45, -0.02, -1.35), Vector3.new(-0.8, -0.2, -0.55), Vector3.new(-0.1, 0.95, -0.15), Vector3.new(0.95, -1.1, -0.35), 0 },
	{ 0.45, Vector3.new(0.6, -0.05, -1.25), Vector3.new(-0.8, 0.05, -0.55), Vector3.new(0, 0.95, -0.1), Vector3.new(1, -1.15, -0.3), 0 },
	{ 0.75, Vector3.new(0.66, -0.3, -1.15), Vector3.new(-0.8, 0.35, -0.4), Vector3.new(0, 0.95, -0.1), RIGHT_ELBOW, -420 },
	{ 1, Vector3.new(0.63, -0.38, -1.2), IDLE_BLADE, IDLE_EDGE, RIGHT_ELBOW, -720 },
	{ 1.1, IDLE_FIST, IDLE_BLADE, IDLE_EDGE, RIGHT_ELBOW, -720 },
}

-- ===== Осмотр ножа на F: бабочка раскручивается, как в CS:GO =====
-- Кадр (30 кадров в секунду): { номер, нож X Y Z, поворот ножа (кватернион),
-- раскрытие передней и задней рукояти в градусах, кулак X Y Z, локоть X Y Z }.
-- Положения и повороты записаны в тысячных долях.
-- Звук: { время, запись из библиотеки Roblox, начало и конец нужного места в ней, громкость, скорость }
local INSPECT_FPS = 30
local INSPECTS = {
	{ -- Осмотр 1
		finishAt = 80,
		sounds = {
			{ 0.040, "9113648154", 5.251, 5.389, 2.85, 0.84 },
			{ 0.309, "9113648132", 2.729, 2.769, 1.19, 1 },
			{ 0.349, "9113648154", 5.253, 5.388, 2.72, 1 },
			{ 0.440, "12222216", 0.360, 0.560, 0.06, 2 },
			{ 0.555, "12222216", 0.360, 0.560, 0.17, 2 },
			{ 0.634, "9113648154", 5.253, 5.333, 3.66, 1 },
			{ 0.698, "9113648154", 0.669, 0.900, 1.07, 1.1 },
			{ 0.903, "9113647987", 3.767, 3.834, 1.02, 0.84 },
			{ 2.758, "9113648132", 3.933, 3.993, 1.14, 1.2 },
			{ 2.963, "9113647986", 8.452, 8.570, 3.17, 0.84 },
			{ 3.053, "12222216", 0.360, 0.560, 0.16, 2 },
			{ 3.242, "9113648132", 3.935, 3.989, 2.12, 1.1 },
			{ 3.302, "9113648154", 5.251, 5.389, 2.44, 0.84 },
			{ 3.477, "9113647986", 1.609, 1.676, 2.62, 0.84 },
			{ 3.527, "9113647998", 5.458, 5.577, 2.62, 1 },
		},
		{ 0, 620, -360, -1200, 328, -669, 436, 504, 0, 0, 620, -360, -1200, 850, -1350, -300 },
		{ 1, 562, -483, -1268, 229, -503, 369, 747, 0, 1, 623, -391, -1249, 889, -1318, -310 },
		{ 2, 455, -617, -1374, -40, -50, 523, 850, 0, 9, 654, -480, -1335, 980, -1258, -313 },
		{ 3, 348, -628, -1380, -162, 395, 427, 797, -5, 32, 674, -463, -1349, 1093, -1162, -323 },
		{ 4, 295, -538, -1355, -295, 706, 249, 594, -5, 55, 669, -433, -1365, 1177, -1075, -351 },
		{ 5, 28, -301, -1328, -16, 886, 94, 454, -42, 64, 567, -272, -1378, 1121, -1040, -485 },
		{ 6, -6, -209, -1191, -44, 894, -243, 373, -74, 71, 595, -235, -1373, 1139, -1027, -497 },
		{ 7, 63, 35, -1095, 75, 813, -495, 297, -100, 77, 655, -213, -1370, 1156, -1022, -484 },
		{ 8, 300, 293, -1032, 156, 709, -677, 123, -119, 85, 721, -207, -1372, 1174, -1022, -466 },
		{ 9, 618, 392, -1006, 135, 656, -739, -71, -125, 98, 773, -207, -1374, 1188, -1024, -451 },
		{ 10, 814, 371, -1118, 95, 581, -787, -182, -126, 145, 809, -279, -1394, 1200, -1051, -424 },
		{ 11, 898, 252, -1335, 112, 416, -874, -225, -126, 180, 821, -437, -1418, 1206, -1115, -378 },
		{ 12, 886, 125, -1434, 138, 334, -914, -185, -126, 180, 838, -559, -1422, 1202, -1178, -339 },
		{ 13, 837, -11, -1515, 178, 270, -942, -90, -126, 180, 866, -665, -1417, 1192, -1237, -296 },
		{ 14, 754, 11, -1434, 271, 377, -883, 72, -125, 142, 914, -652, -1394, 1149, -1307, -296 },
		{ 15, 558, -31, -1382, 296, 495, -789, 212, -117, 132, 882, -633, -1378, 1117, -1348, -318 },
		{ 16, 220, -57, -1178, 407, 681, -550, 261, -119, 130, 771, -534, -1331, 1082, -1365, -382 },
		{ 17, 173, -338, -1371, 239, 803, 17, 546, -46, 146, 685, -538, -1325, 1048, -1381, -404 },
		{ 18, 92, -411, -1536, 292, 456, 211, 814, -33, 104, 574, -560, -1338, 1016, -1377, -429 },
		{ 19, 32, -640, -1519, 52, 376, 214, 900, -26, 62, 476, -624, -1365, 994, -1373, -437 },
		{ 20, 18, -695, -1500, -47, 298, 224, 927, -19, 37, 424, -668, -1372, 959, -1398, -439 },
		{ 21, 18, -729, -1473, -138, 254, 216, 933, -13, 39, 401, -707, -1374, 939, -1423, -431 },
		{ 22, 50, -601, -1437, -174, 227, 186, 940, -7, 42, 420, -627, -1365, 977, -1355, -443 },
		{ 23, 69, -506, -1399, -191, 228, 124, 947, -3, 43, 423, -598, -1351, 986, -1341, -445 },
		{ 24, 99, -403, -1360, -187, 258, 45, 947, 0, 45, 429, -565, -1335, 998, -1323, -446 },
		{ 26, 177, -223, -1298, -107, 361, -140, 916, -2, 56, 438, -494, -1300, 1026, -1280, -447 },
		{ 27, 208, -155, -1275, -54, 399, -226, 887, -5, 52, 439, -461, -1284, 1037, -1258, -448 },
		{ 28, 230, -107, -1264, -3, 414, -286, 864, -8, 42, 445, -437, -1273, 1048, -1240, -448 },
		{ 29, 237, -82, -1263, 37, 413, -313, 854, -11, 32, 452, -423, -1268, 1056, -1230, -447 },
		{ 31, 242, -70, -1265, 54, 410, -325, 850, -12, 28, 456, -416, -1268, 1060, -1223, -448 },
		{ 49, 247, -68, -1266, 57, 409, -327, 850, -12, 28, 458, -415, -1268, 1060, -1224, -447 },
		{ 64, 228, -73, -1264, 60, 410, -299, 860, -12, 28, 456, -410, -1267, 1062, -1217, -449 },
		{ 80, 241, -71, -1265, 54, 411, -324, 850, -12, 28, 455, -416, -1268, 1060, -1223, -448 },
	},
	{ -- Осмотр 2
		finishAt = 92,
		sounds = {
			{ 0.025, "9113648154", 5.251, 5.389, 2.91, 0.84 },
			{ 0.279, "9113648139", 0.958, 1.113, 2.03, 1.2 },
			{ 0.370, "12222216", 0.360, 0.560, 0.06, 2 },
			{ 0.544, "9113648154", 2.983, 3.193, 1.43, 1 },
			{ 0.818, "9113648139", 8.628, 8.702, 3.74, 0.92 },
			{ 0.878, "9113648154", 2.983, 3.176, 1.68, 0.92 },
			{ 1.137, "9113647987", 3.767, 3.834, 1.02, 0.84 },
			{ 3.158, "9113647986", 8.394, 8.452, 1.96, 0.84 },
			{ 3.218, "12222216", 0.360, 0.560, 0.16, 2 },
			{ 3.448, "9113647986", 8.452, 8.528, 3.14, 0.84 },
			{ 3.527, "9113647986", 1.609, 1.676, 2.66, 0.84 },
			{ 3.572, "9113648132", 2.766, 2.974, 1.80, 1.1 },
			{ 3.752, "9113648154", 8.226, 8.306, 2.13, 1 },
			{ 3.792, "9113647998", 5.460, 5.591, 2.22, 1.2 },
		},
		{ 0, 620, -360, -1200, 328, -669, 436, 504, 0, 0, 620, -360, -1200, 850, -1350, -300 },
		{ 1, 588, -449, -1306, 232, -586, 513, 583, 0, 0, 626, -417, -1278, 880, -1324, -317 },
		{ 2, 519, -590, -1389, -48, -180, 569, 801, 0, 9, 651, -450, -1322, 968, -1265, -323 },
		{ 3, 399, -663, -1407, -203, 312, 508, 776, -5, 32, 671, -445, -1346, 1087, -1162, -330 },
		{ 4, 295, -536, -1384, -212, 731, 316, 567, -5, 55, 669, -433, -1365, 1177, -1075, -351 },
		{ 5, 304, -109, -1297, -114, 849, 19, 515, -6, 54, 618, -318, -1373, 1176, -1037, -443 },
		{ 6, 346, -14, -1363, 111, 725, -8, 680, -4, 102, 632, -281, -1377, 1179, -1029, -465 },
		{ 7, 530, 127, -1366, 215, 586, -271, 733, -7, 176, 698, -252, -1379, 1169, -1046, -463 },
		{ 8, 669, 520, -1357, 626, 270, -689, 245, -94, 181, 724, -258, -1384, 1174, -1049, -455 },
		{ 9, 859, 543, -1344, 663, 104, -741, 25, -123, 174, 752, -269, -1384, 1179, -1059, -443 },
		{ 10, 944, 521, -1388, 661, 44, -749, 24, -124, 182, 778, -284, -1382, 1183, -1071, -430 },
		{ 11, 890, 531, -1366, 670, 109, -734, 36, -124, 182, 787, -290, -1383, 1188, -1071, -424 },
		{ 12, 632, 524, -1270, 623, 313, -714, 60, -124, 182, 750, -285, -1386, 1181, -1063, -438 },
		{ 13, 306, 387, -1156, 498, 536, -675, 99, -124, 182, 673, -283, -1387, 1158, -1060, -465 },
		{ 14, 57, 157, -1097, 316, 705, -610, 177, -120, 161, 595, -290, -1387, 1135, -1058, -489 },
		{ 15, -50, -59, -1117, 126, 796, -525, 274, -108, 113, 555, -305, -1394, 1127, -1052, -496 },
		{ 16, -81, -270, -1219, 13, 830, -363, 423, -92, 65, 567, -293, -1393, 1137, -1036, -492 },
		{ 17, 32, -289, -1270, -66, 855, -246, 451, -76, 44, 617, -261, -1388, 1153, -1024, -482 },
		{ 18, 321, -247, -1231, -241, 951, -87, 176, -57, 48, 687, -228, -1381, 1170, -1019, -469 },
		{ 19, 548, -169, -1336, -280, 893, 235, -264, -35, 58, 743, -210, -1376, 1181, -1019, -458 },
		{ 20, 662, -42, -1380, -208, 701, 547, -408, -24, 66, 755, -205, -1379, 1182, -1018, -458 },
		{ 21, 704, 51, -1374, -361, 264, 680, -581, -33, 69, 707, -217, -1386, 1169, -1017, -472 },
		{ 22, 643, 58, -1259, -211, -89, 721, -655, -15, 71, 643, -240, -1391, 1153, -1022, -486 },
		{ 23, 625, 12, -1098, 52, -359, 703, -612, 11, 71, 614, -268, -1396, 1142, -1037, -490 },
		{ 24, 581, -34, -1088, 101, -361, 657, -654, 21, 61, 621, -317, -1402, 1139, -1071, -478 },
		{ 25, 500, -131, -1169, 147, -213, 395, -882, 24, 71, 627, -378, -1408, 1135, -1112, -463 },
		{ 26, 339, -218, -1215, 183, -78, 247, -948, 17, 62, 566, -428, -1406, 1115, -1142, -468 },
		{ 27, 240, -367, -1297, 122, 125, 183, -967, 5, 43, 540, -529, -1400, 1098, -1217, -447 },
		{ 28, 183, -543, -1347, 77, 234, 79, -966, -1, 24, 520, -639, -1392, 1080, -1296, -420 },
		{ 29, 139, -707, -1394, 49, 266, -22, -962, 0, 11, 506, -702, -1387, 1071, -1336, -402 },
		{ 30, 134, -754, -1402, 84, 192, -106, -972, 0, 4, 498, -722, -1385, 1055, -1356, -396 },
		{ 31, 108, -762, -1409, 127, 128, -141, -973, 0, 0, 468, -728, -1382, 1023, -1377, -402 },
		{ 32, 65, -727, -1406, 149, 39, -143, -978, 0, -1, 427, -711, -1380, 996, -1377, -420 },
		{ 33, 44, -662, -1400, 160, -41, -113, -980, 0, -2, 406, -684, -1375, 984, -1368, -433 },
		{ 34, 44, -577, -1389, 158, -115, -61, -979, 0, -2, 401, -651, -1365, 982, -1356, -440 },
		{ 36, 96, -387, -1344, 122, -248, 71, -958, 0, 2, 412, -576, -1334, 997, -1324, -447 },
		{ 38, 174, -218, -1296, 49, -354, 203, -912, -3, 12, 431, -495, -1299, 1024, -1279, -448 },
		{ 40, 229, -106, -1266, -23, -406, 298, -863, -9, 23, 447, -437, -1273, 1049, -1241, -447 },
		{ 41, 237, -81, -1263, -44, -411, 318, -853, -11, 27, 452, -423, -1268, 1056, -1230, -447 },
		{ 43, 242, -70, -1265, -54, -410, 325, -850, -12, 28, 456, -416, -1268, 1060, -1223, -448 },
		{ 61, 247, -68, -1266, -57, -409, 327, -850, -12, 28, 458, -415, -1268, 1060, -1224, -447 },
		{ 76, 227, -73, -1264, -60, -410, 299, -860, -12, 28, 456, -410, -1267, 1062, -1217, -449 },
		{ 92, 241, -71, -1265, -54, -411, 324, -850, -12, 28, 455, -416, -1268, 1060, -1223, -448 },
	},
	{ -- Осмотр 3, самый длинный
		finishAt = 102,
		sounds = {
			{ 0.025, "9113647986", 8.452, 8.536, 3.15, 0.84 },
			{ 0.075, "12222216", 0.360, 0.560, 0.17, 2 },
			{ 0.200, "9113647986", 8.451, 8.643, 2.73, 1.1 },
			{ 0.364, "9113647986", 8.451, 8.681, 3.12, 1.1 },
			{ 0.683, "9113648154", 5.253, 5.388, 1.53, 1 },
			{ 0.943, "9113647986", 8.451, 8.659, 2.85, 1.1 },
			{ 1.050, "12222216", 0.360, 0.560, 0.04, 2 },
			{ 1.167, "9113648132", 0.294, 0.339, 1.55, 1 },
			{ 1.247, "9113647998", 5.460, 5.691, 3.34, 1.1 },
			{ 1.541, "9113647987", 3.767, 3.834, 0.99, 0.84 },
			{ 3.548, "9113647998", 5.431, 5.460, 1.43, 0.84 },
			{ 3.553, "12222216", 0.360, 0.560, 0.17, 2 },
			{ 3.678, "9113647986", 8.452, 8.549, 3.12, 0.84 },
			{ 3.902, "9113648154", 8.225, 8.345, 2.90, 1.2 },
			{ 4.172, "9113647998", 5.458, 5.537, 2.93, 1 },
			{ 4.232, "9113647998", 5.460, 5.579, 2.22, 1.2 },
		},
		{ 0, 620, -360, -1200, 328, -669, 436, 504, 0, 0, 620, -360, -1200, 850, -1350, -300 },
		{ 1, 588, -449, -1306, 232, -586, 513, 583, 0, 0, 626, -417, -1278, 880, -1324, -317 },
		{ 2, 519, -590, -1389, -48, -180, 569, 801, 0, 9, 651, -450, -1322, 968, -1265, -323 },
		{ 3, 399, -663, -1407, -203, 312, 508, 776, -5, 32, 671, -445, -1346, 1087, -1162, -330 },
		{ 4, 294, -536, -1386, -199, 707, 319, 599, -5, 55, 669, -433, -1365, 1177, -1075, -351 },
		{ 5, 260, -388, -1370, -58, 953, 77, 286, -8, 60, 666, -404, -1394, 1204, -1041, -396 },
		{ 6, 329, -258, -1350, 44, 996, 63, -35, -13, 62, 707, -323, -1403, 1204, -1024, -428 },
		{ 7, 529, -168, -1344, -81, 924, 220, -303, -18, 64, 751, -240, -1388, 1193, -1018, -445 },
		{ 8, 681, -14, -1377, -254, 659, 445, -551, -24, 66, 755, -205, -1379, 1182, -1018, -458 },
		{ 9, 697, 62, -1368, -212, 401, 668, -590, -33, 68, 715, -218, -1386, 1169, -1021, -470 },
		{ 10, 701, 121, -1250, -204, -89, 752, -620, -13, 70, 669, -241, -1392, 1155, -1031, -480 },
		{ 11, 653, 60, -1091, 53, -368, 730, -574, 11, 71, 628, -269, -1396, 1144, -1042, -487 },
		{ 12, 566, 17, -1039, 219, -477, 620, -583, 18, 61, 592, -293, -1398, 1134, -1051, -492 },
		{ 13, 467, -34, -1016, 365, -529, 480, -597, 22, 63, 566, -304, -1396, 1128, -1054, -495 },
		{ 14, 403, -66, -1017, 525, -526, 318, -589, 24, 68, 555, -302, -1392, 1127, -1051, -497 },
		{ 15, 380, -52, -1048, 675, -497, 190, -512, 24, 71, 571, -282, -1386, 1134, -1042, -494 },
		{ 16, 447, 38, -1156, 808, -512, 20, -291, 24, 70, 618, -251, -1379, 1148, -1032, -485 },
		{ 17, 503, 151, -1303, 827, -524, -201, 39, 24, 69, 683, -225, -1375, 1166, -1025, -472 },
		{ 18, 611, 169, -1368, 766, -483, -321, 278, 24, 68, 742, -208, -1373, 1181, -1021, -459 },
		{ 19, 774, 235, -1319, 696, -483, -479, 231, 10, 47, 785, -202, -1373, 1192, -1019, -448 },
		{ 20, 914, 197, -1338, 563, -430, -649, 276, -24, 12, 788, -191, -1383, 1194, -1001, -451 },
		{ 21, 882, 200, -1365, 431, -218, -786, 387, -33, 9, 720, -235, -1397, 1171, -1023, -467 },
		{ 22, 733, 137, -1281, 176, 48, -850, 495, -13, 31, 656, -281, -1405, 1147, -1052, -480 },
		{ 23, 647, 72, -1119, -78, 351, -737, 572, 11, 61, 602, -323, -1410, 1124, -1078, -490 },
		{ 24, 531, 11, -1058, -228, 473, -639, 562, 18, 61, 560, -353, -1411, 1105, -1100, -497 },
		{ 25, 413, -69, -1032, -347, 545, -502, 575, 22, 63, 528, -368, -1408, 1091, -1112, -503 },
		{ 26, 335, -121, -1038, -521, 545, -313, 578, 24, 68, 514, -369, -1404, 1087, -1114, -506 },
		{ 27, 313, -116, -1077, -676, 497, -187, 511, 24, 71, 529, -345, -1396, 1095, -1102, -503 },
		{ 28, 378, -25, -1171, -811, 508, -16, 289, 24, 70, 580, -303, -1387, 1116, -1082, -494 },
		{ 29, 455, 99, -1346, -831, 516, 204, -42, 24, 69, 652, -261, -1381, 1144, -1059, -480 },
		{ 30, 544, 174, -1401, -772, 472, 318, -283, 24, 68, 721, -227, -1375, 1169, -1039, -464 },
		{ 31, 707, 262, -1364, -707, 466, 476, -235, 10, 47, 773, -207, -1374, 1188, -1024, -451 },
		{ 32, 858, 213, -1396, -712, 411, 465, -328, -13, 34, 807, -262, -1387, 1194, -1054, -432 },
		{ 33, 656, 132, -1397, -401, 129, 685, -595, 24, 60, 766, -310, -1401, 1176, -1079, -436 },
		{ 34, 534, -8, -1274, -123, -110, 600, -783, 24, 68, 702, -347, -1407, 1156, -1098, -448 },
		{ 35, 484, -129, -1173, 147, -213, 394, -882, 24, 71, 627, -379, -1408, 1135, -1112, -463 },
		{ 36, 335, -214, -1189, 180, -86, 276, -940, 17, 62, 566, -427, -1406, 1114, -1142, -468 },
		{ 37, 235, -359, -1249, 116, 116, 197, -967, 5, 43, 534, -522, -1401, 1096, -1210, -452 },
		{ 38, 180, -540, -1346, 76, 231, 78, -967, -1, 24, 517, -636, -1392, 1080, -1293, -422 },
		{ 39, 139, -707, -1394, 49, 266, -22, -962, 0, 11, 506, -702, -1387, 1071, -1336, -402 },
		{ 40, 134, -754, -1402, 84, 192, -106, -972, 0, 4, 498, -722, -1385, 1055, -1356, -396 },
		{ 41, 108, -762, -1409, 127, 128, -142, -973, 0, 0, 468, -727, -1382, 1023, -1377, -402 },
		{ 42, 65, -728, -1406, 149, 39, -143, -978, 0, -1, 427, -711, -1380, 996, -1377, -420 },
		{ 43, 44, -662, -1400, 160, -41, -113, -980, 0, -2, 406, -684, -1375, 984, -1368, -433 },
		{ 44, 44, -577, -1389, 158, -115, -61, -979, 0, -2, 401, -651, -1365, 982, -1356, -441 },
		{ 46, 96, -387, -1344, 122, -248, 71, -958, 0, 2, 412, -576, -1334, 997, -1324, -447 },
		{ 48, 174, -218, -1296, 49, -354, 203, -912, -3, 12, 431, -496, -1299, 1024, -1280, -448 },
		{ 50, 229, -106, -1266, -23, -406, 298, -863, -9, 23, 447, -437, -1273, 1049, -1241, -447 },
		{ 51, 237, -81, -1263, -44, -411, 318, -853, -11, 27, 452, -423, -1268, 1056, -1230, -447 },
		{ 53, 242, -70, -1265, -54, -410, 325, -850, -12, 28, 456, -416, -1268, 1060, -1223, -448 },
		{ 71, 247, -68, -1266, -57, -409, 327, -850, -12, 28, 458, -415, -1268, 1060, -1224, -447 },
		{ 86, 227, -73, -1264, -60, -410, 299, -860, -12, 28, 456, -410, -1267, 1062, -1217, -449 },
		{ 102, 241, -71, -1265, -54, -411, 324, -850, -12, 28, 455, -416, -1268, 1060, -1223, -448 },
	},
}
-- Последний прокрут и возврат в стойку у всех осмотров одинаковые
local INSPECT_FINISH = {
	{ 1, 242, -70, -1265, 54, 410, -325, 850, -12, 28, 456, -416, -1268, 1060, -1223, -448 },
	{ 2, 183, -128, -1280, 32, 407, -268, 873, -12, 28, 441, -443, -1271, 1044, -1245, -446 },
	{ 3, 62, -282, -1303, -41, 417, -131, 899, -10, 28, 402, -499, -1275, 1008, -1293, -443 },
	{ 4, -32, -457, -1306, -152, 452, 12, 879, -8, 28, 352, -552, -1277, 965, -1339, -443 },
	{ 5, -61, -531, -1303, -234, 502, 76, 829, -6, 29, 325, -577, -1280, 938, -1363, -446 },
	{ 6, -3, -451, -1321, -213, 529, 58, 819, -4, 31, 359, -546, -1286, 936, -1359, -451 },
	{ 7, 134, -278, -1339, -82, 536, 8, 840, -2, 39, 439, -482, -1286, 948, -1344, -456 },
	{ 8, 310, -117, -1314, 106, 574, -52, 810, -1, 54, 521, -425, -1278, 971, -1327, -457 },
	{ 9, 456, -48, -1275, 251, 643, -119, 714, 0, 72, 570, -402, -1281, 997, -1310, -454 },
	{ 10, 576, -39, -1261, 317, 707, -190, 603, 1, 98, 609, -403, -1295, 1034, -1290, -444 },
	{ 11, 649, -52, -1259, 358, 737, -253, 514, 0, 123, 631, -421, -1307, 1054, -1287, -435 },
	{ 12, 606, 8, -1245, 438, 682, -399, 429, -22, 137, 623, -457, -1320, 1046, -1307, -432 },
	{ 13, 530, 158, -1255, 556, 502, -572, 335, -64, 148, 622, -496, -1331, 1040, -1329, -425 },
	{ 14, 415, 238, -1318, 670, 321, -611, 273, -106, 145, 622, -530, -1340, 1035, -1350, -418 },
	{ 15, 201, 169, -1391, 755, 281, -520, 284, -131, 159, 614, -553, -1344, 1027, -1365, -416 },
	{ 16, -61, -84, -1502, 745, 396, -331, 423, -131, 179, 589, -568, -1346, 1014, -1376, -420 },
	{ 17, -181, -411, -1630, 681, 499, -91, 529, -126, 168, 548, -584, -1348, 996, -1386, -428 },
	{ 18, -110, -757, -1729, 450, 557, 122, 687, -105, 162, 505, -608, -1351, 976, -1400, -434 },
	{ 19, 160, -926, -1675, 26, 431, 378, 819, -56, 129, 475, -630, -1354, 958, -1412, -433 },
	{ 20, 407, -815, -1500, -333, 260, 583, 694, 0, 102, 462, -646, -1354, 946, -1420, -427 },
	{ 21, 417, -812, -1484, -276, 195, 640, 690, 0, 58, 458, -656, -1353, 935, -1427, -417 },
	{ 22, 415, -801, -1455, -164, 97, 699, 690, 0, 0, 461, -660, -1351, 927, -1429, -405 },
	{ 23, 420, -792, -1427, -36, -65, 711, 699, 0, 0, 470, -659, -1347, 919, -1431, -392 },
	{ 25, 438, -768, -1380, 73, -234, 660, 710, 0, 0, 496, -645, -1334, 903, -1427, -363 },
	{ 28, 474, -704, -1322, 139, -372, 606, 689, 0, 0, 531, -595, -1308, 877, -1412, -325 },
	{ 33, 546, -523, -1234, 257, -567, 506, 597, 0, 0, 569, -453, -1246, 841, -1372, -300 },
	{ 38, 598, -408, -1209, 312, -641, 452, 536, 0, 0, 603, -383, -1213, 845, -1355, -300 },
	{ 43, 620, -360, -1201, 328, -669, 436, 504, 0, 0, 620, -360, -1200, 850, -1350, -300 },
}
local INSPECT_LEFT_BACK = 30 -- На каком кадре последнего прокрута возвращается левая рука

-- Из чего состоит бабочка. Числа ниже — в долях от модели, нож длиной 13.14 единицы.
-- Ноль — петля передней рукояти, первое число — вдоль лезвия, второе — к обуху
local KNIFE_UNITS = 13.14
local GRIP_OFFSET = Vector3.new(0, 2.294, 0.306) -- От кулака до петли передней рукояти
local HINGES = { Front = Vector3.zero, Rear = Vector3.new(0, 0.413, -0.67) }

-- Запасной раскрывающийся нож: { деталь, начало бруска, конец бруска, ширина, толщина }
local SPARE_KNIFE = {
	{ "Blade", -0.7, -0.3, 0.4, -0.35, 0.5, 0.2 }, { "Blade", 0.1, -0.9, 0.45, -1.4, 0.16, 0.16 },
	{ "Blade", 0.3, -0.3, 1.5, -0.3, 0.98, 0.14 }, { "Blade", 1.4, -0.33, 3, -0.38, 0.92, 0.13 },
	{ "Blade", 2.9, -0.39, 4.5, -0.46, 1.08, 0.13 }, { "Blade", 4.3, -0.48, 5.5, -0.6, 0.95, 0.13 },
	{ "Blade", 5.3, -0.55, 6.2, -0.42, 0.62, 0.11 }, { "Blade", 6, -0.4, 6.51, -0.12, 0.3, 0.09 },
	{ "Front", -6.55, -0.9, -5.3, -0.45, 0.62, 0.62 }, { "Front", -5.5, -0.5, -4.2, -0.08, 0.7, 0.64 },
	{ "Front", -4.4, -0.12, -2.9, 0.1, 0.64, 0.64 }, { "Front", -3.1, 0.1, -1.7, 0.14, 0.58, 0.64 },
	{ "Front", -1.9, 0.14, -0.6, 0, 0.42, 0.62 }, { "Front", -0.8, 0, 0.3, 0, 0.4, 0.66 },
	{ "Rear", -6.2, -1.42, -5.1, -1.08, 0.55, 0.62 }, { "Rear", -5.3, -1.15, -3.9, -0.68, 0.68, 0.64 },
	{ "Rear", -4.1, -0.72, -2.7, -0.5, 0.6, 0.64 }, { "Rear", -2.9, -0.5, -1.5, -0.48, 0.54, 0.64 },
	{ "Rear", -1.7, -0.48, -0.4, -0.66, 0.42, 0.62 }, { "Rear", -0.6, -0.65, 0.72, -0.66, 0.36, 0.66 },
	{ "Rear", -6.5, -0.95, -5.8, -1.6, 0.12, 0.3 },
}

local viewmodel = Instance.new("Model")
viewmodel.Name = "KnifeViewmodel"

local armPieces = {} -- {part, offset, isLeft}
local knifePieces = {} -- {part, offset}
local foldingPieces = {} -- {part, offset, group}, копия ножа, у которой раскрываются рукояти
local isFoldingLoaded = false -- Можно ли держать эту копию в руке постоянно, а не только на осмотре
local knifeUnit = 1 -- Сколько студов в единице модели
local shownTool, shownMeshes = nil, 0
local shownByOthers = 0 -- Сколько кадров подряд чужой скрипт возвращает настоящий нож
local shownCharacter, shownColor, shownShirt, shownGear = nil, nil, nil, 0
local animation, animationStart = nil, 0
local nextSlash = 1
local inspect, inspectStart, inspectSound, inspectFrom = nil, 0, 1, nil
local lastPose = nil

-- Детали перед камерой нужны только для вида, без физики
local function addToView(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = viewmodel
end

local function clearPieces(pieces)
	for _, piece in ipairs(pieces) do
		piece.part:Destroy()
	end
	table.clear(pieces)
end

-- Рукава и перчатки из модели команды (их надевает CoreMatchManager)
local function getArmGear(char, armName)
	local gear = char:FindFirstChild("Gear")
	local folder = gear and gear:FindFirstChild(armName)
	return folder and folder:GetChildren() or {}
end

-- Стандартные квадратные руки Roblox, одинаковые у всех при любом аватаре.
-- Цвет, рукава и перчатки берём у персонажа. Рубашку, если она есть, Roblox накладывает
-- по имени детали, и только когда рядом в модели есть Humanoid
local function rebuildArms(char, armColor, shirt)
	clearPieces(armPieces)
	for _, className in ipairs({ "Humanoid", "Shirt" }) do
		local old = viewmodel:FindFirstChildOfClass(className)
		if old then
			old:Destroy()
		end
	end

	local viewHumanoid = Instance.new("Humanoid")
	viewHumanoid.RigType = Enum.HumanoidRigType.R6
	viewHumanoid.EvaluateStateMachine = false
	viewHumanoid.RequiresNeck = false
	viewHumanoid.BreakJointsOnDeath = false
	viewHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	viewHumanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	viewHumanoid.Parent = viewmodel

	-- Смещение считается от центра кулака
	local offset = CFrame.new(0, ARM_SIZE.Y / 2 - FIST_DEPTH, 0)
	for _, name in ipairs({ "Right Arm", "Left Arm" }) do
		local arm = Instance.new("Part")
		arm.Name = name
		arm.Size = ARM_SIZE
		arm.Color = armColor
		addToView(arm)
		table.insert(armPieces, { part = arm, offset = offset, isLeft = name == "Left Arm" })

		-- Снаряжение ужимаем так же, как руку: у персонажа она размером 1 x 2 x 1
		local scale = ARM_SIZE / Vector3.new(1, 2, 1)
		for _, item in ipairs(getArmGear(char, name)) do
			local attachment = item:FindFirstChild("GearAttachment")
			if attachment then
				local place = attachment.CFrame:Inverse()
				local copy = item:Clone()
				copy:ClearAllChildren()
				copy.Size = item.Size * scale
				copy.LocalTransparencyModifier = 0
				addToView(copy)
				table.insert(armPieces, {
					part = copy,
					offset = offset * CFrame.new(place.Position * scale) * place.Rotation,
					isLeft = name == "Left Arm",
				})
			end
		end
	end

	if shirt then
		shirt:Clone().Parent = viewmodel
	end
end

-- Рука тянется от локтя к кулаку, верхняя сторона повёрнута вверх экрана
local function getArmFrame(fist, elbow, up)
	local towardElbow = (elbow - fist).Unit
	return CFrame.fromMatrix(fist, towardElbow:Cross(-up).Unit, towardElbow)
end

-- Настоящий нож от первого лица прячем только у себя, другие игроки его видят.
-- Прежнюю прозрачность запоминаем, чтобы вернуть её и чтобы копия осталась видимой
local function setKnifeHidden(mesh, isHidden)
	local transparency = mesh:GetAttribute("ShownTransparency")
	if isHidden and not transparency then
		mesh:SetAttribute("ShownTransparency", mesh.Transparency)
		mesh.Transparency = 1
	elseif not isHidden and transparency then
		mesh.Transparency = transparency
		mesh:SetAttribute("ShownTransparency", nil)
	end
	mesh.LocalTransparencyModifier = isHidden and 1 or 0
end

local function getKnifeMeshes(tool)
	local meshes = {}
	for _, item in ipairs(tool:GetDescendants()) do
		if item:IsA("BasePart") and (item.Transparency < 1 or item:GetAttribute("ShownTransparency")) then
			table.insert(meshes, item)
		end
	end
	return meshes
end

-- ===== Раскрытие рукоятей =====
-- Крайние точки детали в осях ножа
local function getExtents(offset, size)
	local right, up, look = offset.RightVector * size.X, offset.UpVector * size.Y, offset.LookVector * size.Z
	local half = Vector3.new(
		math.abs(right.X) + math.abs(up.X) + math.abs(look.X),
		math.abs(right.Y) + math.abs(up.Y) + math.abs(look.Y),
		math.abs(right.Z) + math.abs(up.Z) + math.abs(look.Z)
	) / 2
	return offset.Position - half, offset.Position + half
end

-- Запасной нож из брусков: он появляется в руке только на время осмотра,
-- если сервер не смог разделить настоящую модель
local function buildSpareKnife(unit)
	local sample = knifePieces[1].part
	for _, bar in ipairs(SPARE_KNIFE) do
		local from = (Vector3.new(0, bar[2], bar[3]) + GRIP_OFFSET) * unit
		local to = (Vector3.new(0, bar[4], bar[5]) + GRIP_OFFSET) * unit
		local along = (to - from).Unit

		local part = Instance.new("Part")
		part.Name = "SpareKnife"
		part.Size = Vector3.new(bar[7] * unit, (to - from).Magnitude, bar[6] * unit)
		part.Color = sample.Color
		part.Material = Enum.Material.Metal
		addToView(part)
		table.insert(foldingPieces, {
			part = part,
			offset = CFrame.fromMatrix((from + to) / 2, Vector3.xAxis, along),
			group = bar[1],
		})
	end
end

-- Копируем нож к камере
local function copyKnife(handle, meshes, pieces)
	for _, mesh in ipairs(meshes) do
		local offset = handle.CFrame:ToObjectSpace(mesh.CFrame)
		local copy = mesh:Clone()
		for _, child in ipairs(copy:GetChildren()) do
			-- Оставляем только внешний вид: текстуры и формы
			if not (child:IsA("Decal") or child:IsA("SurfaceAppearance") or child:IsA("DataModelMesh")) then
				child:Destroy()
			end
		end
		copy.Size = mesh.Size * KNIFE_SCALE
		setKnifeHidden(copy, false)
		pcall(function()
			copy.RenderFidelity = Enum.RenderFidelity.Precise -- Иначе Roblox упрощает форму и текстура искажается
		end)
		addToView(copy)
		table.insert(pieces, {
			part = copy,
			offset = CFrame.new(offset.Position * KNIFE_SCALE) * offset.Rotation,
			group = mesh:GetAttribute("KnifeGroup"), -- Лезвие, передняя или задняя рукоять
		})
	end
end

-- Вид всегда совпадает с выданным ножом, потому что копируем его из руки персонажа
local function rebuildKnife(handle, meshes)
	clearPieces(knifePieces)
	copyKnife(handle, meshes, knifePieces)

	local low, high = math.huge, -math.huge
	for _, piece in ipairs(knifePieces) do
		local from, to = getExtents(piece.offset, piece.part.Size)
		low, high = math.min(low, from.Y), math.max(high, to.Y)
	end
	knifeUnit = (high - low) / KNIFE_UNITS
end

-- Раскрывающийся нож сервер готовит несколько секунд, поэтому забираем его, когда он появится
local function buildFoldingKnife()
	local source = knifeFolder:FindFirstChild("FoldingKnife")
	if source then
		local handle, meshes = source:FindFirstChild("Handle"), getKnifeMeshes(source)
		if not handle or #meshes ~= source:GetAttribute("Pieces") then return end -- Дошли ещё не все детали
		copyKnife(handle, meshes, foldingPieces)
		-- Меняем нож в руке, когда копия загрузилась, чтобы он не пропал ни на миг. Дольше 3 секунд не ждём
		local function show()
			isFoldingLoaded = true
		end
		task.delay(3, show)
		task.spawn(function()
			ContentProvider:PreloadAsync({ source })
			show()
		end)
	elseif knifeFolder:GetAttribute("NoFoldingKnife") then
		buildSpareKnife(knifeUnit)
	end
end

-- Наклон кривой в кадре: соседние отрезки сглаживаются, но нож не проскакивает кадр и не дрожит на паузах
local function getSlope(before, after)
	if before * after <= 0 then return 0 end
	return 2 * before * after / (before + after)
end

local function getSlopeOf(before, after)
	if typeof(before) == "number" then
		return getSlope(before, after)
	end
	return Vector3.new(getSlope(before.X, after.X), getSlope(before.Y, after.Y), getSlope(before.Z, after.Z))
end

-- Заранее считаем наклоны, чтобы взмах шёл одним движением, а не рывками от кадра к кадру
local function prepareAnimation(frames)
	local slopes = {}
	for i, frame in ipairs(frames) do
		slopes[i] = {}
		for field = 2, 6 do
			local previous, following = frames[i - 1], frames[i + 1]
			local before = previous and (frame[field] - previous[field]) / (frame[1] - previous[1])
			local after = following and (following[field] - frame[field]) / (following[1] - frame[1])
			-- Удар начинается сразу на полной скорости, а в стойку рука приходит плавно
			slopes[i][field] = before and after and getSlopeOf(before, after) or after or frame[field] * 0
		end
	end
	frames.slopes = slopes
end

for _, frames in ipairs({ DRAW, SLASHES[1], SLASHES[2], STAB, BACKSTAB }) do
	prepareAnimation(frames)
end

-- Осмотр прерывается сразу, вместе со звуком
local function stopInspect()
	if not inspect then return end
	for _, item in ipairs(inspect.sounds) do
		item.sound:Stop()
	end
	inspect = nil
end

local function playAnimation(frames)
	stopInspect()
	animation, animationStart = frames, os.clock()
end

-- Поза правой руки сейчас: CFrame кулака с ножом, локоть, поворот ножа в пальцах
local function getCurrentPose()
	if animation then
		local elapsed = os.clock() - animationStart
		for i = 2, #animation do
			local from, to = animation[i - 1], animation[i]
			if elapsed < to[1] then
				local length = to[1] - from[1]
				local t = (elapsed - from[1]) / length
				local t2, t3 = t * t, t * t * t
				local function blend(field)
					return from[field] * (2 * t3 - 3 * t2 + 1) + to[field] * (3 * t2 - 2 * t3)
						+ animation.slopes[i - 1][field] * ((t3 - 2 * t2 + t) * length)
						+ animation.slopes[i][field] * ((t3 - t2) * length)
				end
				return pose(blend(2), blend(3), blend(4)), blend(5), blend(6)
			end
		end
		animation = nil
	end
	return RIGHT_IDLE, RIGHT_ELBOW, 0
end

-- ===== Осмотр ножа =====
for _, clip in ipairs(INSPECTS) do
	for _, row in ipairs(INSPECT_FINISH) do
		local shifted = table.clone(row)
		shifted[1] += clip.finishAt
		table.insert(clip, shifted)
	end
	for i, row in ipairs(clip) do
		clip[i] = {
			time = row[1] / INSPECT_FPS,
			knife = CFrame.new(row[2] / 1000, row[3] / 1000, row[4] / 1000, row[5] / 1000, row[6] / 1000, row[7] / 1000, row[8] / 1000):Orthonormalize(),
			front = row[9],
			rear = row[10],
			fist = Vector3.new(row[11], row[12], row[13]) / 1000,
			elbow = Vector3.new(row[14], row[15], row[16]) / 1000,
		}
	end

	for i, info in ipairs(clip.sounds) do
		local sound = Instance.new("Sound")
		sound.Name = "KnifeFlip"
		sound.SoundId = "rbxassetid://" .. info[2]
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(info[3], info[4])
		sound.TimePosition = info[3]
		sound.Volume = info[5]
		sound.PlaybackSpeed = info[6]
		sound.Parent = SoundService
		clip.sounds[i] = { time = info[1], sound = sound }
	end
	clip.leftBack = (clip.finishAt + INSPECT_LEFT_BACK) / INSPECT_FPS
end

local function startInspect()
	stopInspect()
	-- Во время удара и доставания ножа осмотр не начинаем, а возврат в стойку можно прервать
	if not viewmodel.Parent or animation == DRAW or os.clock() < nextSwingTime then return end
	if #foldingPieces == 0 then return end -- Раскрывающийся нож ещё готовится
	animation = nil
	inspect, inspectStart, inspectSound, inspectFrom = INSPECTS[math.random(#INSPECTS)], os.clock(), 1, lastPose
end

-- Где сейчас нож, рука и рукояти на осмотре
local function getInspectPose()
	local elapsed = os.clock() - inspectStart
	while inspect.sounds[inspectSound] and elapsed >= inspect.sounds[inspectSound].time do
		inspect.sounds[inspectSound].sound:Play()
		inspectSound += 1
	end

	for i = 2, #inspect do
		local from, to = inspect[i - 1], inspect[i]
		if elapsed < to.time then
			local t = (elapsed - from.time) / (to.time - from.time)
			local result = {
				knife = from.knife:Lerp(to.knife, t),
				front = from.front + (to.front - from.front) * t,
				rear = from.rear + (to.rear - from.rear) * t,
				fist = from.fist:Lerp(to.fist, t),
				elbow = from.elbow:Lerp(to.elbow, t),
			}
			-- Первые мгновения плавно переходим из той позы, в которой нажали F
			local blend = math.min(elapsed / 0.1, 1)
			if inspectFrom and blend < 1 then
				result.knife = inspectFrom.knife:Lerp(result.knife, blend)
				result.fist = inspectFrom.fist:Lerp(result.fist, blend)
				result.elbow = inspectFrom.elbow:Lerp(result.elbow, blend)
				result.front = inspectFrom.front + (result.front - inspectFrom.front) * blend
				result.rear = inspectFrom.rear + (result.rear - inspectFrom.rear) * blend
			end
			return result
		end
	end
	inspect = nil
	return nil
end

-- Поворот рукояти на её петле
local function getHingeFrame(group, angle)
	local pin = (HINGES[group] + GRIP_OFFSET) * knifeUnit
	return CFrame.new(pin) * CFrame.Angles(math.rad(angle), 0, 0) * CFrame.new(-pin)
end

local lastRotation = camera.CFrame.Rotation
local swayX, swayY, bobTime, bobWeight = 0, 0, 0, 0
local leftFist = LEFT_AWAY

-- Каждый кадр ставим руки перед камерой, после того как камера уже сдвинулась
RunService:BindToRenderStep("KnifeViewmodel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local tool = char and char:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")
	local isFirstPerson = (camera.CFrame.Position - camera.Focus.Position).Magnitude < 1

	local meshes = handle and getKnifeMeshes(tool) or {}
	if meshes[1] and isFirstPerson then
		-- Прошлый кадр нож спрятал. Если он всё время снова виден, его показывает другой скрипт
		shownByOthers = meshes[1].LocalTransparencyModifier < 1 and shownByOthers + 1 or 0
		if shownByOthers == 30 then
			warn("[Нож] Другой скрипт показывает спрятанный нож. Скорее всего, это старый FirstPersonCamera, замените его")
		end
	end
	for _, mesh in ipairs(meshes) do
		setKnifeHidden(mesh, isFirstPerson)
	end

	if not hum or hum.Health <= 0 or #meshes == 0 or not isFirstPerson then
		viewmodel.Parent = nil
		shownTool = nil
		leftFist = LEFT_AWAY
		stopInspect()
		return
	end

	-- Внешность персонажа догружается не сразу, поэтому следим за цветом рук, рубашкой и снаряжением
	local hand = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
	local armColor = hand and hand.Color or Color3.fromRGB(234, 184, 146)
	local shirt = char:FindFirstChildOfClass("Shirt")
	local shirtTemplate = shirt and shirt.ShirtTemplate
	local gearCount = #getArmGear(char, "Right Arm") + #getArmGear(char, "Left Arm")
	if char ~= shownCharacter or armColor ~= shownColor or shirtTemplate ~= shownShirt or gearCount ~= shownGear then
		rebuildArms(char, armColor, shirt)
		shownCharacter, shownColor, shownShirt, shownGear = char, armColor, shirtTemplate, gearCount
	end

	if tool ~= shownTool or #meshes ~= shownMeshes then
		rebuildKnife(handle, meshes)
		shownMeshes = #meshes
		if tool ~= shownTool then
			playAnimation(DRAW)
		end
		shownTool = tool
	end
	if #foldingPieces == 0 then
		buildFoldingKnife()
	end
	viewmodel.Parent = camera

	-- Руки чуть отстают от поворота камеры и покачиваются на бегу
	local pitch, yaw = lastRotation:ToObjectSpace(camera.CFrame.Rotation):ToOrientation()
	lastRotation = camera.CFrame.Rotation
	local follow = 1 - math.exp(-12 * dt)
	swayX += (math.clamp(yaw / dt * 0.012, -0.08, 0.08) - swayX) * follow
	swayY += (math.clamp(-pitch / dt * 0.012, -0.06, 0.06) - swayY) * follow

	local isRunning = hum.MoveDirection.Magnitude > 0.1 and hum.FloorMaterial ~= Enum.Material.Air
	bobWeight += ((isRunning and 1 or 0.12) - bobWeight) * follow
	bobTime += dt * (isRunning and 10 or 2)
	local bobX = math.sin(bobTime) * 0.03 * bobWeight
	local bobY = -math.abs(math.cos(bobTime)) * 0.03 * bobWeight

	local rightPose, rightElbow, spin = getCurrentPose()
	local current = inspect and getInspectPose()
	if not current then
		current = {
			knife = rightPose * CFrame.Angles(math.rad(spin), 0, 0),
			front = 0,
			rear = 0,
			fist = rightPose.Position,
			elbow = rightElbow,
		}
	end
	lastPose = current

	-- На время удара и осмотра левая рука уходит из кадра и потом плавно возвращается
	local isLeftAway = animation and os.clock() - animationStart < animation.leftBack
		or inspect and os.clock() - inspectStart < inspect.leftBack
	leftFist = leftFist:Lerp(isLeftAway and LEFT_AWAY or LEFT_FIST, 1 - math.exp((isLeftAway and -25 or -9) * dt))
	local base = camera.CFrame * CFrame.new(swayX + bobX, swayY + bobY, 0)
	local up = camera.CFrame.UpVector
	local rightArm = getArmFrame(base * current.fist, base * current.elbow, up)
	local leftArm = getArmFrame(base * leftFist, base * LEFT_ELBOW, up)
	local knife = base * current.knife
	local groupFrames = {
		Blade = knife,
		Front = knife * getHingeFrame("Front", current.front),
		Rear = knife * getHingeFrame("Rear", current.rear),
	}

	local movedParts, movedFrames = {}, {}
	for _, piece in ipairs(armPieces) do
		table.insert(movedParts, piece.part)
		table.insert(movedFrames, (piece.isLeft and leftArm or rightArm) * piece.offset)
	end

	-- В копии нет двойных слоёв, от которых текстура может мигать. Поэтому в руке держим её,
	-- а исходную модель показываем, только пока копия не готова
	local isFoldingShown = inspect ~= nil or isFoldingLoaded
	for _, piece in ipairs(isFoldingShown and knifePieces or foldingPieces) do
		piece.part.Parent = nil
	end
	for _, piece in ipairs(isFoldingShown and foldingPieces or knifePieces) do
		piece.part.Parent = viewmodel
		table.insert(movedParts, piece.part)
		table.insert(movedFrames, groupFrames[piece.group or "Blade"] * piece.offset)
	end
	Workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
end)

-- Бьём ли мы живого врага в спину (то же правило, что и на сервере)
local function isBehind(char, targetModel)
	local root = char:FindFirstChild("HumanoidRootPart")
	local targetRoot = targetModel and targetModel:FindFirstChild("HumanoidRootPart")
	local targetHum = targetModel and targetModel:FindFirstChildOfClass("Humanoid")
	if not root or not targetRoot or not targetHum or targetHum.Health <= 0 then return false end

	local targetPlayer = Players:GetPlayerFromCharacter(targetModel)
	if targetPlayer and player.Team and targetPlayer.Team == player.Team then return false end

	local flat = Vector3.new(1, 0, 1)
	return (root.CFrame.LookVector * flat).Unit:Dot((targetRoot.CFrame.LookVector * flat).Unit) > 0.52
end

-- Взмах: свист и анимация рук
local function playSwingVisual(tool, attackType, isBackstab)
	-- Звук свиста воздуха
	local swingSound = Instance.new("Sound")
	swingSound.SoundId = "rbxassetid://12222216" -- Классический свист клинка Roblox
	swingSound.Volume = 0.6
	swingSound.PlaybackSpeed = (attackType == "RMB") and 0.85 or 1.25
	swingSound.Parent = tool:FindFirstChild("Handle") or Workspace
	swingSound:Play()
	game:GetService("Debris"):AddItem(swingSound, 1)

	-- Для остальных игроков взмах показывает стандартный скрипт Animate: он ждёт в ноже такую метку
	local swingSignal = Instance.new("StringValue")
	swingSignal.Name = "toolanim"
	swingSignal.Value = (attackType == "RMB") and "Lunge" or "Slash"
	swingSignal.Parent = tool
	game:GetService("Debris"):AddItem(swingSignal, 1)

	if attackType == "RMB" then
		playAnimation(isBackstab and BACKSTAB or STAB)
	else
		playAnimation(SLASHES[nextSlash])
		nextSlash = 3 - nextSlash
	end
end

-- Ищем врага вплотную. Spherecast не видит части, которые касаются сферы уже на старте,
-- а игроки могут заходить друг в друга, поэтому эту зону проверяем отдельно
local function findPointBlankTarget(char, origin)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {char}

	local flatLook = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local bestModel, bestPosition, bestDistance = nil, nil, math.huge

	for _, part in ipairs(Workspace:GetPartBoundsInRadius(origin, SWEEP_RADIUS, overlapParams)) do
		local model = part:FindFirstAncestorOfClass("Model")
		local targetHum = model and model:FindFirstChildOfClass("Humanoid")
		local targetRoot = model and model:FindFirstChild("HumanoidRootPart")

		if targetHum and targetHum.Health > 0 and targetRoot then
			local targetPlayer = Players:GetPlayerFromCharacter(model)
			local isTeammate = targetPlayer and player.Team and targetPlayer.Team == player.Team

			-- Враг должен быть спереди (или стоять практически внутри нас)
			local offset = (targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)
			local distance = offset.Magnitude
			local isInFront = distance < 0.6 or flatLook:Dot(offset.Unit) >= 0.35

			if not isTeammate and isInFront and distance < bestDistance then
				bestModel, bestPosition, bestDistance = model, targetRoot.Position, distance
			end
		end
	end

	return bestModel, bestPosition
end

-- Поиск цели: сначала вплотную, затем точным объёмным лучом (Spherecast) из центра камеры
local function findTarget(char, range)
	local origin = camera.CFrame.Position

	local closeModel, closePosition = findPointBlankTarget(char, origin)
	if closeModel then
		return closeModel, closePosition
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = {char}

	-- Spherecast радиусом 0.85 студа ловит точное попадание в хитбокс без погрешности
	local result = Workspace:Spherecast(origin, SWEEP_RADIUS, camera.CFrame.LookVector * range, rayParams)
	local hitModel = result and result.Instance and result.Instance:FindFirstAncestorOfClass("Model")
	if hitModel and hitModel:FindFirstChildOfClass("Humanoid") then
		return hitModel, result.Position
	end
	return nil, nil
end

local function performAttack(attackType)
	local now = os.clock()
	if now < nextSwingTime then return end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not hum or hum.Health <= 0 or not tool then return end

	nextSwingTime = now + ((attackType == "RMB") and RMB_CD or LMB_CD)

	local targetModel, hitPosition = findTarget(char, (attackType == "RMB") and RMB_RANGE or LMB_RANGE)
	playSwingVisual(tool, attackType, isBehind(char, targetModel))
	if targetModel then
		attackEvent:FireServer(attackType, targetModel, hitPosition)
	end
end

-- Обработка нажатий: ЛКМ и ПКМ (а также тап на телефоне) бьют, F крутит нож
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		performAttack("LMB")
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		performAttack("RMB")
	elseif input.KeyCode == Enum.KeyCode.F then
		startInspect()
	end
end)

-- Визуальный и звуковой отклик при попадании по врагу
hitEffectEvent.OnClientEvent:Connect(function(hitPos, isHeavyOrBackstab, attacker)
	-- Микро-вспышка на прицеле (краснеет только у того, кто попал)
	if attacker == player then
		for _, line in ipairs(crosshair:GetChildren()) do
			if line:IsA("Frame") then
				line.BackgroundColor3 = Color3.fromRGB(255, 55, 55)
			end
		end
		task.delay(0.15, function()
			for _, line in ipairs(crosshair:GetChildren()) do
				if line:IsA("Frame") then
					line.BackgroundColor3 = Color3.fromRGB(80, 255, 110)
				end
			end
		end)
	end

	-- Невидимая точка удара: из неё летят частицы и звучит удар
	local sparkPart = Instance.new("Part")
	sparkPart.Size = Vector3.new(0.2, 0.2, 0.2)
	sparkPart.Position = hitPos
	sparkPart.Anchored = true
	sparkPart.CanCollide = false
	sparkPart.CanQuery = false -- Чтобы точка удара не перехватывала следующие удары
	sparkPart.Transparency = 1
	sparkPart.Parent = Workspace

	-- Звук удара ножом: идёт из точки удара и затихает с расстоянием
	local hitSound = Instance.new("Sound")
	hitSound.SoundId = "rbxassetid://220834000" -- Чёткий звук попадания
	hitSound.Volume = 0.85
	hitSound.PlaybackSpeed = isHeavyOrBackstab and 0.9 or 1.15
	hitSound.RollOffMode = Enum.RollOffMode.InverseTapered
	hitSound.RollOffMinDistance = 10
	hitSound.RollOffMaxDistance = 70
	hitSound.Parent = sparkPart
	hitSound:Play()

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 50, 50))
	emitter.Size = NumberSequence.new(0.25, 0)
	emitter.Lifetime = NumberRange.new(0.15, 0.3)
	emitter.Speed = NumberRange.new(6, 14)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0 -- Только разовая вспышка ниже, без постоянного потока частиц
	emitter.Parent = sparkPart
	emitter:Emit(12)

	game:GetService("Debris"):AddItem(sparkPart, 1.5)
end)
