local Players = game:GetService("Players")
local Teams = game:GetService("Teams")
local PhysicsService = game:GetService("PhysicsService")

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

-- 5. Настройка персонажа при каждом спавне: ровно 35 HP, без авторегена и без коллизий
local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")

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
