-- CRAZY_NEIGHBOR_STAGE_8_INSTALLED
--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- UNCLE BORIS AI V2
-- УЛУЧШЕННОЕ ЗРЕНИЕ, СЛУХ И ПРЕСЛЕДОВАНИЕ
--==================================================

local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

--==================================================
-- НАСТРОЙКИ СОСЕДА
--==================================================

local CONFIG = {

	-- Скорость

	PatrolSpeed = 12,
	ChaseSpeed = 18,
	AngrySpeed = 21,
	SearchSpeed = 14,
	InvestigateSpeed = 16,

	-- Зрение

	VisionDistance = 65,

	CrouchVisionDistance = 39,

	CrouchHearing = 4,

	CrouchMaxHearing = 12,

	VisionAngle = 140,
	PeripheralDistance = 22,
	PeripheralAngle = 210,
	CloseDetection = 8,

	-- Слух

	WalkHearing = 26,
	RunHearing = 45,
	JumpHearing = 38,
	LandHearing = 43,
	PickupHearing = 48,
	DropHearing = 52,

	-- Чем меньше значение, тем хуже слышит через стены

	WallHearingMultiplier = 0.55,

	-- Преследование

	CatchDistance = 5,
	AttackCooldown = 2,
	MemoryTime = 7,
	AngryAfter = 8,
	SwitchCooldown = 1.8,

	-- Поиск

	NoiseMemory = 5,
	SearchRadius = 8,

	-- Оптимизация

	UpdateInterval = 0.15,
	ChaseRepath = 0.5,
	PatrolRepath = 2,
	StuckTime = 2,

	-- Гаджеты

	StunDuration = 3.5,
	AlarmDuration = 4,
	AlarmTravelTimeout = 14,

	-- Дополнительно

	ProtectionAfterCatch = 3,
	PatrolPointTimeout = 30,

}

--==================================================
-- ОБЪЕКТЫ
--==================================================

local NPC = workspace:WaitForChild("Neighbor")

local Humanoid = NPC:WaitForChild("Humanoid")

local Root = NPC:WaitForChild("HumanoidRootPart")

local Head = NPC:WaitForChild("Head")

local VisionPoint = Head:FindFirstChild("VisionPoint")

local StateGui = Head:WaitForChild("StateGui")

local StateLabel = StateGui:WaitForChild("StateLabel")

local Shout = Head:FindFirstChild("Shout")

local Slip = Head:FindFirstChild("Slip")

local Map = workspace:WaitForChild("Map")

local House = Map:WaitForChild("NeighborHouse")

local Territory = House:WaitForChild("Territory")

local Bases = Map:WaitForChild("PlayerBases")

local WaypointsFolder = House:WaitForChild("Waypoints")

local ActiveLoot = workspace:WaitForChild("ActiveLoot")

local ActiveGadgets = workspace:WaitForChild("ActiveGadgets")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local CaughtEffect = Remotes:WaitForChild("CaughtEffect")

local DropOnCatch = ServerScriptService:WaitForChild(
	"DropOnCatch",
	15
)

assert(
	DropOnCatch and DropOnCatch:IsA("BindableFunction"),
	"Не найден DropOnCatch. Проверь предыдущую вставку в LootManager."
)

--==================================================
-- СЕРВЕРНЫЕ СОБЫТИЯ
--==================================================

local function getEvent(name)

	local event = ServerScriptService:FindFirstChild(name)

	if not event then

		event = Instance.new("BindableEvent")

		event.Name = name

		event.Parent = ServerScriptService

	end

	assert(event:IsA("BindableEvent"))

	return event

end

local StunEvent = getEvent("StunNeighbor")

local AlarmEvent = getEvent("InvestigateNeighbor")

local NoiseEvent = getEvent("NeighborNoise")

--==================================================
-- ФИЗИКА
--==================================================

Root.Anchored = false

Humanoid.WalkSpeed = CONFIG.PatrolSpeed

Humanoid.AutoRotate = true

Humanoid.UseJumpPower = true

Humanoid.JumpPower = 45

Humanoid.MaxSlopeAngle = 50

if Root:CanSetNetworkOwnership() then

	Root:SetNetworkOwner(nil)

end

--==================================================
-- МАРШРУТ ПАТРУЛЯ
--==================================================

local PatrolPoints = {}

local orderedPoints = {}

for _, point in ipairs(WaypointsFolder:GetChildren()) do

	if point:IsA("BasePart") and tonumber(point.Name) then

		table.insert(orderedPoints, point)

	end

end

table.sort(orderedPoints, function(a, b)

	return tonumber(a.Name) < tonumber(b.Name)

end)

for _, point in ipairs(orderedPoints) do

	table.insert(PatrolPoints, point.Position)

end

-- Дополнительные точки возле входа и гаража

table.insert(PatrolPoints, Vector3.new(52, 1, -13))

table.insert(PatrolPoints, Vector3.new(20, 1, -7))

assert(#PatrolPoints > 0, "Отсутствуют точки патруля")

--==================================================
-- ПЕРЕМЕННЫЕ
--==================================================

local state = "Patrol"

local target = nil

local patrolIndex = 1

local patrolStarted = os.clock()

local patrolPauseUntil = 0

local lastSeenPosition = nil

local lastSeenTime = 0

local chaseStarted = 0

local lastSwitch = 0

local lastAttack = -math.huge

local attackEnd = 0

local stunEnd = 0

local soundPosition = nil

local soundStarted = 0

local soundArrived = nil

local soundDuration = 0

local searchPosition = nil

local searchStarted = 0

local searchDuration = 0

local searchArrived = nil

local searchAngle = 0

local angry = false

local protectedPlayers = {}

local hearingData = {}

local witnessedHiding = {}

local playerConnections = {}

local pendingNoise = nil

local normalSkin = Head.Color

local angrySkin = Color3.fromRGB(255, 92, 65)

local random = Random.new()

--==================================================
-- НАСТРОЙКИ ЗРЕНИЯ
--==================================================

local mainVisionDot = math.cos(
	math.rad(CONFIG.VisionAngle / 2)
)

local sideVisionDot = math.cos(
	math.rad(CONFIG.PeripheralAngle / 2)
)

--==================================================
-- ПОЛЕЗНЫЕ ФУНКЦИИ
--==================================================

local function horizontalDistance(a, b)

	local delta = a - b

	return Vector3.new(
		delta.X,
		0,
		delta.Z
	).Magnitude

end

local function insideTerritory(position)

	local relative = Territory.CFrame:PointToObjectSpace(
		position
	)

	local half = Territory.Size / 2

	return math.abs(relative.X) <= half.X
		and math.abs(relative.Y) <= half.Y
		and math.abs(relative.Z) <= half.Z

end

local function getEyePosition()

	if VisionPoint then

		return VisionPoint.WorldPosition

	end

	return Head.Position

end

local function getPlayerInfo(player, ignoreHidden)

	if not player or player.Parent ~= Players then
		return nil
	end

	if player:GetAttribute("DataLoaded") ~= true then
		return nil
	end

	if player:GetAttribute("IsCaught") then
		return nil
	end

	if os.clock() < (protectedPlayers[player] or 0) then
		return nil
	end

	if not ignoreHidden
		and player:GetAttribute("IsHidden")
		and not witnessedHiding[player] then

		return nil

	end

	local character = player.Character

	if not character then
		return nil
	end

	local root = character:FindFirstChild("HumanoidRootPart")

	local humanoid = character:FindFirstChildOfClass(
		"Humanoid"
	)

	if not root or not humanoid then
		return nil
	end

	if humanoid.Health <= 0 then
		return nil
	end

	if not insideTerritory(root.Position) then
		return nil
	end

	return character, root, humanoid

end

--==================================================
-- ПРОВЕРКА СТЕН И ПРЕПЯТСТВИЙ
--==================================================

local sightParams = RaycastParams.new()

sightParams.FilterType = Enum.RaycastFilterType.Exclude

local function refreshRaycastFilter()

	local exclude = {

		NPC,
		ActiveLoot,
		ActiveGadgets,
		WaypointsFolder,

	}

	for _, player in ipairs(Players:GetPlayers()) do

		local character = player.Character

		if character then

			table.insert(exclude, character)

		end

	end

	sightParams.FilterDescendantsInstances = exclude

end

refreshRaycastFilter()

local function clearSight(position)

	local origin = getEyePosition()

	local result = workspace:Raycast(

		origin,

		position - origin,

		sightParams

	)

	return result == nil

end

--==================================================
-- УМНОЕ ЗРЕНИЕ
--==================================================

local function canSeePlayer(player, ignoreHidden)

	local character, root = getPlayerInfo(
		player,
		ignoreHidden
	)

	if not character then
		return false
	end

	local origin = getEyePosition()

	local direction = root.Position - origin

	local distance = direction.Magnitude

	local visionDistance = CONFIG.VisionDistance

	if player:GetAttribute("IsCrouching") then

		visionDistance = CONFIG.CrouchVisionDistance

	end

	if distance > visionDistance then
		return false
	end

	local flatDirection = Vector3.new(
		direction.X,
		0,
		direction.Z
	)

	local forward = Root.CFrame.LookVector

	local flatForward = Vector3.new(
		forward.X,
		0,
		forward.Z
	)

	local inView = false

	-- Вблизи замечает игрока с любой стороны

	if distance <= CONFIG.CloseDetection then

		inView = true

	elseif flatDirection.Magnitude > 0.01
		and flatForward.Magnitude > 0.01 then

		local dot = flatForward.Unit:Dot(
			flatDirection.Unit
		)

		if dot >= mainVisionDot then

			inView = true

		elseif distance <= CONFIG.PeripheralDistance
			and dot >= sideVisionDot then

			-- Боковое зрение

			inView = true

		end

	end

	if not inView then
		return false
	end

	-- Сначала проверяем тело

	if clearSight(root.Position) then
		return true
	end

	-- Затем голову

	local playerHead = character:FindFirstChild("Head")

	if playerHead and clearSight(playerHead.Position) then
		return true
	end

	-- Затем нижнюю часть тела

	local lowerBody = root.Position
	- Vector3.new(0, 1.4, 0)

	if clearSight(lowerBody) then
		return true
	end

	return false

end

--==================================================
-- СЛУХ
--==================================================

local function registerNoise(position, radius, priority)

	if typeof(position) ~= "Vector3" then
		return
	end

	if not insideTerritory(position) then
		return
	end

	if state == "Stunned" or state == "Attack" then
		return
	end

	if state == "Investigate" then
		return
	end

	local distance = (
		Root.Position - position
	).Magnitude

	if distance > radius then
		return
	end

	-- Стены приглушают шум

	local effectiveRadius = radius

	if not clearSight(position) then

		effectiveRadius *= CONFIG.WallHearingMultiplier

	end

	if distance > effectiveRadius then
		return
	end

	local score = priority
		+ (effectiveRadius - distance)

	if not pendingNoise
		or score > pendingNoise.Score then

		pendingNoise = {

			Position = position,

			Score = score,

			Time = os.clock(),

		}

	end

end

--==================================================
-- ШАГИ, БЕГ, ПРЫЖКИ, ПАДЕНИЕ И КРАЖА
--==================================================

local function updateHearing(player)

	local character, root, humanoid = getPlayerInfo(player)

	if not character then

		hearingData[player] = nil

		return

	end

	if player:GetAttribute("IsHidden") then
		return
	end

	local now = os.clock()

	local count = player:GetAttribute("CarryCount") or 0

	local weight = player:GetAttribute("CarriedWeight") or 0

	local position = root.Position

	local currentState = humanoid:GetState()

	local grounded =
		humanoid.FloorMaterial ~= Enum.Material.Air

	local data = hearingData[player]

	if not data then

		hearingData[player] = {

			Position = position,

			Time = now,

			LastStep = now,

			Grounded = grounded,

			Count = count,

			Character = character,

		}

		return

	end

	if data.Character ~= character then

		hearingData[player] = nil

		return

	end

	local dt = math.max(now - data.Time, 0.01)

	local movement = horizontalDistance(
		position,
		data.Position
	)

	local speed = movement / dt

	-- Не принимаем огромные скачки позиции за шаги

	if movement < 15 then

		if grounded
			and speed > 2
			and now - data.LastStep >= 0.4 then

			local radius

			if speed >= 14 then

				radius = CONFIG.RunHearing

			elseif speed >= 7 then

				radius = CONFIG.WalkHearing

			else

				radius = 12

			end

			-- Тяжёлые предметы увеличивают шум

			if player:GetAttribute("IsCrouching")
				and speed <= 12 then

				radius = math.clamp(

					CONFIG.CrouchHearing + weight * 0.65,

					CONFIG.CrouchHearing,

					CONFIG.CrouchMaxHearing

				)

			else

				radius += math.min(weight * 1.3, 16)

			end

			registerNoise(position, radius, 8)

			data.LastStep = now

		end

		-- Прыжок

		if data.Grounded
			and not grounded
			and (
				currentState == Enum.HumanoidStateType.Jumping
					or root.AssemblyLinearVelocity.Y > 5
			) then

			registerNoise(
				position,
				CONFIG.JumpHearing,
				15
			)

		end

		-- Приземление

		if not data.Grounded and grounded then

			registerNoise(
				position,
				CONFIG.LandHearing + math.min(weight, 10),
				18
			)

		end

	end

	-- Кража предмета

	if count > data.Count then

		registerNoise(

			position,

			CONFIG.PickupHearing + math.min(weight, 12),

			30

		)

	end

	-- Брошенный предмет

	if count < data.Count then

		registerNoise(

			position,

			CONFIG.DropHearing,

			32

		)

	end

	data.Position = position

	data.Time = now

	data.Grounded = grounded

	data.Count = count

end

-- Дополнительные серверные источники шума

NoiseEvent.Event:Connect(function(position, radius)

	if typeof(position) ~= "Vector3" then
		return
	end

	if type(radius) ~= "number" or radius ~= radius then
		return
	end

	registerNoise(
		position,
		math.clamp(radius, 1, 100),
		25
	)

end)

--==================================================
-- ВЫБОР ИГРОКА
--==================================================

local function findBestTarget()

	local bestPlayer = nil

	local bestScore = -math.huge

	for _, player in ipairs(Players:GetPlayers()) do

		local character, root = getPlayerInfo(player)

		if not character then
			continue
		end

		local distance = (
			Root.Position - root.Position
		).Magnitude

		if distance > CONFIG.VisionDistance then
			continue
		end

		if not canSeePlayer(player) then
			continue
		end

		local score = CONFIG.VisionDistance - distance

		local count = player:GetAttribute("CarryCount") or 0

		local weight = player:GetAttribute("CarriedWeight") or 0

		-- Приоритет игрокам с добычей

		if count > 0 then

			score += 45

			score += count * 7

			score += math.min(weight, 15)

		end

		if distance < 10 then

			score += 25

		end

		if player == target then

			score += 18

		end

		if score > bestScore then

			bestPlayer = player

			bestScore = score

		end

	end

	return bestPlayer

end

--==================================================
-- СИСТЕМА УКРЫТИЙ
--==================================================

local function setupPlayer(player)

	if playerConnections[player] then
		return
	end

	local connections = {}

	playerConnections[player] = connections

	table.insert(

		connections,

		player:GetAttributeChangedSignal(
			"IsHidden"
		):Connect(function()

			witnessedHiding[player] = nil

			hearingData[player] = nil

		end)

	)

	table.insert(

		connections,

		player.CharacterAdded:Connect(function()

			hearingData[player] = nil

			witnessedHiding[player] = nil

			task.defer(refreshRaycastFilter)

		end)

	)

	table.insert(

		connections,

		player.CharacterRemoving:Connect(function()

			hearingData[player] = nil

			witnessedHiding[player] = nil

			task.defer(refreshRaycastFilter)

		end)

	)

	refreshRaycastFilter()

end


Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)

	hearingData[player] = nil

	protectedPlayers[player] = nil

	witnessedHiding[player] = nil

	local connections = playerConnections[player]

	if connections then

		for _, connection in ipairs(connections) do

			connection:Disconnect()

		end

	end

	playerConnections[player] = nil

	task.defer(refreshRaycastFilter)

end)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

--==================================================
-- PATHFINDING
--==================================================

local route = {}

local routeIndex = 1

local routeVersion = 0

local routeComputing = false

local blockedConnection = nil

local lastRequest = -math.huge

local lastGoal = nil

local lastProgress = os.clock()

local previousPosition = Root.Position

local lastJump = 0

local forceRepath = false

local function stopMovement()

	Humanoid:MoveTo(Root.Position)

end

local function clearRoute()

	routeVersion += 1

	route = {}

	routeIndex = 1

	lastRequest = -math.huge

	lastGoal = nil

	forceRepath = false

	lastProgress = os.clock()

	previousPosition = Root.Position

	if blockedConnection then

		blockedConnection:Disconnect()

		blockedConnection = nil

	end

	stopMovement()

end

local function calculateRoute(destination)

	if routeComputing then
		return
	end

	routeComputing = true

	lastRequest = os.clock()

	lastGoal = destination

	forceRepath = false

	local version = routeVersion

	local startPosition = Root.Position

	task.spawn(function()

		local path = PathfindingService:CreatePath({

			AgentRadius = 2,

			AgentHeight = 5,

			AgentCanJump = true,

			AgentCanClimb = false,

			WaypointSpacing = 3,

			Costs = {

				NeighborDoor = 1,

			},


		})

		local success = pcall(function()

			path:ComputeAsync(
				startPosition,
				destination
			)

		end)

		routeComputing = false

		if version ~= routeVersion then
			return
		end

		if not success
			or path.Status ~= Enum.PathStatus.Success then

			route = {}

			routeIndex = 1

			return

		end

		local points = path:GetWaypoints()

		if #points == 0 then
			return
		end

		if blockedConnection then

			blockedConnection:Disconnect()

		end

		route = points

		routeIndex = math.min(2, #points)

		blockedConnection = path.Blocked:Connect(
			function(index)

				if version ~= routeVersion then
					return
				end

				if index >= routeIndex then

					forceRepath = true

				end

			end
		)

	end)

end

--==================================================
-- ОБХОД ПРЕПЯТСТВИЙ
--==================================================

local function navigate(destination, interval)

	local now = os.clock()

	local elapsed = now - lastRequest

	local goalChanged = not lastGoal
		or (lastGoal - destination).Magnitude > 2

	local ended = routeIndex > #route

	if not routeComputing then

		if forceRepath and elapsed >= 0.3 then

			calculateRoute(destination)

		elseif elapsed >= interval
			and (goalChanged or ended) then

			calculateRoute(destination)

		elseif elapsed >= interval * 3 then

			calculateRoute(destination)

		end

	end

	-- Пропускаем уже пройденные точки

	while routeIndex <= #route do

		local point = route[routeIndex]

		local distance = horizontalDistance(
			Root.Position,
			point.Position
		)

		local yDistance = math.abs(
			Root.Position.Y - point.Position.Y
		)

		if distance < 2.1 and yDistance < 5 then

			routeIndex += 1

		else

			break

		end

	end

	local waypoint = route[routeIndex]

	if waypoint then

		if waypoint.Action == Enum.PathWaypointAction.Jump
			and Humanoid.FloorMaterial ~= Enum.Material.Air
			and now - lastJump > 0.5 then

			Humanoid.Jump = true

			lastJump = now

		end

		Humanoid:MoveTo(waypoint.Position)

	else

		Humanoid:MoveTo(destination)

	end

	-- Проверка застревания

	local distanceMoved = (
		Root.Position - previousPosition
	).Magnitude

	if distanceMoved > 1.1 then

		previousPosition = Root.Position

		lastProgress = now

	elseif now - lastProgress > CONFIG.StuckTime then

		if Humanoid.FloorMaterial ~= Enum.Material.Air then

			Humanoid.Jump = true

		end

		lastProgress = now

		forceRepath = true

	end

end

--==================================================
-- ЭМОЦИИ
--==================================================

local faceParts = {

	Head,

	NPC:FindFirstChild("BaldHead"),

}

local function faceAngry(enabled)

	local color = enabled and angrySkin or normalSkin

	for _, part in ipairs(faceParts) do

		if part then

			part.Color = color

		end

	end

end

local function emotion(text, color)

	StateLabel.Text = text

	StateLabel.TextColor3 = color

	StateLabel.Rotation = 0

end

local function playShout()

	if Shout and not Shout.IsPlaying then

		Shout:Play()

	end

end

--==================================================
-- СМЕНА СОСТОЯНИЙ
--==================================================

local function setState(newState)

	if state == newState then
		return
	end

	state = newState

	NPC:SetAttribute("State", state)

	clearRoute()

	angry = false

	NPC:SetAttribute("Angry", false)

	Humanoid.AutoRotate = true

	faceAngry(false)

	if state == "Patrol" then

		target = nil

		NPC:SetAttribute("TargetUserId", 0)

		Humanoid.WalkSpeed = CONFIG.PatrolSpeed

		emotion("", Color3.new(1, 1, 1))

		patrolStarted = os.clock()

		patrolPauseUntil = 0

	elseif state == "Chase" then

		Humanoid.WalkSpeed = CONFIG.ChaseSpeed

		faceAngry(true)

		emotion(
			"!!!",
			Color3.fromRGB(255, 47, 47)
		)

		playShout()

	elseif state == "Search" then

		target = nil

		NPC:SetAttribute("TargetUserId", 0)

		Humanoid.WalkSpeed = CONFIG.SearchSpeed

		emotion(
			"???",
			Color3.fromRGB(255, 184, 52)
		)

	elseif state == "Investigate" then

		target = nil

		NPC:SetAttribute("TargetUserId", 0)

		Humanoid.WalkSpeed = CONFIG.InvestigateSpeed

		emotion(
			"?!",
			Color3.fromRGB(255, 210, 59)
		)

	elseif state == "Stunned" then

		target = nil

		NPC:SetAttribute("TargetUserId", 0)

		Humanoid.WalkSpeed = 0

		Humanoid.AutoRotate = false

		emotion(
			"★ ★ ★",
			Color3.fromRGB(255, 226, 39)
		)

		if Slip then
			Slip:Play()
		end

	elseif state == "Attack" then

		Humanoid.WalkSpeed = 0

		faceAngry(true)

		emotion(
			"GOT YOU!",
			Color3.fromRGB(255, 50, 50)
		)

	end

end

--==================================================
-- НАЧАЛО ПОГОНИ
--==================================================

local function startChase(player)

	local character, root = getPlayerInfo(player)

	if not character then
		return
	end

	local switching = state == "Chase"

	target = player

	lastSeenPosition = root.Position

	lastSeenTime = os.clock()

	lastSwitch = os.clock()

	chaseStarted = os.clock()

	pendingNoise = nil

	NPC:SetAttribute("TargetUserId", player.UserId)

	if switching then

		clearRoute()

		angry = false

		NPC:SetAttribute("Angry", false)

		Humanoid.WalkSpeed = CONFIG.ChaseSpeed

		emotion(
			"!!!",
			Color3.fromRGB(255, 47, 47)
		)

	else

		setState("Chase")

	end

end

--==================================================
-- НАЧАЛО ПОИСКА
--==================================================

-- Серверная проверка до исчезновения игрока

local hidingCheck = ServerScriptService:FindFirstChild(
	"CanHideFromNeighbor"
)

if not hidingCheck then

	hidingCheck = Instance.new("BindableFunction")

	hidingCheck.Name = "CanHideFromNeighbor"

	hidingCheck.Parent = ServerScriptService

end

assert(hidingCheck:IsA("BindableFunction"))

hidingCheck.OnInvoke = function(player)

	if typeof(player) ~= "Instance"
		or not player:IsA("Player") then

		return false

	end

	if state == "Stunned" then

		return true

	end

	local character, playerRoot = getPlayerInfo(
		player,
		true
	)

	if not character then

		return true

	end

	local distance = (
		Root.Position - playerRoot.Position
	).Magnitude

	if distance < 10
		and canSeePlayer(player, true) then

		if state ~= "Attack"
			and state ~= "Investigate" then

			if target ~= player or state ~= "Chase" then

				startChase(player)

			end

		end

		return false

	end

	return true

end

local function beginSearch(position, duration, heard)

	if not position then

		setState("Patrol")

		return

	end

	if state == "Search" then

		clearRoute()

	else

		setState("Search")

	end

	Humanoid.AutoRotate = true

	searchPosition = position

	searchStarted = os.clock()

	searchDuration = duration

	searchArrived = nil

	if heard then

		emotion(
			"?",
			Color3.fromRGB(255, 229, 61)
		)

	else

		emotion(
			"???",
			Color3.fromRGB(255, 173, 48)
		)

	end

end

--==================================================
-- ПОИМКА ИГРОКА
--==================================================

local function catchPlayer(player)

	local now = os.clock()

	if now - lastAttack < CONFIG.AttackCooldown then
		return
	end

	local character, root = getPlayerInfo(player)

	if not character then
		return
	end

	if (Root.Position - root.Position).Magnitude
		>= CONFIG.CatchDistance then

		return

	end

	if not clearSight(root.Position) then
		return
	end

	local baseName = player:GetAttribute("BaseName")

	if not baseName then
		return
	end

	local base = Bases:FindFirstChild(baseName)

	if not base then
		return
	end

	if base:GetAttribute("OwnerUserId") ~= player.UserId then
		return
	end

	local spawn = base:FindFirstChild("SpawnLocation")

	if not spawn then
		return
	end

	lastAttack = now

	attackEnd = now + 0.9

	protectedPlayers[player] =
		now + CONFIG.ProtectionAfterCatch

	player:SetAttribute("IsCaught", true)

	player:SetAttribute("IsHidden", false)

	witnessedHiding[player] = nil

	pendingNoise = nil

	setState("Attack")

	local success, dropped = pcall(function()

		return DropOnCatch:Invoke(player)

	end)

	if not success or not dropped then

		warn(
			"[BORIS] Не удалось сбросить предметы:",
			dropped
		)

		player:SetAttribute("IsCaught", false)

		setState("Patrol")

		return

	end

	if player.Parent == Players then

		CaughtEffect:FireClient(player)

	end

	if player.Character == character
		and root.Parent
		and base:GetAttribute("OwnerUserId") == player.UserId then

		local position = spawn.Position
			+ Vector3.new(0, 3.5, 0)

		root.AssemblyLinearVelocity = Vector3.zero

		root.AssemblyAngularVelocity = Vector3.zero

		character:PivotTo(

			CFrame.lookAt(

				position,

				Vector3.new(0, position.Y, -50)

			)

		)

	end

	hearingData[player] = nil

	task.delay(1, function()

		if player.Parent == Players then

			player:SetAttribute("IsCaught", false)

		end

	end)

	target = nil

	NPC:SetAttribute("TargetUserId", 0)

	print("😡 Борис поймал:", player.Name)

end

--==================================================
-- ПАТРУЛИРОВАНИЕ
--==================================================

local function updatePatrol()

	local visible = findBestTarget()

	if visible then

		startChase(visible)

		return

	end

	-- Реагирует на слышимый шум

	if pendingNoise then

		local noise = pendingNoise

		pendingNoise = nil

		if os.clock() - noise.Time < 1.5 then

			beginSearch(
				noise.Position,
				CONFIG.NoiseMemory,
				true
			)

			return

		end

	end

	local now = os.clock()

	if now < patrolPauseUntil then

		stopMovement()

		Root.CFrame = Root.CFrame
			* CFrame.Angles(0, math.rad(5), 0)

		return

	end

	local destination = PatrolPoints[patrolIndex]

	local distance = horizontalDistance(
		Root.Position,
		destination
	)

	if distance < 3.5
		or now - patrolStarted > CONFIG.PatrolPointTimeout then

		patrolIndex += 1

		if patrolIndex > #PatrolPoints then

			patrolIndex = 1

		end

		patrolStarted = now

		patrolPauseUntil = now
			+ random:NextNumber(0.4, 1.4)

		clearRoute()

		return

	end

	navigate(
		destination,
		CONFIG.PatrolRepath
	)

end

--==================================================
-- ПОГОНЯ
--==================================================

local function updateChase()

	local now = os.clock()

	local character, playerRoot = getPlayerInfo(target)

	if not character then

		local other = findBestTarget()

		if other then

			startChase(other)

		else

			beginSearch(
				lastSeenPosition,
				CONFIG.MemoryTime,
				false
			)

		end

		return

	end

	local distance = (
		playerRoot.Position - Root.Position
	).Magnitude

	if distance < CONFIG.CatchDistance
		and clearSight(playerRoot.Position) then

		catchPlayer(target)

		return

	end

	if not canSeePlayer(target) then

		beginSearch(
			lastSeenPosition,
			CONFIG.MemoryTime,
			false
		)

		return

	end

	lastSeenPosition = playerRoot.Position

	lastSeenTime = now

	-- Переключение на более интересную цель

	if now - lastSwitch >= CONFIG.SwitchCooldown then

		local better = findBestTarget()

		if better and better ~= target then

			startChase(better)

			return

		end

	end

	-- Режим ярости

	if not angry
		and now - chaseStarted >= CONFIG.AngryAfter then

		angry = true

		NPC:SetAttribute("Angry", true)

		Humanoid.WalkSpeed = CONFIG.AngrySpeed

		emotion(
			"ANGRY!",
			Color3.fromRGB(255, 24, 24)
		)

		playShout()

	end

	-- Если цель прямо перед ним и на том же уровне,
	-- бежим напрямую без задержки Pathfinding.

	local heightDifference = math.abs(
		Root.Position.Y - playerRoot.Position.Y
	)

	local directPath = not workspace:Raycast(
		Root.Position,
		playerRoot.Position - Root.Position,
		sightParams
	)

	if directPath
		and heightDifference < 3
		and distance < 22 then

		Humanoid:MoveTo(playerRoot.Position)

	else

		navigate(
			lastSeenPosition,
			CONFIG.ChaseRepath
		)

	end

end

--==================================================
-- ПОИСК ПОТЕРЯННОГО ИГРОКА
--==================================================

local function updateSearch()

	local now = os.clock()

	local visible = findBestTarget()

	if visible then

		startChase(visible)

		return

	end

	-- Реагирует на новые звуки во время поиска

	if pendingNoise then

		local noise = pendingNoise

		pendingNoise = nil

		if now - noise.Time < 1.2 then

			if not searchPosition
				or (noise.Position - searchPosition).Magnitude > 3 then

				beginSearch(
					noise.Position,
					CONFIG.NoiseMemory,
					true
				)

			end

		end

	end

	if not searchPosition then

		setState("Patrol")

		return

	end

	if now - searchStarted > searchDuration then

		setState("Patrol")

		return

	end

	local distance = (
		Root.Position - searchPosition
	).Magnitude

	if distance < 5 then

		if not searchArrived then

			searchArrived = now

			clearRoute()

			Humanoid.AutoRotate = false

			emotion(
				"???",
				Color3.fromRGB(255, 185, 45)
			)

		end

		-- Осматривается по сторонам

		Root.CFrame = Root.CFrame
			* CFrame.Angles(0, math.rad(11), 0)

	else

		Humanoid.AutoRotate = true

		navigate(
			searchPosition,
			CONFIG.ChaseRepath
		)

	end

end

--==================================================
-- БУДИЛЬНИК-ПРИМАНКА
--==================================================

AlarmEvent.Event:Connect(function(position, duration)

	if typeof(position) ~= "Vector3" then
		return
	end

	if not insideTerritory(position) then
		return
	end

	if state == "Stunned" or state == "Attack" then
		return
	end

	if type(duration) ~= "number" or duration ~= duration then

		duration = CONFIG.AlarmDuration

	end

	soundPosition = position

	soundStarted = os.clock()

	soundArrived = nil

	soundDuration = math.clamp(duration, 1, 10)

	pendingNoise = nil

	if state == "Investigate" then

		clearRoute()

	else

		setState("Investigate")

	end

	Humanoid.AutoRotate = true

end)

local function updateInvestigate()

	if not soundPosition then

		setState("Patrol")

		return

	end

	local now = os.clock()

	if soundArrived then

		if now - soundArrived >= soundDuration then

			soundPosition = nil

			setState("Patrol")

			return

		end

		Root.CFrame = Root.CFrame
			* CFrame.Angles(0, math.rad(12), 0)

		return

	end

	if now - soundStarted > CONFIG.AlarmTravelTimeout then

		setState("Patrol")

		return

	end

	if (Root.Position - soundPosition).Magnitude < 5 then

		soundArrived = now

		clearRoute()

		Humanoid.AutoRotate = false

		return

	end

	navigate(
		soundPosition,
		CONFIG.ChaseRepath
	)

end

--==================================================
-- БАНАНОВАЯ КОЖУРА
--==================================================

StunEvent.Event:Connect(function(duration)

	if type(duration) ~= "number" or duration ~= duration then

		duration = CONFIG.StunDuration

	end

	duration = math.clamp(duration, 0.2, 10)

	stunEnd = math.max(

		stunEnd,

		os.clock() + duration

	)

	NPC:SetAttribute("IsStunned", true)

	pendingNoise = nil

	setState("Stunned")

	Humanoid:Move(Vector3.zero)

	Root.AssemblyLinearVelocity = Vector3.zero

end)

local function updateStunned()

	local now = os.clock()

	stopMovement()

	Humanoid.WalkSpeed = 0

	StateLabel.Rotation = math.sin(now * 9) * 15

	if now >= stunEnd then

		NPC:SetAttribute("IsStunned", false)

		StateLabel.Rotation = 0

		setState("Patrol")

	end

end

--==================================================
-- ЗАЩИТА ОТ ВЫХОДА ЗА КАРТУ
--==================================================

local function checkNPCPosition()

	if Root.Position.Y < -15 then

		local spawn = House:FindFirstChild("NeighborSpawn")

		if spawn then

			clearRoute()

			Root.AssemblyLinearVelocity = Vector3.zero

			Root.AssemblyAngularVelocity = Vector3.zero

			NPC:PivotTo(
				CFrame.new(
					spawn.Position + Vector3.new(0, 3.5, 0)
				)
			)

			NPC:SetAttribute("IsStunned", false)

			setState("Patrol")

		end

	end

end

--==================================================
-- ЗАПУСК
--==================================================

NPC:SetAttribute("State", "Patrol")

NPC:SetAttribute("IsStunned", false)

NPC:SetAttribute("TargetUserId", 0)

NPC:SetAttribute("Angry", false)

StateLabel.Text = ""

faceAngry(false)

print("========================================")

print("😡 UNCLE BORIS V3 ЗАПУЩЕН")

print("👀 Зрение: 65 студов")

print("👂 Слух активирован")

print("🧠 Система памяти активирована")

print("🏃 Умное преследование активировано")

print("🔥 Режим ярости активирован")

print("🍌 Поддержка оглушения активирована")

print("⏰ Поддержка будильника активирована")

print("========================================")

--==================================================
-- ГЛАВНЫЙ ЦИКЛ
--==================================================

while NPC.Parent and Humanoid.Health > 0 do

	task.wait(CONFIG.UpdateInterval)

	checkNPCPosition()

	-- Слух работает даже за спиной

	if state ~= "Stunned"
		and state ~= "Attack"
		and state ~= "Investigate" then

		for _, player in ipairs(Players:GetPlayers()) do

			updateHearing(player)

		end

	end

	-- Старый шум забывается

	if pendingNoise
		and os.clock() - pendingNoise.Time > 1.5 then

		pendingNoise = nil

	end

	if state == "Patrol" then

		updatePatrol()

	elseif state == "Chase" then

		updateChase()

	elseif state == "Search" then

		updateSearch()

	elseif state == "Investigate" then

		updateInvestigate()

	elseif state == "Stunned" then

		updateStunned()

	elseif state == "Attack" then

		if os.clock() >= attackEnd then

			setState("Patrol")

		end

	end

end