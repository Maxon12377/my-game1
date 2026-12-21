--==================================================
-- PURCHASE SERVICE V1
-- Серверная очередь подтверждённых покупок
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local Gadgets = require(
	RS:WaitForChild("Modules"):WaitForChild("GadgetsConfig")
)

local Service = {}

local MAX_MONEY = 1_000_000_000_000

-- Не изменять награды старых ID после начала продаж.
-- Для новых наград создаются новые ProductId.

local PRODUCTS = {

	[3749077298] = {

		Name = "SMALL CASH",

		Money = 500,

	},

	[3749077431] = {

		Name = "MEDIUM CASH",

		Money = 3500,

	},

	[3749077553] = {

		Name = "BIG CASH",

		Money = 12000,

	},

	[3749077708] = {

		Name = "TROLL PACK",

		Gadgets = {

			Banana = 5,

			Alarm = 2,

			EnergyDrink = 1,

		},

	},

}

local remotes = RS:WaitForChild("Remotes")

local notification = remotes:FindFirstChild(
	"ProductGranted"
)

if not notification then

	notification = Instance.new("RemoteEvent")

	notification.Name = "ProductGranted"

	notification.Parent = remotes

end

assert(notification:IsA("RemoteEvent"))

local profiles
local store
local shuttingDown

local GRANTED =
	Enum.ProductPurchaseDecision.PurchaseGranted

local RETRY =
	Enum.ProductPurchaseDecision.NotProcessedYet

local function integer(value)

	return typeof(value) == "number"
		and value >= 0
		and value <= 9_000_000_000_000
		and value % 1 == 0

end

--==================================================
-- ПРОВЕРКА И МИГРАЦИЯ ДАННЫХ
--==================================================

function Service.Validate(data)

	if data.PurchaseData == nil then

		data.PurchaseData = {

			Receipts = {},

			Inbox = {},

			Reserve = {

				Money = 0,

				Banana = 0,

				Alarm = 0,

				EnergyDrink = 0,

			},

		}

	end

	local purchases = data.PurchaseData

	if type(purchases) ~= "table"
		or type(purchases.Receipts) ~= "table"
		or type(purchases.Inbox) ~= "table"
		or type(purchases.Reserve) ~= "table" then

		return false

	end

	for _, key in ipairs({

		"Money",

		"Banana",

		"Alarm",

		"EnergyDrink",

	}) do

		if purchases.Reserve[key] == nil then

			purchases.Reserve[key] = 0

		end

		if not integer(purchases.Reserve[key]) then

			return false

		end

	end

	for id, productId in pairs(purchases.Inbox) do

		if type(id) ~= "string"
			or not PRODUCTS[productId]
			or purchases.Receipts[id] ~= nil then

			return false

		end

	end

	for id, productId in pairs(purchases.Receipts) do

		if type(id) ~= "string"
			or not integer(productId) then

			return false

		end

	end

	return true

end

--==================================================
-- ПЕРЕНОС РЕЗЕРВА В ИНВЕНТАРЬ
--==================================================

local function refill(player, profile)

	if profile.Refilling then
		return
	end

	if profile.Lost then
		return
	end

	local reserve = profile.PurchaseReserve

	local folder = profile.Folder

	if not reserve or not folder.Parent then
		return
	end

	profile.Refilling = true

	local cashSpace = math.max(

		0,

		MAX_MONEY - folder.Money.Value

	)

	local cashAmount = math.min(
		cashSpace,
		reserve.Money
	)

	if cashAmount > 0 then

		reserve.Money -= cashAmount

		folder.Money.Value += cashAmount

	end

	for _, id in ipairs({

		"Banana",

		"Alarm",

		"EnergyDrink",

	}) do

		local config = Gadgets.GetGadget(id)

		local value =
			folder.GadgetsInventory:FindFirstChild(id)

		if config and value then

			local space = math.max(

				0,

				config.MaxInventory - value.Value

			)

			local amount = math.min(

				space,

				reserve[id]

			)

			if amount > 0 then

				reserve[id] -= amount

				value.Value += amount

			end

		end

		player:SetAttribute(

			"Reserve_" .. id,

			reserve[id]

		)

	end

	player:SetAttribute(

		"Reserve_Money",

		reserve.Money

	)

	profile.Refilling = false

end

--==================================================
-- ВЫДАЧА ИЗ СОХРАНЁННОЙ ОЧЕРЕДИ
--==================================================

local function deliver(player, profile, id, productId, notify)

	if profile.AppliedPurchases[id] then
		return
	end

	local product = PRODUCTS[productId]

	assert(product, "Неизвестный ProductId")

	local reserve = profile.PurchaseReserve

	-- Здесь нет ожиданий и вызовов DataStore.
	-- Сначала фиксируем награду в серверном резерве.

	if product.Money then

		reserve.Money += product.Money

	end

	if product.Gadgets then

		for gadgetId, amount in pairs(product.Gadgets) do

			reserve[gadgetId] += amount

		end

	end

	profile.AppliedPurchases[id] = productId

	refill(player, profile)

	if notify and player.Parent == Players then

		notification:FireClient(

			player,

			productId,

			product.Name,

			product.Money or 0

		)

	end

	print(

		"[Purchases] Выдано:",

		player.Name,

		product.Name,

		id

	)

end

--==================================================
-- ИНИЦИАЛИЗАЦИЯ ПРОФИЛЯ
--==================================================

function Service.Attach(player, profile, data)

	assert(
		Service.Validate(data),
		"Ошибка PurchaseData"
	)

	profile.PurchaseReserve = table.clone(
		data.PurchaseData.Reserve
	)

	profile.AppliedPurchases = {}

	profile.Refilling = false

	local folder = profile.Folder

	local function scheduleRefill()

		task.defer(function()

			if profile.Closing or profile.Lost then
				return
			end

			if not folder.Parent then
				return
			end

			refill(player, profile)

		end)

	end

	folder.Money.Changed:Connect(scheduleRefill)

	for _, id in ipairs({

		"Banana",

		"Alarm",

		"EnergyDrink",

	}) do

		local value =
			folder.GadgetsInventory:FindFirstChild(id)

		assert(value, "Не найден гаджет " .. id)

		value.Changed:Connect(scheduleRefill)

	end

	-- Восстановление покупок после отключения сервера.

	for id, productId in pairs(data.PurchaseData.Inbox) do

		deliver(

			player,

			profile,

			id,

			productId,

			false

		)

	end

	refill(player, profile)

end

--==================================================
-- СОХРАНЕНИЕ ПОКУПОК ВМЕСТЕ С ПРОФИЛЕМ
--==================================================

function Service.Snapshot(profile)

	return {

		Reserve = table.clone(
			profile.PurchaseReserve
		),

		Applied = table.clone(
			profile.AppliedPurchases
		),

	}

end

function Service.Merge(oldData, snapshot)

	assert(

		Service.Validate(oldData),

		"Повреждены данные покупок"

	)

	local purchases = oldData.PurchaseData

	purchases.Reserve = table.clone(snapshot.Reserve)

	-- Переносим обработанный чек из очереди
	-- в историю в той же транзакции,
	-- что и баланс/инвентарь игрока.

	for id, productId in pairs(snapshot.Applied) do

		if purchases.Inbox[id] == productId then

			purchases.Inbox[id] = nil

			purchases.Receipts[id] = productId

		elseif purchases.Receipts[id] ~= productId then

			error("Нарушение состояния покупки " .. id)

		end

	end

end

function Service.Saved(profile, snapshot)

	for id, productId in pairs(snapshot.Applied) do

		if profile.AppliedPurchases[id] == productId then

			profile.AppliedPurchases[id] = nil

		end

	end

end

--==================================================
-- ОБРАБОТКА ЧЕКА
--==================================================

local function process(receipt)

	if type(receipt) ~= "table" then
		return RETRY
	end

	local productId = receipt.ProductId

	local product = PRODUCTS[productId]

	if not product then

		warn(

			"[Purchases] Неизвестный ProductId:",

			productId

		)

		return RETRY

	end

	if type(receipt.PurchaseId) ~= "string"
		or #receipt.PurchaseId < 1
		or #receipt.PurchaseId > 200 then

		return RETRY

	end

	if type(receipt.PlayerId) ~= "number" then
		return RETRY
	end

	if shuttingDown() then
		return RETRY
	end

	local player = Players:GetPlayerByUserId(
		receipt.PlayerId
	)

	if not player then
		return RETRY
	end

	local profile = profiles[player]

	if not profile
		or profile.Lost
		or profile.Closing
		or not player:GetAttribute("DataLoaded") then

		return RETRY

	end

	-- Не запускаем два UpdateAsync одновременно
	-- для одного и того же профиля.

	local started = os.clock()

	while profile.Saving do

		if os.clock() - started > 12 then
			return RETRY
		end

		if profile.Closing
			or profile.Lost
			or shuttingDown() then

			return RETRY

		end

		task.wait(0.1)

	end

	if profiles[player] ~= profile
		or profile.Closing
		or profile.Lost
		or shuttingDown() then

		return RETRY

	end

	profile.Saving = true

	local success, decision = xpcall(function()

		local receiptId = receipt.PurchaseId

		local key = "Player_" .. player.UserId

		-- Награда сначала записывается в постоянную
		-- очередь профиля. Баланс здесь не меняется.

		local result = store:UpdateAsync(

			key,

			function(oldData)

				if type(oldData) ~= "table"
					or type(oldData.Session) ~= "table"
					or oldData.Session.Token ~= profile.Token
					or oldData.Session.ExpiresAt <= os.time() then

					return nil

				end

				if not Service.Validate(oldData) then

					return nil

				end

				local purchases = oldData.PurchaseData

				local done = purchases.Receipts[receiptId]

				local queued = purchases.Inbox[receiptId]

				if done and done ~= productId then

					return nil

				end

				if queued and queued ~= productId then

					return nil

				end

				if not done and not queued then

					purchases.Inbox[receiptId] = productId

				end

				return oldData

			end

		)

		if not result then
			return RETRY
		end

		local purchases = result.PurchaseData

		-- Чек уже выдан и сохранён.

		if purchases.Receipts[receiptId] == productId then

			return GRANTED

		end

		if purchases.Inbox[receiptId] ~= productId then

			return RETRY

		end

		if profile.Lost or profiles[player] ~= profile then

			return RETRY

		end

		deliver(

			player,

			profile,

			receiptId,

			productId,

			true

		)

		-- Планируем ускоренное сохранение.
		-- Даже при аварии награда остаётся в Inbox.

		profile.NextSave = math.min(

			profile.NextSave,

			os.clock() + 3

		)

		return GRANTED

	end, debug.traceback)

	profile.Saving = false

	if not success then

		warn(

			"[Purchases] Не удалось обработать чек:",

			decision

		)

		return RETRY

	end

	return decision

end

--==================================================
-- ЗАПУСК
--==================================================

function Service.Start(profileTable, dataStore, isClosing)

	profiles = profileTable

	store = dataStore

	shuttingDown = isClosing

	MarketplaceService.ProcessReceipt = process

	-- Тестовый серверный вызов.
	-- В опубликованной игре не создаётся.
	-- Клиенту недоступен.

	if RunService:IsStudio() then

		local test = Instance.new("BindableFunction")

		test.Name = "TestPremiumReceipt"

		test.OnInvoke = function(player, productId, testId)

			if typeof(player) ~= "Instance"
				or not player:IsA("Player")
				or typeof(testId) ~= "string" then

				return RETRY

			end

			return process({

				PlayerId = player.UserId,

				ProductId = productId,

				PurchaseId = "STUDIO_" .. testId,

			})

		end

		test.Parent = SSS

	end

	print("[PurchaseService] ProcessReceipt подключён")

end

return Service
