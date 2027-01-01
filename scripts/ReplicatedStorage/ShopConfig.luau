-- ShopConfig (ModuleScript): ReplicatedStorage
local Sheets = require(script.Parent.WeaponSheets)

local ShopConfig = {}

ShopConfig.Categories = {
	{ id = "sidearm", name = "Pistols", icon = "glock" },
	{ id = "rapid", name = "Sub-Machine Guns", icon = "mp5" },
	{ id = "scatter", name = "Shotguns", icon = "spas12" },
	{ id = "assault", name = "Assault Rifles", icon = "ak47" },
	{ id = "longshot", name = "Sniper Rifles", icon = "svd" },
	{ id = "support", name = "Heavy Machine Guns", icon = "m249" },
	{ id = "beam", name = "Energy Guns", icon = "pg_mark2" },
	{ id = "blast", name = "Rocket Launchers", icon = "RPG23_A" },
	{ id = "elemental", name = "Elemental Weapons", icon = "FLAMETHROWER_B" },
	{ id = "mechanic", name = "Medieval Weapons", icon = "crossbow_light" },
}

-- minDmg, maxDmg, ammo, reload, interval, accuracy, coins, cash, дальность, дробинки, разброс, радиус взрыва
local DEFAULTS = {
	sidearm   = { 40, 60,   12, 1.3, 0.30, 0, 500,   0,  100, 1, 2,  0 },
	rapid     = { 28, 40,   35, 1.8, 0.09, 1, 2000,  4,  90,  1, 5,  0 },
	scatter   = { 28, 40,   7,  2.4, 0.80, 1, 3000,  6,  50,  7, 14, 0 },
	assault   = { 80, 110,  30, 2.2, 0.14, 2, 6000,  12, 140, 1, 2,  0 },
	longshot  = { 380, 480, 7,  2.0, 0.90, 5, 14000, 35, 350, 1, 0,  0 },
	support   = { 65, 90,   120,4.2, 0.09, 2, 16000, 35, 130, 1, 7,  0 },
	beam      = { 120, 160, 30, 2.4, 0.20, 4, 20000, 45, 180, 1, 1,  0 },
	blast     = { 350, 500, 3,  3.0, 1.00, 2, 22000, 50, 200, 1, 0,  12 },
	elemental = { 30, 45,   60, 2.6, 0.09, 1, 15000, 32, 45,  1, 8,  0 },
	mechanic  = { 200, 260, 10, 2.0, 0.70, 3, 9000,  20, 130, 1, 0,  0 },
}

-- Точечные правки поверх дефолтов
local OVERRIDES = {
	glock = { coins = 0 }, uzi = { coins = 0 },
	GATLING_A = { interval = 0.05 }, GATLING_B = { interval = 0.045 },
	medieval_gatling = { minDmg = 70, maxDmg = 100, ammo = 60, interval = 0.12, reload = 3.5 },
	pg_mark2 = { minDmg = 690, maxDmg = 750, ammo = 18, interval = 0.55 },
	grenade = { slotType = "Throwable", minDmg = 300, maxDmg = 420, radius = 12, fuse = 2, coins = 300, cash = 0 },
	gas_grenade = { slotType = "Throwable", minDmg = 120, maxDmg = 180, radius = 16, fuse = 2.5, coins = 500, cash = 1 },
	smoke_grenade = { slotType = "Throwable", minDmg = 0, maxDmg = 0, radius = 16, fuse = 2, coins = 200, cash = 0 },
	dynamite = { slotType = "Throwable", minDmg = 500, maxDmg = 650, radius = 15, fuse = 3.5, coins = 900, cash = 2 },
	mine = { slotType = "Mine", minDmg = 450, maxDmg = 550, radius = 10, coins = 700, cash = 1 },
}

-- Свои статы каждого ствола: minDmg, maxDmg, ammo, interval
local STATS = {
	glock = { 34, 46, 17, 0.16 },
	revolver357 = { 95, 125, 6, 0.55 },
	deagle_gold = { 110, 140, 7, 0.45 },
	compact9 = { 46, 60, 12, 0.26 },
	revolver44 = { 120, 155, 6, 0.65 },
	tactical45 = { 55, 72, 13, 0.24 },
	deagle_silver = { 100, 132, 7, 0.42 },
	silenced45 = { 50, 66, 12, 0.28 },
	uzi = { 24, 34, 32, 0.07 },
	skorpion = { 22, 32, 20, 0.065 },
	mp5 = { 34, 46, 30, 0.085 },
	bullpup_smg = { 32, 44, 50, 0.08 },
	folding_smg = { 40, 52, 20, 0.095 },
	ppsh41 = { 26, 38, 71, 0.06 },
	mp40 = { 38, 50, 32, 0.12 },
	mp7 = { 30, 42, 40, 0.065 },
	ump45 = { 46, 60, 25, 0.11 },
	folding_mk2 = { 36, 48, 30, 0.09 },
	lever1887 = { 34, 48, 5, 1.0 },
	benelli_m4 = { 30, 44, 7, 0.55 },
	dp12 = { 32, 46, 14, 0.6 },
	pump_short = { 38, 54, 4, 0.85 },
	aa12 = { 22, 32, 20, 0.22 },
	spas12 = { 34, 50, 8, 0.7 },
	double_barrel = { 44, 62, 2, 0.3 },
	ak47 = { 95, 125, 30, 0.14 },
	m16 = { 82, 108, 30, 0.11 },
	aug = { 88, 112, 30, 0.12 },
	bullpup_ar = { 90, 118, 30, 0.13 },
	xm8 = { 86, 114, 36, 0.115 },
	scar = { 112, 145, 20, 0.15 },
	ar_tan = { 105, 138, 30, 0.14 },
	ar_compact = { 78, 104, 30, 0.1 },
	m4_tactical = { 92, 120, 30, 0.11 },
	p90_scope = { 70, 92, 40, 0.09 },
	pulse_rifle = { 130, 165, 24, 0.18 },
	wa2000 = { 450, 550, 6, 0.8 },
	svd = { 360, 450, 10, 0.45 },
	barrett = { 700, 850, 10, 1.3 },
	PSG1_A = { 380, 470, 5, 0.55 },
	VSS_A = { 240, 310, 10, 0.3 },
	CHEYTAC_A = { 720, 880, 7, 1.5 },
	awm_green = { 640, 760, 5, 1.4 },
	barrett_m82 = { 680, 820, 10, 1.1 },
	CHEYTAC_B = { 750, 920, 7, 1.6 },
	sniper_camo = { 600, 740, 5, 1.35 },
	VSS_B = { 250, 320, 20, 0.28 },
	PSG1_B = { 390, 480, 20, 0.5 },
	scout = { 300, 390, 10, 0.75 },
	anti_materiel = { 820, 980, 5, 1.8 },
	RPD_A = { 72, 96, 100, 0.095 },
	M60E4_A = { 90, 118, 100, 0.11 },
	m249 = { 62, 84, 200, 0.075 },
	GATLING_A = { 48, 66, 200, 0.05 },
	mg_para = { 60, 82, 150, 0.07 },
	RPD_B = { 76, 100, 100, 0.09 },
	M60E4_B = { 94, 124, 120, 0.105 },
	GATLING_B = { 52, 72, 250, 0.045 },
	m2_browning = { 150, 195, 100, 0.13 },
	pkm = { 98, 128, 100, 0.11 },
	drum_gatling = { 66, 88, 120, 0.09 },
	laser_lgm = { 150, 190, 25, 0.25 },
	laser_lgh = { 190, 240, 20, 0.32 },
	pg_mark2 = { 690, 750, 18, 0.55 },
	plasma_gun = { 140, 175, 30, 0.2 },
	laser_red = { 125, 155, 40, 0.14 },
	plasma_shocker = { 170, 220, 20, 0.35 },
	pg_mark1 = { 520, 600, 20, 0.6 },
	railgun = { 600, 720, 8, 1.1 },
	heavy_railgun = { 820, 960, 5, 1.6 },
	energy_pistol = { 80, 105, 18, 0.24 },
	ion_rifle = { 210, 260, 16, 0.4 },
	SMAW_A = { 480, 620, 1, 1.2 },
	RPG23_A = { 520, 680, 1, 1.3 },
	M202A2_A = { 300, 400, 4, 0.6 },
	rocket_heavy = { 550, 700, 1, 1.4 },
	grenade_revolver = { 280, 380, 6, 0.55 },
	SMAW_B = { 500, 650, 1, 1.2 },
	M202A2_B = { 320, 420, 4, 0.55 },
	RPG23_B = { 540, 700, 1, 1.3 },
	siege_launcher = { 650, 820, 1, 1.8 },
	sonic_cannon = { 260, 340, 8, 0.5 },
	camo_bazooka = { 450, 590, 2, 1.1 },
	FLAMETHROWER_A = { 28, 40, 80, 0.07 },
	TESLA1945_A = { 70, 95, 40, 0.18 },
	TOXICGUN_A = { 36, 50, 60, 0.11 },
	tesla_claw = { 90, 125, 35, 0.22 },
	firestarter = { 55, 75, 40, 0.16 },
	TESLA1945_B = { 80, 110, 40, 0.17 },
	FLAMETHROWER_B = { 32, 46, 100, 0.065 },
	toxic_sprayer = { 24, 36, 120, 0.055 },
	TOXICGUN_B = { 44, 60, 50, 0.12 },
	ice_cannon = { 60, 84, 45, 0.15 },
	crossbow = { 220, 280, 8, 0.9 },
	medieval_gatling = { 70, 100, 60, 0.12 },
	crossbow_scoped = { 300, 370, 6, 1.1 },
	crossbow_hunter = { 240, 300, 8, 0.85 },
	crossbow_light = { 170, 220, 10, 0.6 },
	compound_bow = { 190, 250, 12, 0.5 },
	crossbow_heavy = { 360, 450, 4, 1.4 },
	harpoon = { 400, 500, 1, 1.2 },
}

local FIELDS = { "minDmg", "maxDmg", "ammo", "reload", "interval", "accuracy", "coins", "cash", "range", "pellets", "spread", "radius" }

-- Ваши проверенные статы: необязательный ModuleScript ConfirmedStats в ReplicatedStorage,
-- return { wa2000 = { minDmg = ..., maxDmg = ..., coins = ... } }. Они важнее дефолтов.
local confirmedModule = script.Parent:FindFirstChild("ConfirmedStats")
local confirmed = confirmedModule and require(confirmedModule) or {}

ShopConfig.Weapons = {}
for _, id in ipairs(Sheets.Order) do
	local category = Sheets.CategoryOf[id]
	local sprite = Sheets.Sprites[id]
	local w = {
		id = id,
		displayName = sprite.displayName,
		category = category,
		sheet = sprite.sheet,
		row = sprite.row,
		col = sprite.col,
		slotType = category == "sidearm" and "Secondary" or "Primary",
	}
	for i, field in ipairs(FIELDS) do
		w[field] = DEFAULTS[category][i]
	end
	w.strength = ({ support = 3, longshot = 2, blast = 1, mechanic = 1 })[category] or 0
	w.explosions = category == "blast" and 3 or 0
	local stats = STATS[id]
	if stats then
		w.minDmg, w.maxDmg, w.ammo, w.interval = table.unpack(stats)
	end
	for _, source in ipairs({ OVERRIDES[id] or {}, confirmed[id] or {} }) do
		for key, value in pairs(source) do
			w[key] = value
		end
	end
	assert(w.minDmg <= w.maxDmg and w.interval > 0 and w.ammo >= 1, "Неверные статы: " .. id)
	ShopConfig.Weapons[id] = w
end

return ShopConfig
