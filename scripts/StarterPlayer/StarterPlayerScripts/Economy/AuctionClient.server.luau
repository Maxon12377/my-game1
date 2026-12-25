--!strict
-- StarterPlayerScripts/Economy/AuctionClient (LocalScript)
-- Аукцион в общем стиле игры (как окна «Инвентарь» / «Апгрейд» / «Шансы»):
-- кнопка в нижнем ряду меню, тёмная панель 92x80, сетка карточек с картинками
-- яиц из EggConfig, вкладки, фильтр по редкости, диалоги и таймеры.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local economyFolder = ReplicatedStorage:WaitForChild("Economy", 15)
if economyFolder == nil then
	warn("[AuctionClient] Нет папки ReplicatedStorage/Economy")
	return
end
local remotesFolder = economyFolder:WaitForChild("Remotes", 15)
if remotesFolder == nil then
	warn("[AuctionClient] Нет папки Remotes")
	return
end
local Config = require(economyFolder:WaitForChild("EconomyConfig", 15) :: ModuleScript)
local actionRemote = remotesFolder:WaitForChild("AuctionAction", 15) :: RemoteEvent
local snapshotRemote = remotesFolder:WaitForChild("AuctionSnapshot", 15) :: RemoteEvent
local inventoryRemote = remotesFolder:WaitForChild("InventorySync", 15) :: RemoteEvent

-- EggConfig кликера: картинки и названия скинов яиц
local EggConfig: any = nil
local eggConfigModule = ReplicatedStorage:WaitForChild("EggConfig", 5)
if eggConfigModule ~= nil then
	local ok, mod = pcall(require, eggConfigModule :: ModuleScript)
	if ok then
		EggConfig = mod
	end
end

-- ===================== Состояние (копия серверной правды) =====================
local coins = 0
local eggs: { [string]: any } = {}
local myLotIds: { [string]: boolean } = {}
local lots: { any } = {}
local filterRarity = "All"
local activeTab = "inventory"
local inventoryLoaded = false -- первый снимок от сервера получен

local function newRequestId(): string
	return HttpService:GenerateGUID(false)
end

local renderTab: () -> ()
local showErrorTextLocal: (string) -> ()

local function sendAction(action: string, payload: { [string]: any })
	actionRemote:FireServer(action, payload, newRequestId())
end

-- ===================== Ошибки сервера -> русский текст =====================
local ERROR_TEXT: { [string]: string } = {
	duplicate = "Действие уже обработано, повторите позже",
	cooldown = "Слишком быстро, подождите секунду",
	no_egg = "Яйцо не найдено",
	locked = "Яйцо уже выставлено на аукционе",
	not_enough_coins = "Недостаточно монет",
	max_lots = "Достигнут лимит активных лотов (10)",
	closed = "Лот уже выкуплен или закрыт",
	not_found = "Лот не найден",
	self_bid = "Нельзя ставить на свой лот",
	self_buy = "Нельзя выкупать свой лот",
	not_owner = "Это не ваш лот",
	has_bids = "Нельзя отменить лот, на который уже есть ставки",
	too_low = "Ставка слишком низкая",
	no_buyout = "У этого лота нет мгновенного выкупа",
	ended = "Аукцион по этому лоту завершён",
	conflict = "Лот только что изменился, повторите действие",
	store_error = "Ошибка сохранения, повторите попытку",
	readonly = "Инвентарь временно недоступен (сессия занята)",
	server_closing = "Сервер закрывается, действие отменено",
	transfer_failed = "Не удалось передать яйцо, монеты возвращены",
	bad_price = "Некорректная стартовая цена",
	bad_buyout = "Цена выкупа должна быть выше стартовой",
	bad_amount = "Некорректная сумма ставки",
	bad_input = "Некорректные данные",
	bad_action = "Неизвестное действие",
	error = "Ошибка сервера",
}

-- ===================== Стиль игры: звуки, кнопки, подписи =====================
local function makeSound(id: number, fallback: string, volume: number): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = if id > 0 then ("rbxassetid://%d"):format(id) else fallback
	sound.Volume = volume
	sound.Parent = SoundService
	return sound
end

local clickSound = makeSound(105197101727313, "rbxasset://sounds/clickfast.wav", 0.4)

local function playClick()
	local copy = clickSound:Clone()
	copy.Parent = SoundService
	copy.Ended:Connect(function()
		copy:Destroy()
	end)
	copy:Play()
end

local function round(object: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = object
end

local function makeLabel(text: string, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = text
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	return l
end

local function makeButton(parent: Instance, text: string, color: Color3): TextButton
	local button = Instance.new("TextButton")
	button.BackgroundColor3 = color
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = text
	button.AutoButtonColor = false
	button.Parent = parent
	round(button)

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 190))
	gradient.Parent = button

	local buttonScale = Instance.new("UIScale")
	buttonScale.Parent = button
	local function animate(value: number)
		TweenService:Create(buttonScale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = value }):Play()
	end
	button.MouseEnter:Connect(function()
		animate(1.07)
	end)
	button.MouseLeave:Connect(function()
		animate(1)
	end)
	button.MouseButton1Down:Connect(function()
		animate(0.9)
	end)
	button.MouseButton1Up:Connect(function()
		animate(1.07)
	end)
	button.Activated:Connect(function()
		playClick()
		buttonScale.Scale = 0.9
		animate(1)
	end)
	return button
end

local function popOnOpen(frame: Frame)
	local frameScale = Instance.new("UIScale")
	frameScale.Parent = frame
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			frameScale.Scale = 0.6
			TweenService:Create(frameScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end
	end)
end

-- ===================== Редкости и скины =====================
local RARITY_RU: { [string]: string } = {
	Common = "Обычное",
	Uncommon = "Необычное",
	Rare = "Редкое",
	Epic = "Эпическое",
	Mythic = "Мифическое",
}

local function rarityColor(name: string): Color3
	local def = Config.getRarity(name)
	if def ~= nil then
		return def.color
	end
	return Color3.fromRGB(200, 200, 200)
end

local function rarityStep(name: string): number
	local def = Config.getRarity(name)
	if def ~= nil then
		return def.bidStep
	end
	return 1
end

local function rarityRu(name: string): string
	return RARITY_RU[name] or name
end

type SkinDisplay = { name: string, rarityRu: string, skinNumericId: number? }

local function skinDisplay(skinIdAny: any, rarityAny: any): SkinDisplay
	local skinId = tostring(skinIdAny or "")
	local numericId = tonumber(skinId)
	local name = "Яйцо"
	local clickerRarityName: string? = nil
	if numericId ~= nil and EggConfig ~= nil and EggConfig.EGGS ~= nil then
		local info = EggConfig.EGGS[math.floor(numericId)]
		if info ~= nil then
			name = tostring(info.name)
			if info.rarity ~= nil and info.rarity.name ~= nil then
				clickerRarityName = tostring(info.rarity.name)
			end
		end
	end
	if name == "Яйцо" then
		if skinId == "default" or skinId == "test_skin" then
			name = "Тестовое яйцо"
		elseif numericId ~= nil then
			name = "Яйцо #" .. tostring(math.floor(numericId))
		end
	end
	local rarityKey = tostring(rarityAny or "")
	local ru = RARITY_RU[rarityKey] or clickerRarityName or rarityKey
	return { name = name, rarityRu = ru, skinNumericId = numericId }
end

local function applyEggImage(image: ImageLabel, skinIdAny: any): boolean
	local numericId = tonumber(tostring(skinIdAny or ""))
	if EggConfig == nil or EggConfig.apply == nil or numericId == nil then
		return false
	end
	local ok = pcall(EggConfig.apply, image, math.floor(numericId))
	return ok
end

-- ===================== GUI: каркас окна (как makePanel в кликере) =====================
local gui = Instance.new("ScreenGui")
gui.Name = "AuctionGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10 -- поверх EggGui при любом порядке создания GUI
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.Parent = PlayerGui

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromScale(0.92, 0.8)
panel.BackgroundColor3 = Color3.fromRGB(20, 18, 32)
panel.BorderSizePixel = 0
panel.Visible = false
panel.ZIndex = 30
panel.Active = true -- клики не проходят к яйцу под окном
panel.Parent = gui
round(panel)
popOnOpen(panel)

local coinsLabel = makeLabel("Монеты: 0", Color3.fromRGB(255, 210, 80))
coinsLabel.Position = UDim2.new(0, 14, 0, 8)
coinsLabel.Size = UDim2.new(0.34, 0, 0, 34)
coinsLabel.ZIndex = 31
coinsLabel.Parent = panel

local header = makeLabel("Аукцион", Color3.fromRGB(255, 240, 210))
header.AnchorPoint = Vector2.new(0.5, 0.5)
header.Position = UDim2.fromScale(0.5, 0.065)
header.Size = UDim2.fromScale(0.45, 0.075)
header.TextXAlignment = Enum.TextXAlignment.Center
header.ZIndex = 31
header.Parent = panel

local closeButton = makeButton(panel, "X", Color3.fromRGB(200, 60, 60))
closeButton.Position = UDim2.new(1, -50, 0, 10)
closeButton.Size = UDim2.fromOffset(40, 40)
closeButton.ZIndex = 31

local errorLabel = makeLabel("", Color3.fromRGB(255, 220, 220))
errorLabel.BackgroundTransparency = 0.2
errorLabel.BackgroundColor3 = Color3.fromRGB(120, 35, 35)
errorLabel.Position = UDim2.new(0, 14, 0.125, 0)
errorLabel.Size = UDim2.new(1, -28, 0, 26)
errorLabel.TextXAlignment = Enum.TextXAlignment.Center
errorLabel.ZIndex = 33
errorLabel.Visible = false
errorLabel.Parent = panel
round(errorLabel)

local errorToken = 0
showErrorTextLocal = function(text: string)
	errorToken += 1
	local token = errorToken
	errorLabel.Text = text
	errorLabel.Visible = true
	task.delay(4, function()
		if errorToken == token then
			errorLabel.Visible = false
		end
	end)
end

local function mapReason(codeRaw: string): string
	local code = codeRaw
	local extra = ""
	local colon = string.find(codeRaw, ":", 1, true)
	if colon ~= nil then
		code = string.sub(codeRaw, 1, colon - 1)
		extra = string.sub(codeRaw, colon + 1)
	end
	local text = ERROR_TEXT[code] or ERROR_TEXT.error
	if code == "too_low" and #extra > 0 then
		text = "Минимальная ставка: " .. extra .. " монет"
	end
	return text
end

-- Вкладки в стиле нижнего меню игры
type TabDef = { id: string, label: string, color: Color3 }
local tabDefs: { TabDef } = {
	{ id = "inventory", label = "🎒 Инвентарь", color = Color3.fromRGB(80, 160, 255) },
	{ id = "auction", label = "🔨 Аукцион", color = Color3.fromRGB(255, 130, 70) },
	{ id = "mylots", label = "🏷 Мои лоты", color = Color3.fromRGB(90, 205, 90) },
}
local tabButtons: { [string]: TextButton } = {}
local tabColors: { [string]: Color3 } = {}
for i, def in ipairs(tabDefs) do
	local b = makeButton(panel, def.label, def.color)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.18 + (i - 1) * 0.32, 0.185)
	b.Size = UDim2.fromScale(0.30, 0.055)
	b.ZIndex = 31
	tabButtons[def.id] = b
	tabColors[def.id] = def.color
	local tabId = def.id
	b.Activated:Connect(function()
		activeTab = tabId
		renderTab()
	end)
end

-- Фильтр по редкости
local filterLabel = makeLabel("Редкость:", Color3.fromRGB(255, 240, 210))
filterLabel.Position = UDim2.new(0, 14, 0.24, 0)
filterLabel.Size = UDim2.new(0.11, 0, 0, 26)
filterLabel.ZIndex = 31
filterLabel.Parent = panel

type FilterDef = { key: string, label: string }
local filterDefs: { FilterDef } = {
	{ key = "All", label = "Все" },
	{ key = "Common", label = "Обычное" },
	{ key = "Uncommon", label = "Необычное" },
	{ key = "Rare", label = "Редкое" },
	{ key = "Epic", label = "Эпическое" },
	{ key = "Mythic", label = "Мифическое" },
}
local filterButtons: { [string]: TextButton } = {}
local filterColors: { [string]: Color3 } = {}
for i, def in ipairs(filterDefs) do
	local baseColor = if def.key == "All" then Color3.fromRGB(120, 125, 145) else rarityColor(def.key)
	local b = makeButton(panel, def.label, baseColor)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.205 + (i - 1) * 0.132, 0.25)
	b.Size = UDim2.fromScale(0.125, 0.038)
	b.ZIndex = 31
	filterButtons[def.key] = b
	filterColors[def.key] = baseColor
	local filterKey = def.key
	b.Activated:Connect(function()
		filterRarity = filterKey
		renderTab()
	end)
end

-- Прокручиваемая сетка карточек, как в инвентаре кликера
local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.new(0, 10, 0.285, 0)
scroll.Size = UDim2.new(1, -20, 0.705, -10)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.ScrollBarThickness = 6
scroll.ZIndex = 31
scroll.Parent = panel

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(205, 265)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = scroll

local emptyLabel = makeLabel("", Color3.fromRGB(255, 240, 210))
emptyLabel.AnchorPoint = Vector2.new(0.5, 0.5)
emptyLabel.Position = UDim2.fromScale(0.5, 0.55)
emptyLabel.Size = UDim2.fromScale(0.85, 0.09)
emptyLabel.TextXAlignment = Enum.TextXAlignment.Center
emptyLabel.ZIndex = 34
emptyLabel.Visible = false
emptyLabel.Parent = panel

-- ===================== Диалог ввода (выставление / ставка) =====================
local dialog = Instance.new("Frame")
dialog.AnchorPoint = Vector2.new(0.5, 0.5)
dialog.Position = UDim2.fromScale(0.5, 0.5)
dialog.Size = UDim2.fromOffset(360, 240)
dialog.BackgroundColor3 = Color3.fromRGB(20, 18, 32)
dialog.BorderSizePixel = 0
dialog.Visible = false
dialog.ZIndex = 40
dialog.Active = true
dialog.Parent = gui
round(dialog)
popOnOpen(dialog)

local dialogTitle = makeLabel("", Color3.fromRGB(255, 240, 210))
dialogTitle.Position = UDim2.new(0, 16, 0, 12)
dialogTitle.Size = UDim2.new(1, -32, 0, 28)
dialogTitle.TextXAlignment = Enum.TextXAlignment.Center
dialogTitle.ZIndex = 41
dialogTitle.Parent = dialog

local input1Label = makeLabel("", Color3.fromRGB(255, 240, 210))
input1Label.Position = UDim2.new(0, 16, 0, 50)
input1Label.Size = UDim2.new(1, -32, 0, 22)
input1Label.ZIndex = 41
input1Label.Parent = dialog

local function makeTextBox(y: number): TextBox
	local box = Instance.new("TextBox")
	box.Position = UDim2.new(0, 16, 0, y)
	box.Size = UDim2.new(1, -32, 0, 36)
	box.BackgroundColor3 = Color3.fromRGB(45, 40, 66)
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.PlaceholderColor3 = Color3.fromRGB(170, 165, 190)
	box.Font = Enum.Font.FredokaOne
	box.TextSize = 17
	box.ClearTextOnFocus = false
	box.ZIndex = 41
	box.Parent = dialog
	round(box)
	return box
end

local input1 = makeTextBox(74)
local input2Label = makeLabel("", Color3.fromRGB(255, 240, 210))
input2Label.Position = UDim2.new(0, 16, 0, 118)
input2Label.Size = UDim2.new(1, -32, 0, 22)
input2Label.ZIndex = 41
input2Label.Parent = dialog
local input2 = makeTextBox(142)

local confirmButton = makeButton(dialog, "Подтвердить", Color3.fromRGB(90, 205, 90))
confirmButton.Position = UDim2.new(0, 16, 0, 190)
confirmButton.Size = UDim2.fromOffset(158, 38)
confirmButton.ZIndex = 41

local cancelDialogButton = makeButton(dialog, "Отмена", Color3.fromRGB(200, 60, 60))
cancelDialogButton.Position = UDim2.new(1, -174, 0, 190)
cancelDialogButton.Size = UDim2.fromOffset(158, 38)
cancelDialogButton.ZIndex = 41

local dialogMode = ""
local dialogUid = ""
local dialogLotId = ""

local function closeDialog()
	dialog.Visible = false
	dialogMode = ""
end

cancelDialogButton.Activated:Connect(closeDialog)

confirmButton.Activated:Connect(function()
	if dialogMode == "list" then
		local startPrice = tonumber(input1.Text)
		local buyoutPrice = tonumber(input2.Text)
		if startPrice == nil or startPrice <= 0 then
			showErrorTextLocal("Укажите стартовую цену больше 0")
			return
		end
		if buyoutPrice == nil then
			buyoutPrice = 0
		end
		startPrice = math.floor(startPrice)
		buyoutPrice = math.floor(buyoutPrice)
		local egg = eggs[dialogUid]
		if egg ~= nil then
			egg.lockedBy = "pending"
		end
		coins -= Config.deposit(startPrice)
		local uid = dialogUid
		closeDialog()
		renderTab()
		sendAction("CreateLot", {
			uid = uid,
			startPrice = startPrice,
			buyoutPrice = buyoutPrice,
			duration = Config.DEFAULT_LOT_DURATION,
		})
	elseif dialogMode == "bid" then
		local amount = tonumber(input1.Text)
		if amount == nil or amount <= 0 then
			showErrorTextLocal("Укажите сумму ставки больше 0")
			return
		end
		amount = math.floor(amount)
		coins -= amount
		local lotId = dialogLotId
		closeDialog()
		renderTab()
		sendAction("PlaceBid", { lotId = lotId, amount = amount })
	end
end)

local function openListDialog(egg: any)
	dialogMode = "list"
	dialogUid = tostring(egg.uid)
	dialogLotId = ""
	local display = skinDisplay(egg.skinId, egg.rarity)
	dialogTitle.Text = ("Выставить: %s (#%s)"):format(display.name, tostring(egg.serial))
	input1Label.Text = "Стартовая цена (монеты):"
	input1.Text = ""
	input1.PlaceholderText = tostring(math.floor(Config.quickSellValue(tonumber(egg.value) or 0) * 1.2))
	input2Label.Text = "Цена выкупа (0 = выкупа нет):"
	input2.Text = ""
	input2.PlaceholderText = "0"
	input2Label.Visible = true
	input2.Visible = true
	dialog.Visible = true
end

local function openBidDialog(lot: any)
	dialogMode = "bid"
	dialogLotId = tostring(lot.lotId)
	local display = skinDisplay(lot.skinId, lot.rarity)
	local step = rarityStep(tostring(lot.rarity))
	local minBid = math.floor(tonumber(lot.currentBid) or 0)
	if (tonumber(lot.leaderUserId) or 0) == 0 then
		minBid = math.floor(tonumber(lot.startPrice) or 0)
	else
		minBid += step
	end
	dialogTitle.Text = ("Ставка: %s"):format(display.name)
	input1Label.Text = "Сумма ставки (мин. " .. tostring(minBid) .. "):"
	input1.Text = tostring(minBid)
	input1.PlaceholderText = tostring(minBid)
	input2Label.Visible = false
	input2.Visible = false
	dialog.Visible = true
end

-- ===================== Открытие/закрытие и кнопка в меню игры =====================
local function closeEggPanels()
	local eggGui = PlayerGui:FindFirstChild("EggGui")
	if eggGui == nil then
		return
	end
	for _, child in ipairs(eggGui:GetChildren()) do
		if child:IsA("Frame") and child.Size == UDim2.fromScale(0.92, 0.8) then
			child.Visible = false
		end
	end
end

local function setPanelOpen(open: boolean)
	if open then
		closeEggPanels()
		panel.Visible = true
		local okRender, err = pcall(renderTab)
		if not okRender then
			warn("[AuctionClient] Ошибка отрисовки окна:", err)
		end
		sendAction("RequestSnapshot", {})
		print("[AuctionClient] Окно открыто")
	else
		panel.Visible = false
		closeDialog()
		print("[AuctionClient] Окно закрыто")
	end
end

-- Один обработчик на MouseButton1Click и Activated: клик вызывает оба
-- события, поэтому защищаемся от двойного срабатывания паузой 0.35 сек.
local lastToggleAt = 0
local function onAuctionButtonPressed()
	local now = os.clock()
	if (now - lastToggleAt) < 0.35 then
		return
	end
	lastToggleAt = now
	print("[AuctionClient] Нажата кнопка «Аукцион»")
	setPanelOpen(not panel.Visible)
end

closeButton.Activated:Connect(function()
	setPanelOpen(false)
end)
closeButton.MouseButton1Click:Connect(function()
	setPanelOpen(false)
end)

-- Запасная кнопка (если окна кликера нет): внизу справа, в том же стиле
local fallbackButton = makeButton(gui, "🔨 Аукцион", Color3.fromRGB(170, 110, 255))
fallbackButton.AnchorPoint = Vector2.new(0.5, 0.5)
fallbackButton.Position = UDim2.fromScale(0.875, 0.92)
fallbackButton.Size = UDim2.fromScale(0.23, 0.07)
fallbackButton.ZIndex = 2
fallbackButton.Activated:Connect(onAuctionButtonPressed)
fallbackButton.MouseButton1Click:Connect(onAuctionButtonPressed)

-- Встроить кнопку «Аукцион» в нижний ряд рядом с Инвентарь/Апгрейд/Шансы
local function findEggMenuButtons(): { [string]: TextButton }
	local found: { [string]: TextButton } = {}
	local eggGui = PlayerGui:FindFirstChild("EggGui")
	if eggGui == nil then
		return found
	end
	for _, d in ipairs(eggGui:GetDescendants()) do
		if d:IsA("TextButton") then
			local t = d.Text
			if string.find(t, "Инвентарь", 1, true) ~= nil then
				found.inventory = d
			elseif string.find(t, "Апгрейд", 1, true) ~= nil then
				found.upgrade = d
			elseif string.find(t, "Шансы", 1, true) ~= nil then
				found.chances = d
			end
		end
	end
	return found
end

task.spawn(function()
	-- Ищем меню кликера без лимита времени: EggGui может появиться позже
	-- (EggClient ждёт папки Eggs/leaderstats от EggServer).
	while true do
		local found = findEggMenuButtons()
		local inventoryButton = found.inventory
		local upgradeButton = found.upgrade
		local chancesButton = found.chances
		if inventoryButton ~= nil and upgradeButton ~= nil and chancesButton ~= nil then
			local parent = inventoryButton.Parent
			if parent ~= nil then
				local auctionButton = makeButton(parent, "🔨 Аукцион", Color3.fromRGB(170, 110, 255))
				auctionButton.AnchorPoint = Vector2.new(0.5, 0.5)
				auctionButton.ZIndex = 2

				local centers: { [TextButton]: number } = {
					[inventoryButton] = 0.125,
					[upgradeButton] = 0.375,
					[chancesButton] = 0.625,
					[auctionButton] = 0.875,
				}
				for button, centerX in pairs(centers) do
					button.Position = UDim2.fromScale(centerX, 0.92)
					button.Size = UDim2.fromScale(0.23, 0.07)
				end

				fallbackButton.Visible = false
				auctionButton.Activated:Connect(onAuctionButtonPressed)
				auctionButton.MouseButton1Click:Connect(onAuctionButtonPressed)
				print("[AuctionClient] Кнопка встроена в нижнее меню кликера")
				break
			end
		end
		task.wait(0.5)
	end
end)

-- ===================== Таймеры =====================
local timerLabels: { { label: TextLabel, endsAt: number } } = {}

local function formatTimeLeft(endsAt: number): string
	local left = math.floor(endsAt - os.time())
	if left <= 0 then
		return "Завершается…"
	end
	local m = math.floor(left / 60)
	local s = left % 60
	return string.format("%d:%02d", m, s)
end

task.spawn(function()
	while true do
		task.wait(0.5)
		for i = #timerLabels, 1, -1 do
			local entry = timerLabels[i]
			if entry.label.Parent == nil then
				table.remove(timerLabels, i)
			else
				entry.label.Text = formatTimeLeft(entry.endsAt)
			end
		end
	end
end)

-- ===================== Карточки (как в инвентаре кликера) =====================
local function clearCards()
	timerLabels = table.create(0)
	for _, child in ipairs(scroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

local function cardLabel(card: Frame, text: string, y: number, height: number, color: Color3, centered: boolean): TextLabel
	local l = makeLabel(text, color)
	l.Position = UDim2.new(0, 6, 0, y)
	l.Size = UDim2.new(1, -12, 0, height)
	l.TextXAlignment = if centered then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	l.ZIndex = 33
	l.Parent = card
	return l
end

local function makeCard(order: number, rarityName: string, skinIdAny: any): Frame
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.fromRGB(45, 40, 66)
	card.BorderSizePixel = 0
	card.ZIndex = 32
	card.Parent = scroll
	round(card)

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = rarityColor(rarityName)
	stroke.Thickness = 2
	stroke.Parent = card

	local fallback = makeLabel("🥚", Color3.fromRGB(255, 240, 210))
	fallback.Position = UDim2.new(0.5, -50, 0, 8)
	fallback.Size = UDim2.fromOffset(100, 100)
	fallback.TextXAlignment = Enum.TextXAlignment.Center
	fallback.ZIndex = 33
	fallback.Parent = card

	local image = Instance.new("ImageLabel")
	image.Position = UDim2.new(0.5, -50, 0, 8)
	image.Size = UDim2.fromOffset(100, 100)
	image.BackgroundTransparency = 1
	image.ZIndex = 34
	image.Parent = card
	if applyEggImage(image, skinIdAny) then
		fallback.Visible = false
	end

	return card
end

local function cardButton(card: Frame, text: string, color: Color3, x: number, width: number): TextButton
	local b = makeButton(card, text, color)
	b.Position = UDim2.fromOffset(x, 218)
	b.Size = UDim2.fromOffset(width, 38)
	b.ZIndex = 35
	return b
end

local function matchesFilter(rarity: string): boolean
	return filterRarity == "All" or rarity == filterRarity
end

local function renderHeader()
	coinsLabel.Text = if inventoryLoaded then ("Монеты: " .. tostring(math.floor(coins))) else "Монеты: …"
	for tab, btn in pairs(tabButtons) do
		local base = tabColors[tab]
		btn.BackgroundColor3 = if tab == activeTab then base else Color3.fromRGB(70, 64, 95)
	end
	for key, btn in pairs(filterButtons) do
		local base = filterColors[key]
		btn.BackgroundColor3 = if key == filterRarity then base else base:Lerp(Color3.fromRGB(90, 88, 105), 0.55)
	end
end


local function renderInventory()
	clearCards()

	-- Одинаковые яйца (тот же скин и редкость) стакаются в одну карточку.
	-- Действия работают с самым дорогим свободным яйцом стопки
	-- (представителем), остальные просто лежат за ним счётчиком ×N.
	local stacksByKey: { [string]: any } = {}
	local stacks: { any } = {}
	for _, egg in pairs(eggs) do
		if matchesFilter(tostring(egg.rarity)) then
			local key = tostring(egg.skinId) .. "|" .. tostring(egg.rarity)
			local stack = stacksByKey[key]
			if stack == nil then
				stack = { eggs = {}, representative = egg }
				stacksByKey[key] = stack
				table.insert(stacks, stack)
			end
			table.insert(stack.eggs, egg)
		end
	end

	for _, stack in ipairs(stacks) do
		local bestUnlocked: any = nil
		local bestLocked: any = nil
		for _, egg in ipairs(stack.eggs) do
			if egg.lockedBy == nil then
				if bestUnlocked == nil or (tonumber(egg.value) or 0) > (tonumber(bestUnlocked.value) or 0) then
					bestUnlocked = egg
				end
			else
				if bestLocked == nil or (tonumber(egg.value) or 0) > (tonumber(bestLocked.value) or 0) then
					bestLocked = egg
				end
			end
		end
		stack.representative = bestUnlocked or bestLocked
	end

	table.sort(stacks, function(a: any, b: any)
		return (tonumber(a.representative.value) or 0) > (tonumber(b.representative.value) or 0)
	end)

	emptyLabel.Visible = #stacks == 0
	if inventoryLoaded then
		emptyLabel.Text = "Нет яиц\nТапайте по яйцу в игре — выпавшие яйца появятся здесь автоматически"
	else
		emptyLabel.Text = "Загрузка инвентаря…"
	end

	for i, stack in ipairs(stacks) do
		local egg = stack.representative
		local count = #stack.eggs
		local lockedCount = 0
		for _, e in ipairs(stack.eggs) do
			if e.lockedBy ~= nil then
				lockedCount += 1
			end
		end
		local locked = egg.lockedBy ~= nil -- представитель залочен => залочены все
		local display = skinDisplay(egg.skinId, egg.rarity)
		local card = makeCard(i, tostring(egg.rarity), egg.skinId)

		if count > 1 then
			local badge = makeLabel("×" .. tostring(count), Color3.new(1, 1, 1))
			badge.BackgroundTransparency = 0.1
			badge.BackgroundColor3 = Color3.fromRGB(230, 140, 30)
			badge.Position = UDim2.new(1, -54, 0, 8)
			badge.Size = UDim2.fromOffset(46, 26)
			badge.TextXAlignment = Enum.TextXAlignment.Center
			badge.TextStrokeTransparency = 0.3
			badge.ZIndex = 35
			badge.Parent = card
			round(badge)
		end

		cardLabel(card, display.name, 112, 24, Color3.new(1, 1, 1), true)
		cardLabel(card, display.rarityRu, 136, 18, rarityColor(tostring(egg.rarity)), true)
		cardLabel(card, string.format("#%s • %d монет", tostring(egg.serial), math.floor(tonumber(egg.value) or 0)), 156, 20, Color3.fromRGB(255, 240, 210), true)

		local gain = Config.quickSellValue(tonumber(egg.value) or 0)
		local statusText: string
		local statusColor: Color3
		if locked then
			statusText = if count > 1 then "Все на аукционе" else "На аукционе"
			statusColor = Color3.fromRGB(255, 200, 90)
		else
			statusText = "Квик-селл: +" .. tostring(gain)
			if lockedCount > 0 then
				statusText ..= " • на аукционе: " .. tostring(lockedCount)
			end
			statusColor = Color3.fromRGB(255, 240, 210)
		end
		cardLabel(card, statusText, 178, 20, statusColor, true)

		local gray = Color3.fromRGB(105, 100, 120)
		local quickBtn = cardButton(card, "Квик-селл", if locked then gray else Color3.fromRGB(190, 130, 30), 8, 92)
		local listBtn = cardButton(card, "Выставить", if locked then gray else Color3.fromRGB(50, 170, 80), 105, 92)

		local eggCopy = egg
		quickBtn.Activated:Connect(function()
			if eggCopy.lockedBy ~= nil then
				showErrorTextLocal(ERROR_TEXT.locked)
				return
			end
			local uid = tostring(eggCopy.uid)
			coins += Config.quickSellValue(tonumber(eggCopy.value) or 0)
			eggs[uid] = nil
			renderTab()
			sendAction("QuickSell", { uid = uid })
		end)
		listBtn.Activated:Connect(function()
			if eggCopy.lockedBy ~= nil then
				showErrorTextLocal(ERROR_TEXT.locked)
				return
			end
			openListDialog(eggCopy)
		end)
	end
end

local function renderAuction()
	clearCards()
	local list: { any } = {}
	for _, lot in ipairs(lots) do
		if matchesFilter(tostring(lot.rarity)) then
			table.insert(list, lot)
		end
	end
	table.sort(list, function(a: any, b: any)
		return (tonumber(a.endsAt) or 0) < (tonumber(b.endsAt) or 0)
	end)

	emptyLabel.Visible = #list == 0
	emptyLabel.Text = "Нет активных лотов"

	for i, lot in ipairs(list) do
		local display = skinDisplay(lot.skinId, lot.rarity)
		local card = makeCard(i, tostring(lot.rarity), lot.skinId)
		cardLabel(card, display.name, 112, 24, Color3.new(1, 1, 1), true)
		cardLabel(card, display.rarityRu, 136, 18, rarityColor(tostring(lot.rarity)), true)

		local current = math.floor(tonumber(lot.currentBid) or 0)
		local startPrice = math.floor(tonumber(lot.startPrice) or 0)
		local leaderName = tostring(lot.leaderName or "")
		local bidText = if current > 0 then (tostring(current) .. " (" .. leaderName .. ")") else ("Старт: " .. tostring(startPrice))
		if (tonumber(lot.leaderUserId) or 0) == LocalPlayer.UserId then
			bidText ..= " • ВЫ ВЕДЁТЕ"
		end
		cardLabel(card, bidText, 156, 20, Color3.fromRGB(255, 240, 210), true)
		cardLabel(card, "Продавец: " .. tostring(lot.sellerName), 178, 20, Color3.fromRGB(255, 240, 210), true)
		local timeLabel = cardLabel(card, formatTimeLeft(tonumber(lot.endsAt) or 0), 198, 18, Color3.fromRGB(255, 200, 90), true)
		table.insert(timerLabels, { label = timeLabel, endsAt = tonumber(lot.endsAt) or 0 })

		local lotCopy = lot
		local buyout = math.floor(tonumber(lotCopy.buyoutPrice) or 0)
		local ownLot = (tonumber(lotCopy.sellerUserId) or 0) == LocalPlayer.UserId
		if not ownLot then
			if buyout > 0 then
				local bidBtn = cardButton(card, "Ставка", Color3.fromRGB(80, 160, 255), 8, 92)
				bidBtn.Activated:Connect(function()
					openBidDialog(lotCopy)
				end)
				local buyBtn = cardButton(card, "Выкуп", Color3.fromRGB(230, 80, 60), 105, 92)
				buyBtn.Activated:Connect(function()
					coins -= buyout
					renderTab()
					sendAction("Buyout", { lotId = tostring(lotCopy.lotId) })
				end)
			else
				local bidBtn = cardButton(card, "Ставка", Color3.fromRGB(80, 160, 255), 10, 185)
				bidBtn.Activated:Connect(function()
					openBidDialog(lotCopy)
				end)
			end
		end
	end
end

local function renderMyLots()
	clearCards()
	local rows: { { lot: any, role: string } } = {}
	for _, lot in ipairs(lots) do
		if (tonumber(lot.sellerUserId) or 0) == LocalPlayer.UserId then
			table.insert(rows, { lot = lot, role = "продавец" })
		elseif (tonumber(lot.leaderUserId) or 0) == LocalPlayer.UserId then
			table.insert(rows, { lot = lot, role = "ваша ставка" })
		end
	end

	emptyLabel.Visible = #rows == 0
	emptyLabel.Text = "У вас нет активных лотов и ставок"

	for i, entry in ipairs(rows) do
		local lot = entry.lot
		local display = skinDisplay(lot.skinId, lot.rarity)
		local card = makeCard(i, tostring(lot.rarity), lot.skinId)
		cardLabel(card, display.name, 112, 24, Color3.new(1, 1, 1), true)
		cardLabel(card, display.rarityRu, 136, 18, rarityColor(tostring(lot.rarity)), true)

		local current = math.floor(tonumber(lot.currentBid) or 0)
		local infoText = string.format("%s • ставка: %d", entry.role, current)
		if entry.role == "продавец" then
			infoText = string.format("Продавец • старт %d", math.floor(tonumber(lot.startPrice) or 0))
		end
		cardLabel(card, infoText, 156, 20, Color3.fromRGB(255, 240, 210), true)
		local buyout = math.floor(tonumber(lot.buyoutPrice) or 0)
		local extraText = if buyout > 0 then ("Выкуп: " .. tostring(buyout)) else "Без выкупа"
		cardLabel(card, extraText, 178, 20, Color3.fromRGB(255, 240, 210), true)
		local timeLabel = cardLabel(card, formatTimeLeft(tonumber(lot.endsAt) or 0), 198, 18, Color3.fromRGB(255, 200, 90), true)
		table.insert(timerLabels, { label = timeLabel, endsAt = tonumber(lot.endsAt) or 0 })

		if entry.role == "продавец" then
			local lotCopy = lot
			local cancelBtn = cardButton(card, "Снять с аукциона", Color3.fromRGB(230, 80, 60), 10, 185)
			cancelBtn.Activated:Connect(function()
				local egg = eggs[tostring(lotCopy.uid)]
				if egg ~= nil then
					egg.lockedBy = nil
				end
				coins += Config.depositRefundOnCancel(tonumber(lotCopy.deposit) or 0)
				renderTab()
				sendAction("CancelLot", { lotId = tostring(lotCopy.lotId) })
			end)
		end
	end
end

renderTab = function()
	renderHeader()
	if activeTab == "inventory" then
		renderInventory()
	elseif activeTab == "auction" then
		renderAuction()
	else
		renderMyLots()
	end
end

-- ===================== Сетевые события =====================
inventoryRemote.OnClientEvent:Connect(function(data: any)
	if type(data) ~= "table" then
		return
	end
	-- Серверный снимок — источник правды: применяем целиком (откат оптимизма).
	inventoryLoaded = true
	if type(data.coins) == "number" then
		coins = math.floor(data.coins)
	end
	if type(data.eggs) == "table" then
		eggs = data.eggs
	end
	if type(data.lots) == "table" then
		myLotIds = data.lots
	end
	if type(data.error) == "string" then
		showErrorTextLocal(mapReason(data.error))
	end
	renderTab()
end)

snapshotRemote.OnClientEvent:Connect(function(data: any)
	if type(data) ~= "table" then
		return
	end
	if type(data.lots) == "table" then
		lots = data.lots
	end
	if type(data.error) == "string" then
		showErrorTextLocal(mapReason(data.error))
	end
	renderTab()
end)

renderTab()
sendAction("RequestSnapshot", {})
