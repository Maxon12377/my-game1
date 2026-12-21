--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- DAY / NIGHT CYCLE V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_14
-- Смена дня и ночи:
--   плавный рассвет, день, закат, ночь
--   включение уличных фонарей
--   изменение атмосферы (яркость, туман, фон)
--   атрибут Lighting.IsNight — по нему работают
--   ночные задания и ночной предмет
--==================================================
-- Цикл настраивается в CONFIG.CycleSeconds.
--==================================================

local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Toast = RS:WaitForChild("Remotes")
	:WaitForChild("ToastNotification")

--==================================================
-- НАСТРОЙКИ
--==================================================

local CONFIG = {

	-- Полный круг: 18 минут
	-- (день ~10 мин, ночь ~6 мин, переходы ~2 мин)

	CycleSeconds = 1080,

	-- Границы ночи по игровым часам

	NightFrom = 19,

	NightTo = 5,

}

--==================================================
-- КЛЮЧЕВЫЕ КАДРЫ АТМОСФЕРЫ
--==================================================

local function key(t, brightness, amb, out, fogEnd, fog)

	return {

		T = t,

		Brightness = brightness,

		Ambient = Color3.fromRGB(amb[1], amb[2], amb[3]),

		Outdoor = Color3.fromRGB(out[1], out[2], out[3]),

		FogEnd = fogEnd,

		FogColor = Color3.fromRGB(fog[1], fog[2], fog[3]),

	}

end

local KEYS = {

	-- Глубокая ночь

	key(0, 0.5, { 35, 38, 60 }, { 28, 32, 62 },

	700, { 14, 16, 30 }),

	-- Рассвет

	key(5, 1.0, { 72, 62, 80 }, { 96, 86, 102 },

	950, { 132, 116, 132 }),

	-- Утро

	key(7, 2.4, { 110, 110, 120 }, { 150, 150, 160 },

	1500, { 200, 205, 215 }),

	-- День (до начала заката)

	key(17, 2.4, { 110, 110, 120 }, { 150, 150, 160 },

	1500, { 200, 205, 215 }),

	-- Закат

	key(19, 1.2, { 96, 66, 62 }, { 152, 96, 76 },

	1100, { 192, 132, 102 }),

	-- Вечер

	key(21, 0.5, { 35, 38, 60 }, { 28, 32, 62 },

	700, { 14, 16, 30 }),

	-- Полночь (замыкает круг)

	key(24, 0.5, { 35, 38, 60 }, { 28, 32, 62 },

	700, { 14, 16, 30 }),

}

--==================================================
-- ПРИМЕНЕНИЕ АТМОСФЕРЫ
--==================================================

local function lerp(a, b, alpha)

	return a + (b - a) * alpha

end

local function lerpColor(a, b, alpha)

	return Color3.new(

		lerp(a.R, b.R, alpha),

		lerp(a.G, b.G, alpha),

		lerp(a.B, b.B, alpha)

	)

end

local function applyAtmosphere(clockTime)

	local before = KEYS[1]

	local after = KEYS[#KEYS]

	for index = 1, #KEYS - 1 do

		if clockTime >= KEYS[index].T
			and clockTime <= KEYS[index + 1].T then

			before = KEYS[index]

			after = KEYS[index + 1]

			break

		end

	end

	local span = after.T - before.T

	local alpha = span > 0

		and (clockTime - before.T) / span

		or 0

	Lighting.Brightness = lerp(

		before.Brightness,

		after.Brightness,

		alpha

	)

	Lighting.Ambient = lerpColor(

		before.Ambient,

		after.Ambient,

		alpha

	)

	Lighting.OutdoorAmbient = lerpColor(

		before.Outdoor,

		after.Outdoor,

		alpha

	)

	Lighting.FogEnd = lerp(

		before.FogEnd,

		after.FogEnd,

		alpha

	)

	Lighting.FogColor = lerpColor(

		before.FogColor,

		after.FogColor,

		alpha

	)

end

local function isNight(clockTime)

	return clockTime >= CONFIG.NightFrom

		or clockTime < CONFIG.NightTo

end

--==================================================
-- УЛИЧНЫЕ ФОНАРИ (Stage14.Lamps)
--==================================================

local function setLampsEnabled(night)

	local stage14 = workspace:FindFirstChild("Stage14")

	local lamps = stage14
		and stage14:FindFirstChild("Lamps")

	if not lamps then

		return

	end

	for _, lamp in ipairs(lamps:GetChildren()) do

		local bulb = lamp:FindFirstChild("Bulb")

		if bulb then

			bulb.Material = night
				and Enum.Material.Neon
				or Enum.Material.Plastic

			local light = bulb:FindFirstChild(
				"LampLight"
			)

			if light then

				light.Enabled = night

			end

		end

	end

end

--==================================================
-- ГЛАВНЫЙ ЦИКЛ
--==================================================

local clockTime = Lighting.ClockTime

local wasNight = isNight(clockTime)

-- Сразу применяем текущее состояние

applyAtmosphere(clockTime)

Lighting:SetAttribute("IsNight", wasNight)

setLampsEnabled(wasNight)

local stepSeconds = 0.5

local speed = 24 / CONFIG.CycleSeconds

task.spawn(function()

	while true do

		task.wait(stepSeconds)

		clockTime = (clockTime + stepSeconds * speed)
			% 24

		Lighting.ClockTime = clockTime

		applyAtmosphere(clockTime)

		local night = isNight(clockTime)

		-- Фонари применяем каждый тик: если скрипт
		-- WorldBuilder запустился позже, они всё
		-- равно включатся вовремя

		setLampsEnabled(night)

		if night ~= wasNight then

			wasNight = night

			Lighting:SetAttribute("IsNight", night)

			if night then

				Toast:FireAllClients(

					"НОЧЬ НАСТУПИЛА: подвал, лазеры "

						.. "и ночные задания ждут",

					"Info"

				)

			end

		end

	end

end)

--==================================================
-- ЗАПУСК
--==================================================

local cycleMin = math.floor(CONFIG.CycleSeconds / 60)

print("==========================================")

print("✅ DAY / NIGHT CYCLE ЗАПУЩЕН")

print("✅ Длительность цикла:", cycleMin, "минут")

print("✅ Ночь:", CONFIG.NightFrom .. ":00 - "

	.. CONFIG.NightTo .. ":00")

print("✅ Исходное состояние:",
	wasNight and "НОЧЬ" or "ДЕНЬ")

print("==========================================")