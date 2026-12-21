--==================================================
-- CRAZY NEIGHBOR
-- ПРОЦЕДУРНЫЕ АНИМАЦИИ СОСЕДА R6
--==================================================

local RunService = game:GetService("RunService")

local player = game:GetService("Players").LocalPlayer

local ANG = CFrame.Angles

local RAD = math.rad

local CF = CFrame.new

local function animateNPC(npc)

	local root = npc:WaitForChild("HumanoidRootPart", 10)

	local torso = npc:WaitForChild("Torso", 10)

	if not root or not torso then
		return
	end

	local rootJoint = root:WaitForChild("RootJoint", 10)

	local neck = torso:WaitForChild("Neck", 10)

	local leftShoulder = torso:WaitForChild(
		"Left Shoulder",
		10
	)

	local rightShoulder = torso:WaitForChild(
		"Right Shoulder",
		10
	)

	local leftHip = torso:WaitForChild("Left Hip", 10)

	local rightHip = torso:WaitForChild("Right Hip", 10)

	if not rootJoint or not neck
		or not leftShoulder or not rightShoulder
		or not leftHip or not rightHip then

		warn("Не удалось найти суставы Бориса")

		return

	end

	local original = {}

	for _, joint in ipairs({

		rootJoint,

		neck,

		leftShoulder,

		rightShoulder,

		leftHip,

		rightHip,

		}) do

		original[joint] = joint.C0

	end

	local previousPosition = root.Position

	local phase = 0

	local attackStart = 0

	local previousState = ""

	local connection

	local function setJoint(joint, offset, alpha)

		if not joint.Parent then
			return
		end

		local desired = offset * original[joint]

		joint.C0 = joint.C0:Lerp(desired, alpha)

	end

	connection = RunService.PreSimulation:Connect(function(dt)

		if not npc:IsDescendantOf(workspace)
			or not root.Parent then

			connection:Disconnect()

			return

		end

		local position = root.Position

		local movement = position - previousPosition

		previousPosition = position

		-- Если игрок далеко, анимации не рассчитываем

		local character = player.Character

		local playerRoot = character
			and character:FindFirstChild("HumanoidRootPart")

		if playerRoot
			and (playerRoot.Position - position).Magnitude > 140 then

			return

		end

		local now = os.clock()

		local state = npc:GetAttribute("State") or "Patrol"

		if state ~= previousState then

			if state == "Attack" then
				attackStart = now
			end

			previousState = state

		end

		local velocity = root.AssemblyLinearVelocity

		local speed = Vector3.new(
			velocity.X,
			0,
			velocity.Z
		).Magnitude

		if dt > 0 then

			local measured = Vector3.new(
				movement.X,
				0,
				movement.Z
			).Magnitude / dt

			speed = math.max(speed, math.min(measured, 22))

		end

		local moving = speed > 1

		local running = state == "Chase"

		local alpha = 1 - math.exp(-14 * dt)

		local torsoPose = CF()

		local neckPose = CF()

		local leftArmPose = CF()

		local rightArmPose = CF()

		local leftLegPose = CF()

		local rightLegPose = CF()

		--==========================================
		-- ОГЛУШЕНИЕ
		--==========================================

		if state == "Stunned" then

			torsoPose =
				CF(0, -1.75, 0)
				* ANG(RAD(-77), 0, RAD(10))

			neckPose = ANG(
				0,
				0,
				RAD(math.sin(now * 6) * 14)
			)

			leftArmPose = ANG(
				RAD(-20),
				0,
				RAD(-62)
			)

			rightArmPose = ANG(
				RAD(-20),
				0,
				RAD(62)
			)

			leftLegPose = ANG(
				RAD(15),
				0,
				RAD(-13)
			)

			rightLegPose = ANG(
				RAD(-15),
				0,
				RAD(13)
			)

			--==========================================
			-- ПОИМКА
			--==========================================

		elseif state == "Attack" then

			local elapsed = now - attackStart

			local swing = math.sin(
				math.clamp(elapsed / 0.65, 0, 1) * math.pi
			)

			torsoPose = ANG(
				RAD(-13 * swing),
				RAD(-12 * swing),
				0
			)

			rightArmPose = ANG(
				RAD(115 * swing),
				0,
				RAD(15)
			)

			leftArmPose = ANG(
				RAD(45 * swing),
				0,
				RAD(-13)
			)

			--==========================================
			-- ХОДЬБА И БЕГ
			--==========================================

		elseif moving then

			phase += dt * (running and 12 or 8)

			local swing = math.sin(phase)

			local bounce = math.abs(math.cos(phase))

			local legAngle = running and 36 or 24

			local armAngle = running and 35 or 23

			local lean = running and -12 or -4

			torsoPose =
				CF(0, bounce * 0.12, 0)
				* ANG(
					RAD(lean),
					RAD(swing * 4),
					RAD(swing * 3)
				)

			neckPose = ANG(
				RAD(math.sin(phase * 2) * 3),
				RAD(swing * 4),
				0
			)

			leftArmPose = ANG(
				RAD(-swing * armAngle),
				0,
				RAD(-6)
			)

			rightArmPose = ANG(
				RAD(25 + swing * armAngle * 0.5),
				0,
				RAD(7)
			)

			leftLegPose = ANG(
				RAD(swing * legAngle),
				0,
				0
			)

			rightLegPose = ANG(
				RAD(-swing * legAngle),
				0,
				0
			)

			--==========================================
			-- ОЖИДАНИЕ
			--==========================================

		else

			local breathe = math.sin(now * 2.7)

			torsoPose = CF(
				0,
				breathe * 0.035,
				0
			)

			neckPose = ANG(
				RAD(breathe * 2),
				RAD(math.sin(now * 1.2) * 5),
				0
			)

			leftArmPose = ANG(
				RAD(breathe * 3),
				0,
				RAD(-5)
			)

			rightArmPose = ANG(
				RAD(20 + breathe * 3),
				0,
				RAD(7)
			)

		end

		setJoint(rootJoint, torsoPose, alpha)

		setJoint(neck, neckPose, alpha)

		setJoint(leftShoulder, leftArmPose, alpha)

		setJoint(rightShoulder, rightArmPose, alpha)

		setJoint(leftHip, leftLegPose, alpha)

		setJoint(rightHip, rightLegPose, alpha)

	end)

end

-- Подключаем анимацию при появлении NPC

local current = workspace:FindFirstChild("Neighbor")

if current then

	task.spawn(animateNPC, current)

end

workspace.ChildAdded:Connect(function(obj)

	if obj.Name == "Neighbor" and obj:IsA("Model") then

		task.spawn(animateNPC, obj)

	end

end)

print("✅ Анимации Дяди Бориса загружены!")