--==================================================
-- CRAZY NEIGHBOR
-- PREMIUM MANAGER V1
-- Серверная проверка Game Passes
--==================================================

local Players = game:GetService("Players")

local MarketplaceService = game:GetService(
	"MarketplaceService"
)

local RS = game:GetService("ReplicatedStorage")

local Config = require(

	RS:WaitForChild("Modules"):WaitForChild(
		"PremiumConfig"
	)

)

local Remotes = RS:WaitForChild("Remotes")

local Toast = Remotes:WaitForChild(
	"ToastNotification"
)

--==================================================
-- REMOTE EVENT ДЛЯ КОСМЕТИКИ
--==================================================

local toggleRemote = Remotes:FindFirstChild(
	"TogglePremiumCosmetic"
)

if not toggleRemote then

	toggleRemote = Instance.new("RemoteEvent")

	toggleRemote.Name = "TogglePremiumCosmetic"

	toggleRemote.Parent = Remotes

end

assert(
	toggleRemote:IsA("RemoteEvent"),
	"TogglePremiumCosmetic должен быть RemoteEvent"
)

--==================================================
-- СОСТОЯНИЯ ИГРОКОВ
--==================================================

local profiles = {}

local toggleCooldowns = {}

local function getProfile(player)

	return profiles[player]

end

local function isActive(player, profile)

	return player.Parent == Players
		and profiles[player] == profile

end

--==================================================
-- ВЫДАЧА ПОДТВЕРЖДЁННОГО ПРОПУСКА
--==================================================

local function grantPass(player, key, notify)

	local profile = getProfile(player)

	local item = Config.Passes[key]

	if not item or not profile then

		return

	end

	if profile.Owned[key] then

		return

	end

	profile.Owned[key] = true

	player:SetAttribute(

		"Premium_" .. key,

		true

	)

	player:SetAttribute(

		"PremiumChecked_" .. key,

		true

	)

	if key == "RainbowTrail" then

		player:SetAttribute(

			"RainbowTrailEnabled",

			true

		)

	end

	if notify then

		Toast:FireClient(

			player,

			"Получен пропуск: " .. item.Name .. "!",

			"Success"

		)

	end

	print(

		"[PremiumManager]",

		player.Name,

		"владеет",

		key

	)

end

--==================================================
-- ПРОВЕРКА ВЛАДЕНИЯ
--==================================================

local function checkPass(player, key, profile)

	local item = Config.Passes[key]

	if not item then

		return

	end

	local retryDelays = {2, 5, 12, 30}

	for attempt = 1, 5 do

		if not isActive(player, profile) then

			return

		end

		if profile.Owned[key] then

			return

		end

		local success, owns = pcall(function()

			return MarketplaceService:
				UserOwnsGamePassAsync(

					player.UserId,

					item.Id

				)

		end)

		if not isActive(player, profile) then

			return

		end

		-- Не сбрасываем уже активированный пропуск,
		-- если во время проверки произошла покупка.

		if profile.Owned[key] then

			return

		end

		if success then

			if owns then

				grantPass(player, key, false)

			else

				player:SetAttribute(

					"Premium_" .. key,

					false

				)

				player:SetAttribute(

					"PremiumChecked_" .. key,

					true

				)

			end

			return

		end

		if attempt < 5 then

			task.wait(retryDelays[attempt])

		end

	end

	if isActive(player, profile) then

		warn(

			"[PremiumManager] Не удалось проверить",

			key,

			"для",

			player.Name

		)

		player:SetAttribute(

			"PremiumError_" .. key,

			true

		)

	end

end

--==================================================
-- ПОДКЛЮЧЕНИЕ ИГРОКА
--==================================================

local function setupPlayer(player)

	if profiles[player] then

		return

	end

	local profile = {

		Owned = {},

		Completed = 0,

	}

	profiles[player] = profile

	player:SetAttribute("PremiumReady", false)

	player:SetAttribute("RainbowTrailEnabled", false)

	local count = 0

	for key in pairs(Config.Passes) do

		count += 1

		player:SetAttribute(

			"Premium_" .. key,

			false

		)

		player:SetAttribute(

			"PremiumChecked_" .. key,

			false

		)

		player:SetAttribute(

			"PremiumError_" .. key,

			false

		)

	end

	local index = 0

	for key in pairs(Config.Passes) do

		index += 1

		local passKey = key

		local delayTime = index * 0.35

		task.delay(delayTime, function()

			if not isActive(player, profile) then

				return

			end

			checkPass(player, passKey, profile)

			if not isActive(player, profile) then

				return

			end

			profile.Completed += 1

			if profile.Completed >= count then

				player:SetAttribute(

					"PremiumReady",

					true

				)

			end

		end)

	end

end

--==================================================
-- ПОКУПКА GAME PASS
--==================================================

MarketplaceService.PromptGamePassPurchaseFinished:
	Connect(function(player, passId, purchased)

		if not purchased then

			return

		end

		if not profiles[player] then

			return

		end

		local key, item = Config.GetPassById(passId)

		if not key or not item then

			return

		end

		-- Событие MarketplaceService на сервере,
		-- а не сообщение от клиентского RemoteEvent.

		grantPass(player, key, true)

	end)

--==================================================
-- УПРАВЛЕНИЕ РАДУЖНЫМ СЛЕДОМ
--==================================================

toggleRemote.OnServerEvent:Connect(

	function(player, cosmeticId)

		if typeof(cosmeticId) ~= "string" then

			return

		end

		if cosmeticId ~= "RainbowTrail" then

			return

		end

		local now = os.clock()

		local previous = toggleCooldowns[player]

		if previous and now - previous < 0.5 then

			return

		end

		toggleCooldowns[player] = now

		local profile = profiles[player]

		if not profile then

			return

		end

		if not profile.Owned.RainbowTrail then

			return

		end

		local enabled = player:GetAttribute(
			"RainbowTrailEnabled"
		)

		player:SetAttribute(

			"RainbowTrailEnabled",

			not enabled

		)

	end

)

--==================================================
-- ОЧИСТКА
--==================================================

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)

	profiles[player] = nil

	toggleCooldowns[player] = nil

end)

for _, player in ipairs(Players:GetPlayers()) do

	task.spawn(setupPlayer, player)

end

print("[PremiumManager] Проверка пропусков запущена")