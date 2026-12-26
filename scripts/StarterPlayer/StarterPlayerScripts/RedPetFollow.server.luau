-- LocalScript с именем RedPetFollow -> StarterPlayer -> StarterPlayerScripts
-- надетый божественный питомец летает рядом с игроком (видят все)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PetConfig = require(ReplicatedStorage:WaitForChild("PetConfig"))
local RedPets = require(ReplicatedStorage:WaitForChild("RedPets"))

local SCALE = 0.55
local followers = {} -- [player] = { id, rig, root }

local folder = Instance.new("Folder")
folder.Name = "RedPetFollowers"
folder.Parent = workspace

local function remove(player)
	if followers[player] then
		followers[player].rig.model:Destroy()
		followers[player] = nil
	end
end

local function create(player, id)
	local pet = PetConfig.PETS[id]
	local rig = RedPets.build(pet.secret, SCALE, pet.exclusive)
	local body = rig.parts[1]

	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = Color3.fromRGB(255, 60, 80), 10, 1.5
	light.Parent = body

	local sparks = Instance.new("ParticleEmitter")
	sparks.Rate, sparks.Lifetime, sparks.Speed = 6, NumberRange.new(0.8, 1.4), NumberRange.new(0.5, 1.5)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new(0.18, 0)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 220, 110), Color3.fromRGB(255, 50, 70))
	sparks.LightEmission = 1
	sparks.Parent = body

	local tag = Instance.new("BillboardGui")
	tag.Size, tag.StudsOffsetWorldSpace = UDim2.fromScale(5, 0.7), Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 60
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.Text, label.TextScaled, label.Font = pet.name, true, Enum.Font.FredokaOne
	label.TextColor3, label.TextStrokeTransparency = Color3.fromRGB(255, 90, 110), 0
	label.Parent = tag
	tag.Parent = body

	if pet.exclusive then
		light.Range, light.Brightness = 18, 3
		sparks.Rate = 25
		label.Text = "✨ " .. pet.name .. " ✨"

		local glow = Instance.new("Highlight") -- сияющий контур
		glow.FillTransparency, glow.OutlineTransparency = 0.88, 0
		glow.DepthMode = Enum.HighlightDepthMode.Occluded
		glow.Parent = rig.model
		rig.glow, rig.light, rig.label = glow, light, label
	end

	rig.model.Parent = folder
	followers[player] = { id = id, rig = rig }
end

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local id = player:GetAttribute("Pet") or 0
		local pet = PetConfig.PETS[id]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		-- далёких питомцев не рисуем, чтобы телефоны не тормозили
		local camera = workspace.CurrentCamera
		local far = root and camera and (camera.CFrame.Position - root.Position).Magnitude > 150
		if not (pet and pet.secret and root) or far then
			remove(player)
			continue
		end
		if followers[player] and followers[player].id ~= id then remove(player) end
		if not followers[player] then create(player, id) end

		local follower = followers[player]
		local goal = root.CFrame * CFrame.new(3, -1 + math.sin(t * 2.2) * 0.35, 2.5)
		-- плавно догоняет; после телепорта появляется сразу
		if not follower.root or (follower.root.Position - goal.Position).Magnitude > 40 then
			follower.root = goal
		else
			follower.root = follower.root:Lerp(goal, 1 - math.exp(-7 * dt))
		end
		local rig = follower.rig
		RedPets.pose(rig, follower.root, t)
		if rig.glow then -- контур, свет и имя переливаются
			local color = Color3.fromHSV((t * 0.2) % 1, 0.6, 1)
			rig.glow.OutlineColor, rig.glow.FillColor = color, color
			rig.light.Color, rig.label.TextColor3 = color, color
			rig.light.Brightness = 3 + math.sin(t * 4)
		end
	end
end)

Players.PlayerRemoving:Connect(remove)