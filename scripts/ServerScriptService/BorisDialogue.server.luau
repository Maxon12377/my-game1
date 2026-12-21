--==================================================
-- CRAZY NEIGHBOR
-- BORIS DIALOGUE V1
-- Смешные реплики Бориса
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local NPC = workspace:WaitForChild("Neighbor")

local Head = NPC:WaitForChild("Head")

local Root = NPC:WaitForChild("HumanoidRootPart")

local LootConfig = require(
	RS:WaitForChild("Modules"):WaitForChild("LootConfig")
)

local random = Random.new()

--==================================================
-- РЕПЛИКИ
--==================================================

local PHRASES = {

	Patrol = {

		"Хорошо-то как... Тишина!",

		"Где мои тапочки?",

		"Надо бы чайку попить.",

		"Что-то подозрительно тихо...",

		"Сегодня точно никто не залезет!",

		"Так... Где моя скалка?",

		"Мой дом — моя крепость!",

		"Хоть бы денёк без воришек.",

		"Надо проверить гараж.",

		"Куда я дел пульт?!",

		"Ох, спина моя...",

		"Так и знал, что надо ставить сигнализацию!",

	},

	Chase = {

		"А НУ СТОЯТЬ!",

		"ТЫ ОБУВЬ СНЯЛ?!",

		"ОПЯТЬ ТЫ?!",

		"Я ТЕБЯ ВИЖУ!",

		"КУДА ПОБЕЖАЛ?!",

		"СТОЙ, МЕЛКИЙ!",

		"ЭТО МОЯ СОБСТВЕННОСТЬ!",

		"СЕЙЧАС ДОГОНЮ!",

		"ТЫ ОПЯТЬ В МОЁМ ДВОРЕ?!",

		"Я ВСЁ ВИДЕЛ!",

		"ТЫ К КОМУ ПРИШЁЛ?!",

		"ЩАС КАК ДАМ СКАЛКОЙ!",

	},

	ChaseLoot = {

		"ПОЛОЖИ ОБРАТНО!",

		"ЭТО ВООБЩЕ-ТО МОЁ!",

		"Я ЗА ЭТО ДЕНЬГИ ПЛАТИЛ!",

		"ВЕРНИ МОИ ВЕЩИ!",

		"ТЫ ЧТО ТАМ ТАЩИШЬ?!",

		"У МЕНЯ И ТАК НИЧЕГО НЕ ОСТАЛОСЬ!",

		"РУКИ ОТ МОЕГО ДОБРА!",

		"НЕСИ ОБРАТНО, Я СКАЗАЛ!",

	},

	Search = {

		"Куда он делся?",

		"Я же точно кого-то видел...",

		"Надо бы очки купить.",

		"Показалось, наверное...",

		"Выходи, я всё видел!",

		"Ну и где ты спрятался?",

		"Что там шуршит?",

		"Кто здесь?!",

		"Подозрительно...",

		"Ты от меня не спрячешься!",

	},

	Investigate = {

		"ОПЯТЬ ЭТОТ БУДИЛЬНИК!",

		"Я ЖЕ ЕГО ВЫКЛЮЧАЛ!",

		"ДА КТО ТАМ ЗВОНИТ?!",

		"Мне уже пора на работу?!",

		"Я ЕЩЁ ПЯТЬ МИНУТОЧЕК!",

		"ГДЕ ЭТА ШТУКА?!",

	},

	Stunned = {

		"МОЯ СПИНААА!",

		"АААААААА!",

		"НЕНАВИЖУ БАНАНЫ!",

		"КТО ТУТ НАМУСОРИЛ?!",

		"ВЫЗОВИТЕ МНЕ МАССАЖИСТА!",

		"МИНУС ПОЯСНИЦА!",

		"Я НЕ ПАДАЛ! Я ПРИЛЁГ!",

		"КАК ЖЕ СКОЛЬЗКО!",

	},

	Attack = {

		"ПОПАЛСЯ!",

		"ВОТ ТЫ ГДЕ!",

		"ДОБЕГАЛСЯ?!",

		"Я ЖЕ ПРЕДУПРЕЖДАЛ!",

		"БЫСТРО ДОМОЙ!",

		"ЭТО ТЕБЕ НЕ СУПЕРМАРКЕТ!",

		"БОЛЬШЕ НЕ ПРИХОДИ!",

		"СКАЛКА ПОБЕЖДАЕТ!",

	},

	Angry = {

		"ВСЁ! ТЕРПЕНИЕ ЛОПНУЛО!",

		"ТЕПЕРЬ Я СЕРЬЁЗНО!",

		"ВКЛЮЧАЮ ТУРБОТАПОЧКИ!",

		"ТЫ МЕНЯ РАЗОЗЛИЛ!",

		"СЕЙЧАС БУДЕТ БЫСТРО!",

		"РЕЖИМ БАТИ АКТИВИРОВАН!",

	},

	GoldenToilet = {

		"ТОЛЬКО НЕ МОЙ ТРОН!",

		"А МНЕ ТЕПЕРЬ КУДА?!",

		"Я ЗА НЕГО КРЕДИТ ПЛАЧУ!",

		"ЭТО СЕМЕЙНАЯ РЕЛИКВИЯ!",

		"ВЕРНИ УНИТАЗ НЕМЕДЛЕННО!",

	},

	OldTV = {

		"Я ЕЩЁ СЕРИАЛ НЕ ДОСМОТРЕЛ!",

		"ТАМ ФУТБОЛ НАЧИНАЕТСЯ!",

		"ВЕРНИ ТЕЛЕВИЗОР!",

		"ХОТЯ БЫ ПУЛЬТ ОСТАВЬ!",

	},

	GamingPC = {

		"ТАМ МОИ СОХРАНЕНИЯ!",

		"Я ЕЩЁ НЕ ДОИГРАЛ!",

		"ТОЛЬКО НЕ КОМПЬЮТЕР!",

		"ТАМ ВСЯ МОЯ ЖИЗНЬ!",

	},

	Microwave = {

		"ТАМ МОИ ПЕЛЬМЕНИ!",

		"Я ОБЕД РАЗОГРЕВАЛ!",

		"ОСТАВЬ МИКРОВОЛНОВКУ!",

	},

	ElectricGuitar = {

		"Я ЖЕ БУДУЩАЯ РОК-ЗВЕЗДА!",

		"ВЕРНИ МОЮ ГИТАРУ!",

		"Я ЕЩЁ АККОРДЫ НЕ ВЫУЧИЛ!",

	},

	SecretSuitcase = {

		"ТЫ ЭТОГО НЕ ВИДЕЛ!",

		"ЧЕМОДАН НЕ ОТКРЫВАЙ!",

		"ТАМ МОЯ ЗАНАЧКА!",

	},

	OldTire = {

		"Я НА НЕЙ ЕЩЁ ЕЗДИТЬ СОБИРАЛСЯ!",

		"ДАЖЕ ПОКРЫШКУ УТАЩИЛ!",

	},

	GardenGnome = {

		"ВЕРНИ ГЕННАДИЯ!",

		"ОН ЖЕ ЧЛЕН СЕМЬИ!",

	},

	CoffeeMachine = {

		"А КОФЕ МНЕ КТО СДЕЛАЕТ?!",

		"БЕЗ КОФЕ Я ЕЩЁ ЗЛЕЕ!",

	},

}

--==================================================
-- ЦВЕТА РЕПЛИК
--==================================================

local COLORS = {

	Patrol = Color3.fromRGB(220, 235, 255),

	Chase = Color3.fromRGB(255, 93, 79),

	ChaseLoot = Color3.fromRGB(255, 132, 65),

	Search = Color3.fromRGB(255, 212, 66),

	Investigate = Color3.fromRGB(98, 194, 255),

	Stunned = Color3.fromRGB(255, 229, 65),

	Attack = Color3.fromRGB(255, 80, 80),

	Angry = Color3.fromRGB(255, 42, 42),

}

--==================================================
-- СОЗДАНИЕ ОБЛАЧКА
--==================================================

local old = Head:FindFirstChild("BorisDialogue")

if old then
	old:Destroy()
end

local gui = Instance.new("BillboardGui")

gui.Name = "BorisDialogue"

gui.Adornee = Head

gui.Size = UDim2.fromOffset(286, 93)

gui.StudsOffsetWorldSpace = Vector3.new(0, 5.3, 0)

gui.MaxDistance = 72

gui.AlwaysOnTop = false

gui.LightInfluence = 0

gui.Enabled = false

gui.Parent = Head

local frame = Instance.new("Frame")

frame.Name = "Bubble"

frame.AnchorPoint = Vector2.new(0.5, 0.5)

frame.Position = UDim2.fromScale(0.5, 0.45)

frame.Size = UDim2.fromScale(0.94, 0.78)

frame.BackgroundColor3 = Color3.fromRGB(255, 252, 242)

frame.BorderSizePixel = 0

frame.Parent = gui

local corner = Instance.new("UICorner")

corner.CornerRadius = UDim.new(0, 17)

corner.Parent = frame

local border = Instance.new("UIStroke")

border.Thickness = 3

border.Color = Color3.fromRGB(26, 27, 36)

border.Parent = frame

local scale = Instance.new("UIScale")

scale.Scale = 1

scale.Parent = frame

local tail = Instance.new("Frame")

tail.AnchorPoint = Vector2.new(0.5, 0.5)

tail.Position = UDim2.fromScale(0.5, 0.95)

tail.Size = UDim2.fromOffset(19, 19)

tail.Rotation = 45

tail.BackgroundColor3 = frame.BackgroundColor3

tail.BorderSizePixel = 0

tail.Parent = frame

local title = Instance.new("TextLabel")

title.Name = "Title"

title.Position = UDim2.fromOffset(7, 3)

title.Size = UDim2.new(1, -14, 0, 19)

title.BackgroundTransparency = 1

title.Text = "ДЯДЯ БОРИС"

title.Font = Enum.Font.GothamBlack

title.TextSize = 13

title.TextColor3 = Color3.fromRGB(203, 58, 43)

title.Parent = frame

local message = Instance.new("TextLabel")

message.Name = "Message"

message.Position = UDim2.fromOffset(10, 21)

message.Size = UDim2.new(1, -20, 1, -28)

message.BackgroundTransparency = 1

message.Text = ""

message.Font = Enum.Font.GothamBlack

message.TextWrapped = true

message.TextScaled = true

message.TextColor3 = Color3.fromRGB(27, 30, 42)

message.Parent = frame

local maxText = Instance.new("UITextSizeConstraint")

maxText.MinTextSize = 10

maxText.MaxTextSize = 19

maxText.Parent = message

--==================================================
-- ЛОГИКА РЕПЛИК
--==================================================

local version = 0

local lastPhrase = ""

local lastSpeak = -math.huge

local lastSpecial = -math.huge

local function choosePhrase(category)

	local list = PHRASES[category]

	if not list or #list == 0 then
		return nil
	end

	local result = list[random:NextInteger(1, #list)]

	if #list > 1 then

		for _ = 1, 4 do

			if result ~= lastPhrase then
				break
			end

			result = list[random:NextInteger(1, #list)]

		end

	end

	return result

end

local function speak(category, force, duration)

	local now = os.clock()

	if not force and now - lastSpeak < 4 then
		return
	end

	local phrase = choosePhrase(category)

	if not phrase then
		return
	end

	version += 1

	local token = version

	lastSpeak = now

	lastPhrase = phrase

	message.Text = phrase

	border.Color = COLORS[category]
		or COLORS.ChaseLoot

	gui.Enabled = true

	scale.Scale = 0.2

	TweenService:Create(

		scale,

		TweenInfo.new(

			0.3,

			Enum.EasingStyle.Back,

			Enum.EasingDirection.Out

		),

		{Scale = 1}

	):Play()

	task.delay(duration or 3.1, function()

		if version ~= token then
			return
		end

		TweenService:Create(

			scale,

			TweenInfo.new(0.2),

			{Scale = 0.1}

		):Play()

		task.delay(0.21, function()

			if version == token then

				gui.Enabled = false

			end

		end)

	end)

end

--==================================================
-- ОПРЕДЕЛЕНИЕ ДОБЫЧИ
--==================================================

local function getTarget()

	local id = NPC:GetAttribute("TargetUserId")

	if typeof(id) ~= "number" or id == 0 then
		return nil
	end

	return Players:GetPlayerByUserId(id)

end

local function getSpecialLoot(player)

	local character = player and player.Character

	if not character then
		return nil
	end

	local bestId = nil

	local bestPrice = -1

	for _, model in ipairs(character:GetChildren()) do

		if model:IsA("Model") and model.PrimaryPart then

			local item = LootConfig.Items[model.Name]

			local weld = model.PrimaryPart:FindFirstChild(
				"CarryWeld"
			)

			if item and weld and PHRASES[model.Name] then

				if item.Price > bestPrice then

					bestPrice = item.Price

					bestId = model.Name

				end

			end

		end

	end

	return bestId

end

local function chasePhrase()

	local target = getTarget()

	local special = getSpecialLoot(target)

	if special and random:NextNumber() < 0.78 then

		lastSpecial = os.clock()

		speak(special, true, 3.3)

	elseif target
		and (target:GetAttribute("CarryCount") or 0) > 0 then

		speak("ChaseLoot", true)

	else

		speak("Chase", true)

	end

end

--==================================================
-- РЕАКЦИЯ НА СОСТОЯНИЯ БОРИСА
--==================================================

NPC:GetAttributeChangedSignal("State"):Connect(function()

	local state = NPC:GetAttribute("State")

	if state == "Chase" then

		chasePhrase()

	elseif state == "Search" then

		speak("Search", false)

	elseif state == "Investigate" then

		speak("Investigate", true)

	elseif state == "Stunned" then

		speak("Stunned", true, 3.3)

	elseif state == "Attack" then

		speak("Attack", true, 2.7)

	end

end)

NPC:GetAttributeChangedSignal("Angry"):Connect(function()

	if NPC:GetAttribute("Angry") == true then

		speak("Angry", true, 3)

	end

end)

--==================================================
-- РЕАКЦИЯ НА КРАЖУ ВО ВРЕМЯ ПОГОНИ
--==================================================

local playerConnections = {}

local function setupPlayer(player)

	if playerConnections[player] then
		return
	end

	local oldCount = player:GetAttribute(
		"CarryCount"
	) or 0

	playerConnections[player] =
		player:GetAttributeChangedSignal(
			"CarryCount"
		):Connect(function()

		local count = player:GetAttribute(
			"CarryCount"
		) or 0

		local increased = count > oldCount

		oldCount = count

		if not increased then
			return
		end

		if NPC:GetAttribute("State") ~= "Chase" then
			return
		end

		if getTarget() ~= player then
			return
		end

		if os.clock() - lastSpecial < 3 then
			return
		end

		task.defer(function()

			local special = getSpecialLoot(player)

			if special
				and getTarget() == player
				and NPC:GetAttribute("State") == "Chase" then

				lastSpecial = os.clock()

				speak(special, true, 3.4)

			end

		end)

	end)

end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do

	setupPlayer(player)

end

Players.PlayerRemoving:Connect(function(player)

	local connection = playerConnections[player]

	if connection then

		connection:Disconnect()

	end

	playerConnections[player] = nil

end)

--==================================================
-- СЛУЧАЙНЫЕ РЕПЛИКИ ВО ВРЕМЯ ПАТРУЛЯ
--==================================================

task.spawn(function()

	while NPC.Parent do

		task.wait(random:NextNumber(13, 24))

		local state = NPC:GetAttribute("State")

		if state == "Patrol" then

			local nearby = false

			for _, player in ipairs(Players:GetPlayers()) do

				local character = player.Character

				local root = character
					and character:FindFirstChild("HumanoidRootPart")

				if root
					and (root.Position - Root.Position).Magnitude < 65 then

					nearby = true

					break

				end

			end

			if nearby then

				speak("Patrol", false, 3.5)

			end

		elseif state == "Chase" then

			if NPC:GetAttribute("Angry") then

				speak("Angry", false)

			else

				speak("ChaseLoot", false)

			end

		end

	end

end)

print("[BorisDialogue] Реплики Бориса активированы")