--==================================================
-- GARAGE STYLES CONFIG V1
--==================================================

local Config = {}

Config.Styles = {

	Classic = {

		Name = "CLASSIC",

		Description = "Стандартное оформление",

		Color = Color3.fromRGB(153, 168, 194),

		Accent = Color3.fromRGB(218, 230, 255),

		RequiredPass = nil,

	},

	Midnight = {

		Name = "MIDNIGHT",

		Description = "Ночной гараж",

		Color = Color3.fromRGB(26, 34, 57),

		Accent = Color3.fromRGB(104, 140, 255),

		RequiredPass = "CustomGarage",

	},

	Cyber = {

		Name = "CYBER",

		Description = "Киберпанк",

		Color = Color3.fromRGB(15, 91, 147),

		Accent = Color3.fromRGB(59, 237, 255),

		RequiredPass = "CustomGarage",

	},

	Toxic = {

		Name = "TOXIC",

		Description = "Ядовитый стиль",

		Color = Color3.fromRGB(52, 115, 45),

		Accent = Color3.fromRGB(151, 255, 49),

		RequiredPass = "CustomGarage",

	},

	Cherry = {

		Name = "CHERRY",

		Description = "Вишнёвый стиль",

		Color = Color3.fromRGB(202, 64, 128),

		Accent = Color3.fromRGB(255, 163, 214),

		RequiredPass = "CustomGarage",

	},

	Inferno = {

		Name = "INFERNO",

		Description = "Огненный гараж",

		Color = Color3.fromRGB(175, 52, 26),

		Accent = Color3.fromRGB(255, 144, 45),

		RequiredPass = "CustomGarage",

	},

	Royal = {

		Name = "ROYAL",

		Description = "Королевский стиль",

		Color = Color3.fromRGB(95, 48, 169),

		Accent = Color3.fromRGB(208, 130, 255),

		RequiredPass = "CustomGarage",

	},

	Ice = {

		Name = "ICE",

		Description = "Ледяной гараж",

		Color = Color3.fromRGB(134, 190, 219),

		Accent = Color3.fromRGB(218, 254, 255),

		RequiredPass = "CustomGarage",

	},

	Golden = {

		Name = "GOLDEN VIP",

		Description = "Эксклюзив VIP",

		Color = Color3.fromRGB(191, 130, 33),

		Accent = Color3.fromRGB(255, 222, 89),

		RequiredPass = "VIP",

	},

	Rainbow = {

		Name = "RAINBOW",

		Description = "Радужные огни",

		Color = Color3.fromRGB(74, 50, 135),

		Accent = Color3.fromRGB(255, 88, 179),

		RequiredPass = "CustomGarage",

		Rainbow = true,

	},

}

Config.Order = {

	"Classic",

	"Midnight",

	"Cyber",

	"Toxic",

	"Cherry",

	"Inferno",

	"Royal",

	"Ice",

	"Golden",

	"Rainbow",

}

function Config.GetStyle(id)

	if typeof(id) ~= "string" then
		return nil
	end

	return Config.Styles[id]

end

function Config.CanUse(player, id)

	local style = Config.GetStyle(id)

	if not style then
		return false
	end

	if not style.RequiredPass then
		return true
	end

	return player:GetAttribute(
		"Premium_" .. style.RequiredPass
	) == true

end

return Config