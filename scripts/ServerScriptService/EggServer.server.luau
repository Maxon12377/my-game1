-- Script -> ServerScriptService
-- Всё, что касается яиц и монет, решает только сервер
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local PolicyService = game:GetService("PolicyService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local Config = require(ReplicatedStorage:WaitForChild("EggConfig"))
local EGGS = Config.EGGS
local Donate = require(ReplicatedStorage:WaitForChild("DonateConfig"))
local PetConfig = require(ReplicatedStorage:WaitForChild("PetConfig"))

local MAX_TAPS_PER_SECOND = 15
local ACTION_COOLDOWN = 0.2
local AUTOSAVE_EVERY = 60
local LOCK_TIMEOUT = 180 -- после падения сервера замок снимается сам
local SERVER_ID = HttpService:GenerateGUID(false)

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
local marketRemote = makeRemote("EggMarket")
local levelRemote = makeRemote("EggLevelUp")
local openRemote = makeRemote("PetOpen")
local equipRemote = makeRemote("PetEquip")
local claimRemote = makeRemote("PetClaim")

local feedRemote = makeRemote("EggFeed")
local FEED_MIN_ID = 9 -- с какого яйца писать в ленту находок (9 = необычные и выше)
local function announce(player, id)
	if id >= FEED_MIN_ID then
		feedRemote:FireAllClients(player.UserId, player.DisplayName, id)
	end
end

local sessions = {} -- [player] = данные загруженного игрока

-- выходящий игрок не может делать новые действия
local function active(player)
	local session = sessions[player]
	if session and not session.leaving then
		return session
	end
	return nil
end
local leavingIds = {} -- [UserId] = данные ещё сохраняются после выхода

local function makeValue(name, value, parent)
	local v = Instance.new("IntValue")
	v.Name = name
	v.Value = value
	v.Parent = parent
	return v
end

local function keyOf(player)
	return "p_" .. player.UserId
end

-- ===== СОХРАНЕНИЕ =====

local function serialize(player, session)
	local eggs = {}
	for _, egg in ipairs(EGGS) do
		eggs[tostring(egg.id)] = session.eggs[tostring(egg.id)].Value
	end
	local claims = {}
	for key, c in pairs(session.claims) do
		claims[key] = { kind = c.kind, lot = c.lot, eggId = c.eggId, bidId = c.bidId, amount = c.amount, endsAt = c.endsAt }
	end
	return {
		taps = session.taps.Value,
		coins = session.coins.Value,
		luck = session.luck,
		boosts = table.clone(session.boosts),
		soldDay = session.soldDay,
		soldToday = session.soldToday,
		daily = session.daily,
		paidLevel = session.paidLevel,
		eggs = eggs,
		pets = (function()
			local owned = {}
			for key, value in pairs(session.pets) do
				if value.Value > 0 then owned[key] = value.Value end
			end
			return owned
		end)(),
		pet = player:GetAttribute("Pet"),
		incubator = table.clone(session.incubator),
		claims = claims,
		receipts = table.clone(session.receipts),
		starterBought = session.starterBought,
		instantHatch = session.instantHatch,
		selected = player:GetAttribute("SelectedEgg"),
	}
end

local function save(player, release)
	local session = sessions[player]
	if not session then return false end
	while session.busy do task.wait() end
	if session.closed then return false end
	session.busy = true

	local stolen = false
	local ok, err = true, nil
	local written = false
	if session.canSave then
		-- при выходе второго шанса не будет, поэтому пробуем несколько раз
		local attempts = release and 4 or 1
		for attempt = 1, attempts do
			written = false
			ok, err = pcall(function()
				store:UpdateAsync(keyOf(player), function(old)
					-- чужой замок: эти данные уже открыл другой сервер, не перезаписываем
					if old and old.lock and old.lock.job ~= SERVER_ID then
						stolen = true
						return nil
					end
					local data = serialize(player, session)
					written = true
					if not release then
						data.lock = { job = SERVER_ID, time = os.time() }
					end
					return data
				end)
			end)
			if ok or stolen then break end
			if attempt < attempts then task.wait(2 ^ (attempt - 1)) end
		end
	end

	session.busy = false
	if release then session.closed = true end
	if not ok then warn("Ошибка сохранения: " .. tostring(err)) end
	if stolen then
		session.canSave = false
		player:Kick("Твои данные открыты на другом сервере. Зайди ещё раз.")
	end
	return ok and written and not stolen
end

-- замок сессии: два сервера не могут одновременно держать одного игрока
local function load(player)
	for _ = 1, 8 do
		local locked, data = false, nil
		local ok = pcall(function()
			store:UpdateAsync(keyOf(player), function(old)
				old = old or {}
				local lock = old.lock
				locked = lock ~= nil and lock.job ~= SERVER_ID and os.time() - lock.time < LOCK_TIMEOUT
				if locked then return nil end
				old.lock = { job = SERVER_ID, time = os.time() }
				data = old
				return old
			end)
		end)
		if ok and not locked then return data end
		if not player.Parent then return nil end
		task.wait(5)
	end
	return nil
end

local function onJoin(player)
	while leavingIds[player.UserId] do task.wait() end
	-- проверка в Studio: сохранение не читаем и не пишем
	local testing = Config.TEST_RED and RunService:IsStudio()
	local data = nil
	if not testing then data = store and load(player) end
	local canSave = data ~= nil
	if not data then
		if not RunService:IsStudio() then
			player:Kick("Не удалось загрузить данные. Зайди через пару минут.")
			return
		end
		warn("DataStore недоступен: в этой сессии прогресс не сохранится")
		data = {}
	end
	if not player.Parent then
		-- вышел, пока грузился: снимаем замок
		if canSave then
			pcall(function()
				store:UpdateAsync(keyOf(player), function(old)
					if old and old.lock and old.lock.job == SERVER_ID then
						old.lock = nil
						return old
					end
					return nil
				end)
			end)
		end
		return
	end

	if testing then
		data.eggs, data.pets, data.taps, data.pet = {}, {}, 5000, 202
		for i = 1, 10 do
			data.eggs[tostring(32 + i)] = 2
			data.pets[tostring(192 + i)] = 1
		end
	end

	local saved = data.eggs or {}
	local total = 0
	for _, egg in ipairs(EGGS) do
		total += saved[tostring(egg.id)] or 0
	end
	if total == 0 then saved["1"] = 1 end -- стартовое яйцо

	local folder = Instance.new("Folder")
	folder.Name = "Eggs"
	local eggs = {}
	for _, egg in ipairs(EGGS) do
		local key = tostring(egg.id)
		eggs[key] = makeValue(key, saved[key] or 0, folder)
	end

	local petFolder = Instance.new("Folder")
	petFolder.Name = "Pets"
	local pets = {}
	for _, pet in ipairs(PetConfig.PETS) do
		local key = tostring(pet.id)
		pets[key] = makeValue(key, data.pets and data.pets[key] or 0, petFolder)
	end

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local session = {
		eggs = eggs,
		pets = pets,
		incubator = data.incubator or {}, -- ["1"] = { egg, ready }
		taps = makeValue("Тапы", data.taps or 0, stats),
		coins = makeValue("Монеты", data.coins or 0, stats),
		luck = data.luck or 0,
		canSave = canSave,
		claims = data.claims or {},
		boosts = data.boosts or {},
		receipts = data.receipts or {}, -- уже выданные покупки
		starterBought = data.starterBought or false,
		instantHatch = data.instantHatch or 0,
		soldDay = data.soldDay or 0,
		soldToday = data.soldToday or 0,
		daily = data.daily,
		-- за уровни, набранные до обновления, монеты не выдаются
		paidLevel = data.paidLevel or Config.levelOf(data.taps or 0),
		lastAction = 0,
		lastSync = -10,
		tapStart = 0,
		tapCount = 0,
	}
	sessions[player] = session

	local selected = data.selected or 1
	player:SetAttribute("SelectedEgg", EGGS[selected] and selected or 1)
	player:SetAttribute("Luck", session.luck)
	player:SetAttribute("StarterBought", session.starterBought)
	for name, ends in pairs(session.boosts) do
		player:SetAttribute("Boost_" .. name, ends)
	end
	player:SetAttribute("Level", Config.levelOf(session.taps.Value))
	player:SetAttribute("Pet", data.pet or 0)
	for slot = 1, PetConfig.SLOTS do
		local item = session.incubator[tostring(slot)]
		player:SetAttribute("IncEgg" .. slot, item and item.egg or 0)
		player:SetAttribute("IncReady" .. slot, item and item.ready or 0)
	end
	petFolder.Parent = player
	folder.Parent = player
	stats.Parent = player
end

-- ===== ЯЙЦА =====

local function countEggs(session)
	local total = 0
	for _, value in pairs(session.eggs) do
		total += value.Value
	end
	return total
end

-- если выбранное яйцо закончилось, выбираем другое из инвентаря
local function fixSelected(player, session)
	local current = player:GetAttribute("SelectedEgg")
	if session.eggs[tostring(current)].Value > 0 then return end
	for id = #EGGS, 1, -1 do
		if session.eggs[tostring(id)].Value > 0 then
			player:SetAttribute("SelectedEgg", id)
			return
		end
	end
end

local function isEggId(id)
	return type(id) == "number" and EGGS[id] ~= nil
end

local function isWhole(n, low, high)
	return type(n) == "number" and n == math.floor(n) and n >= low and n <= high
end

-- minId - самое плохое яйцо, которое может выпасть; rare - во сколько раз чаще редкие
local function rollEgg(minId, rare, red)
	local function weight(egg)
		if egg.id < (minId or 1) then return 0 end
		-- красные падают только за тапы, без магнита и сундуков
		if egg.secret then return minId and minId > 1 and 0 or egg.weight * (red or 1) end
		return egg.id > 16 and egg.weight * (rare or 1) or egg.weight
	end
	local total = 0
	for _, egg in ipairs(EGGS) do total += weight(egg) end
	local roll = math.random(total)
	for _, egg in ipairs(EGGS) do
		roll -= weight(egg)
		if roll <= 0 then return egg.id end
	end
end

local function boosted(session, name)
	return (session.boosts[name] or 0) > os.time()
end

-- прогресс за сегодня; в новые сутки обнуляется, серия наград остаётся
local function dailyOf(session)
	local day = os.time() // 86400
	local daily = session.daily
	if not daily or daily.day ~= day then
		daily = {
			day = day, taps = 0, drops = 0, spins = 0, claimed = {},
			streak = daily and daily.streak or 0, rewardDay = daily and daily.rewardDay or 0,
		}
		session.daily = daily
	end
	return daily
end

local function doTap(player, session)
	session.taps.Value += 1
	local level = Config.levelOf(session.taps.Value)
	if level > session.paidLevel then
		-- яйцо за каждый 5-й уровень
		local gift
		for n = session.paidLevel + 1, level do
			if n % PetConfig.GIFT_EVERY == 0 then
				gift = PetConfig.rollGift()
				session.eggs[tostring(gift)].Value += 1
			end
		end
		session.paidLevel = level
		session.coins.Value += Config.levelReward(level)
		player:SetAttribute("Level", level)
		levelRemote:FireClient(player, level, Config.levelReward(level), gift)
	end
	local daily = dailyOf(session)
	daily.taps += 1
	local chance = Config.DROP_CHANCE + session.luck * Config.LUCK_BONUS
	if boosted(session, "double") then chance *= 2 end
	chance *= session.adminChance or 1
	if session.adminMax then chance = 100 end
	if session.adminNext or math.random() * 100 < chance then
		local forced = session.adminNext or session.adminMax
		local id = session.adminNext or rollEgg(1, session.adminMax and 100 or (boosted(session, "magnet") and 3 or 1), session.adminMax and 100000 or 1)
		session.adminNext = nil
		session.eggs[tostring(id)].Value += 1
		daily.drops += 1
		dropRemote:FireClient(player, id)
		if not forced then announce(player, id) end
	end
end

tapRemote.OnServerEvent:Connect(function(player)
	local session = active(player)
	if not session then return end
	local now = os.clock()
	if now - session.tapStart >= 1 then
		session.tapStart, session.tapCount = now, 0
	end
	if session.tapCount >= MAX_TAPS_PER_SECOND then return end
	session.tapCount += 1
	doTap(player, session)
end)

-- автотапер работает на сервере
task.spawn(function()
	while true do
		task.wait(0.25)
		for player, session in pairs(sessions) do
			if not session.leaving and (boosted(session, "auto") or player:GetAttribute("PassAuto")) then
				doTap(player, session)
			end
		end
	end
end)

selectRemote.OnServerEvent:Connect(function(player, id)
	local session = active(player)
	if session and isEggId(id) and session.eggs[tostring(id)].Value > 0 then
		player:SetAttribute("SelectedEgg", id)
	end
end)

upgradeRemote.OnServerEvent:Connect(function(player, id)
	local session = active(player)
	if not session or not isEggId(id) or not EGGS[id + 1] or EGGS[id].secret or EGGS[id + 1].secret then return end
	local source = session.eggs[tostring(id)]
	if source.Value < EGGS[id].cost then return end
	source.Value -= EGGS[id].cost
	session.eggs[tostring(id + 1)].Value += 1
	fixSelected(player, session)
	dropRemote:FireClient(player, id + 1, true)
end)

-- ===== ПИТОМЦЫ =====
local function setSlot(player, session, slot, item)
	session.incubator[tostring(slot)] = item
	player:SetAttribute("IncReady" .. slot, item and item.ready or 0)
	player:SetAttribute("IncEgg" .. slot, item and item.egg or 0)
end

-- положить яйцо в инкубатор
openRemote.OnServerEvent:Connect(function(player, id, wanted)
	local session = active(player)
	if not session or not isEggId(id) then return end
	if os.clock() - (session.lastOpen or -10) < 1 then return end
	session.lastOpen = os.clock()
	if Config.levelOf(session.taps.Value) < PetConfig.INCUBATOR_LEVEL then
		marketRemote:FireClient(player, "message", "Инкубатор открывается на " .. PetConfig.INCUBATOR_LEVEL .. " уровне")
		return
	end
	local source = session.eggs[tostring(id)]
	-- последнее яйцо остаётся у игрока
	if source.Value < 1 or countEggs(session) < 2 then
		marketRemote:FireClient(player, "message", "Последнее яйцо положить нельзя")
		return
	end
	-- сначала место, на которое нажал игрок, иначе первое свободное
	local order = {}
	if isWhole(wanted, 1, PetConfig.SLOTS) then table.insert(order, wanted) end
	for slot = 1, PetConfig.SLOTS do table.insert(order, slot) end
	for _, slot in ipairs(order) do
		if not session.incubator[tostring(slot)] then
			source.Value -= 1
			local seconds = PetConfig.hatchTime(id)
			if player:GetAttribute("PassVIP") then seconds //= 2 end
			if Config.TEST_RED and RunService:IsStudio() then seconds = 10 end
			if session.instantHatch > 0 then -- купленное ускорение, которое ещё не потрачено
				session.instantHatch -= 1
				seconds = 0
			end
			setSlot(player, session, slot, { egg = id, ready = os.time() + seconds })
			fixSelected(player, session)
			marketRemote:FireClient(player, "message", "Яйцо в инкубаторе!")
			return
		end
	end
	marketRemote:FireClient(player, "message", "Инкубатор занят")
end)

-- забрать вылупившегося питомца
claimRemote.OnServerEvent:Connect(function(player, slot)
	local session = active(player)
	if not session or not isWhole(slot, 1, PetConfig.SLOTS) then return end
	local item = session.incubator[tostring(slot)]
	if not item or os.time() < item.ready then return end
	local petId = PetConfig.roll(item.egg)
	if petId then
		session.pets[tostring(petId)].Value += 1
	end
	setSlot(player, session, slot, nil)
	openRemote:FireClient(player, item.egg, petId or 0)
end)

-- 0 - снять питомца
equipRemote.OnServerEvent:Connect(function(player, petId)
	local session = active(player)
	if not session or type(petId) ~= "number" then return end
	local value = session.pets[tostring(petId)]
	if petId == 0 or (value and value.Value > 0) then
		player:SetAttribute("Pet", petId)
	end
end)

-- ===== РУЛЕТКА =====
local ROULETTE_COOLDOWN = 3.5

local rouletteRemote = Instance.new("RemoteFunction")
rouletteRemote.Name = "EggRoulette"
rouletteRemote.Parent = ReplicatedStorage

rouletteRemote.OnServerInvoke = function(player, betId, targetId, count)
	local session = active(player)
	if not session or not isEggId(betId) or not isEggId(targetId) then return nil end
	if not isWhole(count, 1, Config.rouletteMaxCount(betId, targetId)) then return nil end
	if os.clock() - (session.lastSpin or -10) < ROULETTE_COOLDOWN then return nil end

	local source = session.eggs[tostring(betId)]
	local chance = Config.rouletteChance(betId, targetId, count)
	-- хотя бы одно яйцо должно остаться даже при проигрыше
	if chance <= 0 or source.Value < count or countEggs(session) - count < 1 then return nil end

	session.lastSpin = os.clock()
	dailyOf(session).spins += 1
	local win = math.random() < chance
	source.Value -= count
	if win then
		session.eggs[tostring(targetId)].Value += 1
		task.delay(3.5, announce, player, targetId)
	end
	fixSelected(player, session)
	return { win = win }
end

-- ===== ЕЖЕДНЕВКИ =====
local dailyRemote = Instance.new("RemoteFunction")
dailyRemote.Name = "EggDaily"
dailyRemote.Parent = ReplicatedStorage

-- action: nil - только посмотреть, "reward" - награда дня, "task" + id, "bonus"
dailyRemote.OnServerInvoke = function(player, action, id)
	local session = active(player)
	if not session then return nil end
	local daily = dailyOf(session)
	-- номер дня серии, который сейчас можно забрать (или уже забран)
	local taken = daily.rewardDay == daily.day
	local streak = taken and daily.streak or (daily.rewardDay == daily.day - 1 and daily.streak + 1 or 1)
	local slot = (streak - 1) % #Config.DAILY_REWARDS + 1

	if action == "reward" and not taken and daily.taps >= Config.DAILY_REWARD_TAPS then
		daily.rewardDay, daily.streak, taken = daily.day, streak, true
		local coins = Config.DAILY_REWARDS[slot]
		if player:GetAttribute("PassVIP") then
			local extra = math.floor(coins * Donate.VIP_DAILY_BONUS)
			coins += extra
			marketRemote:FireClient(player, "message", "👑 VIP бонус: +" .. extra .. " монет")
		end
		session.coins.Value += coins
		if slot == Config.DAILY_CHEST_DAY then
			local eggId = rollEgg(9)
			session.eggs[tostring(eggId)].Value += 1
			dropRemote:FireClient(player, eggId, false, true)
		end
	elseif action == "task" then
		for _, task_ in ipairs(Config.TASKS) do
			if task_.id == id and not daily.claimed[id] and daily[task_.stat] >= task_.goal then
				daily.claimed[id] = true
				session.coins.Value += task_.reward
			end
		end
	elseif action == "bonus" and not daily.claimed.bonus then
		local all = true
		for _, task_ in ipairs(Config.TASKS) do
			if not daily.claimed[task_.id] then all = false end
		end
		if all then
			daily.claimed.bonus = true
			session.coins.Value += Config.ALL_TASKS_BONUS
		end
	end

	return {
		taps = daily.taps, drops = daily.drops, spins = daily.spins, claimed = daily.claimed,
		slot = slot, taken = taken, left = (daily.day + 1) * 86400 - os.time(),
	}
end

-- ===== РЫНОК И ОБЩИЙ АУКЦИОН =====
-- Как устроена защита от дюпа:
-- 1) монеты и яйца игрока меняет только сервер, на котором он сейчас играет;
-- 2) яйцо или ставка сначала СОХРАНЯЮТСЯ в залог (claims), и только потом
--    лот меняется в общем хранилище;
-- 3) итог торгов каждый забирает сам: залог удаляется и награда выдаётся
--    одним сохранением, поэтому получить её дважды нельзя.

local lotStore, lotIndex, readFresh
pcall(function()
	lotStore = DataStoreService:GetDataStore("EggAuction_v1")
	lotIndex = MemoryStoreService:GetSortedMap("EggAuctionIndex_v1")
	readFresh = Instance.new("DataStoreGetOptions")
	readFresh.UseCache = false -- нужны свежие данные, а не кэш сервера
end)

local function notify(player, text)
	if player.Parent then
		marketRemote:FireClient(player, "message", text)
	end
end

-- список для показа. Пропадёт - не страшно: сами лоты лежат в DataStore
local board, boardTime = {}, 0

local function publish(lotId, lot)
	local left = lot.endsAt - os.time()
	if left <= 0 then return end
	local entry = {
		id = lotId, eggId = lot.eggId, price = lot.price, endsAt = lot.endsAt,
		sellerId = lot.sellerId, sellerName = lot.sellerName,
		bidderId = lot.bidderId, bidderName = lot.bidderName,
	}
	for i = #board, 1, -1 do
		if board[i].id == lotId then table.remove(board, i) end
	end
	table.insert(board, entry)
	pcall(function()
		lotIndex:SetAsync(lotId, entry, left + 30)
	end)
end

local function refreshBoard()
	if os.clock() - boardTime < 5 then return end
	boardTime = os.clock()
	local ok, items = pcall(function()
		return lotIndex:GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end)
	if not ok then return end
	local list = {}
	for _, item in ipairs(items) do
		if item.value.endsAt > os.time() then
			table.insert(list, item.value)
		end
	end
	board = list
end

local function readLot(lotId)
	return pcall(function()
		return (lotStore:GetAsync(lotId, readFresh))
	end)
end

-- забирает результат по одному залогу, если он уже известен
local function resolve(player, key)
	local session = active(player)
	local claim = session and session.claims[key]
	if not claim or claim.busy then return end
	claim.busy = true
	claim.nextCheck = os.time() + 30

	local ok, lot = readLot(claim.lot)
	local needed = false
	if ok then
		if lot == nil or lot.void or lot.closed or os.time() >= lot.endsAt then
			needed = true
		elseif claim.kind == "bid" and lot.bidId ~= claim.bidId then
			needed = true -- ставку перебили
		else
			claim.endsAt = lot.endsAt
		end
	end

	local verdict, price, cancelled
	if needed then
		ok = pcall(function()
			lotStore:UpdateAsync(claim.lot, function(old)
				verdict, price = nil, nil
				if old == nil or old.void then
					verdict = "void"
					return { void = true, closed = true, endsAt = 0 } -- лот уже не появится
				end
				local over = old.closed or os.time() >= old.endsAt
				if claim.kind == "bid" and old.bidId ~= claim.bidId then
					old.dead = old.dead or {}
					old.dead[claim.bidId] = true -- эта ставка уже никогда не пройдёт
					verdict = "refund"
				elseif over then
					old.closed = true -- после этого новые ставки невозможны
					price = old.price
					cancelled = old.cancelled
					if claim.kind == "bid" then
						verdict = "won"
					else
						verdict = old.bidId and "sold" or "unsold"
					end
				else
					return nil
				end
				return old
			end)
		end)
	end
	claim.busy = false

	-- игрок вышел, пока мы ждали: залог цел, заберёт при следующем входе
	if not ok or not verdict or active(player) ~= session or session.claims[key] ~= claim then return end

	session.claims[key] = nil
	if claim.kind == "bid" then
		if verdict == "won" then
			session.eggs[tostring(claim.eggId)].Value += 1
			notify(player, "Ты выиграл: " .. EGGS[claim.eggId].name)
		else
			session.coins.Value += claim.amount
			notify(player, "Ставка не прошла, " .. claim.amount .. " монет вернулись")
		end
	elseif verdict == "sold" then
		local gain = price - math.ceil(price * Config.TAX)
		session.coins.Value += gain
		notify(player, "Яйцо продано! Получено " .. gain .. " монет")
	else
		session.eggs[tostring(claim.eggId)].Value += 1
		notify(player, cancelled and "Лот отменён, яйцо вернулось" or "Никто не купил, яйцо вернулось")
	end
	save(player)
end

local function countClaims(session, kind)
	local n = 0
	for _, claim in pairs(session.claims) do
		if claim.kind == kind then n += 1 end
	end
	return n
end

-- в скольких ДРУГИХ торгах участвует игрок (свою ставку поднимать можно всегда)
local function countOtherAuctions(session, lotId)
	local lots, n = {}, 0
	for _, claim in pairs(session.claims) do
		if claim.kind == "bid" and claim.lot ~= lotId and not lots[claim.lot] then
			lots[claim.lot] = true
			n += 1
		end
	end
	return n
end

local actions = {}

-- по правилам Roblox части игроков нельзя торговать тем, на что влияют покупки
local function canTrade(player, session)
	if session.canTrade == nil then
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		if ok then session.canTrade = policy.IsPaidItemTradingAllowed end
	end
	if active(player) ~= session then return false end
	if not session.canTrade then notify(player, "Торговля на аукционе тебе недоступна") end
	return session.canTrade == true
end

function actions.sync(player)
	refreshBoard()
	marketRemote:FireClient(player, "lots", board)
end

-- mode: "one" - одно яйцо, "extra" - все повторки (одно остаётся)
function actions.sell(player, session, id, mode)
	if not isEggId(id) then return end
	if EGGS[id].secret then return notify(player, "Божественные яйца игра не выкупает") end
	local value = session.eggs[tostring(id)]
	local amount = mode == "extra" and value.Value - 1 or 1
	amount = math.min(amount, value.Value, countEggs(session) - 1)
	if amount < 1 then
		return notify(player, "Нечего продавать: последнее яйцо остаётся у тебя")
	end
	-- дневной лимит (сутки по UTC)
	local day = os.time() // 86400
	if session.soldDay ~= day then
		session.soldDay, session.soldToday = day, 0
	end
	local left = Config.DAILY_SELL_LIMIT - session.soldToday
	if left <= 0 then
		return notify(player, "Лимит продаж на сегодня исчерпан. Торгуй на аукционе")
	end
	-- хотя бы одно яйцо продать можно, даже если оно дороже остатка
	amount = math.min(amount, math.max(1, left // EGGS[id].price))
	local reward = amount * EGGS[id].price
	session.soldToday += reward
	value.Value -= amount
	session.coins.Value += reward
	fixSelected(player, session)
	notify(player, "Продано " .. amount .. " шт. за " .. reward .. " монет")
end

function actions.luck(player, session)
	local cost = Config.LUCK_COSTS[session.luck + 1]
	if not cost then return notify(player, "Удача уже на максимуме") end
	if session.coins.Value < cost then return notify(player, "Не хватает монет") end
	session.coins.Value -= cost
	session.luck += 1
	player:SetAttribute("Luck", session.luck)
	notify(player, "Удача улучшена!")
end

-- повторная покупка добавляет время
function actions.boost(player, session, name)
	for _, boost in ipairs(Config.BOOSTS) do
		if boost.id == name then
			if session.coins.Value < boost.cost then return notify(player, "Не хватает монет") end
			session.coins.Value -= boost.cost
			session.boosts[name] = math.max(os.time(), session.boosts[name] or 0) + boost.time
			player:SetAttribute("Boost_" .. name, session.boosts[name])
			return notify(player, boost.name .. " включён!")
		end
	end
end

function actions.chest(player, session)
	if session.coins.Value < Config.CHEST_COST then return notify(player, "Не хватает монет") end
	session.coins.Value -= Config.CHEST_COST
	local id = rollEgg(9) -- с 9-го начинаются необычные
	session.eggs[tostring(id)].Value += 1
	dropRemote:FireClient(player, id, false, true)
	announce(player, id)
end

function actions.list(player, session, eggId, price, duration)
	if not canTrade(player, session) then return end
	-- защита от спама: каждый лот пишется в DataStore
	if os.clock() - (session.lastList or -10) < 5 then return notify(player, "Подожди пару секунд") end
	session.lastList = os.clock()
	if not isEggId(eggId) or not isWhole(price, 1, Config.MAX_PRICE) then return end
	if not table.find(Config.DURATIONS, duration) then return end
	if not session.canSave or not lotStore then return notify(player, "Аукцион сейчас недоступен") end
	if countClaims(session, "sell") >= Config.MAX_LOTS then
		return notify(player, "Можно держать не больше " .. Config.MAX_LOTS .. " лотов")
	end
	local value = session.eggs[tostring(eggId)]
	if value.Value < 1 or countEggs(session) < 2 then
		return notify(player, "Это яйцо выставить нельзя")
	end

	local lotId = HttpService:GenerateGUID(false)
	local key = "s_" .. lotId
	local claim = { kind = "sell", lot = lotId, eggId = eggId, endsAt = os.time() + duration, busy = true }
	value.Value -= 1
	session.claims[key] = claim
	fixSelected(player, session)

	if not save(player) then -- не сохранилось - отменяем
		if session.claims[key] == claim then
			session.claims[key] = nil
			value.Value += 1
		end
		return notify(player, "Не получилось, попробуй ещё раз")
	end

	local lot = {
		sellerId = player.UserId, sellerName = player.Name, eggId = eggId,
		price = price, endsAt = claim.endsAt,
	}
	local created = false
	pcall(function()
		lotStore:UpdateAsync(lotId, function(old)
			created = old == nil
			if old ~= nil then return nil end
			return lot
		end)
	end)
	claim.busy = false
	if created then
		publish(lotId, lot)
		notify(player, "Лот выставлен на все серверы")
		marketRemote:FireClient(player, "lots", board)
	else
		resolve(player, key) -- лот не записался: яйцо вернётся
	end
end

-- отменить можно только свой лот, на который ещё никто не ставил
function actions.cancel(player, session, lotId)
	if type(lotId) ~= "string" then return end
	local key = "s_" .. lotId
	local claim = session.claims[key] -- есть только у настоящего продавца
	if not claim then return end

	local result
	local ok = pcall(function()
		lotStore:UpdateAsync(lotId, function(old)
			result = "closed"
			if not old or old.void or old.closed or os.time() >= old.endsAt then return nil end
			if old.bidId then
				result = "bids"
				return nil
			end
			result = "cancelled"
			old.closed = true -- ставки больше не принимаются
			old.cancelled = true
			return old
		end)
	end)
	if not ok then return notify(player, "Не получилось, попробуй ещё раз") end
	if result == "bids" then return notify(player, "На лот уже есть ставка, отменить нельзя") end

	if result == "cancelled" then
		for i = #board, 1, -1 do
			if board[i].id == lotId then table.remove(board, i) end
		end
		pcall(function()
			lotIndex:RemoveAsync(lotId)
		end)
		marketRemote:FireClient(player, "lots", board)
	end
	resolve(player, key) -- вернёт яйцо
end

function actions.bid(player, session, lotId, amount)
	if not canTrade(player, session) then return end
	-- защита от спама: каждая ставка читает DataStore
	if os.clock() - (session.lastBid or -10) < 2 then return notify(player, "Подожди пару секунд") end
	session.lastBid = os.clock()
	if type(lotId) ~= "string" or #lotId < 1 or #lotId > 50 then return end
	if not isWhole(amount, 1, Config.MAX_PRICE) then return end
	if not session.canSave or not lotStore then return notify(player, "Аукцион сейчас недоступен") end

	local ok, lot = readLot(lotId)
	if active(player) ~= session then return end
	if not ok then return notify(player, "Не получилось, попробуй ещё раз") end
	if not lot or lot.void or lot.closed or os.time() >= lot.endsAt then
		return notify(player, "Торги уже закончились")
	end
	if lot.sellerId == player.UserId then return notify(player, "Это твой лот") end
	local minimum = Config.minBid(lot)
	if amount < minimum then
		publish(lotId, lot)
		marketRemote:FireClient(player, "lots", board)
		return notify(player, "Ставка уже выше, минимум " .. minimum)
	end
	if countOtherAuctions(session, lotId) >= Config.MAX_BIDS then
		return notify(player, "Можно участвовать не больше чем в " .. Config.MAX_BIDS .. " торгах")
	end
	if session.coins.Value < amount then return notify(player, "Не хватает монет") end

	local bidId = HttpService:GenerateGUID(false)
	local claim = { kind = "bid", lot = lotId, bidId = bidId, amount = amount, eggId = lot.eggId, endsAt = lot.endsAt, busy = true }
	session.coins.Value -= amount
	session.claims[bidId] = claim

	if not save(player) then
		if session.claims[bidId] == claim then
			session.claims[bidId] = nil
			session.coins.Value += amount
		end
		return notify(player, "Не получилось, попробуй ещё раз")
	end

	local accepted
	pcall(function()
		lotStore:UpdateAsync(lotId, function(old)
			accepted = nil
			if not old or old.void or old.closed or os.time() >= old.endsAt then return nil end
			if old.sellerId == player.UserId or amount < Config.minBid(old) then return nil end
			if old.dead and old.dead[bidId] then return nil end
			old.bidId = bidId
			old.bidderId = player.UserId
			old.bidderName = player.Name
			old.price = amount
			old.endsAt = math.max(old.endsAt, os.time() + Config.SNIPE_TIME)
			accepted = old
			return old
		end)
	end)
	claim.busy = false

	if accepted then
		claim.endsAt = accepted.endsAt
		publish(lotId, accepted)
		notify(player, "Ставка принята")
		marketRemote:FireClient(player, "lots", board)
		-- свою прошлую ставку на этот лот возвращаем сразу
		for key, other in pairs(table.clone(session.claims)) do
			if other.lot == lotId and key ~= bidId then resolve(player, key) end
		end
	else
		resolve(player, bidId) -- не прошла: монеты вернутся
	end
end

marketRemote.OnServerEvent:Connect(function(player, action, ...)
	local session = active(player)
	if not session or type(action) ~= "string" or not actions[action] then return end
	if action == "sync" then
		if os.clock() - session.lastSync < 2 then return end
		session.lastSync = os.clock()
		return actions.sync(player)
	end
	-- одно действие за раз: пока идёт сохранение, новое не начнётся
	if session.working or os.clock() - session.lastAction < ACTION_COOLDOWN then return end
	session.lastAction = os.clock()
	session.working = true
	local ok, err = pcall(actions[action], player, session, ...)
	session.working = false
	if not ok then warn("Ошибка рынка: " .. tostring(err)) end
end)

-- проверяем свои залоги: кто-то перебил или торги закончились
task.spawn(function()
	while true do
		task.wait(5)
		for player, session in pairs(sessions) do
			for key, claim in pairs(table.clone(session.claims)) do
				local now = os.time()
				if now >= (claim.nextCheck or 0) or now >= claim.endsAt + 1 then
					task.spawn(resolve, player, key)
				end
			end
		end
	end
end)

-- ===== ВХОД, ВЫХОД, АВТОСОХРАНЕНИЕ =====

local function onLeave(player)
	if not sessions[player] or sessions[player].leaving then return end
	sessions[player].leaving = true
	leavingIds[player.UserId] = true
	save(player, true)
	sessions[player] = nil
	leavingIds[player.UserId] = nil
end

Players.PlayerAdded:Connect(onJoin)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, player)
end
Players.PlayerRemoving:Connect(onLeave)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_EVERY)
		for player, session in pairs(sessions) do
			if not session.leaving then
				task.spawn(save, player)
			end
		end
	end
end)

game:BindToClose(function()
	local left = 0
	for player in pairs(sessions) do
		left += 1
		task.spawn(function()
			onLeave(player)
			left -= 1
		end)
	end
	local started = os.clock()
	while (left > 0 or next(sessions) ~= nil) and os.clock() - started < 25 do
		task.wait()
	end
end)

-- ===== МОСТ ДЛЯ АДМИН-ПАНЕЛИ =====
-- BindableFunction в ServerStorage: вызвать могут только серверные скрипты, игроки его не видят
local adminHook = Instance.new("BindableFunction")
adminHook.Name = "EggAdminHook"

local LIMIT = 1e12

adminHook.OnInvoke = function(player, action, value, amount)
	local session = active(player)
	if not session then return false, "Данные игрока ещё грузятся" end

	local history = session.adminUndo or {}
	session.adminUndo = history

	local function set(object, n)
		object.Value = math.clamp(n, 0, LIMIT)
	end

	-- меняет число и запоминает разницу: отмена не сотрёт то, что заработано после
	local function change(object, n, after)
		local old = object.Value
		set(object, n)
		local difference = object.Value - old
		if after then after() end
		table.insert(history, function()
			set(object, object.Value - difference)
			if after then after() end
		end)
	end

	local function refreshLevel()
		local level = Config.levelOf(session.taps.Value)
		session.paidLevel = level -- без лавины подарков за уровни
		player:SetAttribute("Level", level)
	end

	local function keepOneEgg()
		if countEggs(session) == 0 then session.eggs["1"].Value = 1 end
		fixSelected(player, session)
	end

	local function checkPet()
		local worn = session.pets[tostring(player:GetAttribute("Pet"))]
		if worn and worn.Value == 0 then player:SetAttribute("Pet", 0) end
	end

	local function setLuck(n)
		session.luck = n
		player:SetAttribute("Luck", n)
	end

	if action == "undo" or action == "undoAll" then
		if #history == 0 then return false, "Отменять нечего" end
		repeat
			table.remove(history)()
		until action == "undo" or #history == 0
		task.spawn(save, player)
		return true, action == "undo" and "Последнее действие отменено" or "Всё отменено"
	end

	if action == "coins" then
		change(session.coins, session.coins.Value + amount)
	elseif action == "setCoins" then
		change(session.coins, amount)
	elseif action == "taps" or action == "setTaps" then
		change(session.taps, action == "taps" and session.taps.Value + amount or amount, refreshLevel)
	elseif action == "luck" then
		local old = session.luck
		setLuck(math.clamp(amount, 0, #Config.LUCK_COSTS))
		table.insert(history, function() setLuck(old) end)
	elseif action == "maxLuck" then
		if session.adminMax then return false, "Максимальная удача уже включена" end
		local old = session.luck
		setLuck(#Config.LUCK_COSTS)
		session.adminMax = true -- до отмены или выхода из игры
		table.insert(history, function()
			session.adminMax = nil
			setLuck(old)
		end)
	elseif action == "chance" then
		local old = session.adminChance
		session.adminChance = math.clamp(amount, 1, 100) -- до выхода из игры
		table.insert(history, function() session.adminChance = old end)
	elseif action == "egg" or action == "takeEgg" then
		if not isEggId(value) or amount < 1 or amount > 100000 then return false, "Количество от 1 до 100000" end
		local object = session.eggs[tostring(value)]
		change(object, object.Value + (action == "egg" and amount or -amount), keepOneEgg)
		if action == "egg" then dropRemote:FireClient(player, value) end
	elseif action == "nextEgg" then
		if not isEggId(value) then return false, "Нет такого яйца" end
		local old = session.adminNext
		session.adminNext = value
		table.insert(history, function() session.adminNext = old end)
	elseif action == "pet" or action == "takePet" then
		local object = session.pets[tostring(value)]
		if not object or amount < 1 or amount > 1000 then return false, "Количество от 1 до 1000" end
		change(object, object.Value + (action == "pet" and amount or -amount), checkPet)
	elseif action == "boost" then
		for _, boost in ipairs(Config.BOOSTS) do
			if boost.id == value then
				local minutes = math.clamp(amount, 0, 1440) -- 0 выключает
				local old = session.boosts[value] or 0
				local function apply(ends)
					session.boosts[value] = ends
					player:SetAttribute("Boost_" .. value, ends)
				end
				apply(os.time() + minutes * 60)
				table.insert(history, function() apply(old) end)
				task.spawn(save, player)
				return true
			end
		end
		return false, "Нет такого буста"
	elseif action == "hatch" then
		for slot = 1, PetConfig.SLOTS do
			local item = session.incubator[tostring(slot)]
			if item then
				local done = { egg = item.egg, ready = os.time() }
				setSlot(player, session, slot, done)
				table.insert(history, function()
					-- только если это яйцо ещё лежит в инкубаторе
					if session.incubator[tostring(slot)] == done then setSlot(player, session, slot, item) end
				end)
			end
		end
	else
		return false, "Нет такой команды"
	end
	task.spawn(save, player)
	return true
end

adminHook.Parent = game:GetService("ServerStorage")

-- ===== МАГАЗИН ЗА РОБУКСЫ =====
local shopHook = Instance.new("BindableFunction")
shopHook.Name = "EggShopHook"

local function addBoost(player, session, name, minutes)
	session.boosts[name] = math.max(os.time(), session.boosts[name] or 0) + minutes * 60
	player:SetAttribute("Boost_" .. name, session.boosts[name])
end

-- оставшееся время в инкубаторе умножается на factor; возвращает число ускоренных яиц
local function speedUp(player, session, factor)
	local count = 0
	for slot = 1, PetConfig.SLOTS do
		local item = session.incubator[tostring(slot)]
		if item and item.ready > os.time() then
			local left = math.floor((item.ready - os.time()) * factor)
			setSlot(player, session, slot, { egg = item.egg, ready = os.time() + left })
			count += 1
		end
	end
	return count
end

local grants = {}

function grants.starter(player, session)
	for _, name in ipairs({ "double", "magnet", "auto" }) do
		addBoost(player, session, name, Donate.STARTER_MINUTES)
	end
	session.starterBought = true
	player:SetAttribute("StarterBought", true)
	return "🔥 Стартовый набор активирован!"
end

function grants.double(player, session)
	addBoost(player, session, "double", Donate.BOOST_MINUTES)
	return "🍀 Двойная удача +" .. Donate.BOOST_MINUTES .. " мин!"
end

function grants.magnet(player, session)
	addBoost(player, session, "magnet", Donate.BOOST_MINUTES)
	return "🧲 Магнит редких +" .. Donate.BOOST_MINUTES .. " мин!"
end

function grants.hatch(player, session)
	if speedUp(player, session, 0) > 0 then return "⚡ Готово! Забирай питомцев" end
	-- пока шла оплата, всё вылупилось само: покупка не сгорает
	session.instantHatch += 1
	return "⚡ Следующее яйцо вылупится мгновенно!"
end

shopHook.OnInvoke = function(player, key, purchaseId)
	local session = active(player)
	if not session then return false end
	if key == "vip" then -- VIP куплен, пока яйца уже лежали в инкубаторе
		speedUp(player, session, 0.5)
		return true
	end
	if not grants[key] or not purchaseId then return false end
	local studio = RunService:IsStudio()
	if not session.canSave and not studio then return false end
	if not table.find(session.receipts, purchaseId) then -- одна оплата = одна выдача
		table.insert(session.receipts, purchaseId)
		if #session.receipts > 100 then table.remove(session.receipts, 1) end
		notify(player, grants[key](player, session))
	end
	return save(player) or studio
end

shopHook.Parent = game:GetService("ServerStorage")