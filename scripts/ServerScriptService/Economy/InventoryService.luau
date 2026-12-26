--!strict
-- ServerScriptService/Economy/InventoryService (ModuleScript)
-- Единый источник правды инвентаря и монет на сервере.
-- Защита от дюпа/гонок: per-user mutex, idempotent requestId (TTL),
-- session-locking в DataStore, UpdateAsync с проверкой версии/сессии.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local economyFolder = ReplicatedStorage:WaitForChild("Economy", 10)
if economyFolder == nil then
	error("[Economy] Не найдена папка ReplicatedStorage/Economy (Folder). Создай её вручную в Explorer.", 2)
end
local configModule = economyFolder:WaitForChild("EconomyConfig", 10)
if configModule == nil then
	error("[Economy] Не найден ReplicatedStorage/Economy/EconomyConfig (ModuleScript). Положи EconomyConfig ВНУТРИ папки Economy.", 2)
end
local Config = require(configModule :: ModuleScript)

export type Egg = Config.Egg
export type PlayerEconomy = Config.PlayerEconomy

-- ===================== Mutex (per-user / per-lot) =====================
type Mutex = {
	locked: boolean,
	queue: { thread },
}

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
local INV_STORE = "EconomyInventory_v1"
local SESSION_TTL = 10 -- короткое окно: быстрые рестарты в Studio не ждут 30 сек

local invStore = DataStoreService:GetDataStore(INV_STORE)

local cache: { [number]: PlayerEconomy } = {}
local userMutex: { [number]: Mutex } = {}
local requestLog: { [number]: { [string]: number } } = {}
local saveTimers: { [number]: boolean } = {}
local shuttingDown = false
local loading: { [number]: boolean } = {} -- один поток грузит игрока, остальные ждут кэш

-- ===================== Синхронизация с инвентарём кликера =====================
-- У кликера яйца лежат счётчиками в player.Eggs[<skinId>]. Здесь они считаются
-- по уникальным яйцам экономики (locked-яйца не в счёт: они в эскроу аукциона).
local function countsUnlockedBySkin(pe: PlayerEconomy): { [string]: number }
	local counts: { [string]: number } = {}
	for _, e in pairs(pe.eggs) do
		if e.lockedBy == nil then
			counts[e.skinId] = (counts[e.skinId] or 0) + 1
		end
	end
	return counts
end

local function syncClickerCounts(userId: number)
	local pe = cache[userId]
	if pe == nil or pe._readOnly then
		return
	end
	local player = Players:GetPlayerByUserId(userId)
	if player == nil then
		return
	end
	local folder = player:FindFirstChild("Eggs")
	if folder == nil then
		return
	end
	local counts = countsUnlockedBySkin(pe)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("IntValue") then
			local newValue = counts[child.Name] or 0
			if child.Value ~= newValue then
				child.Value = newValue
			end
		end
	end
end

local function createEggLocked(pe: PlayerEconomy, rarityName: string, skinId: string): Egg
	local def = Config.getRarity(rarityName)
	local rarName: Config.RarityName = if def ~= nil then (rarityName :: Config.RarityName) else "Common"
	def = Config.getRarity(rarName) :: Config.RarityDef
	pe.serialCounter += 1
	local egg: Egg = {
		uid = HttpService:GenerateGUID(false),
		skinId = (#skinId > 0) and skinId or "default",
		rarity = rarName,
		serial = pe.serialCounter,
		value = math.random(def.min, def.max),
		lockedBy = nil,
	}
	pe.eggs[egg.uid] = egg
	return egg
end

local function collectUnlockedBySkin(pe: PlayerEconomy, skinId: string): { Egg }
	local list: { Egg } = {}
	for _, e in pairs(pe.eggs) do
		if e.skinId == skinId and e.lockedBy == nil then
			table.insert(list, e)
		end
	end
	table.sort(list, function(a: Egg, b: Egg)
		return a.serial < b.serial
	end)
	return list
end

local function rarityForSkinId(skinId: string): string
	local numericId = tonumber(skinId)
	if numericId == nil then
		return "Common"
	end
	local row = math.floor((math.floor(numericId) - 1) / 8) + 1
	if row <= 1 then
		return "Common"
	elseif row == 2 then
		return "Uncommon"
	elseif row == 3 then
		return "Rare"
	end
	return "Mythic"
end

-- Под локом пользователя: приводит свободные яйца экономики по каждому скину
-- к желаемому количеству (создаёт недостающие / удаляет лишние свободные).
local function reconcileUnlockedUnderLock(pe: PlayerEconomy, desiredCounts: { [string]: number }, rarityBySkin: { [string]: string }): boolean
	local changed = false
	for skinId, desiredRaw in pairs(desiredCounts) do
		if tonumber(skinId) ~= nil and type(desiredRaw) == "number" then
			local desired = math.floor(desiredRaw)
			if desired < 0 then
				desired = 0
			end
			if desired > 9999 then
				desired = 9999
			end
			local list = collectUnlockedBySkin(pe, skinId)
			if #list < desired then
				local rarName = rarityBySkin[skinId] or rarityForSkinId(skinId)
				for _ = 1, (desired - #list) do
					createEggLocked(pe, rarName, skinId)
				end
				changed = true
			elseif #list > desired then
				for i = desired + 1, #list do
					pe.eggs[list[i].uid] = nil
				end
				changed = true
			end
		end
	end
	return changed
end

-- ===================== Сериализация =====================
local function serialize(pe: PlayerEconomy): { [string]: any }
	local eggs: { [string]: any } = {}
	for _, e in pairs(pe.eggs) do
		eggs[e.uid] = {
			uid = e.uid,
			skinId = e.skinId,
			rarity = e.rarity,
			serial = e.serial,
			value = e.value,
			lockedBy = e.lockedBy,
		}
	end
	local lots: { [string]: boolean } = {}
	for k in pairs(pe.lots) do
		lots[k] = true
	end
	return {
		version = Config.DATA_VERSION,
		coins = pe.coins,
		eggs = eggs,
		lots = lots,
		serialCounter = pe.serialCounter,
		clickerSynced = pe.clickerSynced,
		session = { id = pe._sessionId, started = os.time() },
	}
end

local function buildEconomy(data: any?, userId: number, sessionId: string): PlayerEconomy
	data = (type(data) == "table") and data or {}
	local eggs: { [string]: Egg } = {}
	if type(data.eggs) == "table" then
		for _, raw in pairs(data.eggs) do
			if type(raw) == "table" and type(raw.uid) == "string" then
				local rarName: string = (type(raw.rarity) == "string") and raw.rarity or "Common"
				local okRar = Config.getRarity(rarName)
				eggs[raw.uid] = {
					uid = raw.uid,
					skinId = (type(raw.skinId) == "string") and raw.skinId or "default",
					rarity = (okRar ~= nil) and (rarName :: Config.RarityName) or "Common",
					serial = math.floor(tonumber(raw.serial) or 0),
					value = math.floor(tonumber(raw.value) or 0),
					lockedBy = (type(raw.lockedBy) == "string") and raw.lockedBy or nil,
				}
			end
		end
	end
	local lots: { [string]: boolean } = {}
	if type(data.lots) == "table" then
		for k in pairs(data.lots) do
			lots[k] = true
		end
	end
	return {
		version = Config.DATA_VERSION,
		coins = Config.clampCoins(tonumber(data.coins) or Config.START_COINS),
		eggs = eggs,
		lots = lots,
		serialCounter = math.max(0, math.floor(tonumber(data.serialCounter) or 0)),
		clickerSynced = data.clickerSynced == true,
		session = { id = sessionId, started = os.time() },
		_userId = userId,
		_sessionId = sessionId,
		_dirty = false,
		_cooldowns = {},
		_readOnly = false,
	}
end

-- ===================== Session lock =====================
-- Сессия захватывается штампом прямо в сейв инвентаря: payload.session =
-- { id = sessionId, started = now }. Раньше сессия жила в отдельном сторе,
-- а в сейве оставался чужой sessionId, и persist() нового сервера всегда
-- отменял запись (transform возвращал nil) — яйца/монеты не сохранялись.
local function claimSession(userId: number, sessionId: string, pe: PlayerEconomy): boolean
	if shuttingDown then
		return false
	end
	local key = "inv_" .. userId
	for attempt = 1, 3 do
		local result: any = nil
		local ok = pcall(function()
			result = invStore:UpdateAsync(key, function(old: any?)
				local now = os.time()
				if type(old) == "table" and type(old.session) == "table"
					and type(old.session.id) == "string" and old.session.id ~= sessionId
					and type(old.session.started) == "number" and (now - old.session.started) < SESSION_TTL then
					return old -- занято другим сервером: без изменений, по started посчитаем ожидание
				end
				if type(old) == "table" then
					old.session = { id = sessionId, started = now }
					return old
				end
				-- Новый игрок: стартовый payload
				local payload = serialize(pe)
				payload.session = { id = sessionId, started = now }
				return payload
			end)
		end)
		if ok and type(result) == "table" and type(result.session) == "table" and result.session.id == sessionId then
			return true
		end
		if shuttingDown then
			return false
		end
		if attempt < 3 then
			local remaining = 1
			if type(result) == "table" and type(result.session) == "table" and type(result.session.started) == "number" then
				remaining = SESSION_TTL - (os.time() - result.session.started) + 1
			end
			task.wait(math.clamp(remaining, 1, SESSION_TTL + 2))
		end
	end
	return false
end

-- ===================== Load / Save =====================
local function persist(pe: PlayerEconomy, forceOnShutdown: boolean?): boolean
	if pe._readOnly then
		return false
	end
	if shuttingDown and forceOnShutdown ~= true then
		return false
	end
	local userId = pe._userId
	if pe._sessionId == "" then
		return false
	end
	local payload = serialize(pe)
	local key = "inv_" .. userId
	local written = false
	local success = pcall(function()
		local result = invStore:UpdateAsync(key, function(old: any?)
			old = (type(old) == "table") and old or {}
			if type(old.version) == "number" and old.version > Config.DATA_VERSION then
				error("schema newer than loader")
			end
			-- Другой сервер держит сессию -> не перезаписываем (защита от релога).
			if type(old.session) == "table" and type(old.session.id) == "string" and old.session.id ~= pe._sessionId then
				return nil
			end
			payload.session = { id = pe._sessionId, started = os.time() }
			return payload
		end)
		-- UpdateAsync возвращает nil, если transform отменил запись (сессия
		-- у другого сервера): такой «сейв» не считаем успешным и не сбрасываем флаг.
		written = result ~= nil
	end)
	if success and written then
		pe._dirty = false
		return true
	end
	return false
end

local function scheduleSave(userId: number)
	if saveTimers[userId] then
		return
	end
	saveTimers[userId] = true
	task.delay(3, function()
		saveTimers[userId] = false
		local pe = cache[userId]
		if pe ~= nil and pe._dirty and not pe._readOnly then
			persist(pe)
		end
	end)
end

local function forceSave(userId: number)
	local pe = cache[userId]
	if pe ~= nil and pe._dirty and not pe._readOnly then
		persist(pe, true)
	end
end

-- Автосейв: каждые 20 сек сохраняем всех с несохранёнными изменениями.
-- При краше/убийстве сервера игрок потеряет максимум ~20 сек прогресса,
-- а не всё с момента входа.
task.spawn(function()
	while not shuttingDown do
		task.wait(20)
		if shuttingDown then
			break
		end
		for _, pe in pairs(cache) do
			if pe._dirty and not pe._readOnly then
				persist(pe)
			end
		end
	end
end)

-- Внеплановый выход игрока (дисконнект/кик): сразу пишем его сейв.
-- Дублирует SaveNow из EconomyMain как страховку (второй вызов — no-op).
Players.PlayerRemoving:Connect(function(player: Player)
	forceSave(player.UserId)
end)

-- ===================== Request idempotency =====================
local function pruneRequests(userId: number)
	local now = os.clock()
	local log = requestLog[userId]
	if log == nil then
		return
	end
	for rid, exp in pairs(log) do
		if now >= exp then
			log[rid] = nil
		end
	end
end

-- Возвращает true, если requestId ещё не обрабатывался (и регистрирует его).
function consumeRequest(userId: number, requestId: string?): boolean
	if type(requestId) ~= "string" or #requestId == 0 then
		return true -- идемпотентность не требуется
	end
	pruneRequests(userId)
	local log = requestLog[userId]
	if log == nil then
		log = {}
		requestLog[userId] = log
	end
	if log[requestId] ~= nil then
		return false
	end
	log[requestId] = os.clock() + Config.REQUEST_TTL
	return true
end

-- Кулдаун серверной операции (анти-ферма).
function checkCooldown(pe: PlayerEconomy, key: string, seconds: number): boolean
	local now = os.clock()
	local last = pe._cooldowns[key] or 0
	if (now - last) < seconds then
		return false
	end
	pe._cooldowns[key] = now
	return true
end

-- ===================== Public API =====================
local function loadPlayerEconomy(player: Player): PlayerEconomy
	local userId = player.UserId
	local sessionId = HttpService:GenerateGUID(false)
	local loaded: any?
	local okGet = false
	for attempt = 1, 3 do
		local ok, value = pcall(invStore.GetAsync, invStore, "inv_" .. userId)
		if ok then
			loaded = value
			okGet = true
			break
		end
		if attempt < 3 then
			task.wait(1)
		end
	end
	local pe = buildEconomy(loaded, userId, sessionId)
	-- Кэш публикуем сразу после загрузки данных: снимок клиенту можно отдать,
	-- не дожидаясь захвата сессии (claim может ждать истечения старой сессии
	-- до ~10 сек при быстром Stop -> Play). Пока claim не пройден, игрок в
	-- read-only: читать можно, менять нельзя. При сбое загрузки GetAsync
	-- (okGet=false) read-only остаётся навсегда — «пустому» сейву не верим.
	pe._readOnly = true
	cache[userId] = pe
	userMutex[userId] = newMutex()
	if okGet and claimSession(userId, sessionId, pe) then
		pe._readOnly = false
	end
	syncClickerCounts(userId)
	return pe
end

function GetOrLoad(player: Player): PlayerEconomy
	local userId = player.UserId
	local existing = cache[userId]
	if existing ~= nil then
		return existing
	end

	-- Single-flight: пока один поток грузит игрока (GetAsync + сессия),
	-- остальные потоки ждут готовый кэш, а не повторяют те же запросы.
	-- Иначе EconomyMain, EggServer и снимок клиенту одновременно стучались
	-- в DataStore, и очередь запросов переполнялась (sess_...).
	if loading[userId] then
		for _ = 1, 450 do
			local loadedCache = cache[userId]
			if loadedCache ~= nil then
				return loadedCache
			end
			if not loading[userId] then
				break
			end
			task.wait(0.1)
		end
		local afterWait = cache[userId]
		if afterWait ~= nil then
			return afterWait
		end
		-- Загрузчик умер/застрял: пробуем загрузить сами.
	end

	loading[userId] = true
	local ok, result = pcall(loadPlayerEconomy, player)
	loading[userId] = nil
	if not ok then
		error(tostring(result), 2)
	end
	return result :: PlayerEconomy
end

-- Только кэш (для серверных операций над уже загруженным игроком).
function GetCached(userId: number): PlayerEconomy?
	return cache[userId]
end

function LockUser(userId: number)
	local m = userMutex[userId]
	if m ~= nil then
		lockMutex(m)
	end
end

function UnlockUser(userId: number)
	local m = userMutex[userId]
	if m ~= nil then
		unlockMutex(m)
	end
end

function GetSnapshot(player: Player): { coins: number, eggs: { [string]: Egg }, lots: { [string]: boolean } }
	local pe = GetOrLoad(player)
	local eggsOut: { [string]: Egg } = {}
	for uid, e in pairs(pe.eggs) do
		eggsOut[uid] = e
	end
	return { coins = pe.coins, eggs = eggsOut, lots = pe.lots }
end

-- Изменение монет игрока, находящегося на этом сервере (с мьютексом).
function AdjustCoins(player: Player, delta: number, _reason: string?): boolean
	if shuttingDown then
		return false
	end
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return false
	end
	LockUser(pe._userId)
	local ok = false
	if type(delta) == "number" and delta == delta and delta ~= math.huge and delta ~= -math.huge then
		local want = pe.coins + math.floor(delta)
		if want >= 0 then
			pe.coins = Config.clampCoins(want)
			pe._dirty = true
			ok = true
		end
	end
	UnlockUser(pe._userId)
	if ok then
		scheduleSave(pe._userId)
	end
	return ok
end

-- Изменение монет по userId (работает и для удалённого игрока через DataStore).
function AdjustCoinsByUserId(userId: number, delta: number, _reason: string?): boolean
	if shuttingDown then
		return false
	end
	local pe = cache[userId]
	if pe ~= nil then
		local pl = Players:GetPlayerByUserId(userId)
		if pl ~= nil then
			return AdjustCoins(pl, delta, _reason)
		end
	end
	local ok = pcall(function()
		invStore:UpdateAsync("inv_" .. userId, function(old: any?)
			old = (type(old) == "table") and old or {}
			local cur = Config.clampCoins(tonumber(old.coins) or 0)
			local want = cur + math.floor(delta)
			if want < 0 then
				return nil
			end
			old.coins = Config.clampCoins(want)
			old.version = Config.DATA_VERSION
			return old
		end)
	end)
	return ok
end

function GrantEgg(player: Player, rarity: string, skinId: string?): Egg?
	if shuttingDown then
		return nil
	end
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return nil
	end
	LockUser(pe._userId)
	local def = Config.getRarity(rarity)
	local rarName: Config.RarityName = (def ~= nil) and (rarity :: Config.RarityName) or "Common"
	def = Config.getRarity(rarName) :: Config.RarityDef
	local normalizedSkinId = (type(skinId) == "string" and #skinId > 0) and skinId or "default"
	local egg = createEggLocked(pe, rarName, normalizedSkinId)
	pe._dirty = true
	syncClickerCounts(pe._userId)
	UnlockUser(pe._userId)
	scheduleSave(pe._userId)
	return egg
end

type QuickSellResult = { ok: boolean, coins: number?, reason: string? }

function QuickSell(player: Player, uid: string, requestId: string?): QuickSellResult
	if shuttingDown then
		return { ok = false, reason = "server_closing" }
	end
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return { ok = false, reason = "readonly" }
	end
	LockUser(pe._userId)
	if not consumeRequest(pe._userId, requestId) then
		UnlockUser(pe._userId)
		return { ok = false, reason = "duplicate" }
	end
	if not checkCooldown(pe, "quicksell", Config.ACTION_COOLDOWN) then
		UnlockUser(pe._userId)
		return { ok = false, reason = "cooldown" }
	end
	local egg = pe.eggs[uid]
	local res: QuickSellResult
	if egg == nil then
		res = { ok = false, reason = "no_egg" }
	elseif egg.lockedBy ~= nil then
		res = { ok = false, reason = "locked" }
	else
		local gain = Config.quickSellValue(egg.value)
		pe.eggs[uid] = nil
		pe.coins = Config.clampCoins(pe.coins + gain)
		pe._dirty = true
		res = { ok = true, coins = gain }
	end
	syncClickerCounts(pe._userId)
	UnlockUser(pe._userId)
	if res.ok then
		scheduleSave(pe._userId)
	end
	return res
end

-- Пометить яйцо как находящееся в эскроу аукциона.
function LockForEscrow(player: Player, uid: string, lotId: string): boolean
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return false
	end
	LockUser(pe._userId)
	local egg = pe.eggs[uid]
	local ok = false
	if egg ~= nil and egg.lockedBy == nil then
		egg.lockedBy = lotId
		pe._dirty = true
		ok = true
	end
	syncClickerCounts(pe._userId)
	UnlockUser(pe._userId)
	if ok then
		scheduleSave(pe._userId)
	end
	return ok
end

function UnlockFromEscrow(player: Player, uid: string): boolean
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return false
	end
	LockUser(pe._userId)
	local egg = pe.eggs[uid]
	local ok = false
	if egg ~= nil and type(egg.lockedBy) == "string" then
		egg.lockedBy = nil
		pe._dirty = true
		ok = true
	end
	syncClickerCounts(pe._userId)
	UnlockUser(pe._userId)
	if ok then
		scheduleSave(pe._userId)
	end
	return ok
end

-- Версия по userId (работает и для удалённого игрока через DataStore).
function UnlockFromEscrowByUserId(userId: number, uid: string): boolean
	if shuttingDown then
		return false
	end
	userId = math.floor(userId)
	local pe = cache[userId]
	if pe ~= nil then
		local pl = Players:GetPlayerByUserId(userId)
		if pl ~= nil then
			return UnlockFromEscrow(pl, uid)
		end
	end
	local ok = pcall(function()
		invStore:UpdateAsync("inv_" .. userId, function(old: any?)
			old = (type(old) == "table") and old or {}
			local eggs = (type(old.eggs) == "table") and old.eggs or {}
			local e = eggs[uid]
			if type(e) == "table" and type(e.lockedBy) == "string" then
				e.lockedBy = nil
				return old
			end
			return nil
		end)
	end)
	return ok
end

-- Перевод яйца между игроками на уровне DataStore (безопасно кросс-серверно).
function TransferEgg(fromUserId: number, toUserId: number, uid: string, lotId: string): boolean
	if shuttingDown then
		return false
	end
	fromUserId = math.floor(fromUserId)
	toUserId = math.floor(toUserId)
	if fromUserId == toUserId then
		return false
	end

	local fromPE = cache[fromUserId]
	local toPE = cache[toUserId]
	if fromPE ~= nil then
		LockUser(fromUserId)
	end
	if toPE ~= nil and toPE ~= fromPE then
		LockUser(toUserId)
	end

	local gotEgg: any?
	local removed = pcall(function()
		invStore:UpdateAsync("inv_" .. fromUserId, function(old: any?)
			old = (type(old) == "table") and old or {}
			local eggs = (type(old.eggs) == "table") and old.eggs or {}
			local e = eggs[uid]
			if type(e) == "table" and type(e.uid) == "string" and e.lockedBy == lotId then
				gotEgg = e
				eggs[uid] = nil
				return old
			end
			return nil
		end)
	end)

	local ok = false
	if removed and gotEgg ~= nil then
		local eggData = gotEgg :: Egg
		local added = pcall(function()
			invStore:UpdateAsync("inv_" .. toUserId, function(old: any?)
				old = (type(old) == "table") and old or {}
				local eggs = (type(old.eggs) == "table") and old.eggs or {}
				if eggs[eggData.uid] == nil then
					eggs[eggData.uid] = {
						uid = eggData.uid,
						skinId = eggData.skinId,
						rarity = eggData.rarity,
						serial = eggData.serial,
						value = eggData.value,
						lockedBy = nil,
					}
					old.eggs = eggs
					old.version = Config.DATA_VERSION
					return old
				end
				return nil
			end)
		end)
		if added then
			if fromPE ~= nil and fromPE.eggs[uid] ~= nil then
				fromPE.eggs[uid] = nil
				fromPE._dirty = true
			end
			if toPE ~= nil then
				toPE.eggs[eggData.uid] = eggData
				toPE._dirty = true
			end
			ok = true
		else
			-- Откат: вернуть яйцо продавцу.
			pcall(function()
				invStore:UpdateAsync("inv_" .. fromUserId, function(old: any?)
					old = (type(old) == "table") and old or {}
					local eggs = (type(old.eggs) == "table") and old.eggs or {}
					if eggs[eggData.uid] == nil then
						eggs[eggData.uid] = {
							uid = eggData.uid,
							skinId = eggData.skinId,
							rarity = eggData.rarity,
							serial = eggData.serial,
							value = eggData.value,
							lockedBy = nil,
						}
						old.eggs = eggs
						old.version = Config.DATA_VERSION
					end
					return old
				end)
			end)
			if fromPE ~= nil and fromPE.eggs[uid] == nil then
				fromPE.eggs[uid] = eggData
				fromPE._dirty = true
			end
		end
	end

	if fromPE ~= nil then
		syncClickerCounts(fromUserId)
		UnlockUser(fromUserId)
	end
	if toPE ~= nil and toPE ~= fromPE then
		syncClickerCounts(toUserId)
		UnlockUser(toUserId)
	end
	if ok then
		if fromPE ~= nil then
			scheduleSave(fromUserId)
		end
		if toPE ~= nil then
			scheduleSave(toUserId)
		end
	end
	return ok
end

-- Пересчитать счётчики кликера (player.Eggs) из уникальных яиц экономики.
function SyncClickerCounts(player: Player)
	local pe = GetOrLoad(player)
	syncClickerCounts(pe._userId)
end

function CountUnlockedBySkin(player: Player, skinId: string): number
	local pe = GetOrLoad(player)
	return #collectUnlockedBySkin(pe, skinId)
end

-- Первая (и только первая) синхронизация со старым счётным инвентарём кликера:
-- на каждое недостающее яйцо создаётся уникальное, лишние свободные удаляются.
-- Дальше источник правды — экономика, счётчики кликера только пересчитываются.
function ReconcileClickerCounts(player: Player, desiredCounts: { [string]: number }, rarityBySkin: { [string]: string }): boolean
	if shuttingDown then
		return false
	end
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return false
	end
	LockUser(pe._userId)
	local changed = false
	if not pe.clickerSynced then
		changed = reconcileUnlockedUnderLock(pe, desiredCounts, rarityBySkin)
		pe.clickerSynced = true
		changed = true
	end
	syncClickerCounts(pe._userId)
	UnlockUser(pe._userId)
	if changed then
		scheduleSave(pe._userId)
	end
	return true
end

-- Обратная синхронизация: счётчики кликера (player.Eggs) -> экономика.
-- Нужна, если EggServer старой версии только двигает счётчики: выпавшие яйца
-- всё равно появятся в аукционе, а списанные на апгрейд уберутся из экономики.
-- Вызывать можно часто: если счётчики уже совпадают, ничего не меняется.
function SyncFromClickerCounts(player: Player): boolean
	if shuttingDown then
		return false
	end
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return false
	end
	local folder = player:FindFirstChild("Eggs")
	if folder == nil then
		return false
	end
	LockUser(pe._userId)
	local desiredCounts: { [string]: number } = {}
	local rarityBySkin: { [string]: string } = {}
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("IntValue") and tonumber(child.Name) ~= nil then
			desiredCounts[child.Name] = child.Value
			rarityBySkin[child.Name] = rarityForSkinId(child.Name)
		end
	end
	local changed = reconcileUnlockedUnderLock(pe, desiredCounts, rarityBySkin)
	if not pe.clickerSynced then
		pe.clickerSynced = true
		changed = true
	end
	syncClickerCounts(pe._userId)
	UnlockUser(pe._userId)
	if changed then
		scheduleSave(pe._userId)
	end
	return true
end

-- Атомарная замена: списать N свободных яиц одного скина и выдать одно новое.
-- Используется апгрейдом кликера, чтобы нельзя было потратить проданные/
-- выставленные яйца и получить upgrade бесплатно.
function ReplaceUnlockedEggs(player: Player, consumedSkinId: string, consumedCount: number, newRarity: string, newSkinId: string): Egg?
	if shuttingDown then
		return nil
	end
	if type(consumedCount) ~= "number" or consumedCount ~= consumedCount or consumedCount == math.huge then
		return nil
	end
	consumedCount = math.floor(consumedCount)
	if consumedCount <= 0 then
		return nil
	end
	local pe = GetOrLoad(player)
	if pe._readOnly then
		return nil
	end
	LockUser(pe._userId)
	local list = collectUnlockedBySkin(pe, consumedSkinId)
	if #list < consumedCount then
		UnlockUser(pe._userId)
		return nil
	end
	for i = 1, consumedCount do
		pe.eggs[list[i].uid] = nil
	end
	local egg = createEggLocked(pe, newRarity, newSkinId)
	pe._dirty = true
	syncClickerCounts(pe._userId)
	UnlockUser(pe._userId)
	scheduleSave(pe._userId)
	return egg
end

function SaveNow(player: Player)
	local pe = cache[player.UserId]
	if pe ~= nil then
		forceSave(player.UserId)
	end
end

function Shutdown()
	shuttingDown = true
	for _, pe in pairs(cache) do
		if not pe._readOnly then
			persist(pe, true)
		end
	end
end

return {
	GetOrLoad = GetOrLoad,
	GetCached = GetCached,
	LockUser = LockUser,
	UnlockUser = UnlockUser,
	GetSnapshot = GetSnapshot,
	AdjustCoins = AdjustCoins,
	AdjustCoinsByUserId = AdjustCoinsByUserId,
	GrantEgg = GrantEgg,
	QuickSell = QuickSell,
	LockForEscrow = LockForEscrow,
	UnlockFromEscrow = UnlockFromEscrow,
	UnlockFromEscrowByUserId = UnlockFromEscrowByUserId,
	TransferEgg = TransferEgg,
	SyncClickerCounts = SyncClickerCounts,
	CountUnlockedBySkin = CountUnlockedBySkin,
	ReconcileClickerCounts = ReconcileClickerCounts,
	SyncFromClickerCounts = SyncFromClickerCounts,
	ReplaceUnlockedEggs = ReplaceUnlockedEggs,
	SaveNow = SaveNow,
	Shutdown = Shutdown,
	consumeRequest = consumeRequest,
	checkCooldown = checkCooldown,
}
