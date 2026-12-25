--!strict
-- ServerScriptService/Economy/AuctionService (ModuleScript)
-- Аукцион с escrow, защитой от гонок (per-lot mutex + версионные коммиты
-- лотов в DataStore), анти-снайпом и кросс-серверной лентой через
-- MessagingService (троттлинг + локальный кэш как фолбэк).

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ServerScriptService = game:GetService("ServerScriptService")
local economyFolder = ReplicatedStorage:WaitForChild("Economy", 10)
if economyFolder == nil then
	error("[Economy] Не найдена папка ReplicatedStorage/Economy (Folder). Создай её вручную в Explorer.", 2)
end
local configModule = economyFolder:WaitForChild("EconomyConfig", 10)
if configModule == nil then
	error("[Economy] Не найден ReplicatedStorage/Economy/EconomyConfig (ModuleScript). Положи EconomyConfig ВНУТРИ папки Economy.", 2)
end
local Config = require(configModule :: ModuleScript)
local serverEconomyFolder = ServerScriptService:WaitForChild("Economy", 10)
if serverEconomyFolder == nil then
	error("[Economy] Не найдена папка ServerScriptService/Economy (Folder).", 2)
end
local inventoryModule = serverEconomyFolder:WaitForChild("InventoryService", 10)
if inventoryModule == nil then
	error("[Economy] Не найден ServerScriptService/Economy/InventoryService (ModuleScript).", 2)
end
local Inventory = require(inventoryModule :: ModuleScript)

export type Lot = {
	lotId: string,
	sellerUserId: number,
	sellerName: string,
	uid: string,
	skinId: string,
	rarity: string,
	eggValue: number,
	startPrice: number,
	buyoutPrice: number,
	currentBid: number,
	leaderUserId: number,
	leaderName: string,
	deposit: number,
	createdAt: number,
	endsAt: number,
	extensions: number,
	version: number,
	status: string, -- "open" | "sold" | "cancelled" | "expired"
	salePrice: number,
}

type OpResult = { ok: boolean, reason: string?, lotId: string?, required: number? }

-- ===================== Per-lot mutex =====================
type Mutex = { locked: boolean, queue: { thread } }

local function newMutex(): Mutex
	return { locked = false, queue = table.create(0) }
end

local function lockMutex(m: Mutex)
	if not m.locked then
		m.locked = true
		return
	end
	local co = coroutine.running()
	table.insert(m.queue, co)
	coroutine.yield()
end

local function unlockMutex(m: Mutex)
	if #m.queue > 0 then
		local co = table.remove(m.queue, 1) :: thread
		task.spawn(co)
	else
		m.locked = false
	end
end

-- ===================== Storage =====================
local LOT_STORE = "AuctionLots_v1"
local AUDIT_STORE = "AuctionAudit_v1"
local TOPIC = "AuctionFeed_v1"
local PUBLISH_INTERVAL = 0.5 -- защита от rate-limit MessagingService

local lotStore = DataStoreService:GetDataStore(LOT_STORE)
local auditStore = DataStoreService:GetDataStore(AUDIT_STORE)

local cache: { [string]: Lot } = {}
local lotLocks: { [string]: Mutex } = {}
local shuttingDown = false

local snapshotRemote: RemoteEvent? = nil
local inventoryRemote: RemoteEvent? = nil

-- ===================== Валидация чисел =====================
local function validAmount(n: any): number?
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then
		return nil
	end
	return math.floor(n)
end

-- ===================== Аудит =====================
local auditBuffer: { [string]: any } = {}
local AUDIT_MAX_FLUSH = 100

function Audit(event: string, fields: { [string]: any }?)
	local rec: { [string]: any } = {
		t = os.time(),
		event = event,
		server = game.JobId,
	}
	if fields ~= nil then
		for k, v in pairs(fields) do
			rec[k] = v
		end
	end
	table.insert(auditBuffer, rec)
	if #auditBuffer >= AUDIT_MAX_FLUSH then
		task.spawn(FlushAudit)
	end
end

FlushAudit = function()
	if #auditBuffer == 0 then
		return
	end
	local batch = auditBuffer
	auditBuffer = {}
	local day = os.date("!%Y%m%d") :: string
	local hour = os.date("!%H") :: string
	local key = "log_" .. day .. "_" .. hour
	pcall(function()
		auditStore:UpdateAsync(key, function(old: any?)
			old = (type(old) == "table") and old or {}
			for _, rec in ipairs(batch) do
				table.insert(old, rec)
			end
			while #old > 500 do
				table.remove(old, 1)
			end
			return old
		end)
	end)
end

-- ===================== MessagingService (троттлинг + фолбэк на кэш) =====================
local publishPending: { [string]: Lot? } = {}
local publishRemovePending: { [string]: boolean } = {}
local publisherRunning = false

local function publishNow(kind: string, lotId: string, lot: Lot?)
	local ok = pcall(function()
		MessagingService:PublishAsync(TOPIC, { kind = kind, lotId = lotId, lot = lot })
	end)
	if not ok then
		-- Rate-limit / недоступность: локальный кэш остаётся источником для
		-- клиентов этого сервера, лента подтянется из DataStore.
	end
end

local function ensurePublisher()
	if publisherRunning then
		return
	end
	publisherRunning = true
	task.spawn(function()
		while not shuttingDown do
			local didWork = false
			for lotId, lot in pairs(publishPending) do
				publishPending[lotId] = nil
				publishNow("upsert", lotId, lot)
				didWork = true
				task.wait(PUBLISH_INTERVAL)
			end
			for lotId in pairs(publishRemovePending) do
				publishRemovePending[lotId] = nil
				publishNow("remove", lotId, nil)
				didWork = true
				task.wait(PUBLISH_INTERVAL)
			end
			if not didWork then
				task.wait(0.25)
			end
		end
		publisherRunning = false
	end)
end

local function publishUpsert(lot: Lot)
	publishPending[lot.lotId] = lot
	ensurePublisher()
end

local function publishRemove(lotId: string)
	publishRemovePending[lotId] = true
	publishPending[lotId] = nil
	ensurePublisher()
end

-- ===================== Сериализация лота =====================
local function serializeLot(lot: Lot): { [string]: any }
	return {
		lotId = lot.lotId,
		sellerUserId = lot.sellerUserId,
		sellerName = lot.sellerName,
		uid = lot.uid,
		skinId = lot.skinId,
		rarity = lot.rarity,
		eggValue = lot.eggValue,
		startPrice = lot.startPrice,
		buyoutPrice = lot.buyoutPrice,
		currentBid = lot.currentBid,
		leaderUserId = lot.leaderUserId,
		leaderName = lot.leaderName,
		deposit = lot.deposit,
		createdAt = lot.createdAt,
		endsAt = lot.endsAt,
		extensions = lot.extensions,
		version = lot.version,
		status = lot.status,
		salePrice = lot.salePrice,
	}
end

local function deserializeLot(raw: any?): Lot?
	if type(raw) ~= "table" then
		return nil
	end
	if type(raw.lotId) ~= "string" or type(raw.uid) ~= "string" then
		return nil
	end
	return {
		lotId = raw.lotId,
		sellerUserId = math.floor(tonumber(raw.sellerUserId) or 0),
		sellerName = (type(raw.sellerName) == "string") and raw.sellerName or "?",
		uid = raw.uid,
		skinId = (type(raw.skinId) == "string") and raw.skinId or "default",
		rarity = (type(raw.rarity) == "string") and raw.rarity or "Common",
		eggValue = math.floor(tonumber(raw.eggValue) or 0),
		startPrice = math.floor(tonumber(raw.startPrice) or 0),
		buyoutPrice = math.floor(tonumber(raw.buyoutPrice) or 0),
		currentBid = math.floor(tonumber(raw.currentBid) or 0),
		leaderUserId = math.floor(tonumber(raw.leaderUserId) or 0),
		leaderName = (type(raw.leaderName) == "string") and raw.leaderName or "",
		deposit = math.floor(tonumber(raw.deposit) or 0),
		createdAt = math.floor(tonumber(raw.createdAt) or 0),
		endsAt = math.floor(tonumber(raw.endsAt) or 0),
		extensions = math.floor(tonumber(raw.extensions) or 0),
		version = math.floor(tonumber(raw.version) or 1),
		status = (type(raw.status) == "string") and raw.status or "open",
		salePrice = math.floor(tonumber(raw.salePrice) or 0),
	}
end

-- ===================== DataStore лотов =====================
local INDEX_KEY = "index_open"

local function loadLotFromStore(lotId: string): Lot?
	local raw: any?
	local ok = pcall(function()
		raw = lotStore:GetAsync("lot_" .. lotId)
	end)
	if not ok then
		return nil
	end
	return deserializeLot(raw)
end

local function getLot(lotId: string): Lot?
	local c = cache[lotId]
	if c ~= nil then
		return c
	end
	local loaded = loadLotFromStore(lotId)
	if loaded ~= nil and loaded.status == "open" then
		cache[lotId] = loaded
	end
	return loaded
end

-- Версионный коммит: обновляет лот только если его версия в DataStore
-- совпадает с prevVersion (защита от одновременных ставок с разных серверов).
local function commitLotVersioned(lot: Lot, prevVersion: number): boolean
	local payload = serializeLot(lot)
	payload.version = prevVersion + 1
	local ok = false
	for _ = 1, 3 do
		local committed = false
		local success = pcall(function()
			lotStore:UpdateAsync("lot_" .. lot.lotId, function(old: any?)
				if type(old) == "table" and type(old.version) == "number" then
					if old.version ~= prevVersion then
						return nil -- конфликт версий -> откат у вызывающего
					end
				end
				committed = true
				return payload
			end)
		end)
		if success and committed then
			lot.version = prevVersion + 1
			ok = true
			break
		end
		if success and not committed then
			break --ጨтая версия: другой сервер успел раньше
		end
		task.wait(0.3)
	end
	return ok
end

local function saveLotNew(lot: Lot): boolean
	local payload = serializeLot(lot)
	local ok = false
	for _ = 1, 3 do
		local success = pcall(function()
			lotStore:UpdateAsync("lot_" .. lot.lotId, function(_old: any?)
				return payload
			end)
		end)
		if success then
			ok = true
			break
		end
		task.wait(0.3)
	end
	return ok
end

local function indexAdd(lotId: string)
	pcall(function()
		lotStore:UpdateAsync(INDEX_KEY, function(old: any?)
			old = (type(old) == "table") and old or {}
			old[lotId] = true
			return old
		end)
	end)
end

local function indexRemove(lotId: string)
	pcall(function()
		lotStore:UpdateAsync(INDEX_KEY, function(old: any?)
			old = (type(old) == "table") and old or {}
			old[lotId] = nil
			return old
		end)
	end)
end

local function refreshFromIndex()
	local idx: any?
	local ok = pcall(function()
		idx = lotStore:GetAsync(INDEX_KEY)
	end)
	if not ok or type(idx) ~= "table" then
		return
	end
	for lotId in pairs(idx) do
		if type(lotId) == "string" and cache[lotId] == nil then
			local lot = loadLotFromStore(lotId)
			if lot ~= nil and lot.status == "open" then
				cache[lotId] = lot
			end
		end
	end
end

-- ===================== Уведомления клиентам =====================
function GetOpenLotsArray(): { any }
	local out: { any } = {}
	for _, lot in pairs(cache) do
		if lot.status == "open" then
			table.insert(out, serializeLot(lot))
		end
	end
	table.sort(out, function(a: any, b: any)
		return (a.createdAt :: number) > (b.createdAt :: number)
	end)
	return out
end

local function broadcastSnapshot(extraError: string?)
	if snapshotRemote ~= nil then
		local payload: { [string]: any } = { lots = GetOpenLotsArray() }
		if extraError ~= nil then
			payload.error = extraError
		end
		snapshotRemote:FireAllClients(payload)
	end
end

local function pushInventoryTo(player: Player, extraError: string?, action: string?)
	if inventoryRemote ~= nil then
		local snap = Inventory.GetSnapshot(player)
		local payload: { [string]: any } = {
			coins = snap.coins,
			eggs = snap.eggs,
			lots = snap.lots,
		}
		if extraError ~= nil then
			payload.error = extraError
		end
		if action ~= nil then
			payload.action = action
		end
		inventoryRemote:FireClient(player, payload)
	end
end

local function pushInventoryToUser(userId: number)
	local pl = Players:GetPlayerByUserId(userId)
	if pl ~= nil then
		pushInventoryTo(pl)
	end
end

-- ===================== Лот-ассоциированные записи продавца =====================
local function sellerLotsAdd(userId: number, lotId: string)
	local pe = Inventory.GetCached(userId)
	if pe ~= nil then
		Inventory.LockUser(userId)
		pe.lots[lotId] = true
		pe._dirty = true
		Inventory.UnlockUser(userId)
		local pl = Players:GetPlayerByUserId(userId)
		if pl ~= nil then
			Inventory.SaveNow(pl)
		end
		return
	end
	pcall(function()
		local invStore = DataStoreService:GetDataStore("EconomyInventory_v1")
		invStore:UpdateAsync("inv_" .. userId, function(old: any?)
			old = (type(old) == "table") and old or {}
			local lots = (type(old.lots) == "table") and old.lots or {}
			lots[lotId] = true
			old.lots = lots
			old.version = Config.DATA_VERSION
			return old
		end)
	end)
end

local function sellerLotsRemove(userId: number, lotId: string)
	local pe = Inventory.GetCached(userId)
	if pe ~= nil then
		Inventory.LockUser(userId)
		pe.lots[lotId] = nil
		pe._dirty = true
		Inventory.UnlockUser(userId)
		local pl = Players:GetPlayerByUserId(userId)
		if pl ~= nil then
			Inventory.SaveNow(pl)
		end
		return
	end
	pcall(function()
		local invStore = DataStoreService:GetDataStore("EconomyInventory_v1")
		invStore:UpdateAsync("inv_" .. userId, function(old: any?)
			old = (type(old) == "table") and old or {}
			local lots = (type(old.lots) == "table") and old.lots or {}
			lots[lotId] = nil
			old.lots = lots
			old.version = Config.DATA_VERSION
			return old
		end)
	end)
end

-- ===================== Денежные перемещения =====================
-- Снять монеты с онлайн-игрока (онлайн-актор операции). Под локом продавца/покупателя.
local function deductCoins(player: Player, amount: number): boolean
	local pe = Inventory.GetOrLoad(player)
	if pe._readOnly then
		return false
	end
	Inventory.LockUser(pe._userId)
	local ok = false
	if pe.coins >= amount then
		pe.coins = Config.clampCoins(pe.coins - amount)
		pe._dirty = true
		ok = true
	end
	Inventory.UnlockUser(pe._userId)
	if ok then
		Inventory.SaveNow(player)
	end
	return ok
end

local function refundCoins(userId: number, amount: number)
	if amount <= 0 then
		return
	end
	Inventory.AdjustCoinsByUserId(userId, amount, "auction_refund")
	pushInventoryToUser(userId)
end

local function paySeller(sellerUserId: number, gross: number): number
	local net = gross - Config.commission(gross)
	if net < 0 then
		net = 0
	end
	if net > 0 then
		Inventory.AdjustCoinsByUserId(sellerUserId, net, "auction_sale")
	end
	pushInventoryToUser(sellerUserId)
	return net
end

-- ===================== Lot lock helpers =====================
local function lockLot(lotId: string): Mutex
	local m = lotLocks[lotId]
	if m == nil then
		m = newMutex()
		lotLocks[lotId] = m
	end
	lockMutex(m)
	return m
end

local function unlockLot(lotId: string, m: Mutex)
	unlockMutex(m)
	lotLocks[lotId] = nil
end

local function beforeEnd(lot: Lot, now: number): boolean
	return now < lot.endsAt
end

local function closeLotCleanup(lot: Lot, removeFromCache: boolean)
	sellerLotsRemove(lot.sellerUserId, lot.lotId)
	indexRemove(lot.lotId)
	if removeFromCache then
		cache[lot.lotId] = nil
	else
		cache[lot.lotId] = lot
	end
	publishRemove(lot.lotId)
	broadcastSnapshot()
end

-- ===================== Завершение по истечении =====================
local function settleExpiredUnlocked(lotId: string): ()
	local lot = getLot(lotId)
	if lot == nil or lot.status ~= "open" then
		return
	end
	local now = os.time()
	if beforeEnd(lot, now) then
		return
	end
	local prevVersion = lot.version
	local salePrice = lot.currentBid
	local leader = lot.leaderUserId
	local seller = lot.sellerUserId
	local deposit = lot.deposit

	lot.status = "expired"
	lot.salePrice = salePrice
	if not commitLotVersioned(lot, prevVersion) then
		-- Другой сервер завершил лот раньше: подтянуть свежее состояние.
		cache[lotId] = nil
		getLot(lotId)
		return
	end

	if leader ~= 0 then
		local transferred = Inventory.TransferEgg(seller, leader, lot.uid, lotId)
		if transferred then
			paySeller(seller, salePrice)
			Audit("Settled", { lotId = lotId, salePrice = salePrice, buyer = leader, seller = seller })
		else
			-- Яйцо потеряно (не должно происходить): вернуть ставки и залог.
			refundCoins(leader, salePrice)
			if deposit > 0 then
				Inventory.AdjustCoinsByUserId(seller, deposit, "auction_deposit_refund")
			end
			Inventory.UnlockFromEscrowByUserId(seller, lot.uid)
			Audit("Settled", { lotId = lotId, salePrice = 0, buyer = leader, seller = seller, transfer = "failed" })
		end
	else
		if deposit > 0 then
			Inventory.AdjustCoinsByUserId(seller, deposit, "auction_deposit_refund")
		end
		Inventory.UnlockFromEscrowByUserId(seller, lot.uid)
		Audit("Settled", { lotId = lotId, salePrice = 0, buyer = 0, seller = seller })
	end

	closeLotCleanup(lot, true)
	pushInventoryToUser(seller)
	if leader ~= 0 then
		pushInventoryToUser(leader)
	end
end

function SettleExpiredLots()
	if shuttingDown then
		return
	end
	refreshFromIndex()
	local ids: { string } = {}
	for lotId, lot in pairs(cache) do
		if lot.status == "open" and not beforeEnd(lot, os.time()) then
			table.insert(ids, lotId)
		end
	end
	for _, lotId in ipairs(ids) do
		local m = lockLot(lotId)
		settleExpiredUnlocked(lotId)
		unlockLot(lotId, m)
	end
end

-- ===================== Создание лота =====================
function CreateLot(player: Player, uid: string, startPriceRaw: any, buyoutRaw: any, durationRaw: any, requestId: string?): OpResult
	local fail: OpResult = { ok = false, reason = "bad_input" }
	if shuttingDown then
		return { ok = false, reason = "server_closing" }
	end
	local startPrice = validAmount(startPriceRaw)
	local buyoutPrice = validAmount(buyoutRaw)
	local duration = validAmount(durationRaw)
	if startPrice == nil or buyoutPrice == nil then
		return fail
	end
	startPrice = Config.clampCoins(startPrice)
	buyoutPrice = Config.clampCoins(buyoutPrice)
	if startPrice < Config.MIN_START_PRICE then
		return { ok = false, reason = "bad_price" }
	end
	if buyoutPrice > 0 and buyoutPrice <= startPrice then
		return { ok = false, reason = "bad_buyout" }
	end
	if duration == nil then
		duration = Config.DEFAULT_LOT_DURATION
	end
	duration = math.clamp(duration, Config.MIN_LOT_DURATION, Config.MAX_LOT_DURATION)
	if type(uid) ~= "string" or #uid == 0 then
		return fail
	end

	local pe = Inventory.GetOrLoad(player)
	local userId = pe._userId
	Inventory.LockUser(userId)
	if pe._readOnly then
		Inventory.UnlockUser(userId)
		return { ok = false, reason = "readonly" }
	end
	if not Inventory.consumeRequest(userId, requestId) then
		Inventory.UnlockUser(userId)
		return { ok = false, reason = "duplicate" }
	end
	if not Inventory.checkCooldown(pe, "createlot", Config.LOT_CREATE_COOLDOWN) then
		Inventory.UnlockUser(userId)
		return { ok = false, reason = "cooldown" }
	end
	local egg = pe.eggs[uid]
	if egg == nil then
		Inventory.UnlockUser(userId)
		return { ok = false, reason = "no_egg" }
	end
	if egg.lockedBy ~= nil then
		Inventory.UnlockUser(userId)
		return { ok = false, reason = "locked" }
	end
	local active = 0
	for _ in pairs(pe.lots) do
		active += 1
	end
	if active >= Config.MAX_ACTIVE_LOTS then
		Inventory.UnlockUser(userId)
		return { ok = false, reason = "max_lots" }
	end
	local deposit = Config.deposit(startPrice)
	if pe.coins < deposit then
		Inventory.UnlockUser(userId)
		return { ok = false, reason = "not_enough_coins" }
	end

	local lotId = HttpService:GenerateGUID(false)
	pe.coins = Config.clampCoins(pe.coins - deposit)
	egg.lockedBy = lotId
	pe.lots[lotId] = true
	pe._dirty = true
	local eggSnapshot = egg
	-- Счётчик кликера обновляем ещё под локом пользователя: яйцо уже locked,
	-- поэтому watcher в EconomyMain не увидит расхождения и не создаст дубль.
	Inventory.SyncClickerCounts(player)
	Inventory.UnlockUser(userId)
	Inventory.SaveNow(player)

	local now = os.time()
	local lot: Lot = {
		lotId = lotId,
		sellerUserId = userId,
		sellerName = player.Name,
		uid = eggSnapshot.uid,
		skinId = eggSnapshot.skinId,
		rarity = eggSnapshot.rarity,
		eggValue = eggSnapshot.value,
		startPrice = startPrice,
		buyoutPrice = buyoutPrice,
		currentBid = 0,
		leaderUserId = 0,
		leaderName = "",
		deposit = deposit,
		createdAt = now,
		endsAt = now + duration,
		extensions = 0,
		version = 1,
		status = "open",
		salePrice = 0,
	}

	if not saveLotNew(lot) then
		Inventory.UnlockFromEscrowByUserId(userId, uid)
		if deposit > 0 then
			Inventory.AdjustCoinsByUserId(userId, deposit, "auction_deposit_refund")
		end
		sellerLotsRemove(userId, lotId)
		pushInventoryTo(player)
		return { ok = false, reason = "store_error" }
	end

	cache[lotId] = lot
	indexAdd(lotId)
	Audit("LotCreated", { lotId = lotId, seller = userId, uid = uid, startPrice = startPrice, buyoutPrice = buyoutPrice })
	publishUpsert(lot)
	broadcastSnapshot()
	pushInventoryTo(player, nil, "CreateLot")
	return { ok = true, lotId = lotId }
end

-- ===================== Выкуп (внутренняя, лот уже залочен) =====================
local function doBuyoutLocked(player: Player, lot: Lot, requestId: string?): OpResult
	local lotId = lot.lotId
	local buyerId = player.UserId
	local sellerId = lot.sellerUserId
	local price = Config.clampCoins(lot.buyoutPrice)
	local prevLeader = lot.leaderUserId
	local prevBid = lot.currentBid
	local prevVersion = lot.version

	local pe = Inventory.GetOrLoad(player)
	if pe._readOnly then
		return { ok = false, reason = "readonly" }
	end
	if not Inventory.consumeRequest(buyerId, requestId) then
		return { ok = false, reason = "duplicate" }
	end
	if not Inventory.checkCooldown(pe, "bid", Config.ACTION_COOLDOWN) then
		return { ok = false, reason = "cooldown" }
	end
	if not deductCoins(player, price) then
		return { ok = false, reason = "not_enough_coins" }
	end

	lot.status = "sold"
	lot.salePrice = price
	lot.currentBid = price
	lot.leaderUserId = buyerId
	lot.leaderName = player.Name
	if not commitLotVersioned(lot, prevVersion) then
		refundCoins(buyerId, price)
		cache[lotId] = nil
		getLot(lotId)
		return { ok = false, reason = "conflict" }
	end

	local transferred = Inventory.TransferEgg(sellerId, buyerId, lot.uid, lotId)
	if not transferred then
		-- Откат продажи: лот снова открыт, покупателю возвращены монеты.
		lot.status = "open"
		lot.salePrice = 0
		lot.currentBid = prevBid
		lot.leaderUserId = prevLeader
		lot.leaderName = prevLeaderName
		commitLotVersioned(lot, lot.version)
		refundCoins(buyerId, price)
		publishUpsert(lot)
		broadcastSnapshot()
		return { ok = false, reason = "transfer_failed" }
	end

	if prevLeader ~= 0 and prevBid > 0 then
		refundCoins(prevLeader, prevBid)
	end
	local net = paySeller(sellerId, price)
	Audit("Buyout", { lotId = lotId, salePrice = price, net = net, buyer = buyerId, seller = sellerId, commission = price - net })

	closeLotCleanup(lot, true)
	pushInventoryTo(player, nil, "Buyout")
	pushInventoryToUser(sellerId)
	return { ok = true, lotId = lotId }
end

-- ===================== Ставка =====================
function PlaceBid(player: Player, lotIdRaw: any, amountRaw: any, requestId: string?): OpResult
	if shuttingDown then
		return { ok = false, reason = "server_closing" }
	end
	if type(lotIdRaw) ~= "string" or #lotIdRaw == 0 then
		return { ok = false, reason = "bad_input" }
	end
	local amount = validAmount(amountRaw)
	if amount == nil or amount <= 0 then
		return { ok = false, reason = "bad_amount" }
	end
	amount = Config.clampCoins(amount)
	local lotId = lotIdRaw

	local m = lockLot(lotId)
	local lot = getLot(lotId)
	if lot == nil then
		unlockLot(lotId, m)
		return { ok = false, reason = "not_found" }
	end
	if lot.status ~= "open" then
		unlockLot(lotId, m)
		return { ok = false, reason = "closed" }
	end
	if not beforeEnd(lot, os.time()) then
		settleExpiredUnlocked(lotId)
		unlockLot(lotId, m)
		return { ok = false, reason = "ended" }
	end
	if lot.sellerUserId == player.UserId then
		unlockLot(lotId, m)
		return { ok = false, reason = "self_bid" }
	end

	local def = Config.getRarity(lot.rarity)
	local step = (def ~= nil) and def.bidStep or 1
	local required = (lot.leaderUserId == 0) and lot.startPrice or (lot.currentBid + step)
	if amount < required then
		unlockLot(lotId, m)
		return { ok = false, reason = "too_low", required = required }
	end

	local result: OpResult
	if lot.buyoutPrice > 0 and amount >= lot.buyoutPrice then
		result = doBuyoutLocked(player, lot, requestId)
	else
		local pe = Inventory.GetOrLoad(player)
		if pe._readOnly then
			result = { ok = false, reason = "readonly" }
		elseif not Inventory.consumeRequest(player.UserId, requestId) then
			result = { ok = false, reason = "duplicate" }
		elseif not Inventory.checkCooldown(pe, "bid", Config.ACTION_COOLDOWN) then
			result = { ok = false, reason = "cooldown" }
		elseif not deductCoins(player, amount) then
			result = { ok = false, reason = "not_enough_coins" }
		else
			local prevLeader = lot.leaderUserId
			local prevBid = lot.currentBid
			local prevVersion = lot.version
			local prevEndsAt = lot.endsAt
			local prevExt = lot.extensions
			local prevName = lot.leaderName

			lot.currentBid = amount
			lot.leaderUserId = player.UserId
			lot.leaderName = player.Name
			local now = os.time()
			if lot.extensions < Config.ANTISNIPE_MAX_EXTENSIONS and (lot.endsAt - now) <= Config.ANTISNIPE_WINDOW then
				lot.endsAt += Config.ANTISNIPE_EXTEND
				lot.extensions += 1
			end

			if not commitLotVersioned(lot, prevVersion) then
				lot.currentBid = prevBid
				lot.leaderUserId = prevLeader
				lot.leaderName = prevName
				lot.endsAt = prevEndsAt
				lot.extensions = prevExt
				refundCoins(player.UserId, amount)
				cache[lotId] = nil
				getLot(lotId)
				result = { ok = false, reason = "conflict" }
			else
				if prevLeader ~= 0 and prevLeader ~= player.UserId and prevBid > 0 then
					refundCoins(prevLeader, prevBid)
				end
				Audit("BidPlaced", { lotId = lotId, amount = amount, buyer = player.UserId, prevLeader = prevLeader })
				publishUpsert(lot)
				broadcastSnapshot()
				pushInventoryTo(player, nil, "PlaceBid")
				result = { ok = true, lotId = lotId }
			end
		end
	end

	unlockLot(lotId, m)
	return result
end

-- ===================== Выкуп =====================
function Buyout(player: Player, lotIdRaw: any, requestId: string?): OpResult
	if shuttingDown then
		return { ok = false, reason = "server_closing" }
	end
	if type(lotIdRaw) ~= "string" or #lotIdRaw == 0 then
		return { ok = false, reason = "bad_input" }
	end
	local lotId = lotIdRaw
	local m = lockLot(lotId)
	local lot = getLot(lotId)
	if lot == nil then
		unlockLot(lotId, m)
		return { ok = false, reason = "not_found" }
	end
	if lot.status ~= "open" then
		unlockLot(lotId, m)
		return { ok = false, reason = "closed" }
	end
	if not beforeEnd(lot, os.time()) then
		settleExpiredUnlocked(lotId)
		unlockLot(lotId, m)
		return { ok = false, reason = "ended" }
	end
	if lot.sellerUserId == player.UserId then
		unlockLot(lotId, m)
		return { ok = false, reason = "self_buy" }
	end
	if lot.buyoutPrice <= 0 then
		unlockLot(lotId, m)
		return { ok = false, reason = "no_buyout" }
	end
	local result = doBuyoutLocked(player, lot, requestId)
	unlockLot(lotId, m)
	return result
end

-- ===================== Отмена лота =====================
function CancelLot(player: Player, lotIdRaw: any, requestId: string?): OpResult
	if shuttingDown then
		return { ok = false, reason = "server_closing" }
	end
	if type(lotIdRaw) ~= "string" or #lotIdRaw == 0 then
		return { ok = false, reason = "bad_input" }
	end
	local lotId = lotIdRaw
	local m = lockLot(lotId)
	local lot = getLot(lotId)
	if lot == nil then
		unlockLot(lotId, m)
		return { ok = false, reason = "not_found" }
	end
	if lot.status ~= "open" then
		unlockLot(lotId, m)
		return { ok = false, reason = "closed" }
	end
	if lot.sellerUserId ~= player.UserId then
		unlockLot(lotId, m)
		return { ok = false, reason = "not_owner" }
	end
	if not beforeEnd(lot, os.time()) then
		settleExpiredUnlocked(lotId)
		unlockLot(lotId, m)
		return { ok = false, reason = "ended" }
	end
	if lot.leaderUserId ~= 0 then
		unlockLot(lotId, m)
		return { ok = false, reason = "has_bids" }
	end

	local pe = Inventory.GetOrLoad(player)
	if not Inventory.consumeRequest(player.UserId, requestId) then
		unlockLot(lotId, m)
		return { ok = false, reason = "duplicate" }
	end

	local prevVersion = lot.version
	local deposit = lot.deposit
	lot.status = "cancelled"
	if not commitLotVersioned(lot, prevVersion) then
		cache[lotId] = nil
		getLot(lotId)
		unlockLot(lotId, m)
		return { ok = false, reason = "conflict" }
	end

	Inventory.UnlockFromEscrowByUserId(player.UserId, lot.uid)
	local refund = Config.depositRefundOnCancel(deposit)
	if refund > 0 then
		Inventory.AdjustCoinsByUserId(player.UserId, refund, "auction_deposit_refund")
	end
	Audit("Cancelled", { lotId = lotId, seller = player.UserId, depositBurned = deposit - refund })

	closeLotCleanup(lot, true)
	pushInventoryTo(player, nil, "CancelLot")
	unlockLot(lotId, m)
	return { ok = true, lotId = lotId }
end

-- ===================== Инициализация =====================
function Init(remotesFolder: Folder)
	local snap = remotesFolder:FindFirstChild("AuctionSnapshot") :: RemoteEvent?
	local inv = remotesFolder:FindFirstChild("InventorySync") :: RemoteEvent?
	snapshotRemote = snap
	inventoryRemote = inv

	-- Подписка MessagingService: обновления ленты с других серверов.
	pcall(function()
		MessagingService:SubscribeAsync(TOPIC, function(msg: any)
			if shuttingDown then
				return
			end
			local data = (type(msg) == "table") and msg.Data or nil
			if type(data) ~= "table" then
				return
			end
			local lotId = data.lotId
			if type(lotId) ~= "string" then
				return
			end
			if data.kind == "remove" then
				cache[lotId] = nil
				broadcastSnapshot()
			elseif data.kind == "upsert" then
				local incoming = deserializeLot(data.lot)
				if incoming ~= nil then
					local existing = cache[lotId]
					if existing == nil or incoming.version >= existing.version then
						if incoming.status == "open" then
							cache[lotId] = incoming
						else
							cache[lotId] = nil
						end
					end
					broadcastSnapshot()
				end
			end
		end)
	end)

	-- Локальный кэш из DataStore (фолбэк, если MessagingService недоступен).
	refreshFromIndex()
	broadcastSnapshot()

	-- Периодический сброс аудита.
	task.spawn(function()
		while not shuttingDown do
			task.wait(10)
			FlushAudit()
		end
	end)
end

function Shutdown()
	shuttingDown = true
	FlushAudit()
end

return {
	Init = Init,
	CreateLot = CreateLot,
	PlaceBid = PlaceBid,
	Buyout = Buyout,
	CancelLot = CancelLot,
	SettleExpiredLots = SettleExpiredLots,
	GetOpenLotsArray = GetOpenLotsArray,
	Audit = Audit,
	FlushAudit = FlushAudit,
	Shutdown = Shutdown,
	serializeLot = serializeLot,
}
