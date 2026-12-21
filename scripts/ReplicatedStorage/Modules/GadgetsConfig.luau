-- Конфигурация гаджетов

local Config = {}

Config.GlobalUseCooldown = 0.3
Config.PurchaseCooldown = 0.5
Config.ShopDistance = 12
Config.MaxActiveGadgetsPerPlayer = 5

Config.Gadgets = {

	-- Банановая кожура

	Banana = {

		DisplayName = "Банановая кожура",

		Description = "Заставляет Соседа поскользнуться",

		Price = 75,

		Slot = 1,

		Cooldown = 4,

		MaxInventory = 20,

		DefaultAmount = 0,

		ModelName = "BananaPeel",

		Color = Color3.fromRGB(255,225,45),

		Settings = {

			StunDuration = 3.5,

			Lifetime = 30,

			DropBehindDistance = 2.5,

			ArmDelay = 0.2,

			TriggerRadius = 3,

			TouchDebounce = 0.5,

		},

	},

	-- Будильник

	Alarm = {

		DisplayName = "Будильник",

		Description = "Отвлекает Соседа",

		Price = 120,

		Slot = 2,

		Cooldown = 8,

		MaxInventory = 15,

		DefaultAmount = 0,

		ModelName = "AlarmClock",

		Color = Color3.fromRGB(255,80,80),

		Settings = {

			ActivationDelay = 1.5,

			RingDuration = 5,

			InvestigationDuration = 4,

			ThrowSpeed = 42,

			ThrowUpwardSpeed = 18,

			MaxThrowDistance = 55,

			Lifetime = 15,

		},

	},

	-- Энергетик

	EnergyDrink = {

		DisplayName = "Энергетик",

		Description = "Увеличивает скорость на 5 секунд",

		Price = 150,

		Slot = 3,

		Cooldown = 10,

		MaxInventory = 10,

		DefaultAmount = 0,

		ModelName = "EnergyDrink",

		Color = Color3.fromRGB(65,255,150),

		Settings = {

			SpeedBonus = 10,

			Duration = 5,

		},

	},

}

local slots = {}

for id, gadget in pairs(Config.Gadgets) do

	assert(not slots[gadget.Slot], "Повторяющийся слот")

	assert(gadget.Price > 0, "Некорректная цена")

	slots[gadget.Slot] = id

end

-- Получение гаджета

function Config.GetGadget(id)

	return Config.Gadgets[id]

end

-- Получение гаджета по слоту

function Config.GetGadgetBySlot(slot)

	local id = slots[slot]

	if not id then
		return nil, nil
	end

	return id, Config.Gadgets[id]

end

-- Создание начального инвентаря

function Config.GetDefaultInventory()

	local inventory = {}

	for id, gadget in pairs(Config.Gadgets) do

		inventory[id] = gadget.DefaultAmount

	end

	return inventory

end

-- Проверка вместимости

function Config.CanAdd(id, currentAmount, addAmount)

	local gadget = Config.Gadgets[id]

	if not gadget then
		return false
	end

	if currentAmount < 0 or currentAmount % 1 ~= 0 then
		return false
	end

	if addAmount <= 0 or addAmount % 1 ~= 0 then
		return false
	end

	return currentAmount + addAmount <= gadget.MaxInventory

end

return Config