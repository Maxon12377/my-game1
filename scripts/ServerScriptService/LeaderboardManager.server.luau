--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- LEADERBOARD MANAGER V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_13
-- Глобальные таблицы лидеров:
--   самые богатые
--   больше всего украдено
--   самый высокий уровень
--   больше всего перерождений
--==================================================
-- Данные: OrderedDataStore.
-- Стенды создаются на карте один раз.
-- Запросы к DataStore строго ограничены.
--==================================================

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local ODS = game:GetService("OrderedDataStoreService")

--==================================================
-- НАСТРОЙКИ
--==================================================

local TOP_SIZE = 10

-- Как часто обновлять данные (секунды)
local WRITE_INTERVAL = 60

-- Как часто обновлять табло (секунды)
local REFRESH_INTERVAL = 120

--==================================================
-- ОБЪЕКТЫ
--==================================================

local PlayerData = SS:WaitForChild("PlayerData")

local Remotes = RS:WaitForChild("Remotes")

local UpdateRemote = Remotes:FindFirstChild(
	"LeaderboardUpdate"
)

if not UpdateRemote then

	UpdateRemote = Instance.new("RemoteEvent")

	UpdateRemote.Name = "LeaderboardUpdate"

	UpdateRemote.Parent = Remotes

end

--==================================================
-- ТАБЛИЦЫ ЛИДЕРОВ
--==================================================

local function formatNumber(value)

	value = math.floor(value or 0)

	local text = tostring(value)

	local formatted = text:reverse():gsub(

		"(%d%d%d)",

		"%1 "

	):reverse():gsub("^ ", "")

	return formatted

end

local stores = {

	{

		Key = "Money",

		Store = ODS:GetOrderedDataStore(

			"CrazyNeighbor_TopMoney"

		),

		Title = "САМЫЕ БОГАТЫЕ",

		Color = Color3.fromRGB(65, 244, 142),

		Format = function(value)

			return "$" .. formatNumber(value)

		end,

		Read = function(folder)

			local money = folder:FindFirstChild("Money")

			return money and money.Value or 0

		end,

	},

	{

		Key = "Stolen",

		Store = ODS:GetOrderedDataStore(

			"CrazyNeighbor_TopStolen"

		),

		Title = "БОЛЬШЕ ВСЕГО УКРАДЕНО",

		Color = Color3.fromRGB(255, 213, 67),

		Format = function(value)

			return formatNumber(value)

		end,

		Read = function(folder)

			local stolen = folder:FindFirstChild(

				"TotalStolen"

			)

			return stolen and stolen.Value or 0

		end,

	},

	{

		Key = "Level",

		Store = ODS:GetOrderedDataStore(

			"CrazyNeighbor_TopLevel"

		),

		Title = "САМЫЙ ВЫСОКИЙ УРОВЕНЬ",

		Color = Color3.fromRGB(74, 197, 255),

		Format = function(value)

			return "УР. " .. formatNumber(value)

		end,

		Read = function(folder)

			local progress = folder:FindFirstChild(

				"Progress"

			)

			local level = progress

				and progress:FindFirstChild("Level")

			return level and level.Value or 1

		end,

	},

	{

		Key = "Rebirths",

		Store = ODS:GetOrderedDataStore(

			"CrazyNeighbor_TopRebirths"

		),

		Title = "БОЛЬШЕ ВСЕГО ПЕРЕРОЖДЕНИЙ",

		Color = Color3.fromRGB(201, 112, 255),

		Format = function(value)

			return formatNumber(value)

		end,

		Read = function(folder)

			local progress = folder:FindFirstChild(

				"Progress"

			)

			local rebirths = progress

				and progress:FindFirstChild(

					"Rebirths"

				)

			return rebirths and rebirths.Value or 0

		end,

	},

}

-- Кэш последних записанных значений

local lastWritten = {}

-- Кэш имён

local nameCache = {}

local function loadName(userId)

	if nameCache[userId] then

		return nameCache[userId]

	end

	local success, name = pcall(function()

		return Players:GetNameFromUserIdAsync(userId)

	end)

	if success and type(name) == "string" then

		nameCache[userId] = name

		return name

	end

	return "Игрок"

end

--==================================================
-- СОЗДАНИЕ СТЕНДОВ НА КАРТЕ
--==================================================

local STAND_POSITIONS = {

	{ Key = "Money", X = -54 },

	{ Key = "Stolen", X = -18 },

	{ Key = "Level", X = 18 },

	{ Key = "Rebirths", X = 54 },

}

local STAND_Z = 52

local stands = {}

local function createStands()

	local root = workspace:FindFirstChild(
		"LeaderboardStands"
	)

	if root then

		root:Destroy()

	end

	root = Instance.new("Folder")

	root.Name = "LeaderboardStands"

	root.Parent = workspace

	for _, info in ipairs(STAND_POSITIONS) do

		local config

		for _, store in ipairs(stores) do

			if store.Key == info.Key then

				config = store

			end

		end

		if not config then

			continue

		end

		local model = Instance.new("Model")

		model.Name = "Stand_" .. info.Key

		model.Parent = root

		local function makePart(size, color, position)

			local part = Instance.new("Part")

			part.Size = size

			part.Color = color

			part.Material = Enum.Material.SmoothPlastic

			part.Anchored = true

			part.Position = position

			part.Parent = model

			return part

		end

		local basePosition = Vector3.new(

			info.X,

			0.3,

			STAND_Z

		)

		makePart(

			Vector3.new(4, 0.6, 3),

			Color3.fromRGB(30, 40, 62),

			basePosition

		)

		makePart(

			Vector3.new(0.7, 4.5, 0.7),

			Color3.fromRGB(50, 60, 90),

			Vector3.new(info.X, 2.85, STAND_Z)

		)

		local board = makePart(

			Vector3.new(8, 5.5, 0.5),

			Color3.fromRGB(18, 24, 40),

			Vector3.new(info.X, 7.9, STAND_Z)

		)

		board.Name = "Board"

		-- Доска смотрит на дорогу (Front = -Z)

		local gui = Instance.new("SurfaceGui")

		gui.Name = "BoardGui"

		gui.Face = Enum.NormalId.Front

		gui.CanvasSize = Vector2.new(760, 560)

		gui.LightInfluence = 0

		gui.Parent = board

		local title = Instance.new("TextLabel")

		title.Name = "Title"

		title.Size = UDim2.fromOffset(740, 70)

		title.Position = UDim2.fromOffset(10, 8)

		title.BackgroundColor3 = config.Color

		title.BackgroundTransparency = 0.15

		title.Text = config.Title

		title.TextColor3 = Color3.fromRGB(18, 24, 40)

		title.TextSize = 34

		title.Font = Enum.Font.GothamBlack

		title.Parent = gui

		local corner = Instance.new("UICorner")

		corner.CornerRadius = UDim.new(0, 12)

		corner.Parent = title

		local rows = Instance.new("Frame")

		rows.Name = "Rows"

		rows.Size = UDim2.fromOffset(740, 460)

		rows.Position = UDim2.fromOffset(10, 88)

		rows.BackgroundTransparency = 1

		rows.Parent = gui

		local rowRefs = {}

		for index = 1, TOP_SIZE do

			local row = Instance.new("Frame")

			row.Name = "Row" .. index

			row.Size = UDim2.fromOffset(740, 42)

			row.Position = UDim2.fromOffset(

				0,

				(index - 1) * 46

			)

			row.BackgroundColor3 = index % 2 == 0

				and Color3.fromRGB(30, 40, 62)

				or Color3.fromRGB(26, 33, 54)

			row.BackgroundTransparency = 0.2

			row.Parent = rows

			local rowCorner = Instance.new("UICorner")

			rowCorner.CornerRadius = UDim.new(0, 8)

			rowCorner.Parent = row

			local rankLabel = Instance.new("TextLabel")

			rankLabel.Name = "Rank"

			rankLabel.Size = UDim2.fromOffset(60, 42)

			rankLabel.BackgroundTransparency = 1

			rankLabel.Text = index .. "."

			rankLabel.TextColor3 = config.Color

			rankLabel.TextSize = 22

			rankLabel.Font = Enum.Font.GothamBlack

			rankLabel.Parent = row

			local avatar = Instance.new("ImageLabel")

			avatar.Name = "Avatar"

			avatar.Size = UDim2.fromOffset(34, 34)

			avatar.Position = UDim2.fromOffset(64, 4)

			avatar.BackgroundColor3 =

				Color3.fromRGB(18, 24, 40)

			avatar.BorderSizePixel = 0

			avatar.Image = ""

			avatar.Parent = row

			local avatarCorner = Instance.new("UICorner")

			avatarCorner.CornerRadius = UDim.new(0, 8)

			avatarCorner.Parent = avatar

			local nameLabel = Instance.new("TextLabel")

			nameLabel.Name = "PlayerName"

			nameLabel.Size = UDim2.fromOffset(360, 42)

			nameLabel.Position = UDim2.fromOffset(108, 0)

			nameLabel.BackgroundTransparency = 1

			nameLabel.Text = "---"

			nameLabel.TextColor3 =

				Color3.fromRGB(255, 255, 255)

			nameLabel.TextSize = 22

			nameLabel.Font = Enum.Font.GothamBold

			nameLabel.TextXAlignment =

				Enum.TextXAlignment.Left

			nameLabel.Parent = row

			local valueLabel = Instance.new("TextLabel")

			valueLabel.Name = "Value"

			valueLabel.Size = UDim2.fromOffset(240, 42)

			valueLabel.Position = UDim2.fromOffset(

				490,

				0

			)

			valueLabel.BackgroundTransparency = 1

			valueLabel.Text = "---"

			valueLabel.TextColor3 = config.Color

			valueLabel.TextSize = 22

			valueLabel.Font = Enum.Font.GothamBlack

			valueLabel.TextXAlignment =

				Enum.TextXAlignment.Right

			valueLabel.Parent = row

			rowRefs[index] = {

				Row = row,

				Name = nameLabel,

				Value = valueLabel,

			}

		end

		stands[info.Key] = {

			Model = model,

			Rows = rowRefs,

			Config = config,

		}

	end

end

--==================================================
-- ЗАПИСЬ ДАННЫХ
--==================================================

local function writeStore(store, userId, value)

	lastWritten[store.Key] = lastWritten[store.Key] or {}

	if lastWritten[store.Key][userId] == value then

		return

	end

	local success, err = pcall(function()

		store.Store:SetAsync(

			tostring(userId),

			math.floor(value)

		)

	end)

	if success then

		lastWritten[store.Key][userId] = value

	else

		warn(

			"[Leaderboards] Ошибка записи",

			store.Key,

			userId,

			err

		)

	end

end

local function writeAllPlayers()

	for _, player in ipairs(Players:GetPlayers()) do

		if player:GetAttribute("DataLoaded") ~= true then

			continue

		end

		local folder = PlayerData:FindFirstChild(

			tostring(player.UserId)

		)

		if not folder then

			continue

		end

		for _, store in ipairs(stores) do

			writeStore(

				store,

				player.UserId,

				store.Read(folder)

			)

		end

	end

end

--==================================================
-- ЧТЕНИЕ И ОБНОВЛЕНИЕ ТАБЛО
--==================================================

local function refreshBoards()

	local results = {}

	for _, store in ipairs(stores) do

		local list = {}

		local success, page = pcall(function()

			return store.Store:GetSortedPage(

				false,

				TOP_SIZE

			)

		end)

		if success and page then

			for _, entry in ipairs(

				page:GetCurrentPage()

				) do

				local userId = tonumber(entry.key)

				if userId then

					table.insert(list, {

						UserId = userId,

						Value = entry.value,

					})

				end

			end

		end

		results[store.Key] = list

	end

	-- Обновляем текст на досках

	for key, list in pairs(results) do

		local stand = stands[key]

		if not stand then

			continue

		end

		for index = 1, TOP_SIZE do

			local ref = stand.Rows[index]

			local entry = list[index]

			if entry then

				ref.Name.Text = loadName(

					entry.UserId

				)

				ref.Value.Text = stand.Config.Format(

					entry.Value

				)

				ref.Row:SetAttribute(

					"UserId",

					entry.UserId

				)

			else

				ref.Name.Text = "---"

				ref.Value.Text = "---"

				ref.Row:SetAttribute("UserId", 0)

			end

		end

	end

	-- Отправляем данные клиентам

	-- (для позиций и имён в других системах)

	UpdateRemote:FireAllClients(results)

end

--==================================================
-- ЦИКЛЫ
--==================================================

task.spawn(function()

	while true do

		task.wait(WRITE_INTERVAL)

		writeAllPlayers()

	end

end)

task.spawn(function()

	while true do

		task.wait(REFRESH_INTERVAL)

		refreshBoards()

	end

end)

-- Запись при выходе игрока

Players.PlayerRemoving:Connect(function(player)

	local folder = PlayerData:FindFirstChild(

		tostring(player.UserId)

	)

	if not folder then

		return

	end

	for _, store in ipairs(stores) do

		writeStore(

			store,

			player.UserId,

			store.Read(folder)

		)

	end

end)

--==================================================
-- ЗАПУСК
--==================================================

createStands()

task.delay(5, refreshBoards)

print("==========================================")

print("✅ LEADERBOARD MANAGER ЗАПУЩЕН")

print("✅ Стендов создано:", #STAND_POSITIONS)

print("✅ Таблиц:", #stores)

print("✅ Запись каждые", WRITE_INTERVAL, "с")

print("==========================================")
