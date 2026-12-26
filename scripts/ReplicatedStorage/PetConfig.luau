-- ModuleScript с именем PetConfig -> ReplicatedStorage
local PetConfig = {}

-- загрузи pets_1.png ... pets_6.png и впиши сюда ID картинок по порядку
PetConfig.SHEETS = { 89007602745997, 135578141739290, 129017798913251, 132519801529015, 119894902671309, 129673595426311 }

-- ===== ЯЙЦО ЗА КАЖДЫЙ 5-Й УРОВЕНЬ =====
PetConfig.GIFT_EVERY = 5
-- веса из 1000: зелёные (9-16) вместе 75%, синие (17-24) 25%, лучшее синее 0.2%
PetConfig.GIFTS = {}
for i, weight in ipairs({ 160, 140, 120, 100, 90, 70, 50, 20, 80, 60, 45, 30, 18, 10, 5, 2 }) do
	PetConfig.GIFTS[i] = { eggId = 8 + i, weight = weight }
end

function PetConfig.rollGift()
	local roll = math.random(1000)
	for _, gift in ipairs(PetConfig.GIFTS) do
		roll -= gift.weight
		if roll <= 0 then
			return gift.eggId
		end
	end
end

-- ===== ИНКУБАТОР =====
PetConfig.SLOTS = 3
PetConfig.INCUBATOR_LEVEL = 7 -- с какого уровня открывается инкубатор
-- секунды по редкости: обычное, необычное, редкое, мифическое
PetConfig.HATCH_TIME = { 5 * 60, 25 * 60, 150 * 60, 10 * 60 * 60, 24 * 60 * 60 }

function PetConfig.hatchTime(eggId)
	return PetConfig.HATCH_TIME[math.min(5, (eggId - 1) // 8 + 1)]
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

-- ===== ЭКСКЛЮЗИВНЫЕ ВЕРСИИ =====
PetConfig.EXCLUSIVE_CHANCE = 3 -- процентов, что вылупившийся питомец будет эксклюзивным
PetConfig.EXCLUSIVE_COLOR = Color3.fromRGB(200, 120, 255)

-- у каждого питомца есть переливающийся двойник: id = обычный id + BASE_COUNT
local BASE_COUNT = #PetConfig.PETS
for id = 1, BASE_COUNT do
	local base = PetConfig.PETS[id]
	PetConfig.PETS[BASE_COUNT + id] = {
		id = BASE_COUNT + id, base = id, exclusive = true, name = base.name, eggId = base.eggId,
		chance = base.chance * PetConfig.EXCLUSIVE_CHANCE / 100,
	}
end

-- ===== БОЖЕСТВЕННЫЕ 3D ПИТОМЦЫ =====
-- добавлены ПОСЛЕ эксклюзивов, чтобы номера в старых сохранениях не сдвинулись
PetConfig.BASE_COUNT = BASE_COUNT
PetConfig.SECRET_CHANCE = 80 -- процентов; иначе красное яйцо оказывается пустым

for i, name in ipairs({ "Инфернальный феникс", "Багровый дракончик", "Огненный павлин", "Громовой волк", "Рубиновый лис",
	"Алый левиафан", "Лавовый голем", "Серафим-кот", "Демонёнок", "Король-лев" }) do
	local id = #PetConfig.PETS + 1
	local pet = { id = id, name = name, eggId = 32 + i, chance = PetConfig.SECRET_CHANCE, secret = i }
	PetConfig.PETS[id] = pet
	PetConfig.BY_EGG[32 + i] = { pet }
end

-- эксклюзивные божественные: сверкают и светятся (номера идут после обычных божественных)
PetConfig.SECRET_EXCLUSIVE_CHANCE = 3 -- процентов от вылупившихся
for i = 1, 10 do
	local normal = PetConfig.BY_EGG[32 + i][1]
	local id = #PetConfig.PETS + 1
	PetConfig.PETS[id] = {
		id = id, base = normal.id, exclusive = true, secret = i, name = normal.name, eggId = 32 + i,
		chance = PetConfig.SECRET_CHANCE * PetConfig.SECRET_EXCLUSIVE_CHANCE / 100,
	}
	normal.twin = id
end

-- ===== СМЕШАННЫЕ ЦВЕТА: фиолетовый эксклюзива + цвет редкости яйца =====
local function rarityColor(eggId)
	local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("EggConfig"))
	return Config.EGGS[eggId].rarity.color
end

-- средний оттенок: для одиночных рамок
function PetConfig.blend(eggId)
	return PetConfig.EXCLUSIVE_COLOR:Lerp(rarityColor(eggId), 0.5)
end

-- перелив фиолетовый -> редкость -> фиолетовый; light = насколько высветлить (0..1)
function PetConfig.palette(eggId, light)
	local white = Color3.new(1, 1, 1)
	local purple = PetConfig.EXCLUSIVE_COLOR:Lerp(white, light or 0)
	local rarity = rarityColor(eggId):Lerp(white, light or 0)
	local pink = Color3.fromRGB(255, 140, 225):Lerp(rarity, 0.35):Lerp(white, light or 0)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, purple),
		ColorSequenceKeypoint.new(0.3, rarity),
		ColorSequenceKeypoint.new(0.55, pink),
		ColorSequenceKeypoint.new(0.8, rarity:Lerp(white, 0.45)),
		ColorSequenceKeypoint.new(1, purple),
	})
end

-- покрасить рамку или надпись смешанным переливом (сам объект должен быть белым)
function PetConfig.paint(object, eggId, light)
	local gradient = Instance.new("UIGradient")
	gradient.Name = "ExclusiveTint"
	gradient.Rotation = 35
	gradient.Color = PetConfig.palette(eggId, light)
	gradient.Parent = object
	return gradient
end

-- перелив и искорки поверх картинки (работает на клиенте)
local function shimmer(image, eggId)
	local TweenService = game:GetService("TweenService")
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Exclusive"
	gradient.Color = PetConfig.palette(eggId, 0.3)
	gradient.Parent = image
	TweenService:Create(gradient, TweenInfo.new(2.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 }):Play()

	for i, spot in ipairs({ Vector2.new(0.16, 0.22), Vector2.new(0.86, 0.34), Vector2.new(0.28, 0.82) }) do
		local star = Instance.new("TextLabel")
		star.Name = "ExclusiveStar"
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(spot.X, spot.Y)
		star.Size = UDim2.fromScale(0, 0)
		star.BackgroundTransparency = 1
		star.Text = "✦"
		star.TextScaled = true
		star.TextColor3 = Color3.fromRGB(255, 250, 210)
		star.Parent = image
		TweenService:Create(star,
			TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.35),
			{ Size = UDim2.fromScale(0.28, 0.28), Rotation = 90 }):Play()
	end
end

function PetConfig.roll(eggId)
	local first = PetConfig.BY_EGG[eggId][1]
	if first.secret then
		if math.random() * 100 >= PetConfig.SECRET_CHANCE then return nil end
		return math.random() * 100 < PetConfig.SECRET_EXCLUSIVE_CHANCE and first.twin or first.id
	end
	local roll = math.random(100)
	for _, pet in ipairs(PetConfig.BY_EGG[eggId]) do
		roll -= pet.chance
		if roll <= 0 then
			if math.random() * 100 < PetConfig.EXCLUSIVE_CHANCE then
				return pet.id + BASE_COUNT
			end
			return pet.id
		end
	end
end

-- still = true: только картинка, без анимаций (для скрытых карточек)
function PetConfig.apply(image, id, still)
	for _, child in ipairs(image:GetChildren()) do
		if child.Name == "Exclusive" or child.Name == "ExclusiveStar" or child.Name == "Pet3D" then
			child:Destroy()
		end
	end
	if PetConfig.PETS[id].secret then
		local RedPets = require(game:GetService("ReplicatedStorage"):WaitForChild("RedPets"))
		image.Image = ""
		local pet = PetConfig.PETS[id]
		local view, _, rig = RedPets.viewport(pet.secret, image, pet.exclusive)
		view.ImageColor3 = image.ImageColor3 -- чёрный силуэт, пока питомец не открыт
		local connections = { image:GetPropertyChangedSignal("ImageColor3"):Connect(function()
			view.ImageColor3 = image.ImageColor3
		end) }
		if pet.exclusive and not still then -- сверкание (только на клиенте)
			table.insert(connections, game:GetService("RunService").RenderStepped:Connect(function()
				RedPets.pose(rig, CFrame.identity, os.clock())
			end))
		end
		view.Destroying:Connect(function()
			for _, connection in ipairs(connections) do connection:Disconnect() end
		end)
		return
	end
	if PetConfig.PETS[id].exclusive then
		if not still then shimmer(image, PetConfig.PETS[id].eggId) end
		id = PetConfig.PETS[id].base -- картинка та же, что у обычного
	end
	local sheet = PetConfig.SHEETS[(id - 1) // 16 + 1]
	local cell = (id - 1) % 16
	image.Image = sheet > 0 and ("rbxassetid://" .. string.format("%.0f", sheet)) or ""
	image.ImageRectSize = Vector2.new(256, 256)
	image.ImageRectOffset = Vector2.new((cell % 4) * 256, (cell // 4) * 256)
end

return PetConfig