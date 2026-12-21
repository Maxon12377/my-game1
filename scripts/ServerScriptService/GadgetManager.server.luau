--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- GADGET MANAGER V1.0
-- Сервер: магазин и использование гаджетов
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

--==================================================
-- ЗАВИСИМОСТИ
--==================================================

local Config = require(
	RS:WaitForChild("Modules"):WaitForChild("GadgetsConfig")
)

local Remotes = RS:WaitForChild("Remotes")

local BuyGadget = Remotes:WaitForChild("BuyGadget")
local UseGadget = Remotes:WaitForChild("UseGadget")
local Toast = Remotes:WaitForChild("ToastNotification")

local Models = RS:WaitForChild("GadgetModels")

local Profiles = SS:WaitForChild("PlayerData")

local Map = workspace:WaitForChild("Map")

local Bases = Map:WaitForChild("PlayerBases")

local House = Map:WaitForChild("NeighborHouse")

local Territory = House:WaitForChild("Territory")

local Neighbor = workspace:WaitForChild("Neighbor")

local Active = workspace:FindFirstChild("ActiveGadgets")

if not Active then

	Active = Instance.new("Folder")
	Active.Name = "ActiveGadgets"
	Active.Parent = workspace

end

--==================================================
-- ПРОВЕРКА МОДЕЛЕЙ
--==================================================

local IDS = {
	"Banana",
	"Alarm",
	"EnergyDrink",
}

for _, id in ipairs(IDS) do

	local config = Config.GetGadget(id)

	assert(config, "Нет гаджета в Config: " .. id)

	local model = Models:FindFirstChild(config.ModelName)

	assert(
		model and model:IsA("Model") and model.PrimaryPart,
		"Не найдена модель " .. config.ModelName
			.. ". Выполни генератор из шага 1."
	)

end

--==================================================
-- СЕРВЕРНЫЕ ТАБЛИЦЫ
--==================================================

local sessions = {}

local activeBananas = {}

local activeObjects = {}

local slippedPlayers = {}

local shopPrompts = {}

local function getTime()

	return workspace:GetServerTimeNow()

end

local function notify(player, message, kind)

	if player and player.Parent == Players then

		Toast:FireClient(player, message, kind or "Info")

	end

end

--==================================================
-- ПРОФИЛЬ ИГРОКА
--==================================================

local function getData(player)

	if player.Parent ~= Players then
		return nil
	end

	if player:GetAttribute("DataLoaded") ~= true then
		return nil
	end

	local data = Profiles:FindFirstChild(
		tostring(player.UserId)
	)

	if not data then
		return nil
	end

	if not data:FindFirstChild("Money") then
		return nil
	end

	if not data:FindFirstChild("GadgetsInventory") then
		return nil
	end

	return data

end

local function getCharacter(player)

	local character = player.Character

	if not character then
		return nil
	end

	local root = character:FindFirstChild(
		"HumanoidRootPart"
	)

	local humanoid = character:FindFirstChildOfClass(
		"Humanoid"
	)

	if not root or not humanoid then
		return nil
	end

	if humanoid.Health <= 0 then
		return nil
	end

	if player:GetAttribute("IsCaught") == true then
		return nil
	end

	if player:GetAttribute("IsHidden") == true then
		return nil
	end

	return character, root, humanoid

end

--==================================================
-- ТЕРРИТОРИЯ СОСЕДА
--==================================================

local function isInTerritory(position)

	local localPos = Territory.CFrame:PointToObjectSpace(
		position
	)

	local half = Territory.Size * 0.5

	return math.abs(localPos.X) <= half.X
		and math.abs(localPos.Y) <= half.Y
		and math.abs(localPos.Z) <= half.Z

end

--==================================================
-- ПРОВЕРКА МАГАЗИНА
--==================================================

local function getShop(player)

	local baseName = player:GetAttribute("BaseName")

	if typeof(baseName) ~= "string" then
		return nil
	end

	local base = Bases:FindFirstChild(baseName)

	if not base then
		return nil
	end

	if base:GetAttribute("OwnerUserId") ~= player.UserId then
		return nil
	end

	local shop = base:FindFirstChild("GadgetShop")

	if not shop or not shop:IsA("BasePart") then
		return nil
	end

	if shop:GetAttribute("OwnerUserId") ~= player.UserId then
		return nil
	end

	local _, root = getCharacter(player)

	if not root then
		return nil
	end

	local distance = (root.Position - shop.Position).Magnitude

	if distance > (Config.ShopDistance or 12) then
		return nil
	end

	return shop

end

--==================================================
-- ПОДГОТОВКА КАСТОВ
--==================================================

local function makeRayParams()

	local ignore = {
		Active,
		Neighbor,
		Territory,
	}

	local loot = workspace:FindFirstChild("ActiveLoot")

	if loot then
		table.insert(ignore, loot)
	end

	local points = workspace:FindFirstChild("LootSpawns")

	if points then
		table.insert(ignore, points)
	end

	for _, player in ipairs(Players:GetPlayers()) do

		if player.Character then
			table.insert(ignore, player.Character)
		end

	end

	local params = RaycastParams.new()

	params.FilterType = Enum.RaycastFilterType.Exclude

	params.FilterDescendantsInstances = ignore

	params.IgnoreWater = true

	params.RespectCanCollide = true

	return params

end

local function findGround(position, params)

	local result = workspace:Raycast(

		position + Vector3.new(0, 1, 0),

		Vector3.new(0, -12, 0),

		params

	)

	if not result then
		return nil
	end

	if result.Normal.Y < 0.65 then
		return nil
	end

	return result.Position + Vector3.new(0, 0.06, 0)

end

--==================================================
-- УЧЁТ АКТИВНЫХ ОБЪЕКТОВ
--==================================================

local function registerObject(player, model)

	activeObjects[model] = player

	local session = sessions[player]

	if session then
		session.ActiveCount += 1
	end

	model.Destroying:Connect(function()

		activeBananas[model] = nil

		local owner = activeObjects[model]

		activeObjects[model] = nil

		local ownerSession = owner and sessions[owner]

		if ownerSession then

			ownerSession.ActiveCount = math.max(
				0,
				ownerSession.ActiveCount - 1
			)

		end

	end)

end

--==================================================
-- КРАСИВАЯ ВСПЫШКА
--==================================================

local function createPulse(position, color, maxSize)

	local pulse = Instance.new("Part")

	pulse.Name = "GadgetPulse"
	pulse.Shape = Enum.PartType.Ball
	pulse.Size = Vector3.new(0.3, 0.3, 0.3)

	pulse.Anchored = true
	pulse.CanCollide = false
	pulse.CanTouch = false
	pulse.CanQuery = false

	pulse.CastShadow = false
	pulse.Material = Enum.Material.Neon
	pulse.Color = color
	pulse.Transparency = 0.45

	pulse.Position = position
	pulse.Parent = Active

	local tween = TweenService:Create(

		pulse,

		TweenInfo.new(
			0.55,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.Out
		),

		{
			Size = Vector3.new(maxSize, maxSize, maxSize),
			Transparency = 1,
		}

	)

	tween:Play()

	Debris:AddItem(pulse, 0.65)

end

--==================================================
-- ПАДЕНИЕ ИГРОКА НА БАНАНЕ
--==================================================

local function slipPlayer(player, owner)

	local character, root, humanoid = getCharacter(player)

	if not character then
		return false
	end

	if slippedPlayers[player] then
		return false
	end

	if not isInTerritory(root.Position) then
		return false
	end

	local session = sessions[player]

	if not session then
		return false
	end

	local now = getTime()

	if session.SlipProtection > now then
		return false
	end

	session.SlipProtection = now + 5

	local token = {}

	slippedPlayers[player] = token

	player:SetAttribute("IsSlipped", true)

	local oldPlatformStand = humanoid.PlatformStand

	local oldAutoRotate = humanoid.AutoRotate

	humanoid.PlatformStand = true
	humanoid.AutoRotate = false

	local direction = root.CFrame.LookVector

	root.AssemblyLinearVelocity = Vector3.new(

		direction.X * 12,

		5,

		direction.Z * 12

	)

	root.AssemblyAngularVelocity = Vector3.new(
		-4, 0, 3
	)

	notify(
		player,
		"Ты поскользнулся на банане!",
		"Warning"
	)

	notify(
		owner,
		player.DisplayName .. " поскользнулся на твоём банане!",
		"Success"
	)

	local function recover()

		if slippedPlayers[player] ~= token then
			return
		end

		slippedPlayers[player] = nil

		if player.Parent == Players then
			player:SetAttribute("IsSlipped", false)
		end

		if player.Character ~= character then
			return
		end

		if humanoid.Parent and humanoid.Health > 0 then

			humanoid.PlatformStand = oldPlatformStand
			humanoid.AutoRotate = oldAutoRotate

			if root.Parent then

				root.AssemblyAngularVelocity = Vector3.zero

			end

			if not oldPlatformStand then

				humanoid:ChangeState(
					Enum.HumanoidStateType.GettingUp
				)

			end

		end

	end

	local caughtConnection

	caughtConnection = player:GetAttributeChangedSignal(
		"IsCaught"
	):Connect(function()

		if player:GetAttribute("IsCaught") then

			recover()

			caughtConnection:Disconnect()

		end

	end)

	task.delay(2, function()

		caughtConnection:Disconnect()

		recover()

	end)

	return true

end

--==================================================
-- БАНАНОВАЯ КОЖУРА
--==================================================

local function prepareBanana(player, root, settings)

	local params = makeRayParams()

	local look = root.CFrame.LookVector

	local behind = Vector3.new(
		-look.X, 0, -look.Z
	)

	if behind.Magnitude < 0.1 then
		return nil
	end

	behind = behind.Unit

	local desiredPosition = root.Position
		+ behind * settings.DropBehindDistance

	if workspace:Raycast(

		root.Position,

		desiredPosition - root.Position,

		params

		) then

		return nil

	end

	local ground = findGround(desiredPosition, params)

	if not ground then
		return nil
	end

	if not isInTerritory(ground) then
		return nil
	end

	return ground

end

local function spawnBanana(player, position, settings)

	local model = Models.BananaPeel:Clone()

	model.Name = "Banana_" .. player.UserId

	model:SetAttribute("OwnerUserId", player.UserId)

	model:PivotTo(

		CFrame.new(position)
			* CFrame.Angles(
				0,
				math.rad(math.random(0, 359)),
				0
			)

	)

	model.Parent = Active

	registerObject(player, model)

	activeBananas[model] = {

		Owner = player,

		Position = position,

		ArmedAt = getTime() + settings.ArmDelay,

		Radius = settings.TriggerRadius,

		Duration = settings.StunDuration,

		NextCheck = 0,

		Debounce = settings.TouchDebounce,

		Triggered = false,

	}

	Debris:AddItem(model, settings.Lifetime)

	notify(
		player,
		"Банановая ловушка установлена!",
		"Success"
	)

end

--==================================================
-- ПРОВЕРКА СРАБАТЫВАНИЯ БАНАНА
-- Серверная проверка расстояния вместо Touched
--==================================================

local function nearBanana(root, record, params)

	if not root or not root.Parent then
		return false
	end

	local difference = root.Position - record.Position

	local horizontal = Vector2.new(
		difference.X,
		difference.Z
	).Magnitude

	if horizontal > record.Radius then
		return false
	end

	if difference.Y < -0.5 or difference.Y > 5 then
		return false
	end

	local origin = record.Position + Vector3.new(0, 0.35, 0)

	local obstruction = workspace:Raycast(
		origin,
		root.Position - origin,
		params
	)

	if obstruction then
		return false
	end

	return true

end

task.spawn(function()

	while true do

		task.wait(0.1)

		if not next(activeBananas) then
			continue
		end

		local now = getTime()

		local params = makeRayParams()

		local neighborRoot = Neighbor:FindFirstChild(
			"HumanoidRootPart"
		)

		local stunEvent = SSS:FindFirstChild(
			"StunNeighbor"
		)

		for model, record in pairs(activeBananas) do

			if not model.Parent then

				activeBananas[model] = nil

				continue

			end

			if record.Triggered then
				continue
			end

			if now < record.ArmedAt then
				continue
			end

			if now < record.NextCheck then
				continue
			end

			local triggered = false

			-- Сначала проверяем Бориса

			if neighborRoot
				and stunEvent
				and stunEvent:IsA("BindableEvent")
				and Neighbor:GetAttribute("IsStunned") ~= true
				and Neighbor:GetAttribute("State") ~= "Attack"
				and nearBanana(neighborRoot, record, params) then

				triggered = true

				stunEvent:Fire(
					record.Duration,
					record.Owner
				)

				notify(

					record.Owner,

					"Борис поскользнулся! БЕГИ!",

					"Success"

				)

			else

				-- Проверка других игроков

				for _, target in ipairs(Players:GetPlayers()) do

					if target == record.Owner then
						continue
					end

					local _, targetRoot = getCharacter(target)

					if targetRoot
						and nearBanana(targetRoot, record, params) then

						if slipPlayer(target, record.Owner) then

							triggered = true

							break

						else

							record.NextCheck = now
								+ record.Debounce

						end

					end

				end

			end

			if triggered then

				record.Triggered = true

				createPulse(
					record.Position + Vector3.new(0, 1, 0),
					Color3.fromRGB(255, 218, 47),
					5
				)

				activeBananas[model] = nil

				model:Destroy()

			end

		end

	end

end)

--==================================================
-- РАСЧЁТ ПОЛЁТА БУДИЛЬНИКА
--==================================================

local function prepareAlarm(root, settings)

	local params = makeRayParams()

	local origin = root.Position + Vector3.new(0, 1, 0)

	local look = root.CFrame.LookVector

	local direction = Vector3.new(look.X, 0, look.Z)

	if direction.Magnitude < 0.1 then
		return nil
	end

	direction = direction.Unit

	local speed = settings.ThrowSpeed

	local upward = settings.ThrowUpwardSpeed

	local velocity = direction * speed
		+ Vector3.new(0, upward, 0)

	-- Игровая дуга полёта

	local gravity = Vector3.new(0, -55, 0)

	local step = 0.04

	local last = origin

	local points = {origin}

	local finalPosition = nil

	for i = 1, 60 do

		local t = i * step

		local current = origin
			+ velocity * t
			+ gravity * (0.5 * t * t)

		local horizontalDistance = Vector2.new(

			current.X - origin.X,

			current.Z - origin.Z

		).Magnitude

		if horizontalDistance > settings.MaxThrowDistance then

			finalPosition = findGround(last, params)

			break

		end

		local delta = current - last

		local hit = workspace:Spherecast(
			last,
			0.65,
			delta,
			params
		)

		if hit then

			if hit.Normal.Y >= 0.65 then

				finalPosition = hit.Position
					+ Vector3.new(0, 0.07, 0)

			else

				finalPosition = findGround(
					last - direction * 0.7,
					params
				)

			end

			break

		end

		if not isInTerritory(current) then

			finalPosition = findGround(last, params)

			break

		end

		table.insert(points, current)

		last = current

	end

	if not finalPosition then
		return nil
	end

	if not isInTerritory(finalPosition) then
		return nil
	end

	if (finalPosition - origin).Magnitude
		> settings.MaxThrowDistance + 3 then

		return nil

	end

	table.insert(points, finalPosition)

	return {

		Points = points,

		EndPosition = finalPosition,

		Step = step,

	}

end

--==================================================
-- ЗВОН БУДИЛЬНИКА
--==================================================

local function ringAlarm(player, model, position, settings)

	if not model.Parent then
		return
	end

	local root = model.PrimaryPart

	local sound = Instance.new("Sound")

	sound.Name = "AlarmRing"

	-- Встроенный звук Roblox.
	-- Его можно будет заменить на собственный звук.

	sound.SoundId = "rbxasset://sounds/electronicpingshort.wav"

	sound.Volume = 1

	sound.PlaybackSpeed = 1.4

	sound.RollOffMaxDistance = 75

	sound.RollOffMinDistance = 8

	sound.Parent = root

	local light = Instance.new("PointLight")

	light.Name = "AlarmLight"
	light.Color = Color3.fromRGB(255, 64, 54)
	light.Brightness = 3
	light.Range = 12
	light.Shadows = false
	light.Parent = root

	local gui = Instance.new("BillboardGui")

	gui.Name = "AlarmIndicator"

	gui.Size = UDim2.fromOffset(130, 48)

	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)

	gui.AlwaysOnTop = true

	gui.MaxDistance = 85

	gui.Parent = root

	local label = Instance.new("TextLabel")

	label.Size = UDim2.fromScale(1, 1)

	label.BackgroundTransparency = 1

	label.Font = Enum.Font.GothamBlack

	label.Text = "RING! RING!"

	label.TextScaled = true

	label.TextColor3 = Color3.fromRGB(255, 75, 60)

	label.TextStrokeTransparency = 0

	label.Parent = gui

	local investigate = SSS:FindFirstChild(
		"InvestigateNeighbor"
	)

	if investigate and investigate:IsA("BindableEvent") then

		investigate:Fire(
			position,
			settings.InvestigationDuration
		)

	end

	notify(
		player,
		"Будильник звонит! Самое время воровать!",
		"Info"
	)

	local started = getTime()

	while model.Parent
		and getTime() - started < settings.RingDuration do

		sound:Play()

		light.Enabled = true

		createPulse(
			position + Vector3.new(0, 1, 0),
			Color3.fromRGB(255, 92, 64),
			7
		)

		model:PivotTo(
			CFrame.new(position)
				* CFrame.Angles(0, 0, math.rad(12))
		)

		task.wait(0.15)

		if not model.Parent then
			break
		end

		light.Enabled = false

		model:PivotTo(
			CFrame.new(position)
				* CFrame.Angles(0, 0, math.rad(-12))
		)

		task.wait(0.15)

		if not model.Parent then
			break
		end

		model:PivotTo(CFrame.new(position))

		task.wait(0.22)

	end

	if model.Parent then

		model:Destroy()

	end

end

--==================================================
-- БРОСОК БУДИЛЬНИКА
--==================================================

local function spawnAlarm(player, trajectory, settings)

	local model = Models.AlarmClock:Clone()

	model.Name = "Alarm_" .. player.UserId

	model:SetAttribute("OwnerUserId", player.UserId)

	model:PivotTo(
		CFrame.new(trajectory.Points[1])
	)

	model.Parent = Active

	registerObject(player, model)

	Debris:AddItem(model, settings.Lifetime)

	task.spawn(function()

		for index, position in ipairs(trajectory.Points) do

			if not model.Parent then
				return
			end

			model:PivotTo(

				CFrame.new(position)
					* CFrame.Angles(
						math.rad(index * 19),
						math.rad(index * 9),
						0
					)

			)

			task.wait(trajectory.Step)

		end

		if not model.Parent then
			return
		end

		model:PivotTo(CFrame.new(trajectory.EndPosition))

		task.wait(settings.ActivationDelay)

		if not model.Parent then
			return
		end

		ringAlarm(

			player,

			model,

			trajectory.EndPosition,

			settings

		)

	end)

end

--==================================================
-- ЭНЕРГЕТИК
--==================================================

local function clearEnergy(player)

	local session = sessions[player]

	if not session then
		return
	end

	session.EnergyToken += 1

	for _, object in ipairs(session.Effects) do

		if object and object.Parent then
			object:Destroy()
		end

	end

	table.clear(session.Effects)

	if player.Parent == Players then

		player:SetAttribute("TemporarySpeedBonus", 0)

		player:SetAttribute("EnergyEndsAt", 0)

	end

end

local function useEnergy(player, root, settings)

	local session = sessions[player]

	if not session then
		return
	end

	clearEnergy(player)

	local token = session.EnergyToken

	local duration = settings.Duration

	player:SetAttribute(
		"TemporarySpeedBonus",
		settings.SpeedBonus
	)

	player:SetAttribute(
		"EnergyEndsAt",
		getTime() + duration
	)

	local attachmentA = Instance.new("Attachment")

	attachmentA.Name = "EnergyTrailTop"

	attachmentA.Position = Vector3.new(0, 1.1, 0.6)

	attachmentA.Parent = root

	local attachmentB = Instance.new("Attachment")

	attachmentB.Name = "EnergyTrailBottom"

	attachmentB.Position = Vector3.new(0, -1.1, 0.6)

	attachmentB.Parent = root

	local trail = Instance.new("Trail")

	trail.Name = "EnergyTrail"

	trail.Attachment0 = attachmentA

	trail.Attachment1 = attachmentB

	trail.Color = ColorSequence.new(

		Color3.fromRGB(34, 202, 255),

		Color3.fromRGB(115, 255, 225)

	)

	trail.Transparency = NumberSequence.new({

		NumberSequenceKeypoint.new(0, 0.18),

		NumberSequenceKeypoint.new(1, 1),

	})

	trail.Lifetime = 0.34

	trail.LightEmission = 1

	trail.FaceCamera = true

	trail.Parent = root

	local light = Instance.new("PointLight")

	light.Name = "EnergyGlow"

	light.Color = Color3.fromRGB(60, 200, 255)

	light.Brightness = 1.6

	light.Range = 7

	light.Shadows = false

	light.Parent = root

	table.insert(session.Effects, attachmentA)

	table.insert(session.Effects, attachmentB)

	table.insert(session.Effects, trail)

	table.insert(session.Effects, light)

	-- Модель банки во время использования

	local character = player.Character

	local hand = character and (
		character:FindFirstChild("RightHand")
			or character:FindFirstChild("Right Arm")
	)

	if hand and hand:IsA("BasePart") then

		local can = Models.EnergyDrink:Clone()

		can.Name = "DrinkingEnergy"

		can:ScaleTo(0.65)

		can:PivotTo(

			hand.CFrame
				* CFrame.new(0, -0.7, -0.35)
				* CFrame.Angles(math.rad(-25), 0, 0)

		)

		can.PrimaryPart.Anchored = false
		can.PrimaryPart.Massless = true

		local weld = Instance.new("WeldConstraint")

		weld.Part0 = hand

		weld.Part1 = can.PrimaryPart

		weld.Parent = can.PrimaryPart

		can.Parent = character

		Debris:AddItem(can, 0.85)

	end

	createPulse(
		root.Position,
		Color3.fromRGB(68, 215, 255),
		6
	)

	notify(

		player,

		"ЭНЕРГЕТИК! +"
			.. settings.SpeedBonus
			.. " скорости на "
			.. duration
			.. " сек.",

		"Success"

	)

	task.delay(duration, function()

		if sessions[player] ~= session then
			return
		end

		if session.EnergyToken ~= token then
			return
		end

		clearEnergy(player)

		notify(
			player,
			"Эффект энергетика закончился.",
			"Info"
		)

	end)

end

--==================================================
-- ПОКУПКА ГАДЖЕТОВ
--==================================================

BuyGadget.OnServerEvent:Connect(function(player, gadgetId)

	local session = sessions[player]

	if not session then
		return
	end

	local now = getTime()

	if now < session.NextPurchase then
		return
	end

	session.NextPurchase = now
		+ (Config.PurchaseCooldown or 0.5)

	if typeof(gadgetId) ~= "string" then
		return
	end

	if #gadgetId > 25 then
		return
	end

	if not table.find(IDS, gadgetId) then
		return
	end

	local gadget = Config.GetGadget(gadgetId)

	if not gadget then
		return
	end

	local data = getData(player)

	if not data then
		return
	end

	if not getShop(player) then

		notify(
			player,
			"Подойди к магазину в своём гараже!",
			"Error"
		)

		return

	end

	local amount = data.GadgetsInventory:FindFirstChild(
		gadgetId
	)

	if not amount or not amount:IsA("IntValue") then
		return
	end

	if amount.Value < 0 then
		return
	end

	if amount.Value >= gadget.MaxInventory then

		notify(
			player,
			"В инвентаре уже максимальное количество!",
			"Max"
		)

		return

	end

	if not Config.CanAdd(gadgetId, amount.Value, 1) then
		return
	end

	local price = gadget.Price

	if typeof(price) ~= "number"
		or price <= 0
		or price ~= math.floor(price) then

		return

	end

	if data.Money.Value < price then

		notify(

			player,

			"Недостаточно денег! Нужно ещё $"
				.. (price - data.Money.Value),

			"Error"

		)

		return

	end

	-- Атомарная покупка без ожиданий

	data.Money.Value -= price

	amount.Value += 1

	notify(

		player,

		gadget.DisplayName
			.. " куплен! -$"
			.. price
			.. " | В наличии: "
			.. amount.Value,

		"Success"

	)

end)

--==================================================
-- ИСПОЛЬЗОВАНИЕ ГАДЖЕТОВ
--==================================================

UseGadget.OnServerEvent:Connect(function(player, gadgetId)

	local session = sessions[player]

	if not session then
		return
	end

	local now = getTime()

	if now < session.NextUse then
		return
	end

	session.NextUse = now
		+ (Config.GlobalUseCooldown or 0.3)

	if typeof(gadgetId) ~= "string" then
		return
	end

	if #gadgetId > 25 then
		return
	end

	if not table.find(IDS, gadgetId) then
		return
	end

	local gadget = Config.GetGadget(gadgetId)

	if not gadget then
		return
	end

	local data = getData(player)

	if not data then
		return
	end

	local character, root, humanoid = getCharacter(player)

	if not character then
		return
	end

	if slippedPlayers[player] then
		return
	end

	if humanoid.PlatformStand then
		return
	end

	local inventory = data.GadgetsInventory

	local amount = inventory:FindFirstChild(gadgetId)

	if not amount or not amount:IsA("IntValue") then
		return
	end

	if amount.Value <= 0 then

		notify(
			player,
			"У тебя нет этого гаджета! Купи его в магазине.",
			"Error"
		)

		return

	end

	local cooldownEnd = session.Cooldowns[gadgetId] or 0

	if now < cooldownEnd then

		notify(

			player,

			"Перезарядка: "
				.. math.ceil(cooldownEnd - now)
				.. " сек.",

			"Warning"

		)

		return

	end

	local settings = gadget.Settings

	local prepared = nil

	if gadgetId == "Banana" or gadgetId == "Alarm" then

		if not isInTerritory(root.Position) then

			notify(
				player,
				"Этот гаджет работает только на участке Бориса!",
				"Warning"
			)

			return

		end

		if session.ActiveCount
			>= (Config.MaxActiveGadgetsPerPlayer or 5) then

			notify(
				player,
				"Слишком много активных гаджетов!",
				"Error"
			)

			return

		end

	end

	if gadgetId == "Banana" then

		local event = SSS:FindFirstChild("StunNeighbor")

		if not event or not event:IsA("BindableEvent") then

			notify(player, "Система Соседа ещё не готова.", "Error")

			return

		end

		prepared = prepareBanana(
			player,
			root,
			settings
		)

		if not prepared then

			notify(
				player,
				"Здесь нельзя установить ловушку!",
				"Warning"
			)

			return

		end

	elseif gadgetId == "Alarm" then

		local event = SSS:FindFirstChild(
			"InvestigateNeighbor"
		)

		if not event or not event:IsA("BindableEvent") then

			notify(player, "Система Соседа ещё не готова.", "Error")

			return

		end

		prepared = prepareAlarm(root, settings)

		if not prepared then

			notify(
				player,
				"Брось будильник в свободное место!",
				"Warning"
			)

			return

		end

	elseif gadgetId == "EnergyDrink" then

		if (player:GetAttribute("TemporarySpeedBonus") or 0) > 0 then

			notify(
				player,
				"Ускорение уже действует!",
				"Warning"
			)

			return

		end

	else

		return

	end

	-- Списание только после всех проверок

	amount.Value -= 1

	local endsAt = now + gadget.Cooldown

	session.Cooldowns[gadgetId] = endsAt

	player:SetAttribute(
		"GadgetCooldown_" .. gadgetId,
		endsAt
	)

	if gadgetId == "Banana" then

		spawnBanana(player, prepared, settings)

	elseif gadgetId == "Alarm" then

		spawnAlarm(player, prepared, settings)

	elseif gadgetId == "EnergyDrink" then

		useEnergy(player, root, settings)

	end

end)

--==================================================
-- МАГАЗИНЫ В ЛИЧНЫХ ГАРАЖАХ
--==================================================

local function setupShop(base)

	local shop = base:FindFirstChild("GadgetShop")

	if not shop or not shop:IsA("BasePart") then

		warn("[GadgetManager] Нет GadgetShop в " .. base.Name)

		return

	end

	local prompt = shop:FindFirstChild("GadgetShopPrompt")

	if not prompt then

		prompt = Instance.new("ProximityPrompt")

		prompt.Name = "GadgetShopPrompt"

		prompt.Parent = shop

	end

	prompt.ActionText = "Открыть магазин"

	prompt.ObjectText = "GADGET SHOP"

	prompt.KeyboardKeyCode = Enum.KeyCode.E

	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX

	prompt.MaxActivationDistance = 8

	prompt.HoldDuration = 0.2

	prompt.RequiresLineOfSight = false

	prompt.Enabled = true

	shopPrompts[shop] = prompt

	prompt.Triggered:Connect(function(player)

		local session = sessions[player]

		if not session then
			return
		end

		local now = getTime()

		if now < session.NextShop then
			return
		end

		session.NextShop = now + 0.5

		if not getData(player) then
			return
		end

		if getShop(player) ~= shop then

			notify(
				player,
				"Это не твой магазин!",
				"Error"
			)

			return

		end

		-- Сервер открывает меню только владельцу

		BuyGadget:FireClient(
			player,
			"OpenShop",
			shop
		)

	end)

end

for _, base in ipairs(Bases:GetChildren()) do

	if base:IsA("Model") then
		setupShop(base)
	end

end

--==================================================
-- СИНХРОНИЗАЦИЯ ИНВЕНТАРЯ
--==================================================

local function setupPlayer(player)

	if sessions[player] then
		return
	end

	local session = {

		NextPurchase = 0,

		NextUse = 0,

		NextShop = 0,

		ActiveCount = 0,

		EnergyToken = 0,

		SlipProtection = 0,

		Cooldowns = {},

		Effects = {},

		Connections = {},

		BoundProfile = nil,

	}

	sessions[player] = session

	player:SetAttribute("IsSlipped", false)

	player:SetAttribute("EnergyEndsAt", 0)

	for _, id in ipairs(IDS) do

		player:SetAttribute("Gadget_" .. id, 0)

		player:SetAttribute("GadgetCooldown_" .. id, 0)

	end

	local function bindData()

		if sessions[player] ~= session then
			return
		end

		local data = getData(player)

		if not data then
			return
		end

		if session.BoundProfile == data then
			return
		end

		session.BoundProfile = data

		for _, id in ipairs(IDS) do

			local gadgetId = id

			local amount = data.GadgetsInventory:FindFirstChild(
				gadgetId
			)

			if not amount then

				warn(
					"[GadgetManager] Нет инвентаря:",
					gadgetId,
					player.Name
				)

				continue

			end

			local function update()

				if player.Parent == Players then

					player:SetAttribute(

						"Gadget_" .. gadgetId,

						amount.Value

					)

				end

			end

			update()

			table.insert(

				session.Connections,

				amount.Changed:Connect(update)

			)

		end

	end

	table.insert(

		session.Connections,

		player:GetAttributeChangedSignal(
			"DataLoaded"
		):Connect(bindData)

	)

	table.insert(

		session.Connections,

		player:GetAttributeChangedSignal(
			"IsCaught"
		):Connect(function()

			if player:GetAttribute("IsCaught") then
				clearEnergy(player)
			end

		end)

	)

	table.insert(

		session.Connections,

		player.CharacterAdded:Connect(function()

			clearEnergy(player)

			slippedPlayers[player] = nil

			player:SetAttribute("IsSlipped", false)

		end)

	)

	table.insert(

		session.Connections,

		player.CharacterRemoving:Connect(function()

			clearEnergy(player)

			slippedPlayers[player] = nil

			player:SetAttribute("IsSlipped", false)

		end)

	)

	task.defer(bindData)

end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end

--==================================================
-- ОЧИСТКА ПРИ ВЫХОДЕ
--==================================================

Players.PlayerRemoving:Connect(function(player)

	local session = sessions[player]

	if not session then
		return
	end

	clearEnergy(player)

	for _, connection in ipairs(session.Connections) do
		connection:Disconnect()
	end

	local toDestroy = {}

	for model, owner in pairs(activeObjects) do

		if owner == player then
			table.insert(toDestroy, model)
		end

	end

	for _, model in ipairs(toDestroy) do

		if model.Parent then
			model:Destroy()
		end

	end

	slippedPlayers[player] = nil

	sessions[player] = nil

end)

--==================================================
-- ЗАПУСК
--==================================================

print("==========================================")

print("[GadgetManager] Магазины готовы")

print("[GadgetManager] Banana активирован")

print("[GadgetManager] Alarm активирован")

print("[GadgetManager] EnergyDrink активирован")

print("==========================================")