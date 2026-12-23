local tool = script.Parent
local handle = tool:WaitForChild("Handle")
local swingRemote = tool:WaitForChild("SwingEvent")

local COOLDOWN = 0.55
-- Положение как в CS: рукоять в руке, лезвие смотрит вперёд и слегка вправо
local GRIP_OFFSET = CFrame.new(0, -0.35, -0.25) * CFrame.Angles(math.rad(-90), math.rad(0), math.rad(90))

local debounce = false

local function playSwing()
	local baseGrip = tool.Grip
	tool.Grip = baseGrip * CFrame.Angles(math.rad(-65), math.rad(20), 0)
	task.wait(0.12)
	tool.Grip = baseGrip
end

tool.Equipped:Connect(function()
	tool.Grip = GRIP_OFFSET
end)

tool.Activated:Connect(function()
	if debounce then return end
	debounce = true

	swingRemote:FireServer()
	task.spawn(playSwing)

	task.wait(COOLDOWN)
	debounce = false
end)