-- Script в ServerScriptService
-- Закрепляет персонажей на месте: в этой игре только тапают яйца
local Players = game:GetService("Players")

local function freeze(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not (humanoid and root) then return end
	humanoid.WalkSpeed = 0
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	root.Anchored = true
	print("FreezeServer: персонаж закреплён", character.Name)
end

local function watch(player)
	player.CharacterAdded:Connect(freeze)
	if player.Character then task.spawn(freeze, player.Character) end
end

Players.PlayerAdded:Connect(watch)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(watch, player)
end