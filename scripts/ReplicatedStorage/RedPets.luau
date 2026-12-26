-- ModuleScript с именем RedPets -> ReplicatedStorage
-- собирает 3D питомцев из деталей: без загрузки моделей в Roblox
local DATA = require(script.Parent:WaitForChild("RedPetData"))

local RedPets = {}

local GOLD = Color3.fromRGB(255, 215, 90)
local VIOLET = Color3.fromRGB(190, 90, 255)
local WHITE = Color3.new(1, 1, 1)

-- деталь-искорка или бусина для эксклюзива
local function addGlow(rig, size, offset, color, group, ball)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.CastShadow, part.Massless = false, true
	part.Material, part.Color, part.Size = Enum.Material.Neon, color, size
	if ball then part.Shape = Enum.PartType.Ball end
	part.CFrame = offset
	part.Parent = rig.model
	table.insert(rig.parts, part)
	table.insert(rig.offsets, offset)
	table.insert(rig.groups, group)
	rig.sizes[#rig.parts] = size
end

local function addExclusive(rig, scale)
	local center, span = rig.info.center * scale, rig.info.span * scale
	-- 10 четырёхконечных звёзд вокруг питомца
	for i = 1, 10 do
		local angle = i / 10 * math.pi * 2
		local radius = span * (i % 2 == 0 and 0.46 or 0.38)
		local at = CFrame.new(center + Vector3.new(math.cos(angle) * radius, span * 0.32 * math.sin(i * 2.4), math.sin(angle) * radius))
		local long = span * (i % 3 == 0 and 0.13 or 0.09)
		local color = i % 2 == 0 and GOLD or WHITE
		addGlow(rig, Vector3.new(long * 0.14, long, long * 0.14), at, color, 5)
		addGlow(rig, Vector3.new(long, long * 0.14, long * 0.14), at, color, 5)
	end
	-- светящееся кольцо под лапами
	for i = 1, 18 do
		local angle = i / 18 * math.pi * 2
		local bead = span * 0.045
		addGlow(rig, Vector3.new(bead, bead, bead),
			CFrame.new(center.X + math.cos(angle) * span * 0.36, 0, center.Z + math.sin(angle) * span * 0.36),
			GOLD, 6, true)
	end
end

local function build(index, scale, exclusive)
	scale = scale or 1
	local info = DATA[index]
	local model = Instance.new("Model")
	model.Name = "RedPet"
	local rig = { model = model, parts = {}, offsets = {}, groups = {}, pivots = {}, info = info, frames = {},
		colors = {}, sizes = {}, exclusive = exclusive, scale = scale }
	for group, pivot in pairs(info.pivots) do
		rig.pivots[group] = pivot * scale
	end
	for i, d in ipairs(info.parts) do
		local part = Instance.new(d[1] == 3 and "WedgePart" or "Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow, part.Massless = false, true
		part.Color = Color3.fromRGB(d[2] // 65536, d[2] // 256 % 256, d[2] % 256)
		part.Material = d[3] == 1 and Enum.Material.Neon or Enum.Material.SmoothPlastic
		part.Reflectance = d[3] == 2 and 0.2 or 0
		part.Size = Vector3.new(d[8], d[9], d[10]) * scale
		if d[1] == 1 then -- эллипсоид
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		local offset = CFrame.new(d[5] * scale, d[6] * scale, d[7] * scale,
			d[11], d[12], d[13], d[14], d[15], d[16], d[17], d[18], d[19])
		part.CFrame = offset
		part.Parent = model
		rig.parts[i], rig.offsets[i], rig.groups[i] = part, offset, d[4]
		if exclusive then -- перламутровый блеск
			if d[3] ~= 1 then
				part.Color = part.Color:Lerp(VIOLET, 0.14)
				part.Reflectance = 0.22
			end
			rig.colors[i] = part.Color
		end
	end
	if exclusive then
		addExclusive(rig, scale)
	end
	return rig
end
RedPets.build = build

-- анимация: крылья машут, хвост виляет, нимб и кристаллы парят
function RedPets.pose(rig, root, t)
	local flap = math.sin(t * 5) * 0.22
	local motion = {
		CFrame.Angles(0, 0, -flap),
		CFrame.Angles(0, 0, flap),
		CFrame.Angles(0, math.sin(t * 2.5) * 0.18, 0),
		CFrame.new(0, math.sin(t * 2) * 0.12, 0) * CFrame.Angles(0, math.sin(t * 0.8) * 0.3, 0),
	}
	local center = rig.info.center * rig.scale
	for i, offset in ipairs(rig.offsets) do
		local group = rig.groups[i]
		if group == 5 then -- звёзды кружат и мерцают
			local spin = CFrame.new(center) * CFrame.Angles(0, t * 0.7, 0) * CFrame.new(-center)
			local twinkle = 0.25 + 0.95 * math.abs(math.sin(t * 2.6 + ((i - 1) // 2) * 1.7))
			rig.parts[i].Size = rig.sizes[i] * twinkle
			offset = spin * offset
		elseif group == 6 then -- по кольцу бежит радуга
			rig.parts[i].Color = Color3.fromHSV((t * 0.4 + i / 18) % 1, 0.55, 1)
			offset = CFrame.new(center) * CFrame.Angles(0, -t, 0) * CFrame.new(-center) * offset
		elseif group ~= 0 then
			local pivot = rig.pivots[group]
			offset = CFrame.new(pivot) * motion[group] * CFrame.new(-pivot) * offset
		end
		rig.frames[i] = root * offset

		local base = rig.colors[i]
		if base then
			local part = rig.parts[i]
			local height = rig.offsets[i].Y / rig.scale
			if part.Material == Enum.Material.Neon then
				-- белые блики в глазах остаются белыми
				if base.R + base.G + base.B < 2.9 then
					part.Color = base:Lerp(Color3.fromHSV((t * 0.3 + height * 0.12) % 1, 0.5, 1), 0.6)
				end
			else -- по телу снизу вверх пробегает золотисто-белый блик
				local wave = math.max(0, math.sin(height * 1.6 - t * 3.5)) ^ 8
				part.Color = base:Lerp(GOLD:Lerp(WHITE, 0.55), wave * 0.8)
			end
		end
	end
	if rig.model:IsDescendantOf(workspace) then
		workspace:BulkMoveTo(rig.parts, rig.frames, Enum.BulkMoveMode.FireCFrameChanged)
	else -- внутри ViewportFrame BulkMoveTo не работает
		for i, part in ipairs(rig.parts) do
			part.CFrame = rig.frames[i]
		end
	end
end

-- окошко с 3D моделью для интерфейса; возвращает ViewportFrame и функцию поворота
function RedPets.viewport(index, parent, exclusive)
	local view = Instance.new("ViewportFrame")
	view.Name = "Pet3D"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(165, 150, 160)
	view.LightColor = Color3.fromRGB(255, 240, 225)
	view.LightDirection = Vector3.new(0.4, -0.7, 0.6)
	view.ZIndex = parent.ZIndex
	local rig = build(index, 1, exclusive)
	if exclusive then
		view.Ambient = Color3.fromRGB(205, 180, 220)
		RedPets.pose(rig, CFrame.identity, 0.6)
	end
	rig.model.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = view
	view.CurrentCamera = camera
	local distance = rig.info.span / 2 / math.tan(math.rad(15)) + rig.info.span * 0.3
	local function turn(yaw, pitch)
		local center = rig.info.center
		local direction = (CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector
		camera.CFrame = CFrame.lookAt(center + direction * distance, center)
	end
	turn(math.rad(22), math.rad(10))
	view.Parent = parent
	return view, turn, rig
end

return RedPets