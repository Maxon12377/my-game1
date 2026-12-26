-- ModuleScript с именем PetConfig -> ReplicatedStorage
local PetConfig = {}

-- загрузи pets_1.png ... pets_6.png и впиши сюда ID картинок по порядку
PetConfig.SHEETS = { 89007602745997, 135578141739290, 129017798913251, 132519801529015, 119894902671309, 129673595426311 }

-- ===== ИНКУБАТОР =====
PetConfig.SLOTS = 3
PetConfig.INCUBATOR_LEVEL = 7 -- с какого уровня открывается инкубатор
-- секунды по редкости: обычное, необычное, редкое, мифическое
PetConfig.HATCH_TIME = { 5 * 60, 25 * 60, 150 * 60, 10 * 60 * 60 }

function PetConfig.hatchTime(eggId)
	return PetConfig.HATCH_TIME[(eggId - 1) // 8 + 1]
end

function PetConfig.formatTime(seconds)
	local hours, minutes, rest = seconds // 3600, seconds % 3600 // 60, seconds % 60
	if hours > 0 then
		return hours .. " ч" .. (minutes > 0 and (" " .. minutes .. " мин") or "")
	elseif minutes > 0 then
		return minutes .. " мин" .. (rest > 0 and (" " .. rest .. " сек") or "")
	end
	return rest .. " сек"
end

-- шансы внутри одного яйца в процентах, по количеству питомцев
local CHANCES = { [2] = { 70, 30 }, [3] = { 60, 30, 10 }, [5] = { 45, 27, 17, 8, 3 } }

-- питомцы по яйцам (строка = яйцо), порядок совпадает с картинками
local NAMES = {
	{ "Камешек", "Червячок" },
	{ "Мышонок", "Улитка" },
	{ "Жучок", "Комарик" },
	{ "Головастик", "Жабёнок" },
	{ "Голубь", "Килька" },
	{ "Крыска", "Слизняк" },
	{ "Чурбачок", "Бобрёнок" },
	{ "Болтик", "Жестянка" },
	{ "Утёнок", "Хомяк" },
	{ "Ёж-гонщик", "Скат" },
	{ "Лягушка-боец", "Хамелеон" },
	{ "Осьминожка", "Попугай" },
	{ "Шотландский кот", "Корги" },
	{ "Супер-пёс", "Кот-злодей" },
	{ "Крольчонок", "Енот-ковбой" },
	{ "Фарфоровый котик", "Панда" },
	{ "Медный лис", "Медная сова", "Медный дракончик" },
	{ "Хром-пёс", "Хром-рыбка", "Мехакот" },
	{ "Нефритовая черепаха", "Нефритовый заяц", "Нефритовый дракон" },
	{ "Янтарная пчёлка", "Янтарный лисёнок", "Янтарный олень" },
	{ "Пингвинёнок", "Ледяной мишка", "Снежный дракон" },
	{ "Уголёк", "Лавовый пёс", "Магма-дракон" },
	{ "Мшистик", "Лесная сова", "Древний энт-олень" },
	{ "Жемчужный аксолотль", "Морской конёк", "Жемчужный единорог" },
	{ "Неон-мышь", "Глитч-слайм", "Киберкот", "Мехапанда", "Неодракон" },
	{ "Аметистовый зайка", "Кристальная сова", "Фиолетовый лис", "Маг-кот", "Аметистовый дракон" },
	{ "Кислотный жабий царь", "Мутант-аксолотль", "Яд-паучок", "Токси-волк", "Гидра-малыш" },
	{ "Паж-пингвин", "Королевский пудель", "Лев-король", "Грифон", "Королевский дракон" },
	{ "Теневой кот", "Лунная сова", "Нетопырь тьмы", "Волк затмения", "Дракон затмения" },
	{ "Солнечный цыплёнок", "Огненный лис", "Львёнок-солнце", "Феникс", "Солнечный дракон" },
	{ "Звёздный зайчик", "Комета-рыбка", "Космокот", "Туманный единорог", "Галактический дракон" },
	{ "Голо-слайм", "Голо-котик", "Голо-лис", "Призма-единорог", "Радужный дракон" },
}

PetConfig.PETS = {}
PetConfig.BY_EGG = {}
for eggId, names in ipairs(NAMES) do
	PetConfig.BY_EGG[eggId] = {}
	for i, name in ipairs(names) do
		local id = #PetConfig.PETS + 1
		local pet = { id = id, name = name, eggId = eggId, chance = CHANCES[#names][i] }
		PetConfig.PETS[id] = pet
		table.insert(PetConfig.BY_EGG[eggId], pet)
	end
end

function PetConfig.roll(eggId)
	local roll = math.random(100)
	for _, pet in ipairs(PetConfig.BY_EGG[eggId]) do
		roll -= pet.chance
		if roll <= 0 then
			return pet.id
		end
	end
end

function PetConfig.apply(image, id)
	local sheet = PetConfig.SHEETS[(id - 1) // 16 + 1]
	local cell = (id - 1) % 16
	image.Image = sheet > 0 and ("rbxassetid://" .. string.format("%.0f", sheet)) or ""
	image.ImageRectSize = Vector2.new(256, 256)
	image.ImageRectOffset = Vector2.new((cell % 4) * 256, (cell // 4) * 256)
end

return PetConfig