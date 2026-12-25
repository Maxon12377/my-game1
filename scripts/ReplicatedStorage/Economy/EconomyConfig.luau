--!strict
-- ReplicatedStorage/Economy/EconomyConfig (ModuleScript)
-- Единый конфиг и общие типы экономики/аукциона для кликера яиц (в стиле "Banana").

export type RarityName = "Common" | "Uncommon" | "Rare" | "Epic" | "Mythic"

export type Egg = {
	uid: string,
	skinId: string,
	rarity: RarityName,
	serial: number,
	value: number,
	lockedBy: string?, -- lotId, когда яйцо в эскроу на аукционе
}

export type PlayerEconomy = {
	version: number,
	coins: number,
	eggs: { [string]: Egg },
	lots: { [string]: boolean },
	serialCounter: number,
	clickerSynced: boolean, -- true после первой миграции из старого инвентаря кликера
	session: { id: string, started: number },
	-- runtime-поля (не сериализуются):
	_userId: number,
	_sessionId: string,
	_dirty: boolean,
	_cooldowns: { [string]: number },
	_readOnly: boolean,
}

export type RarityDef = {
	min: number,
	max: number,
	bidStep: number,
	color: Color3,
}

local Config = {}

-- Версия схемы (для миграций при загрузке).
Config.DATA_VERSION = 1

-- Баланс: целые монеты, без миллиардов/миллионов.
Config.START_COINS = 250
Config.MAX_COINS = 999_999

-- Квик-селл: доля от рыночной стоимости (синк ликвидности).
Config.QUICK_SELL_RATE = 0.6

-- Комиссия аукциона с продавца (8–10%, округление math.floor).
Config.COMMISSION_MIN = 0.08
Config.COMMISSION_MAX = 0.10

-- Залог при выставлении лота (5% от стартовой цены).
Config.DEPOSIT_RATE = 0.05
-- При отмене лота сгорает указанная доля залога (синк).
Config.DEPOSIT_BURN_ON_CANCEL = 0.5

-- Анти-ферма / лимиты.
Config.MAX_ACTIVE_LOTS = 10
Config.LOT_CREATE_COOLDOWN = 2 -- сек между выставлениями одного игрока
Config.ACTION_COOLDOWN = 0.4 -- сек между любыми действиями одного игрока
Config.REQUEST_TTL = 30 -- сек жизни requestId для идемпотентности

-- Аукцион: длительность по умолчанию и анти-снайп.
Config.DEFAULT_LOT_DURATION = 120
Config.MIN_LOT_DURATION = 30
Config.MAX_LOT_DURATION = 3600
Config.ANTISNIPE_WINDOW = 15 -- сек до конца, при которых срабатывает продление
Config.ANTISNIPE_EXTEND = 15 -- сек продления
Config.ANTISNIPE_MAX_EXTENSIONS = 2

-- Минимальная стартовая цена лота.
Config.MIN_START_PRICE = 1

-- Тиры редкости: диапазон рыночной стоимости, шаг ставки, цвет для UI.
Config.RARITIES = {
	Common = { min = 10, max = 25, bidStep = 2, color = Color3.fromRGB(190, 190, 190) },
	Uncommon = { min = 45, max = 90, bidStep = 5, color = Color3.fromRGB(110, 220, 110) },
	Rare = { min = 160, max = 320, bidStep = 15, color = Color3.fromRGB(90, 170, 255) },
	Epic = { min = 600, max = 1200, bidStep = 50, color = Color3.fromRGB(200, 120, 255) },
	Mythic = { min = 2500, max = 6000, bidStep = 150, color = Color3.fromRGB(255, 180, 40) },
} :: { [RarityName]: RarityDef }

Config.RARITY_ORDER = { "Common", "Uncommon", "Rare", "Epic", "Mythic" } :: { RarityName }

-- Безопасное получение описания редкости.
function Config.getRarity(name: string): RarityDef?
	local r = Config.RARITIES[name]
	if r ~= nil then
		return r
	end
	return nil
end

-- Приведение числа к целым монетам с защитой от nil/NaN/inf и потолком.
function Config.clampCoins(n: number): number
	if type(n) ~= "number" or n ~= n or n == math.huge or n == -math.huge then
		return 0
	end
	n = math.floor(n)
	if n < 0 then
		n = 0
	end
	if n > Config.MAX_COINS then
		n = Config.MAX_COINS
	end
	return n
end

-- Комиссия аукциона (8–10%), округление вниз.
function Config.commission(total: number): number
	total = Config.clampCoins(total)
	local lo = math.floor(Config.COMMISSION_MIN * 1000)
	local hi = math.floor(Config.COMMISSION_MAX * 1000)
	local rate = math.random(lo, hi) / 1000
	return math.floor(total * rate)
end

-- Залог при выставлении лота (5% от стартовой цены).
function Config.deposit(startPrice: number): number
	startPrice = Config.clampCoins(startPrice)
	return math.floor(startPrice * Config.DEPOSIT_RATE)
end

-- Выручка при квик-селле (доля от стоимости).
function Config.quickSellValue(value: number): number
	value = Config.clampCoins(value)
	return math.floor(value * Config.QUICK_SELL_RATE)
end

-- Возврат залога при отмене (половина сгорает).
function Config.depositRefundOnCancel(deposit: number): number
	deposit = Config.clampCoins(deposit)
	return math.floor(deposit * (1 - Config.DEPOSIT_BURN_ON_CANCEL))
end

return Config
