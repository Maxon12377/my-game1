--==================================================
-- PREMIUM GARAGE VISUALS V1
--==================================================

local RS = game:GetService("ReplicatedStorage")

local Styles = require(

	RS:WaitForChild("Modules")
		:WaitForChild("GarageStylesConfig")

)

local Bases = workspace:WaitForChild("Map")
	:WaitForChild("PlayerBases")

local records = {}

local rainbowParts = {}

--==================================================
-- ДЕКОРАТИВНАЯ ДЕТАЛЬ
--==================================================

local function part(
	parent,
	name,
	size,
	cframe,
	color,
	material
)

	local object = Instance.new("Part")

	object.Name = name

	object.Size = size

	object.CFrame = cframe

	object.Color = color

	object.Material =
		material or Enum.Material.SmoothPlastic

	object.Anchored = true

	object.CanCollide = false

	object.CanTouch = false

	object.CanQuery = false

	object.CastShadow = false

	object.TopSurface = Enum.SurfaceType.Smooth

	object.BottomSurface = Enum.SurfaceType.Smooth

	object.Parent = parent

	return object

end

--==================================================
-- ВОССТАНОВЛЕНИЕ ОРИГИНАЛЬНОГО ЦВЕТА
--==================================================

local function reset(record)

	for object, original in pairs(record.Originals) do

		if object.Parent then

			object.Color = original.Color

			object.Material = original.Material

		end

	end

	table.clear(record.Originals)

	if record.Decorations then

		for _, object in ipairs(
			record.Decorations:GetDescendants()
			) do

			rainbowParts[object] = nil

		end

		record.Decorations:Destroy()

		record.Decorations = nil

	end

end

--==================================================
-- ПРОВЕРКА ДЕТАЛЕЙ АРХИТЕКТУРЫ
--==================================================

local function canPaint(object, structure)

	if not object:IsA("BasePart") then
		return false
	end

	if object.Transparency > 0.3 then
		return false
	end

	if not object.Anchored then
		return false
	end

	if object.Material == Enum.Material.Glass then
		return false
	end

	local sign = structure:FindFirstChild(
		"BaseSign"
	)

	if sign
		and (object == sign
			or object:IsDescendantOf(sign)) then

		return false

	end

	local name = string.lower(object.Name)

	for _, excluded in ipairs({

		"sign",

		"light",

		"lamp",

		"window",

		"glass",

		"floor",

		"spawn",

		"ground",

		}) do

		if name:find(excluded, 1, true) then
			return false
		end

	end

	local _, saturation, value =
		object.Color:ToHSV()

	local colored = saturation > 0.29
		and value > 0.19

	local structuralName =
		name:find("wall", 1, true)
		or name:find("roof", 1, true)
		or name:find("pillar", 1, true)
		or name:find("beam", 1, true)

	return colored or structuralName ~= nil

end

--==================================================
-- СОЗДАНИЕ СВЕТОВЫХ ПОЛОС
--==================================================

local function neonStrip(
	folder,
	name,
	size,
	cframe,
	style,
	offset
)

	local strip = part(

		folder,

		name,

		size,

		cframe,

		style.Accent,

		Enum.Material.Neon

	)

	strip.Transparency = 0.15

	if style.Rainbow then

		rainbowParts[strip] = offset or 0

	end

	return strip

end

--==================================================
-- ДЕКОР ГАРАЖА
--==================================================

local function addDecorations(record, style, styleId)

	local base = record.Base

	local spawn = base:FindFirstChild(
		"SpawnLocation"
	)

	if not spawn or not spawn:IsA("BasePart") then
		return
	end

	local folder = Instance.new("Folder")

	folder.Name = "PremiumGarageDecorations"

	folder.Parent = base

	record.Decorations = folder

	local x = spawn.Position.X

	local z = spawn.Position.Z

	local floorY = spawn.Position.Y + 0.08

	-- Две боковые полосы вдоль гаража

	for _, side in ipairs({-1, 1}) do

		local sideX = x + side * 15.1

		part(

			folder,

			"SideTrim",

			Vector3.new(0.48, 0.12, 23),

			CFrame.new(
				sideX,
				floorY,
				z
			),

			style.Color,

			Enum.Material.Metal

		)

		neonStrip(

			folder,

			"SideGlow",

			Vector3.new(0.16, 0.09, 22.8),

			CFrame.new(
				sideX,
				floorY + 0.08,
				z
			),

			style,

			side == 1 and 0.4 or 0

		)

		-- Декоративные входные стойки

		local frontZ = z - 11.25

		part(

			folder,

			"EntrancePost",

			Vector3.new(0.58, 3.25, 0.58),

			CFrame.new(
				sideX,
				floorY + 1.6,
				frontZ
			),

			style.Color,

			Enum.Material.Metal

		)

		neonStrip(

			folder,

			"EntranceLight",

			Vector3.new(0.39, 2.6, 0.12),

			CFrame.new(
				sideX,
				floorY + 1.65,
				frontZ - 0.32
			),

			style,

			side == 1 and 0.5 or 0.2

		)

		neonStrip(

			folder,

			"EntranceCap",

			Vector3.new(0.75, 0.16, 0.75),

			CFrame.new(
				sideX,
				floorY + 3.27,
				frontZ
			),

			style,

			side == 1 and 0.7 or 0.3

		)

	end

	-- Полоса возле задней части гаража

	neonStrip(

		folder,

		"BackTrim",

		Vector3.new(29.8, 0.08, 0.17),

		CFrame.new(
			x,
			floorY + 0.045,
			z + 11.35
		),

		style,

		0.15

	)

	-- VIP: дополнительные золотые элементы

	if styleId == "Golden" then

		for _, side in ipairs({-1, 1}) do

			for index = 1, 3 do

				part(

					folder,

					"GoldenAccent",

					Vector3.new(1.35, 0.075, 0.27),

					CFrame.new(
						x + side * 13.65,
						floorY + 0.07,
						z - 7 + index * 1.3
					)
						* CFrame.Angles(
							0,
							math.rad(side * 32),
							0
						),

					Color3.fromRGB(
						255,
						199,
						55
					),

					Enum.Material.Metal

				)

			end

		end

	end

end

--==================================================
-- ПРИМЕНЕНИЕ СТИЛЯ
--==================================================

local function apply(record)

	local base = record.Base

	if not base.Parent then
		return
	end

	reset(record)

	local ownerId = base:GetAttribute(
		"OwnerUserId"
	)

	local styleOwner = base:GetAttribute(
		"GarageStyleOwnerId"
	)

	if typeof(ownerId) ~= "number"
		or ownerId ~= styleOwner then

		return

	end

	local styleId = base:GetAttribute(
		"GarageStyle"
	) or "Classic"

	local style = Styles.GetStyle(styleId)

	if not style or styleId == "Classic" then
		return
	end

	local structure = base:FindFirstChild(
		"GarageStructure"
	)

	if structure then

		for _, object in ipairs(
			structure:GetDescendants()
			) do

			if canPaint(object, structure) then

				record.Originals[object] = {

					Color = object.Color,

					Material = object.Material,

				}

				local name =
					string.lower(object.Name)

				if name:find("roof", 1, true) then

					object.Color = style.Color:Lerp(

						Color3.fromRGB(14, 20, 34),

						0.28

					)

				else

					object.Color = style.Color

				end

				if styleId == "Golden" then

					object.Material =
						Enum.Material.Metal

				end

			end

		end

	end

	addDecorations(
		record,
		style,
		styleId
	)

end

--==================================================
-- РЕГИСТРАЦИЯ ГАРАЖЕЙ
--==================================================

local function setupBase(base)

	if records[base] then
		return
	end

	if not base:IsA("Model") then
		return
	end

	local record = {

		Base = base,

		Originals = {},

		Decorations = nil,

		Queued = false,

	}

	records[base] = record

	local function queueUpdate()

		if record.Queued then
			return
		end

		record.Queued = true

		task.defer(function()

			record.Queued = false

			if records[base] == record then

				apply(record)

			end

		end)

	end

	for _, attribute in ipairs({

		"OwnerUserId",

		"GarageStyle",

		"GarageStyleOwnerId",

		}) do

		base:GetAttributeChangedSignal(
			attribute
		):Connect(queueUpdate)

	end

	base.ChildAdded:Connect(function(child)

		if child.Name == "GarageStructure"
			or child.Name == "SpawnLocation" then

			queueUpdate()

		end

	end)

	base.DescendantAdded:Connect(function(child)

		local structure = base:FindFirstChild(
			"GarageStructure"
		)

		if structure
			and child:IsA("BasePart")
			and child:IsDescendantOf(structure) then

			queueUpdate()

		end

	end)

	base.Destroying:Connect(function()

		records[base] = nil

		reset(record)

	end)

	queueUpdate()

end

for _, base in ipairs(Bases:GetChildren()) do

	setupBase(base)

end

Bases.ChildAdded:Connect(setupBase)

--==================================================
-- РАДУЖНЫЙ РЕЖИМ
-- Обновление 10 раз в секунду, не RenderStepped
--==================================================

task.spawn(function()

	while true do

		task.wait(0.1)

		if not next(rainbowParts) then
			continue
		end

		local hue =
			workspace:GetServerTimeNow() * 0.12

		for object, offset in pairs(rainbowParts) do

			if object.Parent then

				object.Color = Color3.fromHSV(

					(hue + offset) % 1,

					0.78,

					1

				)

			else

				rainbowParts[object] = nil

			end

		end

	end

end)

print("[PremiumGarageVisuals] Оформление готово")