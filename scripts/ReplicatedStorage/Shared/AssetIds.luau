-- AssetIds (ModuleScript): ReplicatedStorage/Shared
-- 0 = картинка ещё не загружена, рисуется силуэт из Frame. Впишите числовой ID, и появится ваша картинка.

local UITheme = require(script.Parent.UITheme)
local C = UITheme.Colors

local AssetIds = {}

AssetIds.Ids = {
	-- оружие
	weapon_sparrow = 0, weapon_harpoon45 = 0,
	weapon_midge = 0, weapon_blizzard = 0,
	weapon_breaker = 0, weapon_twinpipe = 0,
	weapon_survey = 0, weapon_ridge = 0,
	weapon_compass = 0, weapon_polaris = 0,
	weapon_dozer = 0, weapon_icebreaker = 0,
	weapon_aurora = 0, weapon_zenith = 0,
	weapon_lobber = 0, weapon_avalanche = 0,
	weapon_hoarfrost = 0, weapon_permafrost = 0,
	weapon_pickaxe = 0, weapon_thermoblade = 0,
	-- валюта и значки
	coin = 0, crystal = 0, rank = 0, emblem = 0,
	sound = 0, help = 0, close = 0, crosshair = 0,
	grenade = 0, gasGrenade = 0,
	-- смайлики
	emote_happy = 0, emote_sad = 0, emote_angry = 0,
	emote_wink = 0, emote_wow = 0, emote_cool = 0,
	-- превью карт
	map_icedock = 0, map_reactor = 0, map_weather = 0, map_drill = 0,
}

-- Часть силуэта: {x центра, y центра, ширина, высота, цвет, поворот} в долях от иконки
local function P(x, y, w, h, color, rot)
	return { x, y, w, h, color or C.Steel, rot or 0 }
end

local SHAPES = {
	weapon_sparrow = { P(.52,.40,.44,.20), P(.40,.66,.13,.36,C.Muted,14), P(.52,.55,.12,.08,C.Muted) },
	weapon_harpoon45 = { P(.52,.38,.52,.24), P(.36,.68,.15,.40,C.Gold,16), P(.74,.28,.04,.08), P(.30,.28,.06,.08) },
	weapon_midge = { P(.50,.42,.40,.24), P(.76,.42,.14,.10), P(.50,.70,.09,.34,C.Muted), P(.33,.66,.10,.28,C.Muted,14), P(.22,.40,.18,.07) },
	weapon_blizzard = { P(.48,.44,.52,.20), P(.82,.43,.18,.08), P(.48,.28,.30,.10,C.Teal), P(.54,.68,.10,.30,C.Muted,-12), P(.30,.66,.09,.26,C.Muted,14), P(.14,.48,.18,.24) },
	weapon_breaker = { P(.62,.38,.56,.10), P(.60,.52,.48,.10,C.Muted), P(.68,.52,.18,.18,C.Gold), P(.30,.50,.20,.26), P(.14,.62,.20,.22,C.Gold,-18) },
	weapon_twinpipe = { P(.64,.37,.60,.09), P(.64,.49,.60,.09), P(.30,.48,.14,.28,C.Muted), P(.15,.64,.24,.22,C.Gold,-24) },
	weapon_survey = { P(.48,.44,.44,.22), P(.80,.42,.28,.07), P(.56,.70,.10,.34,C.Muted,-18), P(.36,.68,.09,.28,C.Muted,14), P(.16,.50,.22,.24,C.Gold), P(.50,.26,.16,.08) },
	weapon_ridge = { P(.46,.44,.48,.24), P(.82,.40,.28,.08), P(.70,.52,.18,.10,C.Muted), P(.52,.72,.14,.34,C.Muted), P(.32,.68,.09,.28,C.Muted,14), P(.14,.48,.18,.28), P(.46,.22,.28,.07,C.Teal) },
	weapon_compass = { P(.44,.52,.44,.18), P(.80,.50,.34,.06), P(.48,.30,.28,.13,C.Teal), P(.48,.40,.05,.10), P(.16,.58,.24,.22,C.Gold,-10), P(.34,.70,.08,.22,C.Muted,14) },
	weapon_polaris = { P(.42,.52,.44,.20), P(.76,.48,.40,.07), P(.95,.48,.07,.18), P(.44,.28,.38,.15,C.Violet), P(.66,.72,.04,.34,C.Muted,-22), P(.74,.72,.04,.34,C.Muted,22), P(.14,.56,.18,.30) },
	weapon_dozer = { P(.44,.44,.46,.30), P(.80,.42,.30,.12), P(.44,.74,.24,.28,C.Gold), P(.16,.46,.16,.22,C.Muted), P(.44,.22,.20,.07) },
	weapon_icebreaker = { P(.40,.46,.40,.36), P(.76,.34,.36,.07), P(.76,.46,.36,.07), P(.76,.58,.36,.07), P(.64,.46,.06,.38,C.Teal), P(.40,.76,.28,.22,C.Muted), P(.14,.46,.12,.20,C.Muted) },
	weapon_aurora = { P(.46,.46,.46,.28), P(.80,.46,.22,.12,C.Teal), P(.52,.46,.22,.10,C.Lime), P(.32,.72,.10,.28,C.Muted,14), P(.16,.40,.16,.14) },
	weapon_zenith = { P(.44,.48,.48,.22), P(.80,.40,.28,.06), P(.80,.56,.28,.06), P(.74,.48,.05,.24,C.Violet), P(.84,.48,.05,.24,C.Violet), P(.44,.28,.20,.12,C.Violet), P(.28,.72,.10,.28,C.Muted,14) },
	weapon_lobber = { P(.58,.42,.52,.28), P(.86,.42,.08,.40,C.Gold), P(.40,.62,.24,.28,C.Muted), P(.22,.64,.10,.30,C.Muted,16), P(.16,.40,.18,.14) },
	weapon_avalanche = { P(.50,.42,.80,.24), P(.90,.42,.08,.38,C.Coral), P(.10,.42,.08,.34,C.Muted), P(.50,.22,.14,.12), P(.46,.70,.08,.30,C.Muted,12), P(.62,.68,.07,.26,C.Muted) },
	weapon_hoarfrost = { P(.44,.44,.40,.26), P(.74,.44,.22,.10), P(.90,.44,.08,.22,C.Teal), P(.40,.72,.22,.26,C.Teal), P(.22,.62,.09,.30,C.Muted,16) },
	weapon_permafrost = { P(.46,.46,.44,.30), P(.80,.46,.24,.22,C.Muted), P(.46,.46,.16,.18,C.Teal,45), P(.94,.46,.05,.34,C.Frost), P(.30,.74,.10,.28,C.Muted,14), P(.14,.44,.18,.18) },
	weapon_pickaxe = { P(.50,.56,.08,.76,C.Gold,40), P(.64,.30,.58,.12,C.Steel,40) },
	weapon_thermoblade = { P(.60,.40,.66,.12,C.Coral,-35), P(.30,.62,.06,.34,C.Steel,-35), P(.18,.70,.22,.12,C.Muted,-35) },

	coin = { P(.5,.5,.64,.64,C.Gold,45), P(.5,.5,.30,.30,C.Inset,45), P(.5,.5,.14,.14,C.Gold,45) },
	crystal = { P(.5,.5,.44,.44,C.Violet,45), P(.5,.5,.10,.74,C.Frost), P(.5,.5,.20,.20,C.Violet,45) },
	rank = { P(.5,.5,.52,.52,C.Teal), P(.5,.5,.52,.52,C.Teal,45), P(.5,.5,.18,.18,C.Frost,45) },
	emblem = { P(.5,.42,.64,.48,C.Teal), P(.5,.66,.44,.44,C.Teal,45), P(.5,.46,.12,.44,C.Frost) },
	sound = { P(.28,.5,.18,.28,C.Frost), P(.46,.5,.14,.56,C.Frost), P(.66,.5,.07,.30,C.Teal), P(.82,.5,.07,.56,C.Teal) },
	help = { P(.5,.18,.40,.12,C.Frost), P(.70,.32,.12,.28,C.Frost), P(.56,.48,.28,.12,C.Frost), P(.48,.60,.12,.18,C.Frost), P(.48,.84,.14,.14,C.Frost) },
	close = { P(.5,.5,.80,.14,C.Coral,45), P(.5,.5,.80,.14,C.Coral,-45) },
	crosshair = { P(.5,.18,.07,.28,C.Lime), P(.5,.82,.07,.28,C.Lime), P(.18,.5,.28,.07,C.Lime), P(.82,.5,.28,.07,C.Lime), P(.5,.5,.07,.07,C.Lime) },
	grenade = { P(.5,.60,.50,.56,C.Lime), P(.5,.26,.24,.14), P(.66,.24,.30,.07,C.Steel,30), P(.5,.60,.50,.06,C.Inset) },
	gasGrenade = { P(.5,.58,.40,.64,C.Gold), P(.5,.20,.22,.14), P(.5,.46,.40,.07,C.Inset), P(.5,.70,.40,.07,C.Inset) },
}

-- Смайлики: общее квадратное лицо, разные глаза и рот
local function face(color, features)
	local parts = { P(.5,.5,.86,.86,color) }
	for _, part in ipairs(features) do
		table.insert(parts, part)
	end
	return parts
end
local D = C.Inset
SHAPES.emote_happy = face(C.Gold, { P(.34,.38,.12,.14,D), P(.66,.38,.12,.14,D), P(.5,.70,.40,.10,D), P(.28,.63,.10,.10,D), P(.72,.63,.10,.10,D) })
SHAPES.emote_sad = face(C.Teal, { P(.34,.38,.12,.14,D), P(.66,.38,.12,.14,D), P(.5,.66,.40,.10,D), P(.28,.74,.10,.10,D), P(.72,.74,.10,.10,D) })
SHAPES.emote_angry = face(C.Coral, { P(.33,.32,.26,.08,D,25), P(.67,.32,.26,.08,D,-25), P(.34,.46,.10,.10,D), P(.66,.46,.10,.10,D), P(.5,.70,.38,.10,D) })
SHAPES.emote_wink = face(C.Gold, { P(.34,.38,.12,.14,D), P(.66,.39,.18,.06,D), P(.52,.68,.36,.10,D,-10) })
SHAPES.emote_wow = face(C.Frost, { P(.34,.36,.14,.16,D), P(.66,.36,.14,.16,D), P(.5,.68,.22,.24,D) })
SHAPES.emote_cool = face(C.Lime, { P(.5,.38,.72,.07,D), P(.32,.42,.24,.17,D), P(.68,.42,.24,.17,D), P(.54,.70,.34,.08,D,-8) })

-- Превью карт: фон, конструкции, пол
SHAPES.map_icedock = { P(.5,.5,1,1,C.Panel), P(.5,.86,1,.28,C.Teal), P(.28,.54,.36,.34,C.Muted), P(.72,.40,.05,.62,C.Gold), P(.60,.14,.42,.06,C.Gold) }
SHAPES.map_reactor = { P(.5,.5,1,1,C.Inset), P(.5,.48,.28,.70,C.PanelLight), P(.5,.48,.10,.54,C.Lime), P(.18,.62,.20,.40,C.Edge), P(.82,.62,.20,.40,C.Edge), P(.5,.92,1,.16,C.Muted) }
SHAPES.map_weather = { P(.5,.5,1,1,C.PanelLight), P(.5,.55,.06,.72,C.Steel), P(.5,.22,.44,.07,C.Steel), P(.70,.22,.14,.20,C.Coral,45), P(.22,.76,.34,.24,C.Panel), P(.5,.92,1,.16,C.Frost) }
SHAPES.map_drill = { P(.5,.5,1,1,C.Hull), P(.34,.48,.06,.78,C.Gold,14), P(.66,.48,.06,.78,C.Gold,-14), P(.5,.40,.30,.06,C.Gold), P(.5,.56,.08,.52,C.Steel), P(.5,.92,1,.16,C.Edge) }

-- Создаёт квадратный ImageLabel (для превью и оружия задайте aspect, например 2)
function AssetIds.create(key, parent, aspect)
	local id = AssetIds.Ids[key]
	assert(id ~= nil, "Неизвестный ключ ассета: " .. tostring(key))

	local image = Instance.new("ImageLabel")
	image.Name = key
	image.Size = UDim2.fromScale(1, 1)
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.BackgroundTransparency = 1
	image.ScaleType = Enum.ScaleType.Fit

	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = aspect or (string.sub(key, 1, 7) == "weapon_" and 2 or 1)
	ratio.Parent = image

	if id ~= 0 then
		image.Image = "rbxassetid://" .. id
	else
		for index, part in ipairs(SHAPES[key]) do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(part[1], part[2])
			f.Size = UDim2.fromScale(part[3], part[4])
			f.BackgroundColor3 = part[5]
			f.Rotation = part[6]
			f.BorderSizePixel = 0
			f.ZIndex = image.ZIndex + index
			f.Parent = image
		end
	end

	image.Parent = parent
	return image
end

return AssetIds