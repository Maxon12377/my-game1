-- Script с именем AdminServer -> ServerScriptService
-- Защита: права проверяются на КАЖДЫЙ запрос, все аргументы проверяются, клиенту ничего не доверяется
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local AdminConfig = require(script.Parent:WaitForChild("AdminConfig"))
local client = ServerStorage:WaitForChild("AdminClient")
local hook = ServerStorage:WaitForChild("EggAdminHook")

local remote = Instance.new("RemoteFunction")
remote.Name = "AdminPanel"
remote.Parent = ReplicatedStorage

local function isAdmin(player)
	if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
	return table.find(AdminConfig.ADMINS, player.UserId) ~= nil
end

local ACTIONS = {
	coins = true, setCoins = true, taps = true, setTaps = true, luck = true, chance = true,
	egg = true, takeEgg = true, nextEgg = true, pet = true, takePet = true, boost = true, hatch = true,
	maxLuck = true, undo = true, undoAll = true,
}

local log = {}
local last = {}
local strikes = {}

-- только обычные целые числа (отсекает NaN, бесконечность, дроби и строки)
local function whole(n)
	return type(n) == "number" and n == n and math.abs(n) <= 1e12 and n == math.floor(n)
end

remote.OnServerInvoke = function(player, action, value, amount)
	if not isAdmin(player) then
		strikes[player] = (strikes[player] or 0) + 1
		warn(("[АДМИН] ЧУЖОЙ ЗАПРОС от %s (%d)"):format(player.Name, player.UserId))
		if strikes[player] >= 3 then player:Kick("Подозрительные запросы") end
		return nil
	end
	if os.clock() - (last[player] or 0) < 0.25 then return false, "Не так быстро" end
	last[player] = os.clock()

	if action == "log" then return true, table.concat(log, "\n") end
	if type(action) ~= "string" or not ACTIONS[action] then return false, "Нет такой команды" end
	if not whole(amount) or not (whole(value) or type(value) == "string") then
		return false, "Неверные данные"
	end

	-- цель всегда сам админ: чужие данные панель изменить не может
	local ok, done, message = pcall(hook.Invoke, hook, player, action, value, amount)
	if not ok then
		warn("[АДМИН] " .. tostring(done))
		return false, "Ошибка, смотри Output"
	end
	if done then
		local line = ("%s %s: %s %s x%d"):format(os.date("!%H:%M"), player.Name, action, tostring(value), amount)
		table.insert(log, 1, line)
		log[31] = nil
		print("[АДМИН] " .. line)
	end
	return done, message
end

local function onJoin(player)
	if not isAdmin(player) then return end
	local gui = Instance.new("ScreenGui")
	gui.Name = "AdminGui"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	client:Clone().Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end

Players.PlayerAdded:Connect(onJoin)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, player)
end
Players.PlayerRemoving:Connect(function(player)
	last[player], strikes[player] = nil, nil
end)