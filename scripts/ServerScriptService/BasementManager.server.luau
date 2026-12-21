--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- BASEMENT MANAGER V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_14
-- Секретный подвал:
--   секретная дверь с условием открытия
--   люк и лестница (телепорт вниз/наверх)
--   лазеры с оглушением на 2 секунды
--   пульсирующее красное аварийное освещение
--==================================================
-- Геометрию строит WorldBuilder (этот скрипт
-- только управляет).
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")

--==================================================
-- НАСТРОЙКИ
--==================================================

-- Условие открытия двери (по документации:

-- доступ без обязательного доната)

local UNLOCK_STOLEN = 250

-- Оглушение от лазера (секунды)

local STUN_SECONDS = 2

-- Защита от повторных ударов (секунды)

local HIT_COOLDOWN = 4

--==================================================
-- ОБЪЕКТЫ
--==================================================

local Toast = RS:WaitForChild("Remotes")
	:WaitForChild("ToastNotification")

local PlayerData = SS:WaitForChild("PlayerData")

local stage14 = workspace:WaitForChild("Stage14")

local secretFolder = stage14:WaitForChild("SecretDoor")

local basement = stage14:WaitForChild("Basement")

local leaf = secretFolder:WaitForChild("DoorLeaf")

local panel = leaf:WaitForChild("Panel")

local hatch = secretFolder:WaitForChild("Hatch")

local ladder = basement:WaitForChild("Ladder")

local lasersFolder = basement:WaitForChild("Lasers")

local emergencyFolder = basement:WaitForChild("Emergency")

--==================================================
-- ПРОМПТЫ
--==================================================

local doorPrompt = Instance.new("ProximityPrompt")

doorPrompt.Name = "DoorPrompt"

doorPrompt.ActionText = "Открыть"

doorPrompt.ObjectText = "Секретная дверь"

doorPrompt.KeyboardKeyCode = Enum.KeyCode.E

doorPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX

doorPrompt.HoldDuration = 0.7

doorPrompt.MaxActivationDistance = 8

doorPrompt.RequiresLineOfSight = false

doorPrompt.Parent = panel

local hatchPrompt = Instance.new("ProximityPrompt")

hatchPrompt.Name = "HatchPrompt"

hatchPrompt.ActionText = "Спуститься"

hatchPrompt.ObjectText = "Секретный люк"

hatchPrompt.KeyboardKeyCode = Enum.KeyCode.E

hatchPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX

hatchPrompt.HoldDuration = 0.5

hatchPrompt.MaxActivationDistance = 7

hatchPrompt.RequiresLineOfSight = false

hatchPrompt.Enabled = false

hatchPrompt.Parent = hatch

local ladderPrompt = Instance.new("ProximityPrompt")

ladderPrompt.Name = "LadderPrompt"

ladderPrompt.ActionText = "Подняться"

ladderPrompt.ObjectText = "Лестница"

ladderPrompt.KeyboardKeyCode = Enum.KeyCode.E

ladderPrompt.GamepadKeyCode = Enum.KeyCode.ButtonX

ladderPrompt.HoldDuration = 0.5

ladderPrompt.MaxActivationDistance = 7

ladderPrompt.RequiresLineOfSight = false

ladderPrompt.Parent = ladder

--==================================================
-- ОТКРЫТИЕ ДВЕРИ
--==================================================

local basementOpen = false

workspace:SetAttribute("BasementOpen", false)

local function getStolen(player)

	local folder = PlayerData:FindFirstChild(
		tostring(player.UserId)
	)

	if not folder then

		return nil

	end

	local stolen = folder:FindFirstChild("TotalStolen")

	return stolen and stolen.Value or 0

end

local function openDoor(player)

	basementOpen = true

	workspace:SetAttribute("BasementOpen", true)

	doorPrompt.Enabled = false

	hatchPrompt.Enabled = true

	-- Створка уезжает вниз (анимация пивотом)

	local startCF = leaf:GetPivot()

	local drop = panel.Size.Y - 0.4

	local targetCF = startCF * CFrame.new(0, -drop, 0)

	local duration = 1.1

	local started = os.clock()

	panel.CanCollide = false

	task.spawn(function()

		while true do

			local alpha = math.min(
				(os.clock() - started) / duration,

				1
			)

			local eased = 1 - (1 - alpha) ^ 3

			leaf:PivotTo(
				startCF:Lerp(targetCF, eased)
			)

			if alpha >= 1 then

				break

			end

			task.wait()

		end

	end)

	TweenService:Create(

		hatch,

		TweenInfo.new(0.4),

		{ Transparency = 0.25 }

	):Play()

	Toast:FireAllClients(

		"СЕКРЕТНЫЙ ПОДВАЛ ОТКРЫТ!",

		"Success"

	)

end

doorPrompt.Triggered:Connect(function(player)

	if basementOpen then

		return

	end

	if player:GetAttribute("DataLoaded") ~= true then

		Toast:FireClient(

			player,

			"Профиль не загружен",

			"Error"

		)

		return

	end

	local stolen = getStolen(player)

	if stolen == nil then

		return

	end

	if stolen < UNLOCK_STOLEN then

		Toast:FireClient(

			player,

			"ЗАМОК: НУЖНО УКРАСТЬ "

				.. UNLOCK_STOLEN

				.. " ПРЕДМЕТОВ (сейчас "

				.. stolen

				.. ")",

			"Error"

		)

		return

	end

	openDoor(player)

end)

--==================================================
-- ТЕЛЕПОРТЫ
--==================================================

local function teleport(player, posAttr, yawAttr)

	local character = player.Character

	local root = character
		and character:FindFirstChild(
			"HumanoidRootPart"
		)

	local humanoid = character
		and character:FindFirstChildOfClass("Humanoid")

	if not root or not humanoid or humanoid.Health <= 0 then

		return

	end

	local pos = stage14:GetAttribute(posAttr)

	local yaw = stage14:GetAttribute(yawAttr)

	if typeof(pos) ~= "Vector3" then

		return

	end

	root.CFrame = CFrame.new(pos)
		* CFrame.Angles(0, yaw or 0, 0)

end

hatchPrompt.Triggered:Connect(function(player)

	if not basementOpen then

		return

	end

	teleport(player, "EntryPos", "EntryYaw")

end)

ladderPrompt.Triggered:Connect(function(player)

	teleport(player, "ExitPos", "ExitYaw")

end)

--==================================================
-- ЛАЗЕРЫ: ДВИЖЕНИЕ
--==================================================

local laserRecords = {}

for _, child in ipairs(lasersFolder:GetChildren()) do

	if child:IsA("BasePart")
		and child.Name:sub(1, 6) == "Laser_" then

		table.insert(laserRecords, {

			Part = child,

			Center = child.Position,

			Amp = child:GetAttribute("Amp") or 4,

			Speed = child:GetAttribute("Speed") or 1,

			Phase = child:GetAttribute("Phase") or 0,

		})

	end

end

task.spawn(function()

	local elapsed = 0

	while true do

		elapsed += task.wait()

		for _, record in ipairs(laserRecords) do

			local z = record.Center.Z

				+ math.sin(
					elapsed * record.Speed

					+ record.Phase
				)

				* record.Amp

			record.Part.CFrame = CFrame.new(

				record.Center.X,

				record.Center.Y,

				z

			)

		end

	end

end)

--==================================================
-- ЛАЗЕРЫ: ОГЛУШЕНИЕ ПРИ КАСАНИИ
--==================================================

local lastHit = {}

for _, record in ipairs(laserRecords) do

	record.Part.Touched:Connect(function(hit)

		local character = hit.Parent

		local humanoid = character
			and character:FindFirstChildOfClass(
				"Humanoid"
			)

		local player = humanoid
			and Players:GetPlayerFromCharacter(character)

		if not player or not humanoid then

			return

		end

		if humanoid.Health <= 0 then

			return

		end

		-- Уже оглушён или недавно получал удар

		if humanoid.WalkSpeed == 0 then

			return

		end

		local now = os.clock()

		if now - (lastHit[player] or -math.huge)
			< HIT_COOLDOWN then

			return

		end

		lastHit[player] = now

		local savedSpeed = humanoid.WalkSpeed

		humanoid.WalkSpeed = 0

		Toast:FireClient(

			player,

			"ЛАЗЕР! ОГЛУШЁН НА " .. STUN_SECONDS .. " СЕК",

			"Error"

		)

		task.delay(STUN_SECONDS, function()

			if humanoid.Parent
				and humanoid.WalkSpeed == 0 then

				humanoid.WalkSpeed = savedSpeed

			end

		end)

	end)

end

Players.PlayerRemoving:Connect(function(player)

	lastHit[player] = nil

end)

--==================================================
-- АВАРИЙНОЕ КРАСНОЕ ОСВЕЩЕНИЕ
--==================================================

local emergencyLights = {}

for _, child in ipairs(emergencyFolder:GetChildren()) do

	if child:IsA("BasePart") then

		local light = child:FindFirstChild("EmerLight")

		if light then

			table.insert(emergencyLights, light)

		end

	end

end

task.spawn(function()

	local elapsed = 0

	while true do

		elapsed += task.wait(0.15)

		local glow = 0.75

			+ math.sin(elapsed * 3.5) * 0.35

		for _, light in ipairs(emergencyLights) do

			light.Brightness = glow

		end

	end

end)

--==================================================
-- ЗАПУСК
--==================================================

print("==========================================")

print("✅ BASEMENT MANAGER ЗАПУЩЕН")

print("✅ Условие открытия:", UNLOCK_STOLEN, "предметов")

print("✅ Лазерные ловушки:", #laserRecords)

print("✅ Аварийных ламп:", #emergencyLights)

print("==========================================")