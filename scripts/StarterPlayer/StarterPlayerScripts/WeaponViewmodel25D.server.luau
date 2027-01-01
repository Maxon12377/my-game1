-- WeaponViewmodel25D (LocalScript): StarterPlayerScripts
-- Камера должна смотреть вдоль оси -Z, арена лежит в плоскости X/Y.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local Sheets = require(RS:WaitForChild("WeaponSheets"))
local Config = require(RS:WaitForChild("ShopConfig"))
local remotes = RS:WaitForChild("WeaponRemotes")
local Action, Aim, Fx = remotes:WaitForChild("Action"), remotes:WaitForChild("Aim"), remotes:WaitForChild("Fx")

local player = Players.LocalPlayer
local STUDS_PER_PIXEL = 0.028
local models = {}
local aimAngle, firing, lastSent, lastFire = 0, false, 0, 0

local folder = Instance.new("Folder")
folder.Name = "WeaponFx"
folder.Parent = workspace

local function makePart(size)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.Size = size
	p.Parent = folder
	return p
end

local function createModel()
	local part = makePart(Vector3.new(1, 1, 0.05))
	part.Transparency = 1
	local images = {}
	for _, face in ipairs({ Enum.NormalId.Back, Enum.NormalId.Front }) do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 60
		gui.LightInfluence = 0
		local image = Instance.new("ImageLabel")
		image.Size = UDim2.fromScale(1, 1)
		image.BackgroundTransparency = 1
		image.Parent = gui
		gui.Parent = part
		images[face] = image
	end
	return { part = part, images = images, kick = 0, muzzle = Vector3.zero, eject = Vector3.zero }
end

local function updateModel(owner, dt)
	local m = models[owner]
	local character = owner.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local id = character and character:GetAttribute("Weapon")
	local sprite = id and Sheets.GetSpriteProps(id)
	if not root or not sprite then
		if m then m.part.CFrame = CFrame.new(0, -10000, 0) end
		return
	end
	if not m then
		m = createModel()
		models[owner] = m
	end

	local angle = owner == player and aimAngle or character:GetAttribute("AimAngle") or 0
	local left = math.cos(angle) < 0
	if m.id ~= id or m.left ~= left then
		m.id, m.left = id, left
		m.part.Size = Vector3.new(sprite.sourceSize.X * STUDS_PER_PIXEL, sprite.sourceSize.Y * STUDS_PER_PIXEL, 0.05)
		Sheets.Apply(m.images[Enum.NormalId.Back], id, left)
		Sheets.Apply(m.images[Enum.NormalId.Front], id, not left)
	end

	m.kick = math.max(0, m.kick - m.kick * 14 * dt)
	local dir = Vector3.new(math.cos(angle), math.sin(angle), 0)
	local length = m.part.Size.X
	local center = root.Position + Vector3.new(0, 0.3, 1.2) + dir * (length * 0.3 - m.kick)
	local rotation = left and angle - math.pi or angle
	local lift = (left and -1 or 1) * m.kick * 0.15
	m.part.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, rotation + lift)

	local forward = left and -1 or 1
	local height = m.part.Size.Y
	m.muzzle = m.part.CFrame:PointToWorldSpace(Vector3.new(forward * length / 2, height * 0.2, 0))
	m.eject = m.part.CFrame:PointToWorldSpace(Vector3.new(0, height * 0.35, 0.1))
end

local function tracer(from, to)
	local delta = to - from
	local p = makePart(Vector3.new(delta.Magnitude, 0.12, 0.12))
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(90, 240, 220)
	p.CFrame = CFrame.lookAt(from + delta / 2, to) * CFrame.Angles(0, math.rad(90), 0)
	TweenService:Create(p, TweenInfo.new(0.12), { Transparency = 1 }):Play()
	Debris:AddItem(p, 0.15)
end

Fx.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "Explosion" then
		local p = makePart(Vector3.one)
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 170, 60)
		p.Position = a
		TweenService:Create(p, TweenInfo.new(0.25), { Size = Vector3.one * b * 2, Transparency = 1 }):Play()
		Debris:AddItem(p, 0.3)
		return
	end
	local m = models[a]
	if not m then return end
	local w = Config.Weapons[b]
	m.kick = math.clamp(w.interval, 0.15, 0.7)
	for _, point in ipairs(c) do
		tracer(m.muzzle, point)
	end
	local flash = makePart(Vector3.new(0.6, 0.6, 0.1))
	flash.Material = Enum.Material.Neon
	flash.Color = Color3.fromRGB(255, 235, 150)
	flash.CFrame = CFrame.new(m.muzzle) * CFrame.Angles(0, 0, math.rad(45))
	Debris:AddItem(flash, 0.05)
	if w.category ~= "beam" and w.category ~= "mechanic" and w.category ~= "elemental" and w.category ~= "blast" then
		local shell = makePart(Vector3.new(0.25, 0.12, 0.1))
		shell.Color = Color3.fromRGB(240, 198, 84)
		shell.Position = m.eject
		local target = m.eject + Vector3.new(m.left and 1.5 or -1.5, -2.5, 0)
		TweenService:Create(shell, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = target, Orientation = Vector3.new(0, 0, 360), Transparency = 1 }):Play()
		Debris:AddItem(shell, 0.5)
	end
end)

local KEYS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
local THROWS = { "grenade", "gas_grenade", "smoke_grenade", "dynamite" }
local throwIndex = 1

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		firing = true
	elseif input.KeyCode == Enum.KeyCode.R then
		Action:FireServer("reload")
	elseif input.KeyCode == Enum.KeyCode.G then
		Action:FireServer("throw", THROWS[throwIndex])
	elseif input.KeyCode == Enum.KeyCode.H then
		throwIndex = throwIndex % #THROWS + 1
		player:SetAttribute("ThrowType", THROWS[throwIndex])
	elseif input.KeyCode == Enum.KeyCode.F then
		Action:FireServer("mine")
	else
		local slot = table.find(KEYS, input.KeyCode.Name)
		if slot then Action:FireServer("slot", slot) end
	end
end)
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then firing = false end
end)

RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		-- арена в плоскости Z = 0: держим персонажа на ней и ставим боковую камеру
		if math.abs(root.Position.Z) > 0.05 then
			root.CFrame += Vector3.new(0, 0, -root.Position.Z)
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, 0)
		end
		local camera = workspace.CurrentCamera
		local focus = root.Position + Vector3.new(0, 3, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 35
		camera.CFrame = CFrame.lookAt(focus + Vector3.new(0, 0, player:GetAttribute("CamDistance") or 55), focus)

		local mouse = UIS:GetMouseLocation()
		local ray = workspace.CurrentCamera:ViewportPointToRay(mouse.X, mouse.Y)
		if math.abs(ray.Direction.Z) > 1e-4 then
			local point = ray.Origin + ray.Direction * ((root.Position.Z - ray.Origin.Z) / ray.Direction.Z)
			local d = point - (root.Position + Vector3.new(0, 0.3, 0))
			aimAngle = math.atan2(d.Y, d.X)
		end
		local now = os.clock()
		if now - lastSent > 0.07 then
			lastSent = now
			Aim:FireServer(aimAngle)
		end
		local w = Config.Weapons[character:GetAttribute("Weapon") or ""]
		if firing and w and now - lastFire >= w.interval then
			lastFire = now
			Action:FireServer("fire", aimAngle)
		end
	end
	for _, owner in ipairs(Players:GetPlayers()) do
		updateModel(owner, dt)
	end
end)

Players.PlayerRemoving:Connect(function(owner)
	if models[owner] then
		models[owner].part:Destroy()
		models[owner] = nil
	end
end)
