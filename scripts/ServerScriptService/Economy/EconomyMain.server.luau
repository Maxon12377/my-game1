--!strict
-- ServerScriptService/Economy/EconomyMain (Script)
-- Точка входа: создаёт ремоуты, подписывает игроков, диспетчер действий
-- AuctionAction, цикл SettleExpiredLots, Studio-тест-команды.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

-- ===================== Remotes (создать, если отсутствуют) =====================
local function getOrCreate(parent: Instance, name: string, className: string): Instance
	local found = parent:FindFirstChild(name)
	if found ~= nil then
		return found
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = parent
	return inst
end

local economyFolder = getOrCreate(ReplicatedStorage, "Economy", "Folder")
local remotesFolder = getOrCreate(economyFolder, "Remotes", "Folder") :: Folder
local actionRemote = getOrCreate(remotesFolder, "AuctionAction", "RemoteEvent") :: RemoteEvent
local snapshotRemote = getOrCreate(remotesFolder, "AuctionSnapshot", "RemoteEvent") :: RemoteEvent
local inventoryRemote = getOrCreate(remotesFolder, "InventorySync", "RemoteEvent") :: RemoteEvent

-- ВАЖНО: папка Economy создана выше, но внутрь неё всё равно должен лежать
-- EconomyConfig. Если его нет/он не там — понятная ошибка вместо infinite yield.
local configModule = economyFolder:WaitForChild("EconomyConfig", 10)
if configModule == nil then
	error("[Economy] Не найден ReplicatedStorage/Economy/EconomyConfig (ModuleScript). Создай Folder Economy в ReplicatedStorage и положи туда EconomyConfig.", 2)
end
local Config = require(configModule :: ModuleScript)

local serverEconomyFolder = ServerScriptService:WaitForChild("Economy", 10)
if serverEconomyFolder == nil then
	error("[Economy] Не найдена папка ServerScriptService/Economy (Folder). Туда кладутся InventoryService, AuctionService и EconomyMain.", 2)
end
local inventoryModule = serverEconomyFolder:WaitForChild("InventoryService", 10)
if inventoryModule == nil then
	error("[Economy] Не найден ServerScriptService/Economy/InventoryService (ModuleScript).", 2)
end
local auctionModule = serverEconomyFolder:WaitForChild("AuctionService", 10)
if auctionModule == nil then
	error("[Economy] Не найден ServerScriptService/Economy/AuctionService (ModuleScript).", 2)
end
local Inventory = require(inventoryModule :: ModuleScript)
local Auction = require(auctionModule :: ModuleScript)

-- ===================== Синхронизация с клиентом =====================
local function pushInventory(player: Player, errorCode: string?, action: string?)
	local snap = Inventory.GetSnapshot(player)
	local payload: { [string]: any } = {
		coins = snap.coins,
		eggs = snap.eggs,
		lots = snap.lots,
	}
	if errorCode ~= nil then
		payload.error = errorCode
	end
	if action ~= nil then
		payload.action = action
	end
	inventoryRemote:FireClient(player, payload)
end

local function pushSnapshot(player: Player)
	snapshotRemote:FireClient(player, { lots = Auction.GetOpenLotsArray() })
end


-- Страховочная синхронизация с инвентарём кликера: как только появляется
-- папка Eggs игрока, один раз приводим экономику к счётчикам кликера
-- (миграция уже выпавших яиц), а дальше следим за изменениями счётчиков.
-- Работает и с новым EggServer (там изменения уже учтены — будет no-op),
-- и со старым (выпавшие яйца добавятся в аукцион с задержкой 0.5 сек).
local clickerSyncScheduled: { [Player]: boolean } = {}

local function watchClickerEggs(player: Player)
	task.spawn(function()
		local folder: Folder? = nil
		for _ = 1, 80 do
			if player.Parent == nil then
				return
			end
			local found = player:FindFirstChild("Eggs")
			if found ~= nil then
				folder = found :: Folder
				break
			end
			task.wait(0.25)
		end
		if folder == nil then
			return
		end

		local function trySyncFromClicker(retriesLeft: number)
			if player.Parent == nil then
				return
			end
			local okSync, synced = pcall(Inventory.SyncFromClickerCounts, player)
			if okSync and synced then
				pushInventory(player)
			elseif retriesLeft > 0 then
				-- Сессия ещё захватывается (read-only) или папка только появилась:
				-- повторяем чуть позже, чтобы миграция яиц не потерялась.
				task.delay(2, function()
					trySyncFromClicker(retriesLeft - 1)
				end)
			end
		end

		trySyncFromClicker(15)
		for _, child in ipairs(folder:GetChildren()) do
			if child:IsA("IntValue") then
				child.Changed:Connect(function()
					if clickerSyncScheduled[player] then
						return
					end
					clickerSyncScheduled[player] = true
					task.delay(0.5, function()
						clickerSyncScheduled[player] = nil
						trySyncFromClicker(3)
					end)
				end)
			end
		end
	end)
end

-- ===================== Инициализация сервисов =====================
Auction.Init(remotesFolder)

local function onPlayerAdded(player: Player)
	Inventory.GetOrLoad(player)
	pushInventory(player)
	pushSnapshot(player)
	watchClickerEggs(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, pl in ipairs(Players:GetPlayers()) do
	task.defer(onPlayerAdded, pl)
end

Players.PlayerRemoving:Connect(function(player: Player)
	Inventory.SaveNow(player)
end)

-- ===================== Диспетчер AuctionAction =====================
local function validRequestId(v: any): string?
	if type(v) == "string" and #v > 0 and #v <= 128 then
		return v
	end
	return nil
end

actionRemote.OnServerEvent:Connect(function(player: Player, actionRaw: any, payloadRaw: any, requestIdRaw: any)
	if type(actionRaw) ~= "string" then
		return
	end
	local action: string = actionRaw
	local payload: { [string]: any } = (type(payloadRaw) == "table") and payloadRaw or {}
	local requestId = validRequestId(requestIdRaw)

	if action == "RequestSnapshot" then
		pushInventory(player)
		pushSnapshot(player)
		return
	end

	if action == "QuickSell" then
		local uid = payload.uid
		if type(uid) ~= "string" then
			pushInventory(player, "bad_input", action)
			return
		end
		local res = Inventory.QuickSell(player, uid, requestId)
		if res.ok and res.coins ~= nil then
			Auction.Audit("QuickSell", { player = player.UserId, uid = uid, coins = res.coins })
			pushInventory(player, nil, action)
		else
			pushInventory(player, res.reason or "error", action)
		end
		return
	end

	if action == "CreateLot" then
		local res = Auction.CreateLot(player, payload.uid :: any, payload.startPrice, payload.buyoutPrice, payload.duration, requestId)
		if not res.ok then
			pushInventory(player, res.reason or "error", action)
		end
		return
	end

	if action == "PlaceBid" then
		local res = Auction.PlaceBid(player, payload.lotId, payload.amount, requestId)
		if not res.ok then
			local err = res.reason or "error"
			if err == "too_low" and res.required ~= nil then
				err = "too_low:" .. tostring(res.required)
			end
			pushInventory(player, err, action)
		end
		return
	end

	if action == "Buyout" then
		local res = Auction.Buyout(player, payload.lotId, requestId)
		if not res.ok then
			pushInventory(player, res.reason or "error", action)
		end
		return
	end

	if action == "CancelLot" then
		local res = Auction.CancelLot(player, payload.lotId, requestId)
		if not res.ok then
			pushInventory(player, res.reason or "error", action)
		end
		return
	end

	pushInventory(player, "bad_action", action)
end)

-- ===================== Цикл завершения лотов =====================
task.spawn(function()
	while true do
		task.wait(5)
		local ok, err = pcall(Auction.SettleExpiredLots)
		if not ok then
			warn("[Economy] SettleExpiredLots error:", err)
		end
	end
end)

-- ===================== Shutdown =====================
game:BindToClose(function()
	Inventory.Shutdown()
	Auction.Shutdown()
end)

-- ===================== Studio-тест команды =====================
-- Работают ТОЛЬКО в Studio (RunService:IsStudio()).
if RunService:IsStudio() then
	local function handleChat(player: Player, msg: string)
		local parts = string.split(msg, " ")
		if parts[1] ~= "!eco" then
			return
		end
		local cmd = parts[2]
		if cmd == "egg" then
			local rarity: string = parts[3] or "Common"
			if Config.getRarity(rarity) == nil then
				warn("[Economy] Неизвестная редкость:", rarity)
				return
			end
			local egg = Inventory.GrantEgg(player, rarity, "test_skin")
			if egg ~= nil then
				print(("[Economy Studio] %s получил яйцо %s #%d стоимостью %d (uid %s)"):format(player.Name, egg.rarity, egg.serial, egg.value, egg.uid))
				pushInventory(player)
			end
		elseif cmd == "coins" then
			local amount = tonumber(parts[3] or "")
			if amount == nil then
				warn("[Economy] !eco coins <сумма>")
				return
			end
			if Inventory.AdjustCoins(player, math.floor(amount), "studio_test") then
				print(("[Economy Studio] %s: %+d монет"):format(player.Name, math.floor(amount)))
				pushInventory(player)
			else
				warn("[Economy] Не удалось изменить монеты (отрицательный баланс?)")
			end
		elseif cmd == "info" then
			local snap = Inventory.GetSnapshot(player)
			local count = 0
			for _ in pairs(snap.eggs) do
				count += 1
			end
			print(("[Economy Studio] %s: монет=%d, яиц=%d, лотов=%d"):format(player.Name, snap.coins, count, #Auction.GetOpenLotsArray()))
		end
	end

	local function hookPlayer(player: Player)
		player.Chatted:Connect(function(msg: string)
			handleChat(player, msg)
		end)
	end
	Players.PlayerAdded:Connect(hookPlayer)
	for _, pl in ipairs(Players:GetPlayers()) do
		hookPlayer(pl)
	end
	print("[Economy] Studio-команды активны: !eco egg <Rarity> | !eco coins <n> | !eco info")
end

print("[Economy] InventoryService + AuctionService запущены")
