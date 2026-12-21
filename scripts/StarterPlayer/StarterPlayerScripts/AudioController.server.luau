--==================================================
-- CRAZY NEIGHBOR
-- AUDIO CONTROLLER V1
-- Динамическая звуковая система
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer

local Remotes = RS:WaitForChild("Remotes")

local folder = Instance.new("Folder")

folder.Name = "CrazyNeighborAudio"

folder.Parent = SoundService

local musicFolder = Instance.new("Folder")

musicFolder.Name = "Music"

musicFolder.Parent = folder

local sfxFolder = Instance.new("Folder")

sfxFolder.Name = "Effects"

sfxFolder.Parent = folder

--==================================================
-- НАСТРОЙКИ
--==================================================

local function defaultAttribute(name, value)

	if player:GetAttribute(name) == nil then

		player:SetAttribute(name, value)

	end

end

defaultAttribute("MusicEnabled", true)

defaultAttribute("EffectsEnabled", true)

defaultAttribute("MusicVolume", 0.4)

defaultAttribute("EffectsVolume", 0.65)

local MODE_VOLUMES = {

	Menu = 0.7,

	Safe = 0.65,

	Stealth = 0.55,

	Chase = 0.9,

	Angry = 1,

}

local tracks = {}

local activeMode = ""

local activeSound = nil

local previousDanger = ""

local fadeVersion = {}

--==================================================
-- КОРОТКИЕ ЗВУКИ
--==================================================

local PING = "rbxasset://sounds/electronicpingshort.wav"

local function soundEffect(id, speed, volume)

	if player:GetAttribute("EffectsEnabled") == false then
		return
	end

	local sound = Instance.new("Sound")

	sound.Name = "GameEffect"

	sound.SoundId = id

	sound.PlaybackSpeed = speed or 1

	sound.Volume = (volume or 0.5)
		* (player:GetAttribute("EffectsVolume") or 0.65)

	sound.Parent = sfxFolder

	sound:Play()

	Debris:AddItem(sound, 4)

end

local function sequence(notes)

	task.spawn(function()

		for _, note in ipairs(notes) do

			soundEffect(
				PING,
				note[1],
				note[2] or 0.4
			)

			task.wait(note[3] or 0.09)

		end

	end)

end

--==================================================
-- СОБЫТИЯ
--==================================================

Remotes.SellNotification.OnClientEvent:Connect(function()

	sequence({

		{1.1, 0.45, 0.07},

		{1.35, 0.45, 0.07},

		{1.65, 0.5, 0.1},

		{2, 0.55, 0.1},

	})

end)

Remotes.ToastNotification.OnClientEvent:Connect(
	function(_, kind)

		if kind == "Success" then

			sequence({

				{1.25, 0.28, 0.07},

				{1.6, 0.3, 0.07},

			})

		elseif kind == "Error" then

			sequence({

				{0.75, 0.35, 0.11},

				{0.55, 0.35, 0.08},

			})

		elseif kind == "Max" then

			sequence({

				{1.1, 0.3, 0.08},

				{1.45, 0.3, 0.08},

				{1.8, 0.3, 0.08},

			})

		end

	end
)

player:GetAttributeChangedSignal(
	"IsHidden"
):Connect(function()

	if player:GetAttribute("IsHidden") then

		soundEffect(PING, 0.55, 0.22)

	else

		soundEffect(PING, 0.95, 0.18)

	end

end)

--==================================================
-- ЗАГРУЗКА НАСТОЯЩИХ МУЗЫКАЛЬНЫХ ТРЕКОВ
-- ID берутся из атрибутов SoundService
--==================================================

local function loadTrack(mode)

	local rawId = SoundService:GetAttribute(
		"CrazyMusic_" .. mode
	)

	local id = tonumber(rawId)

	if not id or id <= 0 then
		return nil
	end

	local sound = Instance.new("Sound")

	sound.Name = mode

	sound.SoundId = "rbxassetid://" .. math.floor(id)

	sound.Volume = 0

	sound.Looped = true

	sound.Parent = musicFolder

	return sound

end

for mode in pairs(MODE_VOLUMES) do

	tracks[mode] = loadTrack(mode)

end

--==================================================
-- ПЛАВНОЕ ПЕРЕКЛЮЧЕНИЕ МУЗЫКИ
--==================================================

local function fade(sound, volume, duration, stopAfter)

	if not sound then
		return
	end

	fadeVersion[sound] = (fadeVersion[sound] or 0) + 1

	local version = fadeVersion[sound]

	local animation = TweenService:Create(

		sound,

		TweenInfo.new(

			duration,

			Enum.EasingStyle.Quad,

			Enum.EasingDirection.Out

		),

		{Volume = volume}

	)

	animation:Play()

	if stopAfter then

		task.delay(duration + 0.05, function()

			if fadeVersion[sound] ~= version then
				return
			end

			if sound ~= activeSound then

				sound:Stop()

			end

		end)

	end

end

local function getMusicVolume(mode)

	if player:GetAttribute("MusicEnabled") == false then
		return 0
	end

	local volume = player:GetAttribute(
		"MusicVolume"
	) or 0.4

	local multiplier = MODE_VOLUMES[mode] or 0.6

	if player:GetAttribute("IsHidden") then

		multiplier *= 0.28

	end

	return math.clamp(
		volume * multiplier,
		0,
		1
	)

end

local function changeMusic(mode)

	if mode == activeMode then
		return
	end

	activeMode = mode

	local nextSound = tracks[mode]

	if not nextSound then

		if mode == "Angry" then

			nextSound = tracks.Chase
				or tracks.Stealth

		elseif mode == "Chase" then

			nextSound = tracks.Stealth

		elseif mode == "Menu" then

			nextSound = tracks.Safe

		end

	end

	local oldSound = activeSound

	activeSound = nextSound

	if oldSound and oldSound ~= activeSound then

		fade(oldSound, 0, 0.7, true)

	end

	if activeSound then

		if not activeSound.IsPlaying then

			activeSound.Volume = 0

			activeSound:Play()

		end

		fade(

			activeSound,

			getMusicVolume(mode),

			0.8,

			false

		)

	end

end

local function refreshVolume()

	if activeSound then

		fade(

			activeSound,

			getMusicVolume(activeMode),

			0.35,

			false

		)

	end

end

for _, name in ipairs({

	"MusicEnabled",

	"MusicVolume",

	"IsHidden",

	}) do

	player:GetAttributeChangedSignal(
		name
	):Connect(refreshVolume)

end

--==================================================
-- ПРОВЕРКА ТЕРРИТОРИИ
--==================================================

local function insideTerritory(position)

	local map = workspace:FindFirstChild("Map")

	local house = map
		and map:FindFirstChild("NeighborHouse")

	local territory = house
		and house:FindFirstChild("Territory")

	if not territory then
		return false
	end

	local p = territory.CFrame:PointToObjectSpace(
		position
	)

	local half = territory.Size * 0.5

	return math.abs(p.X) <= half.X
		and math.abs(p.Y) <= half.Y
		and math.abs(p.Z) <= half.Z

end

--==================================================
-- ОПРЕДЕЛЕНИЕ СОСТОЯНИЯ
--==================================================

local function getMode()

	if player:GetAttribute("MainMenuOpen") then

		return "Menu"

	end

	local character = player.Character

	local root = character
		and character:FindFirstChild("HumanoidRootPart")

	if not root then

		return "Safe"

	end

	if not insideTerritory(root.Position) then

		return "Safe"

	end

	local npc = workspace:FindFirstChild("Neighbor")

	if npc then

		local state = npc:GetAttribute("State")

		local target = npc:GetAttribute("TargetUserId")

		if state == "Chase"
			and target == player.UserId then

			if npc:GetAttribute("Angry") then

				return "Angry"

			end

			return "Chase"

		end

	end

	return "Stealth"

end

--==================================================
-- ОСНОВНОЙ ЦИКЛ
--==================================================

task.spawn(function()

	while folder.Parent do

		local mode = getMode()

		if mode ~= previousDanger then

			if mode == "Chase" then

				sequence({

					{0.7, 0.45, 0.12},

					{1.05, 0.45, 0.12},

					{1.4, 0.5, 0.1},

				})

			elseif mode == "Angry" then

				sequence({

					{0.55, 0.5, 0.1},

					{0.75, 0.5, 0.1},

					{0.55, 0.5, 0.1},

					{0.75, 0.5, 0.1},

				})

			end

			previousDanger = mode

		end

		changeMusic(mode)

		task.wait(0.2)

	end

end)

print("[AudioController] Звуковая система готова")