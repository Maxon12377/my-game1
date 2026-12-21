--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- REWARDS INTERFACE V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_12
-- Клиентский интерфейс наград:
--   ЕЖЕДНЕВНЫЕ / ЗА ВРЕМЯ / ЗАДАНИЯ / ДОСТИЖЕНИЯ
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer

local playerGui = player:WaitForChild("PlayerGui")

local Modules = RS:WaitForChild("Modules")

local Config = require(
	Modules:WaitForChild("RewardsConfig")
)

local Remotes = RS:WaitForChild("Remotes")

local UpdateRewards = Remotes:WaitForChild("UpdateRewards")

local ClaimReward = Remotes:WaitForChild("ClaimReward")

local SelectTitle = Remotes:WaitForChild("SelectTitle")

local Toast = Remotes:WaitForChild("ToastNotification")

--==================================================
-- ЦВЕТА
--==================================================

local C = {

	Background = Color3.fromRGB(18, 24, 40),

	Panel = Color3.fromRGB(30, 40, 62),

	Card = Color3.fromRGB(40, 51, 76),

	Border = Color3.fromRGB(81, 102, 142),

	White = Color3.fromRGB(255, 255, 255),

	Muted = Color3.fromRGB(178, 192, 222),

	Green = Color3.fromRGB(65, 244, 142),

	Red = Color3.fromRGB(255, 79, 88),

	Yellow = Color3.fromRGB(255, 213, 67),

	Orange = Color3.fromRGB(255, 149, 59),

	Blue = Color3.fromRGB(74, 197, 255),

	Purple = Color3.fromRGB(201, 112, 255),

	Pink = Color3.fromRGB(255, 104, 196),

}

local CONFETTI_COLORS = {

	C.Green, C.Yellow, C.Orange,

	C.Blue, C.Purple, C.Pink,

}

--==================================================
-- СОСТОЯНИЕ
--==================================================

local state = nil

local opened = false

local selectedTab = 1

-- Данные коллекции (этап 13)

local collectionData = { ids = {}, total = 0 }

local ProgressSync = Remotes:WaitForChild("ProgressSync")

local LootConfig = require(
	Modules:WaitForChild("LootConfig")
)

local awaitingClaim = false

local animationVersion = 0

local targetScale = 1

local tickSubscribers = {}

--==================================================
-- СОЗДАНИЕ ОБЪЕКТОВ
--==================================================

local function new(className, parent, properties)

	local object = Instance.new(className)

	for key, value in pairs(properties or {}) do

		object[key] = value

	end

	object.Parent = parent

	return object

end

local function round(parent, radius)

	return new("UICorner", parent, {

		CornerRadius = UDim.new(0, radius),

	})

end

local function stroke(parent, color, thickness)

	return new("UIStroke", parent, {

		Color = color,

		Thickness = thickness,

		Transparency = 0.15,

		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,

	})

end

local function gradient(parent, top, bottom, rotation)

	return new("UIGradient", parent, {

		Color = ColorSequence.new(top, bottom),

		Rotation = rotation or 90,

	})

end

local function tween(object, duration, properties, style)

	local animation = TweenService:Create(

		object,

		TweenInfo.new(

			duration,

			style or Enum.EasingStyle.Quint,

			Enum.EasingDirection.Out

		),

		properties

	)

	animation:Play()

	return animation

end

local function label(
	parent,
	content,
	position,
	size,
	fontSize,
	color
)

	return new("TextLabel", parent, {

		Position = position,

		Size = size,

		BackgroundTransparency = 1,

		Text = content,

		TextSize = fontSize,

		TextColor3 = color or C.White,

		Font = Enum.Font.GothamBlack,

		TextWrapped = true,

	})

end

local function button(parent, content, position, size, color)

	local object = new("TextButton", parent, {

		Position = position,

		Size = size,

		BackgroundColor3 = color,

		BorderSizePixel = 0,

		Text = content,

		TextColor3 = C.White,

		TextSize = 16,

		Font = Enum.Font.GothamBlack,

		AutoButtonColor = false,

	})

	round(object, 10)

	local scale = new("UIScale", object, {

		Scale = 1,

	})

	object.MouseEnter:Connect(function()

		if not UIS.TouchEnabled then

			tween(scale, 0.15, {Scale = 1.03})

		end

	end)

	object.MouseLeave:Connect(function()

		tween(scale, 0.15, {Scale = 1})

	end)

	object.Activated:Connect(function()

		scale.Scale = 0.95

		tween(

			scale,

			0.22,

			{Scale = 1},

			Enum.EasingStyle.Back

		)

	end)

	return object

end

local function formatTime(seconds)

	seconds = math.max(0, math.floor(seconds))

	local hours = math.floor(seconds / 3600)

	local minutes = math.floor((seconds % 3600) / 60)

	local secs = seconds % 60

	return string.format(

		"%02d:%02d:%02d",

		hours,

		minutes,

		secs

	)

end

local function countdownText()

	if not state then

		return "ЗАГРУЗКА..."

	end

	return "СБРОС ЧЕРЕЗ "
		.. formatTime(state.DayEndsAt - os.time())

end

--==================================================
-- ИНТЕРФЕЙС
--==================================================

local old = playerGui:FindFirstChild(
	"RewardsInterface"
)

if old then

	old:Destroy()

end

local screen = new("ScreenGui", playerGui, {

	Name = "RewardsInterface",

	ResetOnSpawn = false,

	IgnoreGuiInset = false,

	DisplayOrder = 55,

	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,

})

--==================================================
-- КНОПКА НАГРАД
--==================================================

local launcher = new("TextButton", screen, {

	Name = "OpenRewards",

	AnchorPoint = Vector2.new(1, 0.5),

	Position = UDim2.new(1, -19, 0.31, 0),

	Size = UDim2.fromOffset(190, 64),

	BackgroundColor3 = C.White,

	BorderSizePixel = 0,

	Text = "",

	AutoButtonColor = false,

	ClipsDescendants = true,

})

round(launcher, 16)

stroke(launcher, C.Yellow, 3)

gradient(

	launcher,

	Color3.fromRGB(40, 160, 120),

	Color3.fromRGB(16, 90, 70),

	90

)

local launcherScale = new("UIScale", launcher, {

	Scale = 1,

})

local giftIcon = new("Frame", launcher, {

	Position = UDim2.fromOffset(14, 17),

	Size = UDim2.fromOffset(30, 30),

	BackgroundColor3 = C.Yellow,

	BorderSizePixel = 0,

})

round(giftIcon, 8)

new("Frame", giftIcon, {

	Position = UDim2.fromOffset(13, 0),

	Size = UDim2.fromOffset(4, 30),

	BackgroundColor3 = C.Background,

	BorderSizePixel = 0,

})

new("Frame", giftIcon, {

	Position = UDim2.fromOffset(0, 13),

	Size = UDim2.fromOffset(30, 4),

	BackgroundColor3 = C.Background,

	BorderSizePixel = 0,

})

local launcherTitle = label(

	launcher,

	"НАГРАДЫ",

	UDim2.fromOffset(52, 8),

	UDim2.fromOffset(132, 28),

	20,

	C.Yellow

)

launcherTitle.TextXAlignment = Enum.TextXAlignment.Left

local launcherSub = label(

	launcher,

	"ПОДАРКИ КАЖДЫЙ ДЕНЬ",

	UDim2.fromOffset(52, 35),

	UDim2.fromOffset(132, 20),

	11,

	C.White

)

launcherSub.TextXAlignment = Enum.TextXAlignment.Left

-- Индикатор доступных наград

local badge = new("Frame", launcher, {

	Name = "Badge",

	AnchorPoint = Vector2.new(1, 0),

	Position = UDim2.new(1, -6, 0, 5),

	Size = UDim2.fromOffset(30, 22),

	BackgroundColor3 = C.Green,

	BorderSizePixel = 0,

	Visible = false,

	ZIndex = 3,

})

round(badge, 11)

local badgeText = label(

	badge,

	"0",

	UDim2.fromScale(0, 0),

	UDim2.fromScale(1, 1),

	13,

	Color3.fromRGB(8, 40, 24)

)

badgeText.ZIndex = 4

--==================================================
-- ЗАТЕМНЕНИЕ И ОКНО
--==================================================

local overlay = new("TextButton", screen, {

	Name = "Overlay",

	Size = UDim2.fromScale(1, 1),

	BackgroundColor3 = Color3.fromRGB(5, 8, 18),

	BackgroundTransparency = 1,

	BorderSizePixel = 0,

	Text = "",

	AutoButtonColor = false,

	Visible = false,

	ZIndex = 5,

})

local window = new("Frame", screen, {

	Name = "RewardsWindow",

	AnchorPoint = Vector2.new(0.5, 0.5),

	Position = UDim2.fromScale(0.5, 0.5),

	Size = UDim2.fromOffset(900, 630),

	BackgroundColor3 = C.Background,

	BorderSizePixel = 0,

	Visible = false,

	Active = true,

	ZIndex = 6,

})

round(window, 25)

stroke(window, C.Yellow, 3)

local windowScale = new("UIScale", window, {

	Scale = 1,

})

--==================================================
-- ШАПКА ОКНА
--==================================================

local header = new("Frame", window, {

	Position = UDim2.fromOffset(10, 10),

	Size = UDim2.fromOffset(880, 94),

	BackgroundColor3 = C.White,

	BorderSizePixel = 0,

})

round(header, 19)

gradient(

	header,

	Color3.fromRGB(28, 130, 100),

	Color3.fromRGB(20, 60, 60),

	15

)

local title = label(

	header,

	"НАГРАДЫ",

	UDim2.fromOffset(23, 9),

	UDim2.fromOffset(400, 45),

	34,

	C.Yellow

)

title.TextXAlignment = Enum.TextXAlignment.Left
title.TextStrokeTransparency = 0.65

local subtitle = label(

	header,

	"ПОДАРКИ, ЗАДАНИЯ И ТИТУЛЫ",

	UDim2.fromOffset(25, 54),

	UDim2.fromOffset(430, 24),

	14,

	C.White

)

subtitle.TextXAlignment = Enum.TextXAlignment.Left

local headerCountdown = label(

	header,

	"СБРОС ЧЕРЕЗ --:--:--",

	UDim2.fromOffset(460, 34),

	UDim2.fromOffset(330, 30),

	17,

	C.Yellow

)

headerCountdown.TextXAlignment = Enum.TextXAlignment.Right

local closeButton = button(

	header,

	"X",

	UDim2.fromOffset(810, 19),

	UDim2.fromOffset(54, 54),

	C.Red

)

closeButton.TextSize = 23

stroke(closeButton, Color3.fromRGB(255, 142, 153), 2)

--==================================================
-- ВКЛАДКИ
--==================================================

local TAB_NAMES = {

	"ЕЖЕДНЕВНЫЕ",

	"ЗА ВРЕМЯ",

	"ЗАДАНИЯ",

	"ДОСТИЖЕНИЯ",

	"КОЛЛЕКЦИЯ",

}

local tabs = new("Frame", window, {

	Position = UDim2.fromOffset(19, 117),

	Size = UDim2.fromOffset(862, 47),

	BackgroundTransparency = 1,

})

local tabButtons = {}

for index, name in ipairs(TAB_NAMES) do

	local tab = button(

		tabs,

		name,

		UDim2.fromOffset((index - 1) * 172, 0),

		UDim2.fromOffset(166, 45),

		C.Panel

	)

	tab.TextSize = 15

	tabButtons[index] = tab

end

local content = new("Frame", window, {

	Name = "Content",

	Position = UDim2.fromOffset(17, 172),

	Size = UDim2.fromOffset(866, 440),

	BackgroundColor3 = C.Panel,

	BorderSizePixel = 0,

	ClipsDescendants = true,

})

round(content, 16)

local footer = label(

	window,

	"НАГРАДЫ ВЫДАЮТСЯ И ХРАНЯТСЯ ТОЛЬКО НА СЕРВЕРЕ",

	UDim2.fromOffset(20, 600),

	UDim2.fromOffset(860, 24),

	12,

	C.Muted

)

--==================================================
-- ЗВУК И КОНФЕТТИ
--==================================================

local ping = new("Sound", SoundService, {

	Name = "RewardsPing",

	SoundId = "rbxasset://sounds/electronicpingshort.wav",

	Volume = 0.6,

})

local function celebrate()

	ping:Play()

	for _ = 1, 26 do

		local size = math.random(6, 12)

		local piece = new("Frame", window, {

			Size = UDim2.fromOffset(size, size),

			Position = UDim2.fromOffset(

				math.random(40, 840),

				-16

			),

			BackgroundColor3 = CONFETTI_COLORS[
			math.random(#CONFETTI_COLORS)
			],

			BorderSizePixel = 0,

			Rotation = math.random(0, 360),

			ZIndex = 50,

		})

		round(piece, 3)

		local fallY = math.random(360, 640)

		local fallX = math.random(-130, 130)

		local baseX = piece.Position.X.Offset

		tween(

			piece,

			math.random(9, 16) / 10,

			{

				Position = UDim2.fromOffset(

					baseX + fallX,

					fallY

				),

				Rotation = math.random(180, 720),

			},

			Enum.EasingStyle.Linear

		)

		task.delay(1.9, function()

			if piece.Parent then

				piece:Destroy()

			end

		end)

	end

end

--==================================================
-- 3D ПОДАРОЧНАЯ КОРОБКА
--==================================================

local function buildGiftBox(viewport)

	local world = new("WorldModel", viewport, {})

	local camera = new("Camera", world, {

		FieldOfView = 34,

	})

	camera.CFrame = CFrame.lookAt(

		Vector3.new(0, 3.4, 8),

		Vector3.new(0, 1.3, 0)

	)

	viewport.CurrentCamera = camera

	local model = new("Model", world, {})

	local function makePart(size, color, cf)

		return new("Part", model, {

			Size = size,

			Color = color,

			Material = Enum.Material.SmoothPlastic,

			Anchored = true,

			CanCollide = false,

			CFrame = cf,

		})

	end

	-- Основа коробки

	makePart(

		Vector3.new(2.6, 1.9, 2.6),

		Color3.fromRGB(220, 60, 80),

		CFrame.new(0, 0.95, 0)

	)

	-- Крышка

	makePart(

		Vector3.new(2.85, 0.55, 2.85),

		Color3.fromRGB(170, 40, 60),

		CFrame.new(0, 2.1, 0)

	)

	-- Ленты на крышке

	makePart(

		Vector3.new(0.55, 0.12, 2.95),

		C.Yellow,

		CFrame.new(0, 2.4, 0)

	)

	makePart(

		Vector3.new(2.95, 0.12, 0.55),

		C.Yellow,

		CFrame.new(0, 2.4, 0)

	)

	-- Бант

	makePart(

		Vector3.new(1.0, 0.38, 0.5),

		C.Yellow,

		CFrame.new(-0.4, 2.68, 0)

			* CFrame.Angles(0, 0, math.rad(22))

	)

	makePart(

		Vector3.new(1.0, 0.38, 0.5),

		C.Yellow,

		CFrame.new(0.4, 2.68, 0)

			* CFrame.Angles(0, 0, math.rad(-22))

	)

	-- Покачивание и вращение

	task.spawn(function()

		local elapsed = 0

		while viewport.Parent do

			elapsed += task.wait()

			local bob = math.sin(elapsed * 2.2) * 0.14

			model:PivotTo(

				CFrame.new(0, 1.3 + bob, 0)

					* CFrame.Angles(

						0,

						elapsed * 0.9,

						0

					)

			)

		end

	end)

end

--==================================================
-- РАСЧЁТ ДОСТУПНЫХ НАГРАД
--==================================================

local function getDailyInfo()

	if not state then

		return nil, false

	end

	return Config.GetNextDaily(

		state.DailyStreak,

		state.DailyLastDay,

		state.Day

	)

end

local function isPlaytimeReady(index)

	if not state then

		return false, false

	end

	local tier = Config.GetPlaytimeTier(index)

	if not tier then

		return false, false

	end

	local bit = bit32.lshift(1, index - 1)

	local claimed = bit32.band(

		state.PlaytimeMask,

		bit

	) ~= 0

	local ready = state.PlaytimeToday

		>= tier.Minutes * 60

	return ready, claimed

end

local function getQuestInfo(slot)

	if not state then

		return nil

	end

	local data = state.Quests[slot]

	if not data or data.Id == "" then

		return nil

	end

	local quest = Config.GetQuest(data.Id)

	if not quest then

		return nil

	end

	return {

		quest = quest,

		progress = data.Progress,

		claimed = data.Claimed,

		ready = data.Progress >= quest.Goal

			and not data.Claimed,

	}

end

local function countClaimable()

	if not state then

		return 0

	end

	local count = 0

	local nextDay, claimed = getDailyInfo()

	if nextDay and not claimed then

		count += 1

	end

	for index = 1, #Config.Playtime do

		local ready, wasClaimed = isPlaytimeReady(index)

		if ready and not wasClaimed then

			count += 1

		end

	end

	for slot = 1, 3 do

		local info = getQuestInfo(slot)

		if info and info.ready then

			count += 1

		end

	end

	return count

end

local function updateBadge()

	local count = countClaimable()

	if count > 0 then

		badge.Visible = true

		badge.BackgroundColor3 = C.Green

		badgeText.Text = tostring(count)

		badgeText.TextColor3 = Color3.fromRGB(8, 40, 24)

	elseif state then

		-- Красный маркер: есть незавершённые задания
		local pending = false

		for slot = 1, 3 do

			local info = getQuestInfo(slot)

			if info and not info.claimed then

				pending = true

				break

			end

		end

		if pending then

			badge.Visible = true

			badge.BackgroundColor3 = C.Red

			badgeText.Text = "!"

			badgeText.TextColor3 = C.White

		else

			badge.Visible = false

		end

	else

		badge.Visible = false

	end

end

--==================================================
-- ОТРИСОВКА: ЕЖЕДНЕВНЫЕ
--==================================================

local function clearContent()

	tickSubscribers = {}

	for _, child in ipairs(content:GetChildren()) do

		if child:IsA("GuiObject") then

			child:Destroy()

		end

	end

end

local function renderDaily()

	clearContent()

	-- Левая панель с подарком

	local panel = new("Frame", content, {

		Position = UDim2.fromOffset(10, 10),

		Size = UDim2.fromOffset(280, 420),

		BackgroundColor3 = C.Card,

		BorderSizePixel = 0,

	})

	round(panel, 14)

	stroke(panel, C.Yellow, 1.5)

	local viewport = new("ViewportFrame", panel, {

		Position = UDim2.fromOffset(15, 12),

		Size = UDim2.fromOffset(250, 195),

		BackgroundColor3 = C.Background,

		BackgroundTransparency = 0.25,

		BorderSizePixel = 0,

	})

	round(viewport, 12)

	buildGiftBox(viewport)

	local nextDay, claimed = getDailyInfo()

	local todayNumber = claimed

		and state.DailyStreak

		or nextDay

	local streakLabel = label(

		panel,

		"СЕРИЯ: " .. (state and state.DailyStreak or 0)
			.. " ДН.",

		UDim2.fromOffset(15, 216),

		UDim2.fromOffset(250, 24),

		16,

		C.Green

	)

	local dayLabel = label(

		panel,

		todayNumber

			and ("ДЕНЬ " .. todayNumber .. " ИЗ 7")

			or "СЕГОДНЯ ПОЛУЧЕНО",

		UDim2.fromOffset(15, 242),

		UDim2.fromOffset(250, 30),

		22,

		C.Yellow

	)

	local rewardInfo = todayNumber

		and Config.GetDaily(todayNumber)

	local rewardLabel = label(

		panel,

		rewardInfo and rewardInfo.Text or "--",

		UDim2.fromOffset(15, 276),

		UDim2.fromOffset(250, 26),

		19,

		C.White

	)

	if rewardInfo and rewardInfo.SpecialText then

		rewardLabel.TextSize = 13

		rewardLabel.Text = rewardInfo.Text

			.. " + эффект"

	end

	local timerLabel = label(

		panel,

		countdownText(),

		UDim2.fromOffset(15, 306),

		UDim2.fromOffset(250, 20),

		13,

		C.Muted

	)

	table.insert(tickSubscribers, {

		label = timerLabel,

		get = countdownText,

	})

	local claimButton = button(

		panel,

		"ПОЛУЧИТЬ",

		UDim2.fromOffset(15, 340),

		UDim2.fromOffset(250, 56),

		C.Green

	)

	claimButton.TextSize = 19

	if claimed then

		claimButton.Text = "ПОЛУЧЕНО ЗАВТРА"

		claimButton.BackgroundColor3 = Color3.fromRGB(
			64, 73, 101
		)

	elseif not nextDay then

		claimButton.Text = "ЗАГРУЗКА..."

		claimButton.BackgroundColor3 = Color3.fromRGB(
			64, 73, 101
		)

	else

		claimButton.Activated:Connect(function()

			awaitingClaim = true

			ClaimReward:FireServer("Daily")

		end)

	end

	-- Семь карточек дней

	for day = 1, 7 do

		local col = (day - 1) % 4

		local row = math.floor((day - 1) / 4)

		local card = new("Frame", content, {

			Position = UDim2.fromOffset(

				305 + col * 143,

				10 + row * 212

			),

			Size = UDim2.fromOffset(135, 202),

			BackgroundColor3 = C.Card,

			BorderSizePixel = 0,

		})

		round(card, 12)

		local isToday = todayNumber == day

		local isDone = claimed and isToday

		local isPassed = (not claimed or day < todayNumber)
			and todayNumber

			and day < todayNumber

		local borderColor = C.Border

		local bandColor = C.Border

		if isDone or isPassed then

			borderColor = C.Green

			bandColor = C.Green

		elseif isToday and not claimed then

			borderColor = C.Yellow

			bandColor = C.Yellow

		end

		stroke(card, borderColor, 2)

		local band = new("Frame", card, {

			Position = UDim2.fromOffset(6, 6),

			Size = UDim2.fromOffset(123, 34),

			BackgroundColor3 = bandColor,

			BorderSizePixel = 0,

		})

		round(band, 8)

		local bandText = label(

			band,

			"ДЕНЬ " .. day,

			UDim2.fromScale(0, 0),

			UDim2.fromScale(1, 1),

			15,

			Color3.fromRGB(18, 24, 40)

		)

		local info = Config.GetDaily(day)

		local rewardText = label(

			card,

			info and info.Text or "--",

			UDim2.fromOffset(8, 52),

			UDim2.fromOffset(119, 44),

			18,

			C.Yellow

		)

		local statusText

		if isDone then

			statusText = "ПОЛУЧЕНО"

		elseif isToday and not claimed then

			statusText = "ДОСТУПНО"

		elseif isPassed then

			statusText = "В СЕРИИ"

		else

			statusText = "ЗАКРЫТО"

		end

		local statusColor = C.Muted

		if isDone or isPassed then

			statusColor = C.Green

		elseif isToday and not claimed then

			statusColor = C.Yellow

		end

		local status = label(

			card,

			statusText,

			UDim2.fromOffset(8, 150),

			UDim2.fromOffset(119, 40),

			13,

			statusColor

		)

	end

end

--==================================================
-- ОТРИСОВКА: ЗА ВРЕМЯ
--==================================================

local function renderPlaytime()

	clearContent()

	local note = new("Frame", content, {

		Position = UDim2.fromOffset(10, 8),

		Size = UDim2.fromOffset(846, 44),

		BackgroundColor3 = C.Card,

		BorderSizePixel = 0,

	})

	round(note, 10)

	local playedMinutes = state

		and math.floor(state.PlaytimeToday / 60)

		or 0

	local playedLabel = label(

		note,

		"ВРЕМЯ В ИГРЕ СЕГОДНЯ: " .. playedMinutes .. " МИН.",

		UDim2.fromOffset(14, 10),

		UDim2.fromOffset(420, 24),

		15,

		C.Blue

	)

	playedLabel.TextXAlignment = Enum.TextXAlignment.Left

	local timerLabel = label(

		note,

		countdownText(),

		UDim2.fromOffset(430, 10),

		UDim2.fromOffset(400, 24),

		14,

		C.Muted

	)

	timerLabel.TextXAlignment = Enum.TextXAlignment.Right

	table.insert(tickSubscribers, {

		label = timerLabel,

		get = countdownText,

	})

	for index = 1, #Config.Playtime do

		local tier = Config.GetPlaytimeTier(index)

		local y = 62 + (index - 1) * 63

		local row = new("Frame", content, {

			Position = UDim2.fromOffset(10, y),

			Size = UDim2.fromOffset(846, 56),

			BackgroundColor3 = C.Card,

			BorderSizePixel = 0,

		})

		round(row, 10)

		local ready, wasClaimed = isPlaytimeReady(index)

		local minutesLabel = label(

			row,

			tier.Minutes .. " МИНУТ",

			UDim2.fromOffset(14, 16),

			UDim2.fromOffset(130, 26),

			16,

			C.White

		)

		minutesLabel.TextXAlignment =
			Enum.TextXAlignment.Left

		local rewardLabel = label(

			row,

			tier.Text,

			UDim2.fromOffset(150, 16),

			UDim2.fromOffset(140, 26),

			16,

			C.Yellow

		)

		rewardLabel.TextXAlignment =
			Enum.TextXAlignment.Left

		-- Полоса прогресса

		local barBack = new("Frame", row, {

			Position = UDim2.fromOffset(300, 18),

			Size = UDim2.fromOffset(280, 20),

			BackgroundColor3 = C.Background,

			BorderSizePixel = 0,

		})

		round(barBack, 10)

		local need = tier.Minutes * 60

		local fillRatio = math.clamp(

			(state and state.PlaytimeToday or 0) / need,

			0,

			1

		)

		local barFill = new("Frame", barBack, {

			Size = UDim2.fromScale(fillRatio, 1),

			BackgroundColor3 = fillRatio >= 1
				and C.Green

				or C.Blue,

			BorderSizePixel = 0,

		})

		round(barFill, 10)

		local percentLabel = label(

			barBack,

			math.floor(fillRatio * 100) .. "%",

			UDim2.fromScale(0, 0),

			UDim2.fromScale(1, 1),

			12,

			C.White

		)

		local rowButton = button(

			row,

			"ПОЛУЧИТЬ",

			UDim2.fromOffset(610, 9),

			UDim2.fromOffset(220, 38),

			C.Green

		)

		if wasClaimed then

			rowButton.Text = "ПОЛУЧЕНО"

			rowButton.BackgroundColor3 = Color3.fromRGB(
				50, 142, 103
			)

		elseif ready then

			rowButton.Activated:Connect(function()

				awaitingClaim = true

				ClaimReward:FireServer(

					"Playtime",

					index

				)

			end)

		else

			local left = math.ceil(

				(need - (state and state.PlaytimeToday or 0))

					/ 60

			)

			rowButton.Text = "ЕЩЁ " .. left .. " МИН."

			rowButton.BackgroundColor3 = Color3.fromRGB(
				64, 73, 101
			)

		end

	end

end

--==================================================
-- ОТРИСОВКА: ЗАДАНИЯ
--==================================================

local function renderQuests()

	clearContent()

	for slot = 1, 3 do

		local y = 10 + (slot - 1) * 145

		local card = new("Frame", content, {

			Position = UDim2.fromOffset(10, y),

			Size = UDim2.fromOffset(846, 135),

			BackgroundColor3 = C.Card,

			BorderSizePixel = 0,

		})

		round(card, 14)

		stroke(card, C.Border, 1.5)

		local numberBadge = new("Frame", card, {

			Position = UDim2.fromOffset(14, 14),

			Size = UDim2.fromOffset(46, 46),

			BackgroundColor3 = C.Purple,

			BorderSizePixel = 0,

		})

		round(numberBadge, 23)

		label(

			numberBadge,

			tostring(slot),

			UDim2.fromScale(0, 0),

			UDim2.fromScale(1, 1),

			20,

			C.White

		)

		local info = getQuestInfo(slot)

		if not info then

			local loading = label(

				card,

				"ЗАДАНИЕ ЗАГРУЖАЕТСЯ...",

				UDim2.fromOffset(80, 50),

				UDim2.fromOffset(500, 30),

				16,

				C.Muted

			)

			continue

		end

		local quest = info.quest

		local questText = label(

			card,

			string.upper(quest.Text),

			UDim2.fromOffset(80, 16),

			UDim2.fromOffset(520, 30),

			18,

			C.White

		)

		questText.TextXAlignment =
			Enum.TextXAlignment.Left

		local rewardLabel = label(

			card,

			"НАГРАДА: $" .. quest.Reward,

			UDim2.fromOffset(80, 48),

			UDim2.fromOffset(300, 24),

			15,

			C.Yellow

		)

		rewardLabel.TextXAlignment =
			Enum.TextXAlignment.Left

		-- Полоса прогресса

		local barBack = new("Frame", card, {

			Position = UDim2.fromOffset(80, 84),

			Size = UDim2.fromOffset(430, 24),

			BackgroundColor3 = C.Background,

			BorderSizePixel = 0,

		})

		round(barBack, 12)

		local ratio = math.clamp(

			info.progress / quest.Goal,

			0,

			1

		)

		local barFill = new("Frame", barBack, {

			Size = UDim2.fromScale(ratio, 1),

			BackgroundColor3 = ratio >= 1
				and C.Green

				or C.Orange,

			BorderSizePixel = 0,

		})

		round(barFill, 12)

		local progressLabel = label(

			barBack,

			info.progress .. " / " .. quest.Goal,

			UDim2.fromScale(0, 0),

			UDim2.fromScale(1, 1),

			13,

			C.White

		)

		-- Кнопка награды

		local questButton = button(

			card,

			"В РАБОТЕ",

			UDim2.fromOffset(620, 44),

			UDim2.fromOffset(200, 48),

			Color3.fromRGB(64, 73, 101)

		)

		questButton.TextSize = 17

		if info.claimed then

			questButton.Text = "ПОЛУЧЕНО"

			questButton.BackgroundColor3 = Color3.fromRGB(
				50, 142, 103
			)

		elseif info.ready then

			questButton.Text = "ЗАБРАТЬ"

			questButton.BackgroundColor3 = C.Green

			questButton.Activated:Connect(function()

				awaitingClaim = true

				ClaimReward:FireServer("Quest", slot)

			end)

		end

	end

end

--==================================================
-- ОТРИСОВКА: ДОСТИЖЕНИЯ
--==================================================

local function renderAchievements()

	clearContent()

	local unlocked = {}

	if state then

		for _, id in ipairs(state.Achievements) do

			unlocked[id] = true

		end

	end

	for index, achievement in ipairs(
		Config.Achievements
		) do

		local col = (index - 1) % 4

		local row = math.floor((index - 1) / 4)

		local card = new("Frame", content, {

			Position = UDim2.fromOffset(

				10 + col * 214,

				10 + row * 215

			),

			Size = UDim2.fromOffset(205, 205),

			BackgroundColor3 = unlocked[achievement.Id]
				and C.Card

				or C.Panel,

			BorderSizePixel = 0,

		})

		round(card, 14)

		local has = unlocked[achievement.Id]

		local isSelected = state

			and state.SelectedTitle == achievement.Id

		stroke(

			card,

			isSelected and C.Yellow

				or has and achievement.Color

				or C.Border,

			isSelected and 3 or 1.5

		)

		local band = new("Frame", card, {

			Position = UDim2.fromOffset(7, 7),

			Size = UDim2.fromOffset(191, 54),

			BackgroundColor3 = has

				and achievement.Color

				or Color3.fromRGB(64, 73, 101),

			BorderSizePixel = 0,

		})

		round(band, 10)

		local titleInBand = label(

			band,

			string.upper(achievement.Title),

			UDim2.fromOffset(6, 6),

			UDim2.fromOffset(179, 42),

			14,

			has and Color3.fromRGB(18, 24, 40)

				or C.Muted

		)

		local condition = label(

			card,

			achievement.Text,

			UDim2.fromOffset(10, 70),

			UDim2.fromOffset(185, 56),

			13,

			C.Muted

		)

		condition.Font = Enum.Font.GothamBold

		local stateLabel = label(

			card,

			has and "ПОЛУЧЕНО" or "ЗАКРЫТО",

			UDim2.fromOffset(10, 130),

			UDim2.fromOffset(185, 20),

			12,

			has and C.Green or C.Muted

		)

		local pickButton = button(

			card,

			isSelected and "ВЫБРАН"

				or has and "ВЫБРАТЬ"

				or "ЗАКРЫТО",

			UDim2.fromOffset(10, 156),

			UDim2.fromOffset(185, 40),

			isSelected and C.Yellow

				or has and C.Purple

				or Color3.fromRGB(64, 73, 101)

		)

		pickButton.TextSize = 14

		if isSelected then

			pickButton.TextColor3 = Color3.fromRGB(
				18, 24, 40
			)

		end

		if has and not isSelected then

			pickButton.Activated:Connect(function()

				SelectTitle:FireServer(achievement.Id)

			end)

		elseif isSelected then

			pickButton.Activated:Connect(function()

				SelectTitle:FireServer("")

			end)

		end

	end

end

--==================================================
-- ВКЛАДКА КОЛЛЕКЦИИ (ЭТАП 13)
--==================================================

local RARITY_EMOJI = {

	Common = "📦",

	Uncommon = "🧰",

	Rare = "💎",

	Epic = "🔮",

	Legendary = "👑",

	Mythic = "☄️",

}

local RARITY_COLORS = {

	Common = C.Border,

	Uncommon = C.Green,

	Rare = C.Blue,

	Epic = C.Purple,

	Legendary = C.Yellow,

	Mythic = C.Pink,

}

local ZONE_NAMES = {

	Yard = "ДВОР",

	Garage = "ГАРАЖ",

	Floor1 = "1 ЭТАЖ",

	Floor2 = "2 ЭТАЖ",

}

local function renderCollection()

	clearContent()

	local soldSet = {}

	for _, id in ipairs(collectionData.ids) do

		soldSet[id] = true

	end

	local total = collectionData.total

	local sold = #collectionData.ids

	local percent = total > 0
		and math.floor(sold * 100 / total)
		or 0

	-- Заголовок прогресса

	local header = new("Frame", content, {

		Position = UDim2.fromOffset(10, 8),

		Size = UDim2.fromOffset(846, 46),

		BackgroundColor3 = C.Panel,

		BorderSizePixel = 0,

	})

	round(header, 12)

	stroke(
		header,
		percent >= 100 and C.Green or C.Border,
		2
	)

	local headerText = label(

		header,

		"КОЛЛЕКЦИЯ: " .. sold .. "/" .. total

			.. "  ·  " .. percent .. "%",

		UDim2.fromOffset(16, 0),

		UDim2.fromOffset(420, 46),

		20,

		percent >= 100 and C.Green or C.White

	)

	headerText.TextXAlignment = Enum.TextXAlignment.Left

	local headerHint = label(

		header,

		"ПРОДАЙ ПРЕДМЕТЫ, ЧТОБЫ ЗАПОЛНИТЬ КОЛЛЕКЦИЮ",

		UDim2.fromOffset(440, 0),

		UDim2.fromOffset(390, 46),

		13,

		C.Muted

	)

	headerHint.TextXAlignment = Enum.TextXAlignment.Right

	-- Карточки всех предметов по порядку зон.
	-- Скролл-контейнер: помещает любое количество
	-- предметов (13, 19 и больше).
	-- GetItemsByZone возвращает id-строки,
	-- порядок внутри зоны: редкость, цена, id.

	local RARITY_ORDER = {

		Common = 1,

		Uncommon = 2,

		Rare = 3,

		Epic = 4,

		Legendary = 5,

		Mythic = 6,

	}

	local order = {}

	for _, zone in ipairs({

		"Yard", "Garage", "Floor1", "Floor2",

		}) do

		local zoneIds = {}

		for _, id in ipairs(
			LootConfig.GetItemsByZone(zone)
			) do

			table.insert(zoneIds, id)

		end

		table.sort(zoneIds, function(a, b)

			local itemA = LootConfig.GetItem(a)

			local itemB = LootConfig.GetItem(b)

			local rankA = RARITY_ORDER[itemA.Rarity] or 99

			local rankB = RARITY_ORDER[itemB.Rarity] or 99

			if rankA ~= rankB then

				return rankA < rankB

			end

			if itemA.Price ~= itemB.Price then

				return itemA.Price < itemB.Price

			end

			return a < b

		end)

		for _, id in ipairs(zoneIds) do

			table.insert(order, id)

		end

	end

	local scroll = new("ScrollingFrame", content, {

		Position = UDim2.fromOffset(10, 64),

		Size = UDim2.fromOffset(846, 366),

		BackgroundTransparency = 1,

		BorderSizePixel = 0,

		ScrollBarThickness = 8,

		ScrollBarImageColor3 = C.Purple,

		CanvasSize = UDim2.fromOffset(

			846,

			math.ceil(#order / 7) * 190 + 10

		),

	})

	for index, id in ipairs(order) do

		local item = LootConfig.GetItem(id)

		local col = (index - 1) % 7

		local row = math.floor((index - 1) / 7)

		local has = soldSet[id] == true

		local rarityColor = RARITY_COLORS[item.Rarity]
			or C.Border

		local card = new("Frame", scroll, {

			Position = UDim2.fromOffset(

				0 + col * 120,

				row * 190

			),

			Size = UDim2.fromOffset(112, 180),

			BackgroundColor3 = has and C.Card or C.Panel,

			BackgroundTransparency = has and 0 or 0.35,

			BorderSizePixel = 0,

		})

		round(card, 12)

		stroke(
			card,
			has and rarityColor or C.Border,
			has and 2 or 1
		)

		-- Иконка

		local icon = new("TextLabel", card, {

			Position = UDim2.fromOffset(31, 14),

			Size = UDim2.fromOffset(50, 50),

			BackgroundTransparency = 1,

			Text = has

				and (RARITY_EMOJI[item.Rarity] or "📦")

				or "❓",

			TextSize = 34,

			TextColor3 = has and C.White or C.Muted,

		})

		-- Название

		local nameLabel = new("TextLabel", card, {

			Position = UDim2.fromOffset(6, 72),

			Size = UDim2.fromOffset(100, 56),

			BackgroundTransparency = 1,

			Text = has and item.Name or "???",

			TextColor3 = has and C.White or C.Muted,

			TextSize = 14,

			Font = Enum.Font.GothamBold,

			TextWrapped = true,

		})

		-- Зона

		local zoneLabel = new("TextLabel", card, {

			Position = UDim2.fromOffset(6, 132),

			Size = UDim2.fromOffset(100, 18),

			BackgroundTransparency = 1,

			Text = ZONE_NAMES[item.Zone] or "",

			TextColor3 = C.Muted,

			TextSize = 12,

			Font = Enum.Font.Gotham,

		})

		-- Редкость

		local rarityLabel = new("TextLabel", card, {

			Position = UDim2.fromOffset(6, 152),

			Size = UDim2.fromOffset(100, 20),

			BackgroundTransparency = 1,

			Text = has

				and string.upper(item.Rarity or "")

				or "",

			TextColor3 = has and rarityColor or C.Muted,

			TextSize = 11,

			Font = Enum.Font.GothamBlack,

		})

	end

end

--==================================================
-- ПЕРЕКЛЮЧЕНИЕ ВКЛАДОК
--==================================================

local RENDERERS = {

	renderDaily,

	renderPlaytime,

	renderQuests,

	renderAchievements,

	renderCollection,

}

local function showTab(index)

	selectedTab = index

	for i, tab in ipairs(tabButtons) do

		tween(

			tab,

			0.2,

			{

				BackgroundColor3 = i == index
					and C.Purple

					or C.Panel,

				TextColor3 = i == index
					and C.White

					or C.Muted,

			}

		)

	end

	if state then

		RENDERERS[index]()

	else

		clearContent()

		label(

			content,

			"ЗАГРУЗКА СОСТОЯНИЯ...",

			UDim2.fromScale(0, 0.4),

			UDim2.fromScale(1, 0.2),

			20,

			C.Muted

		)

	end

end

for index, tab in ipairs(tabButtons) do

	tab.Activated:Connect(function()

		showTab(index)

	end)

end

--==================================================
-- ОБНОВЛЕНИЕ СОСТОЯНИЯ
--==================================================

local function refreshView()

	updateBadge()

	if opened then

		subtitle.Text = "ДОСТУПНО НАГРАД: "
			.. countClaimable()

		RENDERERS[selectedTab]()

	end

end

ProgressSync.OnClientEvent:Connect(function(data)

	if type(data) ~= "table" then

		return

	end

	if type(data.Collection) == "table" then

		collectionData.ids = data.Collection

	end

	if type(data.CollectionTotal) == "number" then

		collectionData.total = data.CollectionTotal

	end

	if opened then

		refreshView()

	end

end)

UpdateRewards.OnClientEvent:Connect(function(newState)

	if type(newState) ~= "table" then

		return

	end

	state = newState

	if awaitingClaim then

		awaitingClaim = false

	end

	refreshView()

end)

-- Успешное получение награды

Toast.OnClientEvent:Connect(function(message, kind)

	if awaitingClaim then

		awaitingClaim = false

		if kind == "Success" then

			celebrate()

		end

	end

end)

--==================================================
-- ОТКРЫТИЕ И ЗАКРЫТИЕ
--==================================================

local function canShowLauncher()

	if opened then

		return false

	end

	if player:GetAttribute("MainMenuOpen") then

		return false

	end

	if player:GetAttribute("IsCaught") then

		return false

	end

	if player:GetAttribute("IsHidden") then

		return false

	end

	if player:GetAttribute("PremiumShopOpen") then

		return false

	end

	if (player:GetAttribute("CarryCount") or 0) > 0 then

		return false

	end

	local gadgetInterface = playerGui:FindFirstChild(
		"GadgetInterface"
	)

	local gadgetShop = gadgetInterface
		and gadgetInterface:FindFirstChild(
			"GadgetShop",
			true
		)

	if gadgetShop and gadgetShop.Visible then

		return false

	end

	return true

end

local function updateLayout()

	local size = screen.AbsoluteSize

	if size.X < 100 or size.Y < 100 then

		return

	end

	targetScale = math.min(

		(size.X - 24) / 900,

		(size.Y - 20) / 630,

		1

	)

	targetScale = math.max(targetScale, 0.2)

	if opened then

		windowScale.Scale = targetScale

	end

	if UIS.TouchEnabled or size.X < 900 then

		launcherScale.Scale = 0.68

		launcher.Position = UDim2.new(

			1,

			-13,

			0.26,

			0

		)

	else

		launcherScale.Scale = 1

		launcher.Position = UDim2.new(

			1,

			-19,

			0.31,

			0

		)

	end

end

screen:GetPropertyChangedSignal(
	"AbsoluteSize"
):Connect(updateLayout)

local function openWindow()

	if opened or not canShowLauncher() then

		return

	end

	animationVersion += 1

	opened = true

	ProgressSync:FireServer()

	player:SetAttribute("RewardsMenuOpen", true)

	launcher.Visible = false

	overlay.Visible = true

	window.Visible = true

	updateLayout()

	showTab(selectedTab)

	windowScale.Scale = targetScale * 0.82

	overlay.BackgroundTransparency = 1

	tween(

		overlay,

		0.25,

		{BackgroundTransparency = 0.32}

	)

	tween(

		windowScale,

		0.38,

		{Scale = targetScale},

		Enum.EasingStyle.Back

	)

	subtitle.Text = "ДОСТУПНО НАГРАД: "
		.. countClaimable()

end

local function closeWindow()

	if not opened then

		return

	end

	animationVersion += 1

	local version = animationVersion

	opened = false

	player:SetAttribute("RewardsMenuOpen", false)

	tween(

		windowScale,

		0.18,

		{Scale = targetScale * 0.82}

	)

	tween(

		overlay,

		0.2,

		{BackgroundTransparency = 1}

	)

	task.delay(0.21, function()

		if animationVersion ~= version then

			return

		end

		window.Visible = false

		overlay.Visible = false

		launcher.Visible = canShowLauncher()

	end)

end

launcher.Activated:Connect(openWindow)

closeButton.Activated:Connect(closeWindow)

overlay.Activated:Connect(closeWindow)

UIS.InputBegan:Connect(function(input)

	if not opened then

		return

	end

	if input.KeyCode == Enum.KeyCode.Escape
		or input.KeyCode == Enum.KeyCode.ButtonB then

		closeWindow()

	end

end)

--==================================================
-- СКРЫТИЕ ПРИ ДРУГИХ ДЕЙСТВИЯХ
--==================================================

for _, attributeName in ipairs({

	"MainMenuOpen",

	"IsCaught",

	"IsHidden",

	"PremiumShopOpen",

	}) do

	player:GetAttributeChangedSignal(
		attributeName
	):Connect(function()

		if player:GetAttribute(attributeName) then

			closeWindow()

		end

	end)

end

task.spawn(function()

	while screen.Parent do

		if not opened then

			launcher.Visible = canShowLauncher()

		else

			local gadgetInterface =
				playerGui:FindFirstChild(
					"GadgetInterface"
				)

			local shop = gadgetInterface
				and gadgetInterface:FindFirstChild(
					"GadgetShop",
					true
				)

			if shop and shop.Visible then

				closeWindow()

			end

		end

		task.wait(0.25)

	end

end)

--==================================================
-- ОБНОВЛЕНИЕ ПО ТАЙМЕРУ
--==================================================

task.spawn(function()

	while screen.Parent do

		headerCountdown.Text = countdownText()

		if opened then

			for _, item in ipairs(tickSubscribers) do

				item.label.Text = item.get()

			end

		end

		task.wait(1)

	end

end)

--==================================================
-- ЗАПУСК
--==================================================

player:SetAttribute("RewardsMenuOpen", false)

updateLayout()

showTab(1)

-- Запрашиваем состояние у сервера

ClaimReward:FireServer("Sync")

print("[RewardsInterface] Интерфейс наград загружен")
print("[RewardsInterface] Маркер: CRAZY_NEIGHBOR_STAGE_12")