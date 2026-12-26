-- Script с именем LeaderboardServer -> ServerScriptService
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local Donate = require(ReplicatedStorage:WaitForChild("DonateConfig"))

local SIZE = 50 -- сколько мест показывать
local UPDATE_EVERY = 90 -- секунд между обновлениями общего топа

local KEYS = { "taps", "coins", "eggs" }
local stores = {}
for _, key in ipairs(KEYS) do
	pcall(function()
		stores[key] = DataStoreService:GetOrderedDataStore("EggTop_" .. key .. "_v1")
	end)
end

local cache = { taps = {}, coins = {}, eggs = {} } -- [key][userId] = значение
local names = {} -- [userId] = ник
local written = {} -- [key_userId] = что уже записано

-- текущие значения игрока; nil, пока данные не загрузились
local function read(player)
	local stats = player:FindFirstChild("leaderstats")
	local eggs = player:FindFirstChild("Eggs")
	if not stats or not eggs then return nil end
	local total = 0
	for _, value in ipairs(eggs:GetChildren()) do
		total += value.Value
	end
	return { taps = stats["Тапы"].Value, coins = stats["Монеты"].Value, eggs = total }
end

local function write(player)
	-- тесты в Studio не попадают в общий топ
	if RunService:IsStudio() or player.UserId <= 0 then return end
	local values = read(player)
	if not values then return end
	for _, key in ipairs(KEYS) do
		local id = key .. "_" .. player.UserId
		if stores[key] and written[id] ~= values[key] then
			local ok = pcall(function()
				stores[key]:SetAsync(tostring(player.UserId), values[key])
			end)
			if ok then written[id] = values[key] end
		end
	end
end

local function nameOf(userId)
	if not names[userId] then
		local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
		if ok then names[userId] = name end
	end
	return names[userId]
end

local function refresh()
	for _, key in ipairs(KEYS) do
		if stores[key] then
			local ok, page = pcall(function()
				return stores[key]:GetSortedAsync(false, SIZE):GetCurrentPage()
			end)
			if ok then
				local fresh = {}
				for _, item in ipairs(page) do
					local userId = tonumber(item.key)
					fresh[userId] = item.value
					nameOf(userId)
				end
				cache[key] = fresh
			end
		end
	end
end

local remote = Instance.new("RemoteFunction")
remote.Name = "EggTopGet"
remote.Parent = ReplicatedStorage

remote.OnServerInvoke = function(player, key)
	-- уровень считается из тапов, поэтому отдельного хранилища не нужно
	local isLevel = key == "level"
	if isLevel then key = "taps" end
	if type(key) ~= "string" or not cache[key] then return nil end
	local merged = table.clone(cache[key])
	-- игроки на этом сервере показываются с самыми свежими числами
	for _, other in ipairs(Players:GetPlayers()) do
		local values = read(other)
		if values then
			merged[other.UserId] = values[key]
			names[other.UserId] = other.Name
		end
	end

	local list = {}
	for userId, value in pairs(merged) do
		table.insert(list, { userId = userId, name = names[userId] or "Игрок", value = value })
	end
	table.sort(list, function(a, b)
		if a.value ~= b.value then return a.value > b.value end
		return a.userId < b.userId
	end)

	local myRank
	for rank, entry in ipairs(list) do
		if entry.userId == player.UserId then myRank = rank end
	end
	for i = #list, SIZE + 1, -1 do
		list[i] = nil
	end
	local mine = read(player)
	local myValue = mine and mine[key] or 0
	-- мы знаем только первые SIZE мест: если игрок ниже, точного номера нет
	local known, lowest = 0, math.huge
	for _, value in pairs(cache[key]) do
		known += 1
		lowest = math.min(lowest, value)
	end
	local below = false
	if known >= SIZE and ((myRank and myRank > SIZE) or (not cache[key][player.UserId] and myValue < lowest)) then
		myRank, below = nil, true
	end
	if isLevel then
		for _, entry in ipairs(list) do
			entry.value = Config.levelOf(entry.value)
		end
		myValue = Config.levelOf(myValue)
	end
	return { list = list, myRank = myRank, below = below, size = SIZE, myValue = myValue }
end

-- ===== ПРОФИЛЬ ИГРОКА =====
-- только читаем сохранение из EggServer, ничего в нём не меняем
local saves
pcall(function()
	saves = DataStoreService:GetDataStore("EggTapper_v1")
end)

local profileRemote = Instance.new("RemoteFunction")
profileRemote.Name = "EggProfileGet"
profileRemote.Parent = ReplicatedStorage

local profiles = {} -- [userId] = { time, data } для тех, кого нет на сервере
local lastAsk = {}

-- есть ли VIP: у игрока на сервере спрашиваем атрибут, у остальных сам Roblox
local function isVip(userId)
	local online = Players:GetPlayerByUserId(userId)
	if online then return online:GetAttribute("PassVIP") == true end
	for _, offer in ipairs(Donate.OFFERS) do
		if offer.key == "vip" and offer.id > 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, userId, offer.id)
			return ok and owns
		end
	end
	return false
end

local function makeProfile(userId, taps, coins, luck, selected, pet, count)
	local eggs = {}
	for id = 1, 42 do
		eggs[id] = count(tostring(id))
	end
	return {
		userId = userId, name = names[userId] or "Игрок", vip = isVip(userId),
		taps = taps, coins = coins, luck = luck, selected = selected, pet = pet, eggs = eggs,
	}
end

profileRemote.OnServerInvoke = function(player, userId)
	if type(userId) ~= "number" then return nil end
	if os.clock() - (lastAsk[player] or 0) < 0.5 then return nil end
	lastAsk[player] = os.clock()

	local other = Players:GetPlayerByUserId(userId)
	if other then
		local values = read(other)
		if not values then return nil end
		names[userId] = other.Name
		return makeProfile(userId, values.taps, values.coins, other:GetAttribute("Luck") or 0,
			other:GetAttribute("SelectedEgg") or 1, other:GetAttribute("Pet") or 0, function(key)
				local value = other.Eggs:FindFirstChild(key)
				return value and value.Value or 0
			end)
	end

	-- не на сервере: показываем только тех, кто есть в топе
	if not (cache.taps[userId] or cache.coins[userId] or cache.eggs[userId]) then return nil end
	local saved = profiles[userId]
	if saved and os.clock() - saved.time < 60 then return saved.data end
	if not saves then return nil end
	local ok, data = pcall(function()
		return (saves:GetAsync("p_" .. userId))
	end)
	if not ok or not data then return nil end
	nameOf(userId)
	local eggs = data.eggs or {}
	local profile = makeProfile(userId, data.taps or 0, data.coins or 0, data.luck or 0, data.selected or 1, data.pet or 0, function(key)
		return eggs[key] or 0
	end)
	profiles[userId] = { time = os.clock(), data = profile }
	return profile
end

Players.PlayerRemoving:Connect(function(player)
	lastAsk[player] = nil
end)

Players.PlayerRemoving:Connect(write)

task.spawn(function()
	while true do
		refresh()
		task.wait(UPDATE_EVERY)
		for _, player in ipairs(Players:GetPlayers()) do
			write(player)
		end
	end
end)