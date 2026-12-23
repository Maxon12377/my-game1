local tool = script.Parent
local handle = tool:WaitForChild("Handle")

local DAMAGE = 35
local COOLDOWN = 0.55
local HIT_RANGE = 6.5

local canAttack = true
local swingRemote = tool:FindFirstChild("SwingEvent") or Instance.new("RemoteEvent")
swingRemote.Name = "SwingEvent"
swingRemote.Parent = tool

local function dealDamage(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then return end

	local hitPlayers = {}
	local origin = handle.Position
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {character}

	for _, part in ipairs(workspace:GetPartBoundsInRadius(origin, HIT_RANGE, overlapParams)) do
		local targetChar = part.Parent
		local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
		if targetHum and targetHum.Health > 0 and not hitPlayers[targetHum] then
			hitPlayers[targetHum] = true
			targetHum:TakeDamage(DAMAGE)
		end
	end
end

swingRemote.OnServerEvent:Connect(function(player)
	if not canAttack then return end
	local character = player.Character
	if not character then return end

	canAttack = false
	dealDamage(character)
	task.delay(COOLDOWN, function()
		canAttack = true
	end)
end)