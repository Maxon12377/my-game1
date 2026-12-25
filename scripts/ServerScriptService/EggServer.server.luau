-- Script -> ServerScriptService
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local MAX_TAPS_PER_SECOND = 15 -- защита от автокликеров

local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local EGGS = Config.EGGS

local store
pcall(function()
	store = DataStoreService:GetDataStore("EggTapper_v1")
end)

local function makeRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = ReplicatedStorage
	return remote
end

local tapRemote = makeRemote("EggTap")
local dropRemote = makeRemote("EggDrop")
local selectRemote = makeRemote("EggSelect")
local upgradeRemote = makeRemote("EggUpgrade")

local loaded = {}
local limits = {}

local function makeValue(name, value, parent)
	local v = Instance.new("IntValue")
	v.Name = name
	v.Value = value
	v.Parent = parent
	return v
end

local function onJoin(player)
	local ok, data = false, nil
	if store then
		ok, data = pcall(function()
			return store:GetAsync("p_" .. player.UserId)
		end)
	end
	if not player.Parent then return end
	if not ok then
		warn("Не удалось загрузить прогресс, в этой сессии он не сохранится")
	end
	data = data or {}
	local eggs = data.eggs or {}

	local folder = Instance.new("Folder")
	folder.Name = "Eggs"
	-- стартовое яйцо только тому, у кого вообще нет яиц
	if next(eggs) == nil then eggs["1"] = 1 end
	local hasAny = false
	for _, count in pairs(eggs) do
		if count > 0 then hasAny = true end
	end
	if not hasAny then eggs["1"] = 1 end
	for _, egg in ipairs(EGGS) do
		-- ключи строковые: так таблица нормально сохраняется в DataStore
		local count = eggs[tostring(egg.id)] or 0
		makeValue(tostring(egg.id), count, folder)
	end
	folder.Parent = player

	local selected = data.selected or 1
	player:SetAttribute("SelectedEgg", EGGS[selected] and selected or 1)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	makeValue("Тапы", data.taps or 0, stats)
	stats.Parent = player

	loaded[player] = ok
end

local function save(player)
	if not loaded[player] then return end
	local eggs = {}
	for _, v in ipairs(player.Eggs:GetChildren()) do
		eggs[v.Name] = v.Value
	end
	local data = {
		taps = player.leaderstats["Тапы"].Value,
		eggs = eggs,
		selected = player:GetAttribute("SelectedEgg"),
	}
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, data)
	end)
	if not ok then warn("Ошибка сохранения: " .. tostring(err)) end
end

local function rollEgg()
	local roll = math.random(Config.TOTAL_WEIGHT)
	for _, egg in ipairs(EGGS) do
		roll -= egg.weight
		if roll <= 0 then return egg.id end
	end
end

local function giveEgg(player)
	local folder = player:FindFirstChild("Eggs")
	if not folder then return end
	local id = rollEgg()
	folder[tostring(id)].Value += 1
	dropRemote:FireClient(player, id)
end

tapRemote.OnServerEvent:Connect(function(player)
	local stats = player:FindFirstChild("leaderstats")
	if not stats then return end
	local now = os.clock()
	local limit = limits[player]
	if not limit or now - limit.start >= 1 then
		limit = { start = now, count = 0 }
		limits[player] = limit
	end
	if limit.count >= MAX_TAPS_PER_SECOND then return end
	limit.count += 1
	stats["Тапы"].Value += 1

	-- каждый тап: яйцо либо выпадает, либо нет
	if math.random() * 100 < Config.DROP_CHANCE then
		giveEgg(player)
	end
end)

selectRemote.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "number" or not EGGS[id] then return end
	local folder = player:FindFirstChild("Eggs")
	-- выбрать можно только то яйцо, которое есть в инвентаре
	if folder and folder[tostring(id)].Value > 0 then
		player:SetAttribute("SelectedEgg", id)
	end
end)

upgradeRemote.OnServerEvent:Connect(function(player, id)
	if type(id) ~= "number" or not EGGS[id] or not EGGS[id + 1] then return end
	local folder = player:FindFirstChild("Eggs")
	if not folder then return end
	local source = folder[tostring(id)]
	if source.Value < EGGS[id].cost then return end

	source.Value -= EGGS[id].cost
	folder[tostring(id + 1)].Value += 1
	-- если потратили выбранное яйцо целиком, показываем новое
	if source.Value == 0 and player:GetAttribute("SelectedEgg") == id then
		player:SetAttribute("SelectedEgg", id + 1)
	end
	dropRemote:FireClient(player, id + 1, true)
end)

Players.PlayerAdded:Connect(onJoin)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, player)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	loaded[player] = nil
	limits[player] = nil
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		save(player)
	end
end)