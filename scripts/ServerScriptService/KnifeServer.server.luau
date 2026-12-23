local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local knifeFolder = ReplicatedStorage:WaitForChild("KnifeSystem")
local attackEvent = knifeFolder:WaitForChild("AttackEvent")
local hitEffectEvent = knifeFolder:WaitForChild("HitEffectEvent")

-- Настройки баланса ножа (заточено под 35 HP)
local CONFIG = {
	LMB_DAMAGE = 18,
	RMB_DAMAGE = 35,
	BACKSTAB_DAMAGE = 35,
	LMB_RANGE = 6.8,
	RMB_RANGE = 5.8,
	PING_TOLERANCE = 2.2, -- Допуск на движение в сети (чтобы не мазать на бегу, но не бить за 5 метров)
	LMB_COOLDOWN = 0.42,
	RMB_COOLDOWN = 0.90,
}

local lastAttackTime = {}

-- 1. Создаём аккуратный базовый 3D-нож в ServerStorage
local function createBaseKnife()
	local existing = ServerStorage:FindFirstChild("BaseKnife")
	if existing then existing:Destroy() end

	local tool = Instance.new("Tool")
	tool.Name = "CombatKnife"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = CFrame.new(0, -0.35, 0) * CFrame.Angles(math.rad(-90), 0, 0)

	-- Рукоятка (Handle)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.24, 0.85, 0.32)
	handle.Color = Color3.fromRGB(35, 38, 42)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	-- Гарда (упор для пальцев)
	local guard = Instance.new("Part")
	guard.Name = "Guard"
	guard.Size = Vector3.new(0.32, 0.12, 0.52)
	guard.Color = Color3.fromRGB(60, 64, 70)
	guard.Material = Enum.Material.Metal
	guard.CanCollide = false
	guard.Massless = true
	guard.CFrame = handle.CFrame * CFrame.new(0, 0.46, 0)
	guard.Parent = tool

	local w1 = Instance.new("WeldConstraint")
	w1.Part0 = handle
	w1.Part1 = guard
	w1.Parent = handle

	-- Стальное лезвие
	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(0.08, 1.35, 0.28)
	blade.Color = Color3.fromRGB(205, 212, 220)
	blade.Material = Enum.Material.Metal
	blade.Reflectance = 0.35
	blade.CanCollide = false
	blade.Massless = true
	blade.CFrame = handle.CFrame * CFrame.new(0, 1.15, 0)
	blade.Parent = tool

	local w2 = Instance.new("WeldConstraint")
	w2.Part0 = handle
	w2.Part1 = blade
	w2.Parent = handle

	-- Остриё лезвия (WedgePart)
	local tip = Instance.new("WedgePart")
	tip.Name = "Tip"
	tip.Size = Vector3.new(0.08, 0.35, 0.28)
	tip.Color = Color3.fromRGB(205, 212, 220)
	tip.Material = Enum.Material.Metal
	tip.Reflectance = 0.35
	tip.CanCollide = false
	tip.Massless = true
	tip.CFrame = handle.CFrame * CFrame.new(0, 1.98, 0) * CFrame.Angles(0, math.rad(180), 0)
	tip.Parent = tool

	local w3 = Instance.new("WeldConstraint")
	w3.Part0 = handle
	w3.Part1 = tip
	w3.Parent = handle

	tool.Parent = ServerStorage
	return tool
end

local baseKnife = createBaseKnife()

-- Автоматически выдаём нож при каждом спавне
local function giveKnife(player)
	local backpack = player:WaitForChild("Backpack")
	local knifeClone = baseKnife:Clone()
	knifeClone.Parent = backpack

	-- Сразу берём нож в руки при спавне
	task.defer(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and knifeClone.Parent == backpack then
			hum:EquipTool(knifeClone)
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		giveKnife(player)
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	if player.Character then
		giveKnife(player)
	end
	player.CharacterAdded:Connect(function()
		giveKnife(player)
	end)
end

-- 2. Серверная проверка удара и нанесение урона
attackEvent.OnServerEvent:Connect(function(attacker, attackType, targetCharacter, hitPosition)
	if attackType ~= "LMB" and attackType ~= "RMB" then return end

	local char = attacker.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not hum or hum.Health <= 0 or not root or not head then return end

	-- Проверяем, что нож действительно в руках
	local equippedTool = char:FindFirstChildOfClass("Tool")
	if not equippedTool then return end

	-- Проверка кулдауна (защита от автокликеров/читов)
	local now = os.clock()
	local cd = (attackType == "RMB") and CONFIG.RMB_COOLDOWN or CONFIG.LMB_COOLDOWN
	if lastAttackTime[attacker] and (now - lastAttackTime[attacker]) < (cd * 0.85) then
		return
	end
	lastAttackTime[attacker] = now

	-- Валидация цели
	if typeof(targetCharacter) ~= "Instance" or not targetCharacter:IsA("Model") then return end
	if targetCharacter == char then return end

	local targetHum = targetCharacter:FindFirstChildOfClass("Humanoid")
	local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
	if not targetHum or targetHum.Health <= 0 or not targetRoot then return end

	-- Запрет урона по своей команде (Friendly Fire OFF)
	local targetPlayer = Players:GetPlayerFromCharacter(targetCharacter)
	if targetPlayer and attacker.Team and targetPlayer.Team == attacker.Team then
		return
	end

	-- Жёсткая проверка реальной дистанции (никаких киллов за 5 метров)
	local maxRange = ((attackType == "RMB") and CONFIG.RMB_RANGE or CONFIG.LMB_RANGE) + CONFIG.PING_TOLERANCE
	local dist = (head.Position - targetRoot.Position).Magnitude
	if dist > maxRange then
		return
	end

	-- Проверка, что атакующий действительно смотрит в сторону врага (угол обзора)
	local toTarget = (targetRoot.Position - head.Position).Unit
	local lookDot = root.CFrame.LookVector:Dot(toTarget)
	if lookDot < 0.35 then
		return
	end

	-- Проверка стен и ящиков через Raycast (нельзя резать сквозь укрытия)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = {char, targetCharacter}

	local wallCheck = Workspace:Raycast(head.Position, targetRoot.Position - head.Position, rayParams)
	if wallCheck then
		return -- Между игроками стена или ящик
	end

	-- Проверка удара в спину (Backstab) через DotProduct векторов взгляда
	local attackerLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local targetLook = Vector3.new(targetRoot.CFrame.LookVector.X, 0, targetRoot.CFrame.LookVector.Z).Unit
	local isBackstab = attackerLook:Dot(targetLook) > 0.52

	-- Расчёт итогового урона
	local damage = (attackType == "RMB") and CONFIG.RMB_DAMAGE or CONFIG.LMB_DAMAGE
	if isBackstab then
		damage = CONFIG.BACKSTAB_DAMAGE
	end

	-- Записываем тег убийцы для будущей системы опыта и звуков (Пункты 4 и 6)
	local oldTag = targetHum:FindFirstChild("creator")
	if oldTag then oldTag:Destroy() end
	local creatorTag = Instance.new("ObjectValue")
	creatorTag.Name = "creator"
	creatorTag.Value = attacker
	creatorTag.Parent = targetHum

	-- Наносим урон
	targetHum:TakeDamage(damage)

	-- Отправляем всем рядом эффект искр/попадания и звук
	local effectPos = (typeof(hitPosition) == "Vector3") and hitPosition or targetRoot.Position
	hitEffectEvent:FireAllClients(effectPos, isBackstab or attackType == "RMB")
end)
