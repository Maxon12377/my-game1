--==================================================
-- CRAZY NEIGHBOR
-- УПРАВЛЕНИЕ ЛУТОМ
--==================================================

local Players = game:GetService("Players")

local RS = game:GetService("ReplicatedStorage")

local ContextActionService =
	game:GetService("ContextActionService")

local player = Players.LocalPlayer

local remote = RS
	:WaitForChild("Remotes")
	:WaitForChild("DropLoot")

local ACTION_NAME = "DropCarriedLoot"

local active = false

local lastRequest = 0

--==================================================
-- СБРОС ПРЕДМЕТА
--==================================================

local function dropAction(actionName, inputState)

	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end

	if not active then
		return Enum.ContextActionResult.Pass
	end

	local now = os.clock()

	if now - lastRequest < 0.5 then
		return Enum.ContextActionResult.Sink
	end

	lastRequest = now

	remote:FireServer()

	return Enum.ContextActionResult.Sink

end

--==================================================
-- ПОКАЗ И СКРЫТИЕ КНОПКИ
--==================================================

local function updateButton()

	local count = player:GetAttribute("CarryCount") or 0

	if count > 0 and not active then

		active = true

		ContextActionService:BindAction(
			ACTION_NAME,
			dropAction,
			true,
			Enum.KeyCode.G,
			Enum.KeyCode.ButtonB
		)

		ContextActionService:SetTitle(
			ACTION_NAME,
			"DROP"
		)

		ContextActionService:SetPosition(
			ACTION_NAME,
			UDim2.new(1, -155, 1, -180)
		)

	elseif count == 0 and active then

		active = false

		ContextActionService:UnbindAction(
			ACTION_NAME
		)

	end

end

player:GetAttributeChangedSignal("CarryCount"):Connect(
	updateButton
)

updateButton()

print("✅ Управление предметами загружено!")