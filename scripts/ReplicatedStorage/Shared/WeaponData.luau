-- WeaponData (ModuleScript): ReplicatedStorage/Shared
-- Всё оружие вымышленное. Единицы: урон в HP за одну пулю/дробину, время в секундах,
-- дальность, скорость и радиус в studs. projectileSpeed = 0 означает мгновенный луч (raycast).

local WeaponData = {}

WeaponData.Categories = {
	{ id = "sidearm", name = "Личное" },
	{ id = "rapid", name = "Скорострельное" },
	{ id = "scatter", name = "Дробовое" },
	{ id = "assault", name = "Штурмовое" },
	{ id = "longshot", name = "Дальнобойное" },
	{ id = "support", name = "Поддержка" },
	{ id = "beam", name = "Лучевое" },
	{ id = "blast", name = "Взрывное" },
	{ id = "cryo", name = "Криогенное" },
	{ id = "melee", name = "Ближний бой" },
}

WeaponData.List = {}
WeaponData.ById = {}

-- damage = {мин, макс}; skills = {меткость, сила, взрывное дело}; price = {монеты, кристаллы}
local function add(category, id, name, level, damage, ammo, reload, interval, range, speed, skills, price, extra)
	extra = extra or {}
	local weapon = {
		id = id,
		name = name,
		category = category,
		level = level,
		minDamage = damage[1],
		maxDamage = damage[2],
		ammo = ammo, -- 0 = патроны не нужны
		reloadTime = reload,
		shotInterval = interval,
		range = range,
		projectileSpeed = speed,
		pellets = extra.pellets or 1,
		spread = extra.spread or 0, -- градусы
		splashRadius = extra.splash or 0,
		slow = extra.slow or 0, -- доля замедления, 0..1
		slowTime = extra.slowTime or 0,
		skills = { accuracy = skills[1], strength = skills[2], explosives = skills[3] },
		priceCoins = price[1],
		priceCrystals = price[2],
		iconKey = "weapon_" .. id,
	}
	assert(not WeaponData.ById[id], "Повтор id оружия: " .. id)
	WeaponData.ById[id] = weapon
	table.insert(WeaponData.List, weapon)
end

--   категория   id            название              ур  урон         патр  перезар интервал даль скор  навыки     цена
add("sidearm",  "sparrow",    "Воробей П-7",         1,  {40, 55},     12,  1.2,    0.30,    90,  0,    {0,0,0},   {0, 0})
add("sidearm",  "harpoon45",  "Гарпун .45",          4,  {85, 110},     7,  1.5,    0.50,   100,  0,    {2,1,0},   {1200, 3})

add("rapid",    "midge",      "Мошка",               2,  {28, 38},     40,  1.8,    0.08,    75,  0,    {1,0,0},   {900, 2},    {spread = 5})
add("rapid",    "blizzard",   "Позёмка-90",          8,  {42, 54},     50,  2.0,    0.10,    85,  0,    {2,1,0},   {3400, 8},   {spread = 4})

add("scatter",  "breaker",    "Ледолом",             3,  {30, 42},      6,  2.4,    0.90,    45,  0,    {0,2,0},   {1800, 4},   {pellets = 7, spread = 14})
add("scatter",  "twinpipe",   "Двустволка «Вахта»",  9,  {48, 66},      2,  1.7,    0.35,    40,  0,    {1,3,0},   {4200, 10},  {pellets = 9, spread = 18})

add("assault",  "survey",     "АС-4 «Изыскатель»",   5,  {70, 95},     30,  2.1,    0.14,   130,  0,    {2,2,0},   {3000, 7},   {spread = 2})
add("assault",  "ridge",      "Торос М2",           12,  {115, 150},   25,  2.4,    0.16,   140,  0,    {4,3,0},   {9000, 20},  {spread = 2})

add("longshot", "compass",    "Компас",             10,  {320, 400},    8,  1.8,    0.90,   300,  0,    {5,2,0},   {8000, 18})
add("longshot", "polaris",    "Полярис LR",         18,  {620, 760},    5,  2.6,    1.40,   400,  0,    {8,4,0},   {24000, 55})

add("support",  "dozer",      "Бульдозер",          11,  {60, 80},    100,  4.0,    0.11,   120,  0,    {2,5,0},   {11000, 24}, {spread = 6})
add("support",  "icebreaker", "Ледокол-6",          20,  {72, 96},    150,  4.8,    0.07,   120,  0,    {4,8,0},   {32000, 70}, {spread = 7})

add("beam",     "aurora",     "Сияние",             13,  {90, 120},    35,  2.2,    0.18,   160,  400,  {4,1,0},   {13000, 30})
add("beam",     "zenith",     "Зенит-лазер",        22,  {210, 260},   15,  2.5,    0.45,   220,  0,    {7,3,0},   {36000, 80})

add("blast",    "lobber",     "Метатель «Крот»",    14,  {260, 380},    4,  2.8,    0.80,   110,  90,   {1,3,4},   {15000, 34}, {splash = 12})
add("blast",    "avalanche",  "РПУ «Лавина»",       21,  {550, 720},    1,  3.0,    1.20,   200,  120,  {3,5,7},   {34000, 75}, {splash = 18})

add("cryo",     "hoarfrost",  "Иней",                7,  {22, 30},     60,  2.3,    0.09,    40,  110,  {1,1,1},   {4800, 11},  {spread = 8, slow = 0.25, slowTime = 1.5})
add("cryo",     "permafrost", "Мерзлота",           17,  {240, 300},    6,  2.7,    1.00,   120,  100,  {3,2,3},   {21000, 48}, {splash = 8, slow = 0.5, slowTime = 2})

add("melee",    "pickaxe",    "Ледоруб",             1,  {90, 120},     0,  0,      0.55,     7,  0,    {0,0,0},   {0, 0})
add("melee",    "thermoblade","Термоклинок",        15,  {230, 290},    0,  0,      0.45,     8,  0,    {0,6,0},   {12000, 28})

function WeaponData.getByCategory(categoryId)
	local result = {}
	for _, weapon in ipairs(WeaponData.List) do
		if weapon.category == categoryId then
			table.insert(result, weapon)
		end
	end
	return result
end

-- Средний урон в секунду без учёта перезарядки (для карточки и баланса)
function WeaponData.getDps(id)
	local w = WeaponData.ById[id]
	if not w then
		return 0
	end
	return (w.minDamage + w.maxDamage) / 2 * w.pellets / w.shotInterval
end

-- playerStats = {level, accuracy, strength, explosives}; вызывать на сервере перед покупкой
function WeaponData.meetsRequirements(id, playerStats)
	local w = WeaponData.ById[id]
	if not w then
		return false
	end
	return playerStats.level >= w.level
		and playerStats.accuracy >= w.skills.accuracy
		and playerStats.strength >= w.skills.strength
		and playerStats.explosives >= w.skills.explosives
end

return WeaponData