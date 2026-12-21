--==================================================
-- CRAZY NEIGHBOR
-- DOOR MANAGER V1
-- Двери, взлом и доступ Бориса
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local TweenService = game:GetService("TweenService")
local PhysicsService = game:GetService("PhysicsService")

local Upgrades = require(
	RS:WaitForChild("Modules"):WaitForChild("UpgradesConfig")
)

local Toast = RS:WaitForChild(
	"Remotes"
):WaitForChild("ToastNotification")

local Profiles = SS:WaitForChild("PlayerData")

local House = workspace:WaitForChild(
	"Map"
):WaitForChild("NeighborHouse")

local Doors = House:WaitForChild("Doors")

local NPC = workspace:WaitForChild("Neighbor")

local NPCRoot = NPC:WaitForChild("HumanoidRootPart")

local OPEN_TIME = Upgrades.DoorOpenTime or 4

local INTERACTION_DISTANCE = Upgrades.DoorInteractionDistance or 10

local BARRIER_GROUP = "NeighborDoorBarrier"

local PLAYER_GROUP = "NeighborPlayers"

local records = {}

local cooldowns = {}

local playerConnections = {}

--==================================================
-- ГРУППА СТОЛКНОВЕНИЙ ДЛЯ ЛИЧНОГО ДОСТУПА
--==================================================

if not PhysicsService:IsCollisionGroupRegistered(
	BARRIER_GROUP
	) then

	PhysicsService:RegisterCollisionGroup(
		BARRIER_GROUP
	)

end

-- Невидимый барьер не мешает Борису и обычным лучам.

PhysicsService:CollisionGroupSetCollidable(
	BARRIER_GROUP,
	"Default",
	false
)

PhysicsService:CollisionGroupSetCollidable(
	BARRIER_GROUP,
	BARRIER_GROUP,
	false
)

-- Ожидаем регистрацию группы из BaseManager.

local deadline = os.clock() + 15

while not PhysicsService:IsCollisionGroupRegistered(
	PLAYER_GROUP
	) and os.clock() < deadline do

	task.wait(0.1)

end

assert(

	PhysicsService:IsCollisionGroupRegistered(PLAYER_GROUP),

	"Не найдена группа NeighborPlayers. Проверь BaseManager."

)

PhysicsService:CollisionGroupSetCollidable(
	BARRIER_GROUP,
	PLAYER_GROUP,
	true
)

--==================================================
-- ПОЛЕЗНЫЕ ФУНКЦИИ
--==================================================

local function notify(player, message, kind)

	if player.Parent == Players then

		Toast:FireClient(player, message, kind or "Info")

	end

end

local function getData(player)

	if player:GetAttribute("DataLoaded") ~= true then
		return nil
	end

	return Profiles:FindFirstChild(
		tostring(player.UserId)
	)

end

local function getLevel(player)

	local data = getData(player)

	if not data then
		return -1
	end

	local levels = data:FindFirstChild("UpgradeLevels")

	local level = levels and levels:FindFirstChild("Lockpick")

	return level and level.Value or -1

end

local function getCharacter(player)

	local character = player.Character

	if not character then
		return
	end

	local root = character:FindFirstChild("HumanoidRootPart")

	local humanoid = character:FindFirstChildOfClass("Humanoid")

	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end

	return character, root, humanoid

end

local function distanceToBox(position, cf, size)

	local p = cf:PointToObjectSpace(position)

	local half = size * 0.5

	local closest = Vector3.new(

		math.clamp(p.X, -half.X, half.X),

		math.clamp(p.Y, -half.Y, half.Y),

		math.clamp(p.Z, -half.Z, half.Z)

	)

	return (p - closest).Magnitude

end

--==================================================
-- ЛИЧНЫЙ ДОСТУП К ПРОХОДУ
--==================================================

local function clearAccess(record, player)

	local folder = record.Access[player]

	if folder then

		folder:Destroy()

		record.Access[player] = nil

	end

end

local function updateAccess(record, player)

	clearAccess(record, player)

	local character = player.Character

	if not character then
		return
	end

	if getLevel(player) < record.RequiredLevel then
		return
	end

	local folder = Instance.new("Folder")

	folder.Name = "Access_" .. player.UserId

	folder.Parent = record.Barrier

	record.Access[player] = folder

	for _, part in ipairs(character:GetDescendants()) do

		if part:IsA("BasePart") then

			local constraint = Instance.new(
				"NoCollisionConstraint"
			)

			constraint.Part0 = record.Barrier

			constraint.Part1 = part

			constraint.Parent = folder

		end

	end

end

local function refreshPlayerAccess(player)

	for _, record in ipairs(records) do

		updateAccess(record, player)

	end

end

--==================================================
-- ПРОВЕРКА СВОБОДНОГО ПРОХОДА
--==================================================

local function inDoorway(record, position)

	local relative = record.ClosedCF:PointToObjectSpace(
		position
	)

	local size = record.Size

	local half = size * 0.5

	if math.abs(relative.Y) > half.Y + 1.5 then
		return false
	end

	if size.X >= size.Z then

		return math.abs(relative.X) <= half.X + 1.5
			and math.abs(relative.Z) <= 3

	else

		return math.abs(relative.Z) <= half.Z + 1.5
			and math.abs(relative.X) <= 3

	end

end

local function doorwayOccupied(record)

	if NPCRoot.Parent
		and inDoorway(record, NPCRoot.Position) then

		return true

	end

	for _, player in ipairs(Players:GetPlayers()) do

		local _, root = getCharacter(player)

		if root and inDoorway(record, root.Position) then

			return true

		end

	end

	return false

end

--==================================================
-- АНИМАЦИЯ
--==================================================

local function updateDoorPosition(record, alpha)

	local door = record.Door

	if record.Garage then

		door.CFrame = record.ClosedCF
			* CFrame.new(
				0,
				(record.Size.Y + 0.5) * alpha,
				0
			)

	else

		local hinge = record.Hinge

		door.CFrame = record.ClosedCF
			* CFrame.new(hinge)
			* CFrame.Angles(
				0,
				math.rad(95) * alpha,
				0
			)
			* CFrame.new(-hinge)

	end

end

local function animateDoor(record, destination, duration)

	if record.Tween then

		record.Tween:Cancel()

	end

	record.Version += 1

	local currentVersion = record.Version

	local tween = TweenService:Create(

		record.Progress,

		TweenInfo.new(

			duration,

			Enum.EasingStyle.Quad,

			Enum.EasingDirection.InOut

		),

		{Value = destination}

	)

	record.Tween = tween

	tween.Completed:Connect(function(playbackState)

		if record.Version ~= currentVersion then
			return
		end

		if playbackState ~= Enum.PlaybackState.Completed then
			return
		end

		record.Tween = nil

		if destination == 1 then

			record.State = "Open"

			record.CloseAt = os.clock() + OPEN_TIME

			record.Door:SetAttribute("IsOpen", true)

		else

			if doorwayOccupied(record) then

				record.State = "Opening"

				record.Door.CanCollide = false

				record.Door.CanQuery = false

				animateDoor(record, 1, 0.35)

				return

			end

			record.State = "Closed"

			record.Door.CFrame = record.ClosedCF

			record.Door.CanQuery = true

			record.Door.CanCollide = true

			record.Door:SetAttribute("IsOpen", false)

			record.Prompt.Enabled = true

			if record.Gui then

				record.Gui.Enabled = true

			end

		end

	end)

	tween:Play()

end

--==================================================
-- ОТКРЫТИЕ
--==================================================

local function openDoor(record, player)

	if record.State == "Opening" then
		return
	end

	if record.State == "Open" then

		record.CloseAt = os.clock() + OPEN_TIME

		return

	end

	record.State = "Opening"

	record.Prompt.Enabled = false

	record.Door:SetAttribute("IsOpen", true)

	record.Door.CanCollide = false

	record.Door.CanQuery = false

	if record.Gui then

		record.Gui.Enabled = false

	end

	local duration = record.Garage and 1.15 or 0.62

	animateDoor(record, 1, duration)

	if player then

		notify(
			player,
			"Замок взломан! Проход открыт.",
			"Success"
		)

	end

end

--==================================================
-- ЗАКРЫТИЕ
--==================================================

local function closeDoor(record)

	if record.State ~= "Open" then
		return
	end

	if doorwayOccupied(record) then

		record.CloseAt = os.clock() + 0.6

		return

	end

	record.State = "Closing"

	local duration = record.Garage and 1.1 or 0.65

	animateDoor(record, 0, duration)

end

--==================================================
-- ПРОВЕРКА ВЗЛОМА
--==================================================

local function canInteract(player, record)

	if not getData(player) then
		return false
	end

	if player:GetAttribute("IsCaught")
		or player:GetAttribute("IsHidden")
		or player:GetAttribute("IsSlipped") then

		return false

	end

	local character, root = getCharacter(player)

	if not character then
		return false
	end

	if record.State ~= "Closed" then
		return false
	end

	local distance = distanceToBox(

		root.Position,

		record.ClosedCF,

		record.Size

	)

	if distance > INTERACTION_DISTANCE then
		return false
	end

	local promptPosition = record.Attachment.WorldPosition

	if (root.Position - promptPosition).Magnitude
		> INTERACTION_DISTANCE + 1 then

		return false

	end

	local params = RaycastParams.new()

	params.FilterType = Enum.RaycastFilterType.Exclude

	params.FilterDescendantsInstances = {

		character,

		record.Door,

		record.Barrier,

		workspace:WaitForChild("ActiveLoot"),

		workspace:WaitForChild("ActiveGadgets"),

	}

	local obstruction = workspace:Raycast(

		root.Position,

		promptPosition - root.Position,

		params

	)

	return obstruction == nil

end

--==================================================
-- РЕГИСТРАЦИЯ ДВЕРИ
--==================================================

local DOOR_NAMES = {

	GarageDoor = "Гараж Бориса",

	MainDoor = "Входная дверь",

	UpstairsDoor = "Второй этаж",

}

local function registerDoor(door)

	if not door:IsA("BasePart") then
		return
	end

	local requiredLevel = door:GetAttribute(
		"RequiredLockpickLevel"
	)

	if typeof(requiredLevel) ~= "number" then
		return
	end

	local prompt = door:FindFirstChild(
		"DoorPrompt",
		true
	)

	if not prompt or not prompt:IsA("ProximityPrompt") then

		prompt = Instance.new("ProximityPrompt")

		prompt.Name = "DoorPrompt"

	end

	local closedCF = door.CFrame

	local garage = door.Name == "GarageDoor"

	-- Восстановление двери после старого тестового режима.

	door.Anchored = true

	door.CanCollide = true

	door.CanQuery = true

	door.Transparency = door:GetAttribute(
		"ClosedTransparency"
	) or 0

	door:SetAttribute("IsOpen", false)

	-- Модификатор позволяет Борису строить маршрут
	-- через закрытую дверь.

	local modifier = door:FindFirstChild("NeighborPath")

	if not modifier then

		modifier = Instance.new("PathfindingModifier")

		modifier.Name = "NeighborPath"

		modifier.Parent = door

	end

	modifier.PassThrough = true

	modifier.Label = "NeighborDoor"

	-- Невидимая граница личного доступа.

	local barrier = Instance.new("Part")

	barrier.Name = "AccessBarrier_" .. door.Name

	barrier.Size = door.Size

	barrier.CFrame = closedCF

	barrier.Transparency = 1

	barrier.Anchored = true

	barrier.CanCollide = true

	barrier.CanTouch = false

	barrier.CastShadow = false

	barrier.CollisionGroup = BARRIER_GROUP

	barrier.Parent = Doors

	local barrierModifier = Instance.new(
		"PathfindingModifier"
	)

	barrierModifier.PassThrough = true

	barrierModifier.Label = "NeighborDoor"

	barrierModifier.Parent = barrier

	-- Размещаем действие на удобной высоте.

	local attachment = Instance.new("Attachment")

	attachment.Name = "LockInteraction"

	attachment.Position = Vector3.new(

		0,

		-door.Size.Y * 0.5 + 3.4,

		0

	)

	attachment.Parent = door

	prompt.Parent = attachment

	prompt.ActionText = "Взломать замок"

	prompt.ObjectText = (
		DOOR_NAMES[door.Name] or "Дверь"
	) .. " • LV." .. requiredLevel

	prompt.KeyboardKeyCode = Enum.KeyCode.E

	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX

	prompt.HoldDuration = 0.4 + requiredLevel * 0.4

	prompt.MaxActivationDistance = 9

	prompt.RequiresLineOfSight = false

	prompt.Enabled = true

	local gui = door:FindFirstChildWhichIsA(
		"BillboardGui",
		true
	)

	if gui then

		gui.Size = UDim2.new(6.5, 0, 1.6, 0)

		gui.MaxDistance = 35

		gui.AlwaysOnTop = false

		gui.StudsOffsetWorldSpace = Vector3.new(
			0, 1.6, 0
		)

		local label = gui:FindFirstChildWhichIsA(
			"TextLabel",
			true
		)

		if label then

			label.Text = "LOCKPICK LV." .. requiredLevel

			label.TextScaled = true

			label.TextColor3 = Color3.fromRGB(
				255, 210, 65
			)

			label.TextStrokeTransparency = 0.1

			label.Font = Enum.Font.GothamBlack

		end

		gui.Enabled = true

	end

	local hinge

	if door.Size.X >= door.Size.Z then

		hinge = Vector3.new(
			-door.Size.X * 0.5,
			0,
			0
		)

	else

		hinge = Vector3.new(
			0,
			0,
			-door.Size.Z * 0.5
		)

	end

	local progress = Instance.new("NumberValue")

	progress.Name = "OpeningProgress"

	progress.Value = 0

	progress.Parent = door

	local record = {

		Door = door,

		Barrier = barrier,

		Prompt = prompt,

		Attachment = attachment,

		Gui = gui,

		ClosedCF = closedCF,

		Size = door.Size,

		RequiredLevel = requiredLevel,

		Garage = garage,

		Hinge = hinge,

		State = "Closed",

		CloseAt = 0,

		Progress = progress,

		Version = 0,

		Tween = nil,

		Access = {},

		Holding = setmetatable({}, {__mode = "k"}),

	}

	table.insert(records, record)

	progress.Changed:Connect(function(value)

		updateDoorPosition(record, value)

	end)

	prompt.PromptButtonHoldBegan:Connect(function(player)

		if not canInteract(player, record) then
			return
		end

		local now = os.clock()

		if now < (cooldowns[player] or 0) then
			return
		end

		cooldowns[player] = now + 0.35

		if getLevel(player) < requiredLevel then

			notify(

				player,

				"Нужна отмычка уровня " .. requiredLevel .. "!",

				"Error"

			)

			return

		end

		record.Holding[player] = now

		local noise = SSS:FindFirstChild("NeighborNoise")

		if noise and noise:IsA("BindableEvent") then

			noise:Fire(
				attachment.WorldPosition,
				35
			)

		end

	end)

	prompt.PromptButtonHoldEnded:Connect(function(player)

		local started = record.Holding[player]

		task.delay(0.2, function()

			if record.Holding[player] == started then

				record.Holding[player] = nil

			end

		end)

	end)

	prompt.Triggered:Connect(function(player)

		local started = record.Holding[player]

		record.Holding[player] = nil

		if not started then
			return
		end

		local elapsed = os.clock() - started

		if elapsed < prompt.HoldDuration - 0.08
			or elapsed > prompt.HoldDuration + 2 then

			return

		end

		if not canInteract(player, record) then
			return
		end

		if getLevel(player) < requiredLevel then
			return
		end

		updateAccess(record, player)

		openDoor(record, player)

	end)

	print("[DoorManager] Зарегистрирована:", door.Name)

end

--==================================================
-- ИНИЦИАЛИЗАЦИЯ ДВЕРЕЙ
--==================================================

for _, door in ipairs(Doors:GetChildren()) do

	registerDoor(door)

end

--==================================================
-- ОБНОВЛЕНИЕ ПРАВ ИГРОКОВ
--==================================================

local function setupPlayer(player)

	if playerConnections[player] then
		return
	end

	local connections = {}

	playerConnections[player] = connections

	local bound = false

	local characterConnection

	local function characterAdded(character)

		if characterConnection then

			characterConnection:Disconnect()

		end

		characterConnection = character.DescendantAdded:Connect(
			function(part)

				if not part:IsA("BasePart") then
					return
				end

				for _, record in ipairs(records) do

					local folder = record.Access[player]

					if folder and folder.Parent then

						local constraint = Instance.new(
							"NoCollisionConstraint"
						)

						constraint.Part0 = record.Barrier

						constraint.Part1 = part

						constraint.Parent = folder

					end

				end

			end
		)

		table.insert(connections, characterConnection)

		refreshPlayerAccess(player)

	end

	local function bindData()

		local data = getData(player)

		if not data or bound then
			return
		end

		bound = true

		table.insert(

			connections,

			data.UpgradeLevels.Lockpick.Changed:Connect(
				function()

					refreshPlayerAccess(player)

				end
			)

		)

		refreshPlayerAccess(player)

	end

	table.insert(

		connections,

		player.CharacterAdded:Connect(characterAdded)

	)

	table.insert(

		connections,

		player.CharacterRemoving:Connect(function()

			for _, record in ipairs(records) do

				clearAccess(record, player)

			end

		end)

	)

	table.insert(

		connections,

		player:GetAttributeChangedSignal(
			"DataLoaded"
		):Connect(bindData)

	)

	if player.Character then

		characterAdded(player.Character)

	end

	bindData()

end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

Players.PlayerRemoving:Connect(function(player)

	for _, record in ipairs(records) do

		clearAccess(record, player)

		record.Holding[player] = nil

	end

	local connections = playerConnections[player]

	if connections then

		for _, connection in ipairs(connections) do

			connection:Disconnect()

		end

	end

	playerConnections[player] = nil

	cooldowns[player] = nil

end)

--==================================================
-- БОРИС И АВТОМАТИЧЕСКОЕ ЗАКРЫТИЕ
--==================================================

task.spawn(function()

	while true do

		task.wait(0.15)

		local now = os.clock()

		for _, record in ipairs(records) do

			if NPCRoot.Parent
				and NPC:GetAttribute("IsStunned") ~= true then

				local distance = distanceToBox(

					NPCRoot.Position,

					record.ClosedCF,

					record.Size

				)

				if distance < 6 then

					if record.State == "Closed"
						or record.State == "Closing" then

						openDoor(record, nil)

					elseif record.State == "Open" then

						record.CloseAt = now + OPEN_TIME

					end

				end

			end

			if record.State == "Open"
				and now >= record.CloseAt then

				closeDoor(record)

			elseif record.State == "Closing"
				and doorwayOccupied(record) then

				openDoor(record, nil)

			end

		end

	end

end)

print("==========================================")
print("[DoorManager] Система дверей запущена")
print("[DoorManager] Количество:", #records)
print("[DoorManager] Уровни отмычек активны")
print("==========================================")