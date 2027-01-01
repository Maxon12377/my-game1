-- WeaponSheets (ModuleScript): ReplicatedStorage
-- Рамки измерены по пикселям исходных PNG 1344x756; ряды в SheetB разной длины, поэтому равная сетка не используется.
local WeaponSheets = {}

-- uploadedSize: размер картинки после загрузки в Roblox (большая сторона уменьшается до 1024)
WeaponSheets.SheetA = { assetId = 133132915235362, rows = 7, cols = 7, sheetSize = Vector2.new(1344, 756), uploadedSize = Vector2.new(1024, 576) }
WeaponSheets.SheetB = { assetId = 135836121851521, rows = 7, cols = 8, sheetSize = Vector2.new(1344, 756), uploadedSize = Vector2.new(1024, 576) }
WeaponSheets.PADDING = 3 -- в пикселях исходника

WeaponSheets.Sprites = {}
WeaponSheets.Order = {}
WeaponSheets.RoomGrid49 = {}

-- Grid[лист][ряд][колонка] = weaponId; пустая ячейка = nil
WeaponSheets.Grid = { A = {}, B = {} }

local function add(id, sheet, row, col, x, y, w, h, displayName)
	assert(not WeaponSheets.Sprites[id], "Повтор weaponId: " .. id)
	WeaponSheets.Grid[sheet][row] = WeaponSheets.Grid[sheet][row] or {}
	WeaponSheets.Grid[sheet][row][col] = id
	WeaponSheets.Sprites[id] = { sheet = sheet, row = row, col = col, x = x, y = y, w = w, h = h, displayName = displayName }
	table.insert(WeaponSheets.Order, id)
	if sheet == "A" then
		table.insert(WeaponSheets.RoomGrid49, id)
	end
end

add("glock", "A", 1, 1, 55, 28, 83, 58, 'Glock 18')
add("revolver357", "A", 1, 2, 239, 26, 100, 61, 'Colt King Cobra')
add("deagle_gold", "A", 1, 3, 429, 26, 101, 61, 'Gold Eagle')
add("compact9", "A", 1, 4, 628, 27, 87, 58, '10mm SOP')
add("revolver44", "A", 1, 5, 810, 26, 110, 61, 'Revolver')
add("tactical45", "A", 1, 6, 1014, 27, 86, 60, 'Tactical Pistol')
add("deagle_silver", "A", 1, 7, 1198, 26, 100, 61, 'Desert Eagle')
add("uzi", "A", 2, 1, 52, 130, 88, 70, 'Mini-Uzi')
add("skorpion", "A", 2, 2, 242, 132, 95, 66, 'Skorpion vz. 61')
add("mp5", "A", 2, 3, 408, 131, 143, 68, 'MP5')
add("bullpup_smg", "A", 2, 4, 598, 137, 149, 55, 'Calico M960')
add("folding_smg", "A", 2, 5, 786, 136, 156, 57, '9A-91')
add("ppsh41", "A", 2, 6, 971, 140, 171, 50, 'PPSh-41')
add("mp40", "A", 2, 7, 1164, 136, 170, 63, 'MP40')
add("lever1887", "A", 3, 1, 9, 251, 174, 44, 'Winchester')
add("benelli_m4", "A", 3, 2, 200, 250, 175, 44, 'Benelli M4')
add("dp12", "A", 3, 3, 397, 242, 166, 59, 'Jackhammer')
add("pump_short", "A", 3, 4, 613, 249, 120, 50, 'Pop-Gun')
add("aa12", "A", 3, 5, 780, 241, 168, 64, 'AA-12')
add("spas12", "A", 3, 6, 970, 245, 173, 53, 'SPAS-12')
add("double_barrel", "A", 3, 7, 1162, 255, 172, 40, 'Double Barrel')
add("ak47", "A", 4, 1, 9, 355, 175, 57, 'AK-47')
add("m16", "A", 4, 2, 201, 351, 175, 59, 'M16')
add("aug", "A", 4, 3, 397, 347, 166, 66, 'Steyr AUG')
add("bullpup_ar", "A", 4, 4, 593, 344, 157, 70, 'Assassin')
add("xm8", "A", 4, 5, 779, 347, 171, 69, 'OIXW XM8')
add("pulse_rifle", "A", 4, 6, 969, 348, 174, 60, 'Gauss Rifle')
add("scar", "A", 4, 7, 1162, 351, 173, 60, 'FN-SCAR')
add("wa2000", "A", 5, 1, 10, 458, 172, 61, 'WA 2000')
add("svd", "A", 5, 2, 200, 461, 176, 52, 'SVD "Dragunov"')
add("barrett", "A", 5, 3, 391, 455, 178, 62, 'Barrett .50 Cal')
add("PSG1_A", "A", 5, 4, 584, 461, 176, 53, 'HK PSG1')
add("VSS_A", "A", 5, 5, 777, 457, 173, 61, 'VSS Vintorez')
add("CHEYTAC_A", "A", 5, 6, 969, 462, 175, 56, 'CheyTac M200')
add("awm_green", "A", 5, 7, 1162, 465, 173, 47, 'SV-98')
add("RPD_A", "A", 6, 1, 9, 572, 175, 53, 'RPD')
add("M60E4_A", "A", 6, 2, 201, 567, 175, 66, 'M60E4')
add("m249", "A", 6, 3, 392, 566, 175, 61, 'M249 SAW')
add("GATLING_A", "A", 6, 4, 590, 567, 163, 61, 'Gatling Gun')
add("laser_lgm", "A", 6, 5, 784, 563, 161, 64, 'Laser LGM')
add("laser_lgh", "A", 6, 6, 980, 566, 151, 62, 'Laser LGH')
add("pg_mark2", "A", 6, 7, 1173, 570, 149, 56, 'PG Mark II')
add("SMAW_A", "A", 7, 1, 10, 676, 171, 59, 'SMAW')
add("RPG23_A", "A", 7, 2, 201, 678, 175, 56, 'RPG-23')
add("M202A2_A", "A", 7, 3, 398, 674, 164, 67, 'M202A2')
add("FLAMETHROWER_A", "A", 7, 4, 589, 671, 166, 68, 'Flamethrower')
add("TESLA1945_A", "A", 7, 5, 784, 670, 158, 70, 'Tesla 1945')
add("TOXICGUN_A", "A", 7, 6, 979, 672, 154, 68, 'Toxic Gun')
add("crossbow", "A", 7, 7, 1163, 672, 170, 60, 'Crossbow')
add("mp7", "B", 1, 1, 25, 27, 111, 75, 'MP7')
add("ump45", "B", 1, 2, 157, 29, 142, 72, 'MPF-45')
add("silenced45", "B", 1, 3, 325, 35, 121, 59, 'Silenced Pistol')
add("p90_scope", "B", 1, 4, 469, 29, 158, 60, 'Compact AR')
add("folding_mk2", "B", 1, 5, 649, 35, 146, 53, 'Sub-Carbine')
add("ar_tan", "B", 1, 6, 816, 27, 168, 68, 'SIG-SPEAR')
add("ar_compact", "B", 1, 7, 1006, 32, 145, 63, 'M-29 IncisoR')
add("m4_tactical", "B", 1, 8, 1174, 27, 148, 67, 'Tactical Carbine')
add("barrett_m82", "B", 2, 1, 14, 139, 182, 59, 'Barrett M82')
add("CHEYTAC_B", "B", 2, 2, 209, 140, 177, 58, 'CheyTac M200 (Camo)')
add("sniper_camo", "B", 2, 3, 400, 142, 170, 48, 'AWP / Camo Sniper')
add("VSS_B", "B", 2, 4, 588, 137, 166, 55, 'VSS Vintorez')
add("PSG1_B", "B", 2, 5, 770, 139, 177, 57, 'HK PSG1')
add("scout", "B", 2, 6, 963, 141, 167, 50, 'Bolt Sniper')
add("anti_materiel", "B", 2, 7, 1146, 138, 184, 55, 'Heavy Sniper')
add("mg_para", "B", 3, 1, 13, 244, 170, 66, 'NEGEV NG7')
add("RPD_B", "B", 3, 2, 202, 251, 170, 51, 'RPD')
add("M60E4_B", "B", 3, 3, 392, 243, 173, 69, 'M60E4')
add("GATLING_B", "B", 3, 4, 580, 241, 161, 61, 'Gatling Gun')
add("m2_browning", "B", 3, 5, 762, 255, 185, 35, 'Browning M2')
add("pkm", "B", 3, 6, 963, 249, 178, 57, 'PKM / Heavy MG')
add("drum_gatling", "B", 3, 7, 1161, 244, 168, 64, 'Medieval Gatling Gun')
add("plasma_gun", "B", 4, 1, 17, 349, 135, 64, 'Plasma Gun')
add("laser_red", "B", 4, 2, 180, 349, 145, 64, 'Laser Rifle (Red)')
add("plasma_shocker", "B", 4, 3, 350, 352, 144, 62, 'Plasma Shocker')
add("pg_mark1", "B", 4, 4, 516, 353, 136, 60, 'PG Mark I')
add("railgun", "B", 4, 5, 681, 346, 180, 66, 'Railgun')
add("heavy_railgun", "B", 4, 6, 891, 353, 145, 60, 'Heavy Railgun')
add("energy_pistol", "B", 4, 7, 1066, 354, 86, 60, 'PSL Pistol')
add("ion_rifle", "B", 4, 8, 1179, 350, 148, 63, 'Alien / Plasma Carbine')
add("rocket_heavy", "B", 5, 1, 18, 464, 145, 58, 'H.Z.')
add("grenade_revolver", "B", 5, 2, 184, 453, 139, 65, '6G30')
add("SMAW_B", "B", 5, 3, 343, 462, 157, 59, 'SMAW')
add("M202A2_B", "B", 5, 4, 522, 462, 120, 71, 'M202A2')
add("RPG23_B", "B", 5, 5, 665, 465, 173, 51, 'RPG-23')
add("siege_launcher", "B", 5, 6, 858, 454, 141, 70, 'Heavy Launcher')
add("sonic_cannon", "B", 5, 7, 1021, 461, 149, 64, 'Sound X-M')
add("camo_bazooka", "B", 5, 8, 1186, 466, 142, 54, 'D-Walt')
add("tesla_claw", "B", 6, 1, 18, 559, 181, 71, 'Thunderbringer')
add("firestarter", "B", 6, 2, 224, 565, 157, 65, 'Firestarter')
add("TESLA1945_B", "B", 6, 3, 408, 567, 181, 65, 'Tesla 1945')
add("FLAMETHROWER_B", "B", 6, 4, 614, 565, 163, 70, 'Flamethrower')
add("toxic_sprayer", "B", 6, 5, 804, 561, 155, 74, 'Acid / Bio Gun')
add("TOXICGUN_B", "B", 6, 6, 986, 568, 146, 66, 'Toxic Gun')
add("ice_cannon", "B", 6, 7, 1157, 564, 165, 71, 'Cryo / Ice Gun')
add("medieval_gatling", "B", 7, 1, 18, 672, 150, 58, 'Medieval Gatling (Wood)')
add("crossbow_scoped", "B", 7, 2, 189, 668, 144, 67, 'Demon Hunter')
add("crossbow_hunter", "B", 7, 3, 350, 670, 133, 62, 'Crossbow (Classic)')
add("crossbow_light", "B", 7, 4, 502, 669, 136, 64, 'Arbalest')
add("compound_bow", "B", 7, 5, 644, 656, 78, 82, 'Compound Bow')
add("crossbow_heavy", "B", 7, 6, 742, 669, 131, 64, 'Heavy Crossbow')
add("harpoon", "B", 7, 7, 893, 679, 105, 51, 'Harpoon Pistol')
add("mine", "B", 7, 8, 1013, 674, 63, 55, 'Land Mine')
add("grenade", "B", 7, 9, 1097, 676, 37, 54, 'Frag Grenade')
add("gas_grenade", "B", 7, 10, 1158, 672, 32, 60, 'Gas Grenade')
add("smoke_grenade", "B", 7, 11, 1214, 672, 32, 60, 'Smoke Grenade')
add("dynamite", "B", 7, 12, 1266, 668, 56, 66, 'Dynamite')

WeaponSheets.CategoryOf = {}
for category, ids in pairs({
	sidearm = "glock revolver357 deagle_gold compact9 revolver44 tactical45 deagle_silver silenced45",
	rapid = "uzi skorpion mp5 bullpup_smg folding_smg ppsh41 mp40 mp7 ump45 folding_mk2",
	scatter = "lever1887 benelli_m4 dp12 pump_short aa12 spas12 double_barrel",
	assault = "ak47 m16 aug bullpup_ar xm8 scar ar_tan ar_compact m4_tactical p90_scope pulse_rifle",
	longshot = "wa2000 svd barrett PSG1_A VSS_A CHEYTAC_A awm_green barrett_m82 CHEYTAC_B sniper_camo VSS_B PSG1_B scout anti_materiel",
	support = "RPD_A M60E4_A m249 GATLING_A mg_para RPD_B M60E4_B GATLING_B m2_browning pkm drum_gatling",
	beam = "laser_lgm laser_lgh pg_mark2 plasma_gun laser_red plasma_shocker pg_mark1 railgun heavy_railgun energy_pistol ion_rifle",
	blast = "SMAW_A RPG23_A M202A2_A rocket_heavy grenade_revolver SMAW_B M202A2_B RPG23_B siege_launcher sonic_cannon camo_bazooka mine grenade gas_grenade smoke_grenade dynamite",
	elemental = "FLAMETHROWER_A TESLA1945_A TOXICGUN_A tesla_claw firestarter TESLA1945_B FLAMETHROWER_B toxic_sprayer TOXICGUN_B ice_cannon",
	mechanic = "crossbow medieval_gatling crossbow_scoped crossbow_hunter crossbow_light compound_bow crossbow_heavy harpoon",
}) do
	for id in string.gmatch(ids, "%S+") do
		WeaponSheets.CategoryOf[id] = category
	end
end

function WeaponSheets.GetSpriteProps(weaponId)
	local s = WeaponSheets.Sprites[weaponId]
	if not s then
		return nil
	end
	local sheet = s.sheet == "A" and WeaponSheets.SheetA or WeaponSheets.SheetB
	local k = sheet.uploadedSize / sheet.sheetSize
	local p = WeaponSheets.PADDING
	local x0, y0 = math.max(0, s.x - p), math.max(0, s.y - p)
	local x1 = math.min(sheet.sheetSize.X, s.x + s.w + p)
	local y1 = math.min(sheet.sheetSize.Y, s.y + s.h + p)
	return {
		Image = "rbxassetid://" .. sheet.assetId,
		ImageRectOffset = Vector2.new(math.floor(x0 * k.X), math.floor(y0 * k.Y)),
		ImageRectSize = Vector2.new(math.ceil((x1 - x0) * k.X), math.ceil((y1 - y0) * k.Y)),
		sourceSize = Vector2.new(x1 - x0, y1 - y0), -- для пропорций и размера в мире
	}
end

function WeaponSheets.Apply(image, weaponId, mirrored)
	local props = WeaponSheets.GetSpriteProps(weaponId)
	image.Visible = props ~= nil
	if not props then
		return
	end
	image.Image = props.Image
	local offset, size = props.ImageRectOffset, props.ImageRectSize
	if mirrored then
		offset += Vector2.new(size.X, 0)
		size = Vector2.new(-size.X, size.Y)
	end
	image.ImageRectOffset = offset
	image.ImageRectSize = size
end

return WeaponSheets
