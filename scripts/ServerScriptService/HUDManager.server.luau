--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- HUD MANAGER V1
-- Серверная синхронизация характеристик
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")

local Modules = RS:WaitForChild("Modules")

local Upgrades = require(
	Modules:WaitForChild("UpgradesConfig")
)

local Profiles = SS:WaitForChild("PlayerData")

--==================================================
-- НАСТРОЙКИ
--==================================================

local UPGRADE_IDS = {

	"Speed",

	"Strength",

	"Capacity",

	"Lockpick",

}

local sessions = {}

--==================================================
-- БЕЗОПАСНАЯ УСТАНОВКА АТРИБУТА
--==================================================

local function setAttribute(player, name, value)

	if player:GetAttribute(name) ~= value then

		player:SetAttribute(name, value)

	end

end

--==================================================
-- ПОЛУЧЕНИЕ ПРОФИЛЯ
--==================================================

local function getProfile(player)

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

	if not data:FindFirstChild("UpgradeLevels") then
		return nil
	end

	if not data:FindFirstChild("Money") then
		return nil
	end

	if not data:FindFirstChild("TotalStolen") then
		return nil
	end

	return data

end

--==================================================
-- ОБНОВЛЕНИЕ ХАРАКТЕРИСТИК
--==================================================

local function refreshStats(player)

	local data = getProfile(player)

	if not data then
		return
	end

	local levels = data.UpgradeLevels

	for _, id in ipairs(UPGRADE_IDS) do

		local level = levels:FindFirstChild(id)

		local config = Upgrades.GetUpgrade(id)

		if level and config then

			setAttribute(

				player,

				"HUD_" .. id,

				level.Value

			)

			setAttribute(

				player,

				"HUD_Max_" .. id,

				config.MaxLevel

			)

		end

	end

	setAttribute(

		player,

		"HUD_Money",

		data.Money.Value

	)

	setAttribute(

		player,

		"HUD_Stolen",

		data.TotalStolen.Value

	)

	if levels:FindFirstChild("Capacity") then

		setAttribute(

			player,

			"HUD_MaxCarry",

			Upgrades.GetMaxCarry(levels.Capacity.Value)

		)

	end

	if levels:FindFirstChild("Speed") then

		setAttribute(

			player,

			"HUD_BaseSpeed",

			16 + Upgrades.GetSpeedBonus(
				levels.Speed.Value
			)

		)

	end

	if levels:FindFirstChild("Strength") then

		setAttribute(

			player,

			"HUD_StrengthBonus",

			Upgrades.GetStrengthBonus(
				levels.Strength.Value
			)

		)

	end

	setAttribute(player, "HUD_Ready", true)

end

--==================================================
-- ПОДКЛЮЧЕНИЕ ИГРОКА
--==================================================

local function setupPlayer(player)

	if sessions[player] then
		return
	end

	local session = {

		Connections = {},

		ProfileConnections = {},

		BoundProfile = nil,

	}

	sessions[player] = session

	player:SetAttribute("HUD_Ready", false)

	local function clearProfileConnections()

		for _, connection in ipairs(
			session.ProfileConnections
			) do

			connection:Disconnect()

		end

		table.clear(session.ProfileConnections)

	end

	local function bindProfile()

		if sessions[player] ~= session then
			return
		end

		local data = getProfile(player)

		if not data then

			clearProfileConnections()

			session.BoundProfile = nil

			setAttribute(player, "HUD_Ready", false)

			return

		end

		if session.BoundProfile == data then

			refreshStats(player)

			return

		end

		clearProfileConnections()

		session.BoundProfile = data

		local function subscribe(valueObject)

			if not valueObject then
				return
			end

			local connection = valueObject.Changed:Connect(
				function()

					if sessions[player] == session then

						refreshStats(player)

					end

				end
			)

			table.insert(
				session.ProfileConnections,
				connection
			)

		end

		subscribe(data.Money)

		subscribe(data.TotalStolen)

		for _, id in ipairs(UPGRADE_IDS) do

			subscribe(
				data.UpgradeLevels:FindFirstChild(id)
			)

		end

		refreshStats(player)

	end

	table.insert(

		session.Connections,

		player:GetAttributeChangedSignal(
			"DataLoaded"
		):Connect(bindProfile)

	)

	table.insert(

		session.Connections,

		player.CharacterAdded:Connect(function()

			task.defer(bindProfile)

		end)

	)

	task.defer(bindProfile)

end

--==================================================
-- ОЧИСТКА
--==================================================

local function cleanupPlayer(player)

	local session = sessions[player]

	if not session then
		return
	end

	for _, connection in ipairs(session.Connections) do

		connection:Disconnect()

	end

	for _, connection in ipairs(
		session.ProfileConnections
		) do

		connection:Disconnect()

	end

	sessions[player] = nil

end

--==================================================
-- ЗАПУСК
--==================================================

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(cleanupPlayer)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

print("==========================================")
print("[HUDManager] Система интерфейса запущена")
print("[HUDManager] Синхронизация денег готова")
print("[HUDManager] Синхронизация уровней готова")
print("==========================================")