--==================================================
-- CRAZY NEIGHBOR
-- HIDING MANAGER V1
-- Укрытия и серверная скрытность
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Remotes = RS:WaitForChild("Remotes")

local HideToggle = Remotes:WaitForChild("HideToggle")

local CrouchToggle = Remotes:WaitForChild("CrouchToggle")

local Toast = Remotes:WaitForChild("ToastNotification")

local House = workspace:WaitForChild(
	"Map"
):WaitForChild("NeighborHouse")

local Spots = House:WaitForChild("HidingSpots")

local ActiveLoot = workspace:WaitForChild("ActiveLoot")

local ActiveGadgets = workspace:WaitForChild("ActiveGadgets")

local hiddenPlayers = {}

local occupiedSpots = {}

local spotRecords = {}

local lastRequest = {}

local lastCrouch = {}

local connections = {}

local CROUCH_COOLDOWN = 0.25

local HIDE_COOLDOWN = 0.5

--==================================================
-- УВЕДОМЛЕНИЯ
--==================================================

local function notify(player, message, kind)

	if player.Parent == Players then

		Toast:FireClient(
			player,
			message,
			kind or "Info"
		)

	end

end

local function getCharacter(player)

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

	if humanoid.Health <= 0 then
		return
	end

	return character, root, humanoid

end

--==================================================
-- ЗАПОМИНАНИЕ ВНЕШНЕГО ВИДА
--==================================================

local function hideObject(record, object)

	if record.Visuals[object] then
		return
	end

	if object:IsA("BasePart") then

		record.Visuals[object] = {

			Transparency = object.Transparency,

			CanCollide = object.CanCollide,

			CastShadow = object.CastShadow,

		}

		object.Transparency = 1

		object.CanCollide = false

		object.CastShadow = false

	elseif object:IsA("Decal")
		or object:IsA("Texture") then

		record.Visuals[object] = {

			Transparency = object.Transparency,

		}

		object.Transparency = 1

	elseif object:IsA("ParticleEmitter")
		or object:IsA("Trail")
		or object:IsA("Beam")
		or object:IsA("Highlight")
		or object:IsA("BillboardGui")
		or object:IsA("SurfaceGui")
		or object:IsA("Light")
		or object:IsA("Smoke")
		or object:IsA("Fire")
		or object:IsA("Sparkles") then

		record.Visuals[object] = {

			Enabled = object.Enabled,

		}

		object.Enabled = false

	end

end

local function restoreVisuals(record)

	for object, properties in pairs(record.Visuals) do

		if object.Parent then

			for property, value in pairs(properties) do

				pcall(function()

					object[property] = value

				end)

			end

		end

	end

	table.clear(record.Visuals)

end

--==================================================
-- ОСВОБОЖДЕНИЕ УКРЫТИЯ
--==================================================

local function leaveSpot(player, silent)

	local record = hiddenPlayers[player]

	if not record then

		if player.Parent == Players then

			player:SetAttribute("IsHidden", false)

		end

		return false

	end

	hiddenPlayers[player] = nil

	if occupiedSpots[record.Spot] == player then

		occupiedSpots[record.Spot] = nil

	end

	if record.AddedConnection then

		record.AddedConnection:Disconnect()

	end

	if record.Spot.Parent then

		record.Spot:SetAttribute("Occupied", false)

		record.Spot:SetAttribute("OccupantUserId", 0)

		if record.Prompt and record.Prompt.Parent then

			record.Prompt.Enabled = true

		end

	end

	restoreVisuals(record)

	local root = record.Root

	local humanoid = record.Humanoid

	if root and root.Parent then

		root.Anchored = record.OldAnchored

		root.AssemblyLinearVelocity = Vector3.zero

		root.AssemblyAngularVelocity = Vector3.zero

	end

	if humanoid and humanoid.Parent then

		humanoid.AutoRotate = record.OldAutoRotate

		humanoid.DisplayDistanceType = record.OldDisplayType

	end

	if player.Parent == Players then

		player:SetAttribute("IsHidden", false)

		player:SetAttribute("HidingSpot", "")

		player:SetAttribute("HidingType", "")

		if not silent then

			notify(
				player,
				"Ты вышел из укрытия.",
				"Info"
			)

		end

	end

	return true

end

--==================================================
-- СЕРВЕРНЫЙ ВЫХОД ИЗ УКРЫТИЯ
--==================================================

local release = SSS:FindFirstChild("ReleaseHiding")

if not release then

	release = Instance.new("BindableFunction")

	release.Name = "ReleaseHiding"

	release.Parent = SSS

end

assert(release:IsA("BindableFunction"))

-- Событие успешного укрытия (этап 12)
-- Нужно для ежедневных заданий.

local hidEvent = SSS:FindFirstChild(
	"PlayerSuccessfullyHid"
)

if not hidEvent then

	hidEvent = Instance.new("BindableEvent")

	hidEvent.Name = "PlayerSuccessfullyHid"

	hidEvent.Parent = SSS

end

assert(hidEvent:IsA("BindableEvent"))

release.OnInvoke = function(player)

	if typeof(player) ~= "Instance"
		or not player:IsA("Player") then

		return false

	end

	return leaveSpot(player, true)

end

--==================================================
-- ПРОВЕРКА ДОСТУПНОСТИ УКРЫТИЯ
--==================================================

local function canEnter(player, record)

	if player.Parent ~= Players then
		return false
	end

	if player:GetAttribute("DataLoaded") ~= true then
		return false
	end

	if hiddenPlayers[player] then
		return false
	end

	if player:GetAttribute("IsHidden")
		or player:GetAttribute("IsCaught")
		or player:GetAttribute("IsSlipped") then

		return false

	end

	if occupiedSpots[record.Spot] then
		return false
	end

	if not record.Spot.Parent then
		return false
	end

	if not record.Prompt.Enabled then
		return false
	end

	local character, root, humanoid = getCharacter(player)

	if not character then
		return false
	end

	if root.Anchored or humanoid.PlatformStand then
		return false
	end

	if humanoid.FloorMaterial == Enum.Material.Air then
		return false
	end

	local distance = (
		root.Position - record.Spot.Position
	).Magnitude

	if distance > 8 then
		return false
	end

	local params = RaycastParams.new()

	params.FilterType = Enum.RaycastFilterType.Exclude

	params.FilterDescendantsInstances = {

		character,

		record.Spot,

		ActiveLoot,

		ActiveGadgets,

	}

	local obstruction = workspace:Raycast(

		root.Position,

		record.Spot.Position - root.Position,

		params

	)

	if obstruction then
		return false
	end

	return true

end

--==================================================
-- ВХОД В УКРЫТИЕ
--==================================================

local function enterSpot(player, spotRecord)

	if not canEnter(player, spotRecord) then
		return
	end

	local check = SSS:FindFirstChild(
		"CanHideFromNeighbor"
	)

	if not check or not check:IsA("BindableFunction") then

		notify(
			player,
			"Система укрытий ещё загружается.",
			"Warning"
		)

		return

	end

	local success, allowed = pcall(function()

		return check:Invoke(player)

	end)

	if not success then

		warn("[HidingManager] Ошибка проверки Бориса:", allowed)

		return

	end

	if not allowed then

		notify(

			player,

			"Борис видел тебя! Быстрее убегай!",

			"Error"

		)

		return

	end

	-- Повторная проверка после BindableFunction.

	if not canEnter(player, spotRecord) then
		return
	end

	local character, root, humanoid = getCharacter(player)

	if not character then
		return
	end

	local spot = spotRecord.Spot

	local record = {

		Spot = spot,

		Prompt = spotRecord.Prompt,

		Character = character,

		Root = root,

		Humanoid = humanoid,

		OldAnchored = root.Anchored,

		OldAutoRotate = humanoid.AutoRotate,

		OldDisplayType = humanoid.DisplayDistanceType,

		Visuals = {},

		AddedConnection = nil,

	}

	-- Резервируем укрытие до изменения персонажа.

	hiddenPlayers[player] = record

	occupiedSpots[spot] = player

	spot:SetAttribute("Occupied", true)

	spot:SetAttribute("OccupantUserId", player.UserId)

	spotRecord.Prompt.Enabled = false

	player:SetAttribute("IsCrouching", false)

	player:SetAttribute("HidingSpot", spot.Name)

	player:SetAttribute(
		"HidingType",
		spotRecord.HideType
	)

	player:SetAttribute("IsHidden", true)

	hidEvent:Fire(player)

	root.AssemblyLinearVelocity = Vector3.zero

	root.AssemblyAngularVelocity = Vector3.zero

	root.Anchored = true

	humanoid.AutoRotate = false

	humanoid.DisplayDistanceType =
		Enum.HumanoidDisplayDistanceType.None

	for _, object in ipairs(character:GetDescendants()) do

		hideObject(record, object)

	end

	record.AddedConnection = character.DescendantAdded:Connect(
		function(object)

			if hiddenPlayers[player] == record then

				hideObject(record, object)

			end

		end
	)

	notify(

		player,

		"Ты спрятался! Борис тебя не видит.",

		"Success"

	)

end

--==================================================
-- РЕГИСТРАЦИЯ УКРЫТИЙ
--==================================================

local SPOT_NAMES = {

	Bush = "Куст",

	Box = "Коробка",

	Wardrobe = "Шкаф",

}

local function registerSpot(spot)

	if not spot:IsA("BasePart") then
		return
	end

	-- Защита от повторной регистрации

	if spotRecords[spot] then
		return
	end

	local hideType = spot:GetAttribute("HideType")

	if not SPOT_NAMES[hideType] then
		return
	end

	local prompt = spot:FindFirstChild(
		"HidePrompt",
		true
	)

	if not prompt then

		prompt = Instance.new("ProximityPrompt")

		prompt.Name = "HidePrompt"

		prompt.Parent = spot

	end

	spot:SetAttribute("Occupied", false)

	spot:SetAttribute("OccupantUserId", 0)

	prompt.ActionText = "Спрятаться"

	prompt.ObjectText = SPOT_NAMES[hideType]

	prompt.KeyboardKeyCode = Enum.KeyCode.E

	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX

	prompt.MaxActivationDistance = 7

	prompt.HoldDuration = 0.35

	prompt.RequiresLineOfSight = false

	prompt.Enabled = true

	local record = {

		Spot = spot,

		HideType = hideType,

		Prompt = prompt,

		Holding = setmetatable({}, {__mode = "k"}),

	}

	spotRecords[spot] = record

	prompt.PromptButtonHoldBegan:Connect(function(player)

		if canEnter(player, record) then

			record.Holding[player] = os.clock()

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

		local now = os.clock()

		local held = now - started

		if held < prompt.HoldDuration - 0.08
			or held > prompt.HoldDuration + 2 then

			return

		end

		if now < (lastRequest[player] or 0) then
			return
		end

		lastRequest[player] = now + HIDE_COOLDOWN

		enterSpot(player, record)

	end)

	spot.Destroying:Connect(function()

		local occupant = occupiedSpots[spot]

		if occupant then

			leaveSpot(occupant, true)

		end

		spotRecords[spot] = nil

	end)

end

for _, spot in ipairs(Spots:GetChildren()) do

	registerSpot(spot)

end

-- Новые укрытия (ЭТАП 14) регистрируются сразу

Spots.ChildAdded:Connect(function(spot)

	task.defer(registerSpot, spot)

end)

--==================================================
-- ВЫХОД ПО КНОПКЕ
-- Клиент не выбирает укрытие и координаты.
--==================================================

HideToggle.OnServerEvent:Connect(function(player)

	if not hiddenPlayers[player] then
		return
	end

	local now = os.clock()

	if now < (lastRequest[player] or 0) then
		return
	end

	lastRequest[player] = now + HIDE_COOLDOWN

	leaveSpot(player, false)

end)

--==================================================
-- ПРИСЕДАНИЕ
--==================================================

CrouchToggle.OnServerEvent:Connect(function(player)

	local now = os.clock()

	if now < (lastCrouch[player] or 0) then
		return
	end

	lastCrouch[player] = now + CROUCH_COOLDOWN

	if player:GetAttribute("DataLoaded") ~= true then
		return
	end

	if player:GetAttribute("IsCaught")
		or player:GetAttribute("IsHidden")
		or player:GetAttribute("IsSlipped") then

		return

	end

	local character, root, humanoid = getCharacter(player)

	if not character then
		return
	end

	if root.Anchored
		or humanoid.PlatformStand
		or humanoid.Sit then

		return

	end

	local enabled = player:GetAttribute(
		"IsCrouching"
	) == true

	if not enabled
		and humanoid.FloorMaterial == Enum.Material.Air then

		return

	end

	player:SetAttribute(
		"IsCrouching",
		not enabled
	)

end)

--==================================================
-- НАСТРОЙКА ИГРОКА
--==================================================

local function setupPlayer(player)

	if connections[player] then
		return
	end

	local list = {}

	connections[player] = list

	player:SetAttribute("IsCrouching", false)

	player:SetAttribute("HidingSpot", "")

	player:SetAttribute("HidingType", "")

	local function add(connection)

		table.insert(list, connection)

	end

	local function reset()

		player:SetAttribute("IsCrouching", false)

		leaveSpot(player, true)

	end

	local function characterAdded(character)

		reset()

		local humanoid = character:WaitForChild(
			"Humanoid",
			10
		)

		if not humanoid then
			return
		end

		if connections[player] ~= list then
			return
		end

		add(humanoid.Died:Connect(function()

			if player.Character == character then

				reset()

			end

		end))

		add(humanoid.StateChanged:Connect(
			function(_, newState)

				if player.Character ~= character then
					return
				end

				if newState == Enum.HumanoidStateType.Jumping
					or newState == Enum.HumanoidStateType.Swimming
					or newState == Enum.HumanoidStateType.Climbing
					or newState == Enum.HumanoidStateType.Seated then

					player:SetAttribute("IsCrouching", false)

				end

			end
			))

	end

	add(player.CharacterAdded:Connect(characterAdded))

	add(player.CharacterRemoving:Connect(reset))

	add(player:GetAttributeChangedSignal(
		"IsCaught"
		):Connect(function()

			if player:GetAttribute("IsCaught") then

				reset()

			end

		end))

	add(player:GetAttributeChangedSignal(
		"IsSlipped"
		):Connect(function()

			if player:GetAttribute("IsSlipped") then

				player:SetAttribute("IsCrouching", false)

			end

		end))

	add(player:GetAttributeChangedSignal(
		"IsHidden"
		):Connect(function()

			if not player:GetAttribute("IsHidden")
				and hiddenPlayers[player] then

				leaveSpot(player, true)

			end

		end))

	if player.Character then

		task.spawn(characterAdded, player.Character)

	end

end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

Players.PlayerRemoving:Connect(function(player)

	leaveSpot(player, true)

	if connections[player] then

		for _, connection in ipairs(connections[player]) do

			connection:Disconnect()

		end

	end

	connections[player] = nil

	lastRequest[player] = nil

	lastCrouch[player] = nil

end)

--==================================================
-- РЕЗЕРВНАЯ ПРОВЕРКА УКРЫТИЙ
--==================================================

task.spawn(function()

	while true do

		task.wait(0.5)

		for player, record in pairs(hiddenPlayers) do

			if player.Parent ~= Players
				or not record.Spot.Parent
				or not record.Root.Parent
				or player.Character ~= record.Character
				or record.Humanoid.Health <= 0 then

				leaveSpot(player, true)

			end

		end

	end

end)

local count = 0

for _ in pairs(spotRecords) do

	count += 1

end

print("==========================================")
print("[HidingManager] Укрытия запущены")
print("[HidingManager] Количество:", count)
print("[HidingManager] Приседание активировано")
print("==========================================")