--==================================================
-- CRAZY NEIGHBOR
-- GARAGE STYLE MANAGER V1
--==================================================

local Players = game:GetService("Players")

local RS = game:GetService("ReplicatedStorage")

local SS = game:GetService("ServerStorage")

local Styles = require(

	RS:WaitForChild("Modules")
		:WaitForChild("GarageStylesConfig")

)

local Remotes = RS:WaitForChild("Remotes")

local Toast = Remotes:WaitForChild(
	"ToastNotification"
)

local DataFolder = SS:WaitForChild(
	"PlayerData"
)

local Bases = workspace:WaitForChild("Map")
	:WaitForChild("PlayerBases")

local remote = Remotes:FindFirstChild(
	"SelectGarageStyle"
)

if not remote then

	remote = Instance.new("RemoteEvent")

	remote.Name = "SelectGarageStyle"

	remote.Parent = Remotes

end

assert(
	remote:IsA("RemoteEvent"),
	"SelectGarageStyle должен быть RemoteEvent"
)

local cooldowns = {}

local connections = {}

--==================================================
-- ПОЛУЧЕНИЕ ПРОФИЛЯ
--==================================================

local function getData(player)

	if player:GetAttribute("DataLoaded") ~= true then
		return nil
	end

	return DataFolder:FindFirstChild(
		tostring(player.UserId)
	)

end

--==================================================
-- ПОЛУЧЕНИЕ ЛИЧНОГО ГАРАЖА
--==================================================

local function getBase(player)

	local baseName = player:GetAttribute(
		"BaseName"
	)

	if typeof(baseName) ~= "string" then
		return nil
	end

	local base = Bases:FindFirstChild(baseName)

	if not base then
		return nil
	end

	if base:GetAttribute("OwnerUserId")
		~= player.UserId then

		return nil

	end

	return base

end

--==================================================
-- ПРИМЕНЕНИЕ СТИЛЯ
--==================================================

local function refreshStyle(player)

	local data = getData(player)

	if not data then
		return
	end

	local base = getBase(player)

	if not base then
		return
	end

	local selection = data:GetAttribute(
		"GarageStyle"
	) or "Auto"

	local effectiveStyle = "Classic"

	if selection == "Auto" then

		if player:GetAttribute("Premium_VIP") then

			effectiveStyle = "Golden"

		end

	elseif Styles.CanUse(player, selection) then

		effectiveStyle = selection

	end

	base:SetAttribute(

		"GarageStyleOwnerId",

		player.UserId

	)

	base:SetAttribute(

		"GarageStyle",

		effectiveStyle

	)

	player:SetAttribute(

		"CurrentGarageStyle",

		effectiveStyle

	)

end

--==================================================
-- ВЫБОР СТИЛЯ
--==================================================

remote.OnServerEvent:Connect(function(player, styleId)

	if typeof(styleId) ~= "string" then
		return
	end

	if #styleId > 32 then
		return
	end

	local now = os.clock()

	if cooldowns[player]
		and now - cooldowns[player] < 0.5 then

		return

	end

	cooldowns[player] = now

	local data = getData(player)

	local base = getBase(player)

	if not data or not base then
		return
	end

	local style = Styles.GetStyle(styleId)

	if not style then
		return
	end

	-- Клиент передаёт только идентификатор.
	-- Проверка владения выполняется сервером.

	if not Styles.CanUse(player, styleId) then

		Toast:FireClient(

			player,

			"Для этого оформления нужен пропуск!",

			"Error"

		)

		return

	end

	data:SetAttribute(

		"GarageStyle",

		styleId

	)

	refreshStyle(player)

	Toast:FireClient(

		player,

		"Оформление гаража: " .. style.Name,

		"Success"

	)

end)

--==================================================
-- ПОДКЛЮЧЕНИЕ ИГРОКА
--==================================================

local function setupPlayer(player)

	if connections[player] then
		return
	end

	local list = {}

	connections[player] = list

	for _, attribute in ipairs({

		"DataLoaded",

		"BaseName",

		"HasBase",

		"Premium_VIP",

		"Premium_CustomGarage",

		"PremiumReady",

		}) do

		table.insert(

			list,

			player:GetAttributeChangedSignal(
				attribute
			):Connect(function()

				task.defer(
					refreshStyle,
					player
				)

			end)

		)

	end

	task.defer(refreshStyle, player)

end

--==================================================
-- ОСВОБОЖДЕНИЕ ГАРАЖА
--==================================================

local function setupBase(base)

	if not base:IsA("Model") then
		return
	end

	local function ownerChanged()

		local ownerId = base:GetAttribute(
			"OwnerUserId"
		)

		base:SetAttribute(
			"GarageStyle",
			"Classic"
		)

		base:SetAttribute(
			"GarageStyleOwnerId",
			nil
		)

		if typeof(ownerId) ~= "number" then
			return
		end

		local player = Players:GetPlayerByUserId(
			ownerId
		)

		if player then

			task.defer(
				refreshStyle,
				player
			)

		end

	end

	base:GetAttributeChangedSignal(
		"OwnerUserId"
	):Connect(ownerChanged)

	ownerChanged()

end

for _, base in ipairs(Bases:GetChildren()) do

	setupBase(base)

end

Bases.ChildAdded:Connect(setupBase)

Players.PlayerAdded:Connect(setupPlayer)

Players.PlayerRemoving:Connect(function(player)

	local list = connections[player]

	if list then

		for _, connection in ipairs(list) do

			connection:Disconnect()

		end

	end

	connections[player] = nil

	cooldowns[player] = nil

end)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

print("[GarageStyleManager] Стили гаражей готовы")