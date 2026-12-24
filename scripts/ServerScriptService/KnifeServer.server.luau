local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local InsertService = game:GetService("InsertService")
local Workspace = game:GetService("Workspace")
local AssetService = game:GetService("AssetService")

local knifeFolder = ReplicatedStorage:WaitForChild("KnifeSystem")
local attackEvent = knifeFolder:WaitForChild("AttackEvent")
local hitEffectEvent = knifeFolder:WaitForChild("HitEffectEvent")

-- Настройки баланса ножа (заточено под 35 HP)
local CONFIG = {
	LMB_DAMAGE = 18,
	RMB_DAMAGE = 35,
	BACKSTAB_DAMAGE = 35,
	LMB_RANGE = 6.8,
	RMB_RANGE = 5.8,
	PING_TOLERANCE = 2.2, -- Допуск на движение в сети (чтобы не мазать на бегу, но не бить за 5 метров)
	LMB_COOLDOWN = 0.42,
	RMB_COOLDOWN = 0.90,
	POINT_BLANK_DISTANCE = 1.5, -- Ближе этого угол не проверяем: из-за пинга он уже ничего не значит
}

-- Настройки модели ножа-бабочки
local BUTTERFLY = {
	ASSET_ID = 109745190886501,
	LENGTH = 2.2, -- Длина раскрытого ножа в студах
	GRIP_POINT = 0.33, -- Где держит рука: 0 — конец рукояти, 1 — кончик лезвия
	FLIP = false, -- Поставьте true, если персонаж держит нож за лезвие
	FLIP_EDGE = false, -- Поставьте true, если нож перевёрнут кромкой вниз
	METAL_SHINE = false, -- Поставьте true, чтобы нож блестел, как металл
	DETAILED_SHAPE = false, -- Если в модели два ножа друг в друге, берём простой. true — берём подробный
}

-- Наклон ножа в кулаке: лезвие смотрит вперёд и немного вверх
local KNIFE_GRIP = CFrame.Angles(math.rad(55), 0, 0)

local lastAttackTime = {}

-- ===== Разделение ножа на лезвие и две рукояти, чтобы бабочка могла раскрываться =====
-- Делаем это на сервере: у игроков на разбор моделей мало памяти, а готовые части Roblox раздаст сам.
-- Числа ниже — в долях от модели, нож длиной 13.14 единицы. Ноль — петля передней рукояти,
-- первое число — вдоль лезвия, второе — к обуху
local KNIFE_UNITS = 13.14
local GRIP_OFFSET = Vector3.new(0, 2.294, 0.306) -- От кулака до петли передней рукояти

-- По этим точкам узнаём, что за деталь перед нами: лезвие, передняя или задняя рукоять
local KNIFE_ANCHORS = {
	{ "Blade", 2.05, -0.51 }, { "Blade", 2.91, -0.66 }, { "Blade", 0.73, -0.42 }, { "Blade", -0.37, -0.32 },
	{ "Front", -3.1, -0.23 }, { "Front", -3.14, -0.42 }, { "Front", -4.09, -0.1 }, { "Front", -1, 0.15 },
	{ "Front", 0, 0 }, { "Front", -6.18, -1.12 },
	{ "Rear", -2.64, -0.82 }, { "Rear", -2.73, -1.02 }, { "Rear", -3.28, -0.65 }, { "Rear", -0.33, -0.65 },
	{ "Rear", 0.42, -0.68 }, { "Rear", -5.82, -1.59 }, { "Rear", -6.33, -1.11 },
}

-- Очертания лезвия и рукоятей: { что это, начало отрезка, его середина, конец отрезка, его середина, ширина }
local KNIFE_SHAPE = {
	{ "Blade", -0.7, -0.3, 0.4, -0.35, 0.5 }, { "Blade", 0.1, -0.9, 0.45, -1.4, 0.16 },
	{ "Blade", 0.3, -0.3, 1.5, -0.3, 0.98 }, { "Blade", 1.4, -0.33, 3, -0.38, 0.92 },
	{ "Blade", 2.9, -0.39, 4.5, -0.46, 1.08 }, { "Blade", 4.3, -0.48, 5.5, -0.6, 0.95 },
	{ "Blade", 5.3, -0.55, 6.2, -0.42, 0.62 }, { "Blade", 6, -0.4, 6.51, -0.12, 0.3 },
	{ "Front", -6.55, -0.9, -5.3, -0.45, 0.62 }, { "Front", -5.5, -0.5, -4.2, -0.08, 0.7 },
	{ "Front", -4.4, -0.12, -2.9, 0.1, 0.64 }, { "Front", -3.1, 0.1, -1.7, 0.14, 0.58 },
	{ "Front", -1.9, 0.14, -0.6, 0, 0.42 }, { "Front", -0.8, 0, 0.3, 0, 0.4 },
	{ "Rear", -6.2, -1.42, -5.1, -1.08, 0.55 }, { "Rear", -5.3, -1.15, -3.9, -0.68, 0.68 },
	{ "Rear", -4.1, -0.72, -2.7, -0.5, 0.6 }, { "Rear", -2.9, -0.5, -1.5, -0.48, 0.54 },
	{ "Rear", -1.7, -0.48, -0.4, -0.66, 0.42 }, { "Rear", -0.6, -0.65, 0.72, -0.66, 0.36 },
	{ "Rear", -6.5, -0.95, -5.8, -1.6, 0.12 },
}

-- Граница между передней и задней рукоятью: { вдоль лезвия, к обуху }
local HANDLE_BORDER = { { -6.35, -1.27 }, { -5.35, -0.84 }, { -4.35, -0.42 }, { -2.85, -0.2 }, { -1.35, -0.2 }, { -0.35, -0.35 }, { 0.65, -0.35 } }

-- Крайние точки детали в осях ножа
local function getExtents(offset, size)
	local right, up, look = offset.RightVector * size.X, offset.UpVector * size.Y, offset.LookVector * size.Z
	local half = Vector3.new(
		math.abs(right.X) + math.abs(up.X) + math.abs(look.X),
		math.abs(right.Y) + math.abs(up.Y) + math.abs(look.Y),
		math.abs(right.Z) + math.abs(up.Z) + math.abs(look.Z)
	) / 2
	return offset.Position - half, offset.Position + half
end

-- Лезвие это или рукоять. Если деталь слишком большая для одной рукояти, возвращаем nil
local function getKnifeGroup(center, low, high, unit)
	local along, across = center.Y / unit - GRIP_OFFSET.Y, center.Z / unit - GRIP_OFFSET.Z
	local bestGroup, bestDistance = nil, math.huge
	for _, anchor in ipairs(KNIFE_ANCHORS) do
		local distance = (anchor[2] - along) ^ 2 + (anchor[3] - across) ^ 2
		if distance < bestDistance then
			bestGroup, bestDistance = anchor[1], distance
		end
	end

	local size = (high - low) / unit
	local isWholeKnife = size.Y > 9
	local isBothHandles = bestGroup ~= "Blade" and size.Y > 4 and size.Z > 1.95
	if isWholeKnife or isBothHandles or bestDistance > 2 then return nil end
	return bestGroup
end

-- Влезает ли деталь целиком в лезвие или в одну рукоять. Большие модели Studio при импорте
-- режет на куски, и в одном куске могут оказаться сразу обе рукояти: такой сюда не пройдёт
local function isWholePart(group, low, high, unit)
	local from, to = low / unit - GRIP_OFFSET, high / unit - GRIP_OFFSET
	local start, finish, bottom, top = math.huge, -math.huge, math.huge, -math.huge
	for _, bar in ipairs(KNIFE_SHAPE) do
		if bar[1] == group then
			start, finish = math.min(start, bar[2]), math.max(finish, bar[4])
			-- Берём только тот отрезок бруска, вдоль которого лежит деталь
			local a, b = math.max(bar[2], from.Y), math.min(bar[4], to.Y)
			if a <= b then
				for _, along in ipairs({ a, b }) do
					local middle = bar[3] + (bar[5] - bar[3]) * (along - bar[2]) / (bar[4] - bar[2])
					bottom, top = math.min(bottom, middle - bar[6] / 2), math.max(top, middle + bar[6] / 2)
				end
			end
		end
	end
	local gap = 0.27
	return from.Y > start - gap and to.Y < finish + gap and from.Z > bottom - gap and to.Z < top + gap
end

-- Одинаковые грани на одном месте получают одинаковый ключ, если смотрят в одну сторону.
-- У двусторонней детали сторона не важна: каждая грань видна и спереди, и сзади
local function getFaceKey(a, b, c, isDoubleSided)
	if isDoubleSided then
		local ids = { a, b, c }
		table.sort(ids)
		a, b, c = ids[1], ids[2], ids[3]
	elseif b < a and b < c then
		a, b, c = b, c, a
	elseif c < a and c < b then
		a, b, c = c, a, b
	end
	return a .. " " .. b .. " " .. c
end

-- Лезвие это или рукоять, если они слиты в одну деталь: смотрим только на место
local function getGroupByPlace(position, unit)
	local place = position / unit - GRIP_OFFSET
	local isTang = place.Y > -0.8 and math.abs(place.X) < 0.17 -- У осей лезвие проходит между рукоятями
	if place.Y > 0.85 or isTang or (place.Y > 0 and place.Z < -1.1) then return "Blade" end

	for i = 2, #HANDLE_BORDER do
		local from, to = HANDLE_BORDER[i - 1], HANDLE_BORDER[i]
		if place.Y < to[1] or i == #HANDLE_BORDER then
			local border = from[2] + (to[2] - from[2]) * (place.Y - from[1]) / (to[1] - from[1])
			return place.Z > border and "Front" or "Rear"
		end
	end
end

local function hasAllGroups(pieces)
	local found = {}
	for _, piece in ipairs(pieces) do
		found[piece.group or "?"] = true
	end
	return found.Blade and found.Front and found.Rear and not found["?"]
end

-- Долгую работу делим на части, чтобы игра не дёргалась
local lastPause = 0
local function takeBreak()
	if os.clock() - lastPause > 0.025 then
		task.wait()
		lastPause = os.clock()
	end
end

-- Открываем форму детали для правки. Вторым значением возвращаем функцию,
-- которая переводит точку этой формы в оси ножа
local function openMesh(piece)
	local mesh = piece.part
	local editable = AssetService:CreateEditableMeshAsync(mesh.MeshContent, { FixedSize = false })
	if not editable then
		error("не хватило памяти на разделение модели")
	end
	local center, scale = editable:GetCenter(), mesh.Size / editable:GetSize()
	return editable, function(position)
		return piece.offset * ((position - center) * scale)
	end, center, scale
end

-- Кусок модели открываем несколько раз, поэтому запоминаем его вершины по точному положению
local function getPointKey(position)
	return string.format("%.5f %.5f %.5f", position.X, position.Y, position.Z)
end

-- На швах текстуры и на стыках кусков вершины двоятся, иногда с мелкой неточностью.
-- Ключа два, со сдвигом: если точку на границе округлит в разные стороны, совпадёт второй
local function getRoughKeys(position)
	return string.format("%.3f %.3f %.3f", position.X, position.Y, position.Z),
		string.format("~%.3f %.3f %.3f", position.X + 0.0005, position.Y + 0.0005, position.Z + 0.0005)
end

-- Обходим поверхность мелкими шагами: callback(часть, точка, нормаль, площадь вокруг точки)
local SURFACE_STEP = 0.1
local function walkSurface(faces, points, callback)
	for _, face in ipairs(faces) do
		local a, b, c = points[face[1]], points[face[2]], points[face[3]]
		local cross = (b - a):Cross(c - a)
		local normal = cross.Unit
		if cross.Magnitude > 0 then
			local longest = math.max((b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude)
			local steps = math.clamp(math.ceil(longest / SURFACE_STEP), 1, 100)
			local area = cross.Magnitude / (steps * (steps + 1))
			for i = 0, steps - 1 do
				for j = 0, steps - 1 - i do
					local point = a + (b - a) * ((i + 1 / 3) / steps) + (c - a) * ((j + 1 / 3) / steps)
					callback(face.chunk, point, normal, area)
				end
			end
		end
		takeBreak()
	end
end

-- В моделях из CS2 бывает два ножа друг в друге: простой, под который нарисованы старые скины,
-- и подробный с другой развёрткой. На подробном такой скин съезжает, и появляются чёрные полосы.
-- Ищем части, которые лежат на одном месте и смотрят в одну сторону. Лишние помечаем isSpare
local function findSpareKnife(chunks, faces, points)
	local cells = {}
	-- Номер клетки пространства. Последние 6 значений — сторона, куда смотрит поверхность
	local function getCell(point, side)
		local place = point / SURFACE_STEP
		return ((math.floor(place.X) + 256) * 512 + math.floor(place.Y) + 256) * 3072 + (math.floor(place.Z) + 256) * 6 + side
	end
	local neighbors = { 0, 6, -6, 3072, -3072, 3072 * 512, -3072 * 512 }
	walkSurface(faces, points, function(chunk, point, normal, area)
		chunk.area += area
		for i = 0, 2 do
			local value = i == 0 and normal.X or i == 1 and normal.Y or normal.Z
			if math.abs(value) > 0.5 then
				local key = getCell(point, i * 2 + (value > 0 and 1 or 0))
				cells[key] = cells[key] or {}
				cells[key][chunk] = true
			end
		end
	end)

	-- Какая площадь одной части накрыта другой
	local covered = {}
	for _, chunk in ipairs(chunks) do
		covered[chunk] = {}
	end
	walkSurface(faces, points, function(chunk, point, normal, area)
		local x, y, z = math.abs(normal.X), math.abs(normal.Y), math.abs(normal.Z)
		local side
		if x >= y and x >= z then
			side = normal.X > 0 and 1 or 0
		elseif y >= z then
			side = normal.Y > 0 and 3 or 2
		else
			side = normal.Z > 0 and 5 or 4
		end
		local key, areas, seen = getCell(point, side), covered[chunk], {}
		for _, shift in ipairs(neighbors) do
			local cell = cells[key + shift]
			if cell then
				for other in pairs(cell) do
					if other ~= chunk and not seen[other] then
						seen[other] = true
						areas[other] = (areas[other] or 0) + area
					end
				end
			end
		end
	end)

	-- Насколько две части мешают друг другу. Одинаковые по форме мешают сильнее всего,
	-- а маленький винтик на большой накладке почти не мешает
	local function getOverlap(chunk, other)
		local area, otherArea = covered[chunk][other] or 0, covered[other][chunk] or 0
		return (area + otherArea) * math.min(area / chunk.area, otherArea / other.area)
	end

	-- Насколько удачен такой выбор: хорошо, когда из двух накрывающих друг друга частей
	-- та, у которой грани мельче, попала в подробный нож, а другая в простой
	local function getScore(chunk, isDetailed)
		local score = 0
		for other in pairs(covered[chunk]) do
			local isDenser = chunk.density > other.density * 1.1
			local isSparser = chunk.density * 1.1 < other.density
			if other.isDetailed ~= isDetailed and (isDetailed and isDenser or not isDetailed and isSparser) then
				score += getOverlap(chunk, other)
			end
		end
		return score
	end

	-- Начинаем с размера граней: у подробного ножа они мельче, чем у того, что лежит рядом
	for _, chunk in ipairs(chunks) do
		chunk.density = chunk.faceCount / math.max(chunk.area, 1e-6)
	end
	for _, chunk in ipairs(chunks) do
		local balance = 0
		for other in pairs(covered[chunk]) do
			balance += getOverlap(chunk, other) * (chunk.density > other.density and 1 or -1)
		end
		chunk.isDetailed = balance > 0
	end
	-- Потом перекладываем части по одной, пока становится лучше
	for _ = 1, 20 do
		local isChanged = false
		for _, chunk in ipairs(chunks) do
			if getScore(chunk, not chunk.isDetailed) > getScore(chunk, chunk.isDetailed) then
				chunk.isDetailed = not chunk.isDetailed
				isChanged = true
			end
		end
		if not isChanged then break end
	end

	-- Два ножа есть, только если нашлись два лезвия и похожая площадь, а не пара накладок и винтиков.
	-- Части, рядом с которыми ничего нет, оставляем в любом случае
	local areas, blades = { [true] = 0, [false] = 0 }, { [true] = 0, [false] = 0 }
	for _, chunk in ipairs(chunks) do
		chunk.isAlone = next(covered[chunk]) == nil
		areas[chunk.isDetailed] += chunk.area
		if chunk.high.Y - GRIP_OFFSET.Y > 3 then
			blades[chunk.isDetailed] += chunk.area
		end
	end
	local function isSimilar(sizes)
		return math.min(sizes[true], sizes[false]) > math.max(sizes[true], sizes[false]) * 0.5
	end
	if isSimilar(areas) and isSimilar(blades) then
		for _, chunk in ipairs(chunks) do
			chunk.isSpare = not chunk.isAlone and chunk.isDetailed == not BUTTERFLY.DETAILED_SHAPE
		end
	end
end

-- Обычно лезвие и рукояти в модели не соединены между собой. Поэтому собираем вместе всё, что
-- держится друг за друга, даже если оно лежит в разных кусках, и смотрим, где это находится.
-- Если они всё-таки слиты, делим по очертаниям ножа.
-- Возвращаем, сколько граней лишние, и функцию, которая узнаёт группу грани (nil, если грань лишняя)
local function sortFaces(pieces, unit)
	local points, roughPoints = {}, {}
	local faces, owners, doubles = {}, {}, 0
	for _, piece in ipairs(pieces) do
		local editable, toKnife = openMesh(piece)
		local vertexPoints = {}
		piece.points, piece.groups, piece.isMixed = {}, {}, false
		for _, vertex in ipairs(editable:GetVertices()) do
			local position = toKnife(editable:GetPosition(vertex)) / unit
			local rough, spareRough = getRoughKeys(position)
			local point = roughPoints[rough] or roughPoints[spareRough]
			if not point then
				table.insert(points, position)
				point = #points
			end
			roughPoints[rough], roughPoints[spareRough] = point, point
			vertexPoints[vertex] = point
			piece.points[getPointKey(position)] = point
			takeBreak()
		end
		for _, id in ipairs(editable:GetFaces()) do
			local corners = editable:GetFaceVertices(id)
			local a, b, c = vertexPoints[corners[1]], vertexPoints[corners[2]], vertexPoints[corners[3]]
			local key = getFaceKey(a, b, c, piece.part.DoubleSided)
			if owners[key] then
				-- Точно такая же грань уже есть. Два слоя на одном месте мигают, оставляем один
				doubles += 1
				piece.isMixed = true
			else
				local face = { a, b, c, piece = piece }
				face.parent = face
				owners[key] = face
				table.insert(faces, face)
			end
			takeBreak()
		end
		editable:Destroy()
	end

	-- Соседние грани держатся за общее ребро. Если на ребре больше двух граней,
	-- там соприкасаются разные детали, и связывать их нельзя
	local edges = {}
	for _, face in ipairs(faces) do
		for i = 1, 3 do
			local a, b = face[i], face[i % 3 + 1]
			local key = math.min(a, b) * 2 ^ 24 + math.max(a, b)
			edges[key] = edges[key] or {}
			table.insert(edges[key], face)
		end
		takeBreak()
	end
	local function findRoot(face)
		while face.parent ~= face do
			face.parent = face.parent.parent
			face = face.parent
		end
		return face
	end
	for _, neighbors in pairs(edges) do
		if #neighbors == 2 then
			findRoot(neighbors[1]).parent = findRoot(neighbors[2])
		end
		takeBreak()
	end

	local chunks = {}
	for _, face in ipairs(faces) do
		local root = findRoot(face)
		local chunk = root.chunk
		if not chunk then
			chunk = { sum = Vector3.zero, low = points[face[1]], high = points[face[1]], area = 0, faceCount = 0 }
			root.chunk = chunk
			table.insert(chunks, chunk)
		end
		face.chunk = chunk
		chunk.faceCount += 1
		for i = 1, 3 do
			local position = points[face[i]]
			chunk.sum += position / 3
			chunk.low, chunk.high = chunk.low:Min(position), chunk.high:Max(position)
		end
		takeBreak()
	end
	for _, chunk in ipairs(chunks) do
		chunk.group = getKnifeGroup(chunk.sum / chunk.faceCount * unit, chunk.low * unit, chunk.high * unit, unit)
	end

	-- Убираем второй нож, только если без него остаётся целый
	findSpareKnife(chunks, faces, points)
	local found, spareFaces, isFused = {}, 0, false
	for _, face in ipairs(faces) do
		face.group = face.chunk.group
			or getGroupByPlace((points[face[1]] + points[face[2]] + points[face[3]]) / 3 * unit, unit)
		if face.chunk.isSpare then
			spareFaces += 1
		else
			found[face.group] = true
			isFused = isFused or not face.chunk.group and face.chunk.area > 1
		end
	end
	local isWhole = found.Blade and found.Front and found.Rear
	for _, face in ipairs(faces) do
		if isWhole and face.chunk.isSpare then
			face.group = nil
			face.piece.isMixed = true
		else
			face.piece.groups[face.group] = true
		end
	end
	spareFaces = isWhole and spareFaces or 0

	if isFused then
		print("[Нож] Лезвие и рукояти в модели соединены, делю их по очертаниям ножа")
	end
	if doubles > 0 then
		print("[Нож] Убрал двойные грани: " .. doubles)
	end
	if spareFaces > 0 then
		print(string.format("[Нож] В модели два ножа друг в друге, поэтому скин мигал и чернел. Лишний убрал: граней %d, осталось %d",
			spareFaces, #faces - spareFaces))
	else
		print("[Нож] Второго ножа внутри модели нет, граней: " .. #faces)
	end

	return doubles + spareFaces, function(a, b, c, piece, seen)
		local face = owners[getFaceKey(a, b, c, piece.part.DoubleSided)]
		if face.piece ~= piece or seen[face] then return nil end
		seen[face] = true
		return face.group
	end
end

-- Делим кусок модели на лезвие и рукояти, чтобы они могли поворачиваться отдельно
local function splitMesh(piece, readFace)
	local mesh = piece.part
	local drafts = {}
	local onlyGroup = next(piece.groups)
	if onlyGroup and not next(piece.groups, onlyGroup) and not piece.isMixed then
		return { { part = mesh:Clone(), offset = piece.offset, group = onlyGroup } } -- Делить нечего
	end

	for group in pairs(piece.groups) do
		local editable, toKnife, center, scale = openMesh(piece)
		local vertexPoints = {}
		for _, vertex in ipairs(editable:GetVertices()) do
			vertexPoints[vertex] = piece.points[getPointKey(toKnife(editable:GetPosition(vertex)) / piece.unit)]
			takeBreak()
		end

		local extra, seen = {}, {}
		for _, face in ipairs(editable:GetFaces()) do
			local corners = editable:GetFaceVertices(face)
			local a, b, c = vertexPoints[corners[1]], vertexPoints[corners[2]], vertexPoints[corners[3]]
			if readFace(a, b, c, piece, seen) ~= group then
				table.insert(extra, face)
			end
			takeBreak()
		end
		editable:BatchRemove(extra)
		editable:RemoveUnused()

		-- Сдвигаем оставшееся в начало координат, иначе Roblox неверно считает границы детали
		local newCenter = editable:GetCenter()
		for _, vertex in ipairs(editable:GetVertices()) do
			editable:SetPosition(vertex, editable:GetPosition(vertex) - newCenter)
			takeBreak()
		end
		table.insert(drafts, {
			editable = editable,
			mesh = mesh,
			size = editable:GetSize() * scale,
			offset = piece.offset * CFrame.new((newCenter - center) * scale),
			group = group,
		})
	end
	return drafts
end

-- «Запекаем» форму: после этого она доходит до всех игроков, как обычная модель
local function bakeMesh(draft)
	local mesh = draft.mesh
	local status, content = AssetService:CreateDataModelContentAsync(Content.fromObject(draft.editable))
	draft.editable:Destroy()
	if status ~= Enum.CreateContentResult.Success then
		error("Roblox не сохранил форму детали: " .. status.Name)
	end

	local part = AssetService:CreateMeshPartAsync(content, {
		CollisionFidelity = Enum.CollisionFidelity.Box,
		RenderFidelity = Enum.RenderFidelity.Precise,
	})
	part.Size = draft.size
	part.Color = mesh.Color
	part.Material = mesh.Material
	part.MaterialVariant = mesh.MaterialVariant
	part.Reflectance = mesh.Reflectance
	part.DoubleSided = mesh.DoubleSided
	part.TextureID = mesh.TextureID
	for _, child in ipairs(mesh:GetChildren()) do
		child:Clone().Parent = part
	end
	draft.part = part
end

-- Делим весь нож. Возвращает детали, у каждой указано, лезвие это или рукоять.
-- Второе значение true, если в модели нашлось лишнее
local function splitKnife(pieces)
	local unit = BUTTERFLY.LENGTH / KNIFE_UNITS
	for _, piece in ipairs(pieces) do
		local low, high = getExtents(piece.offset, piece.part.Size)
		local group = getKnifeGroup(piece.offset.Position, low, high, unit)
		piece.group = group and isWholePart(group, low, high, unit) and group or nil
	end
	if hasAllGroups(pieces) then return pieces, false end -- Модель уже состоит из отдельных лезвия и рукоятей

	for _, piece in ipairs(pieces) do
		if not piece.part:IsA("MeshPart") then
			error("в модели есть деталь, которая не MeshPart: " .. piece.part.ClassName)
		end
	end

	local extraFaces, readFace = sortFaces(pieces, unit)
	local result = {}
	for _, piece in ipairs(pieces) do
		piece.unit = unit
		local drafts = splitMesh(piece, readFace)
		table.move(drafts, 1, #drafts, #result + 1, result)
	end

	-- Запекаем все детали одновременно, так быстрее
	local waiting, problem = 0, nil
	for _, draft in ipairs(result) do
		if draft.editable then
			waiting += 1
			task.spawn(function()
				local ok, message = pcall(bakeMesh, draft)
				if not ok then
					problem = message
				end
				waiting -= 1
			end)
		end
	end
	while waiting > 0 do
		task.wait()
	end
	if problem then
		error(problem, 0)
	end
	if not hasAllGroups(result) then
		error("не нашлись обе рукояти")
	end
	return result, extraFaces > 0
end

-- 1. Собираем нож-бабочку из загруженной модели.
-- Внутри Tool невидимая деталь Handle: её ось Y смотрит вдоль лезвия, ось Z — в сторону обуха
local function buildKnifeTool(pieces)
	local tool = Instance.new("Tool")
	tool.Name = "CombatKnife"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = KNIFE_GRIP

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.2, 0.2, 0.2)
	handle.Transparency = 1
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	for _, piece in ipairs(pieces) do
		local part = piece.part
		part.Name = "KnifeMesh"
		part:SetAttribute("KnifeGroup", piece.group)
		part.Anchored = false
		part.CanCollide = false
		part.Massless = true
		part.CFrame = handle.CFrame * piece.offset
		part.Parent = tool

		local weld = Instance.new("Weld")
		weld.Part0 = handle
		weld.Part1 = part
		weld.C0 = piece.offset
		weld.Parent = handle
	end
	return tool
end

-- Металл Roblox рисует отражением окружения, поэтому кромка и рукояти бывают почти чёрными.
-- Без блеска от скина остаётся только рисунок
local function removeMetalShine(part)
	local appearance = part:FindFirstChildOfClass("SurfaceAppearance")
	if appearance then
		if appearance.ColorMapContent.SourceType == Enum.ContentSourceType.None then
			error("в SurfaceAppearance нет рисунка")
		end
		part.TextureContent = appearance.ColorMapContent
		appearance:Destroy()
	end
	part.Material = Enum.Material.SmoothPlastic
	part.MaterialVariant = ""
	part.Reflectance = 0
end

local function hasOwnSkin(part)
	return part:IsA("MeshPart") and (part.TextureID ~= "" or part:FindFirstChildOfClass("SurfaceAppearance") ~= nil)
end

-- Если текстура есть не у всех кусков модели, берём её у соседнего куска
local function spreadSkin(parts)
	-- Куски со своей текстурой ставим первыми: из одинаковых слоёв остаётся первый
	table.sort(parts, function(a, b)
		return hasOwnSkin(a) and not hasOwnSkin(b)
	end)

	local donor, bare = nil, {}
	for _, part in ipairs(parts) do
		if part:IsA("MeshPart") then
			if hasOwnSkin(part) then
				if not donor or part.Size.Magnitude > donor.Size.Magnitude then
					donor = part
				end
			else
				table.insert(bare, part)
			end
		end
	end
	if not donor or #bare == 0 then return donor ~= nil end

	local names = {}
	for _, part in ipairs(bare) do
		local appearance = donor:FindFirstChildOfClass("SurfaceAppearance")
		if appearance then
			appearance:Clone().Parent = part
		end
		part.TextureID = donor.TextureID
		part.Color = donor.Color
		part.Material = donor.Material
		table.insert(names, part.Name)
	end
	print("[Нож] У этих кусков не было текстуры, взял её у " .. donor.Name .. ": " .. table.concat(names, ", "))
	return true
end

-- Центры трёх деталей готовой модели (Blade, Front, Rear). Ноль — петля передней рукояти
local PART_CENTERS = {
	Blade = Vector3.new(0.021, 2.897, -0.693),
	Front = Vector3.new(0.003, -3.154, -0.168),
	Rear = Vector3.new(-0.002, -2.796, -0.779),
}

-- Положение ножа по центрам трёх деталей
local function getPartsFrame(blade, front, rear)
	local middle = (front + rear) / 2
	local along = (blade - middle).Unit
	local spine = front - rear
	spine = (spine - along * spine:Dot(along)).Unit
	return CFrame.fromMatrix(middle, along:Cross(spine), along, spine)
end

-- Если в модели есть детали Blade, Front и Rear, ничего угадывать не нужно:
-- ставим нож в руку ровно и знаем, что чем крутить
local function getReadyPieces(parts)
	local found = {}
	for _, part in ipairs(parts) do
		for group in pairs(PART_CENTERS) do
			if string.match(part.Name, "^" .. group) then
				found[group] = part
			end
		end
	end
	if not (found.Blade and found.Front and found.Rear) then return nil end

	local expected = {}
	for group, center in pairs(PART_CENTERS) do
		expected[group] = center + GRIP_OFFSET
	end
	local actualFrame = getPartsFrame(found.Blade.Position, found.Front.Position, found.Rear.Position)
	local expectedFrame = getPartsFrame(expected.Blade, expected.Front, expected.Rear)

	-- Сколько студов загруженной модели приходится на одну единицу ножа
	local size = (found.Blade.Position - (found.Front.Position + found.Rear.Position) / 2).Magnitude
		/ (expected.Blade - (expected.Front + expected.Rear) / 2).Magnitude
	local knifeFrame = actualFrame * (CFrame.new(expectedFrame.Position * size) * expectedFrame.Rotation):Inverse()
	local scale = BUTTERFLY.LENGTH / KNIFE_UNITS / size

	local pieces = {}
	for _, group in ipairs({ "Blade", "Front", "Rear" }) do
		local part = found[group]
		for _, child in ipairs(part:GetChildren()) do
			if child:IsA("JointInstance") or child:IsA("WeldConstraint") or child:IsA("LuaSourceContainer") then
				child:Destroy()
			end
		end
		local offset = knifeFrame:ToObjectSpace(part.CFrame)
		part.Size *= scale
		table.insert(pieces, { part = part, group = group, offset = CFrame.new(offset.Position * scale) * offset.Rotation })
	end
	return pieces
end

local function createButterflyKnife()
	local source = ServerStorage:FindFirstChild("ButterflyModel")
	local isRawAsset = source == nil

	if source then
		source = source:Clone()
	else
		local ok, result = pcall(function()
			return InsertService:LoadAsset(BUTTERFLY.ASSET_ID)
		end)
		if not ok then
			warn("[Нож] Бабочка не загрузилась, выдаю обычный нож. Причина: " .. tostring(result))
			warn("[Нож] Что делать: вставьте модель в ServerStorage вручную и назовите её ButterflyModel")
			return nil
		end
		source = result
	end

	local parts = {}
	for _, item in ipairs(source:GetDescendants()) do
		if item:IsA("BasePart") then
			table.insert(parts, item)
		end
	end
	if source:IsA("BasePart") then
		table.insert(parts, source)
	end
	if #parts == 0 then
		warn("[Нож] В модели бабочки нет деталей, выдаю обычный нож")
		return nil
	end

	-- Общие габариты модели и её центр масс
	local minCorner = Vector3.new(math.huge, math.huge, math.huge)
	local maxCorner = -minCorner
	local totalMass, massSum = 0, Vector3.zero
	for _, part in ipairs(parts) do
		local cf, size = part.CFrame, part.Size
		local right, up, look = cf.RightVector * size.X, cf.UpVector * size.Y, cf.LookVector * size.Z
		local half = Vector3.new(
			math.abs(right.X) + math.abs(up.X) + math.abs(look.X),
			math.abs(right.Y) + math.abs(up.Y) + math.abs(look.Y),
			math.abs(right.Z) + math.abs(up.Z) + math.abs(look.Z)
		) / 2
		minCorner = minCorner:Min(cf.Position - half)
		maxCorner = maxCorner:Max(cf.Position + half)
		totalMass += part.Mass
		massSum += cf * part.CenterOfMass * part.Mass
	end
	local center, bounds = (minCorner + maxCorner) / 2, maxCorner - minCorner

	-- Самая длинная сторона — длина ножа, средняя — ширина лезвия
	local axes = {
		{ size = bounds.X, direction = Vector3.xAxis },
		{ size = bounds.Y, direction = Vector3.yAxis },
		{ size = bounds.Z, direction = Vector3.zAxis },
	}
	table.sort(axes, function(a, b)
		return a.size > b.size
	end)
	local length, spine = axes[1].size, axes[2].direction

	-- Рукояти тяжелее лезвия, поэтому лезвие смотрит в сторону от центра масс
	local blade = -axes[1].direction
	if (massSum / totalMass - center):Dot(blade) > length * 0.02 then
		blade = -blade
	end
	if BUTTERFLY.FLIP then
		blade = -blade
	end

	-- Обух ближе к центру масс, чем кромка: так узнаём верх ножа, даже если модель перевёрнута
	if (massSum / totalMass - center):Dot(spine) < -axes[2].size * 0.015 then
		spine = -spine
	end
	if BUTTERFLY.FLIP_EDGE then
		spine = -spine
	end

	local gripPosition = center + blade * (BUTTERFLY.GRIP_POINT - 0.5) * length + spine * 0.03 * length
	local knifeFrame = CFrame.fromMatrix(gripPosition, blade:Cross(spine), blade, spine)
	local scale = BUTTERFLY.LENGTH / length

	if not BUTTERFLY.METAL_SHINE then
		for _, part in ipairs(parts) do
			if part:IsA("MeshPart") then
				local material, isPbr = part.Material.Name, part:FindFirstChildOfClass("SurfaceAppearance") ~= nil
				local ok, problem = pcall(removeMetalShine, part)
				print(string.format("[Нож] %s: материал был %s, SurfaceAppearance %s, блеск %s", part.Name, material,
					isPbr and "есть" or "нет", ok and "убран" or "не убран: " .. tostring(problem)))
			end
		end
	end

	local hasSkin = spreadSkin(parts)

	local ready = getReadyPieces(parts)
	if ready then
		print("[Нож] Бабочка из трёх деталей готова")
		return buildKnifeTool(ready), ready
	end
	warn("[Нож] Деталей Blade, Front и Rear нет, разбираю модель по форме: нож может лежать криво")
	local pieces, names = {}, {}
	for _, part in ipairs(parts) do
		table.insert(names, part.Name)
		for _, child in ipairs(part:GetChildren()) do
			if child:IsA("JointInstance") or child:IsA("WeldConstraint") or child:IsA("LuaSourceContainer") then
				child:Destroy()
			end
		end

		-- Модель без текстур красим под сталь (свою раскраску из ButterflyModel не трогаем)
		if isRawAsset and not hasSkin and part:IsA("MeshPart") then
			part.Material = Enum.Material.Metal
			part.Color = Color3.fromRGB(150, 156, 165)
		end

		local offset = knifeFrame:ToObjectSpace(part.CFrame)
		part.Size *= scale
		table.insert(pieces, { part = part, offset = CFrame.new(offset.Position * scale) * offset.Rotation })
	end

	print(string.format("[Нож] Бабочка готова (%s). Детали: %s. Скин: %s, исходный размер: %s",
		isRawAsset and "модель по ID" or "ButterflyModel", table.concat(names, ", "), hasSkin and "есть" or "нет", tostring(bounds)))

	return buildKnifeTool(pieces), pieces
end

-- Запасной нож из простых деталей: выдаётся, если бабочка не загрузилась
local function createBaseKnife()
	local existing = ServerStorage:FindFirstChild("BaseKnife")
	if existing then existing:Destroy() end

	local tool = Instance.new("Tool")
	tool.Name = "CombatKnife"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.Grip = KNIFE_GRIP

	-- Рукоятка (Handle)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.24, 0.85, 0.32)
	handle.Color = Color3.fromRGB(35, 38, 42)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool

	-- Гарда (упор для пальцев)
	local guard = Instance.new("Part")
	guard.Name = "Guard"
	guard.Size = Vector3.new(0.32, 0.12, 0.52)
	guard.Color = Color3.fromRGB(60, 64, 70)
	guard.Material = Enum.Material.Metal
	guard.CanCollide = false
	guard.Massless = true
	guard.CFrame = handle.CFrame * CFrame.new(0, 0.46, 0)
	guard.Parent = tool

	local w1 = Instance.new("WeldConstraint")
	w1.Part0 = handle
	w1.Part1 = guard
	w1.Parent = handle

	-- Стальное лезвие
	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(0.08, 1.35, 0.28)
	blade.Color = Color3.fromRGB(205, 212, 220)
	blade.Material = Enum.Material.Metal
	blade.Reflectance = 0.35
	blade.CanCollide = false
	blade.Massless = true
	blade.CFrame = handle.CFrame * CFrame.new(0, 1.15, 0)
	blade.Parent = tool

	local w2 = Instance.new("WeldConstraint")
	w2.Part0 = handle
	w2.Part1 = blade
	w2.Parent = handle

	-- Остриё лезвия (WedgePart)
	local tip = Instance.new("WedgePart")
	tip.Name = "Tip"
	tip.Size = Vector3.new(0.08, 0.35, 0.28)
	tip.Color = Color3.fromRGB(205, 212, 220)
	tip.Material = Enum.Material.Metal
	tip.Reflectance = 0.35
	tip.CanCollide = false
	tip.Massless = true
	tip.CFrame = handle.CFrame * CFrame.new(0, 1.98, 0) * CFrame.Angles(0, math.rad(180), 0)
	tip.Parent = tool

	local w3 = Instance.new("WeldConstraint")
	w3.Part0 = handle
	w3.Part1 = tip
	w3.Parent = handle

	tool.Parent = ServerStorage
	return tool
end

local baseKnife, butterflyPieces = createButterflyKnife()
baseKnife = baseKnife or createBaseKnife()

-- Нож в руке врага не должен считаться его телом при ударе
local function disableTouch(tool)
	for _, item in ipairs(tool:GetDescendants()) do
		if item:IsA("BasePart") then
			item.CanTouch = false
			item.CanQuery = false
		end
	end
end
disableTouch(baseKnife)

-- Автоматически выдаём нож при каждом спавне
-- ===== Керамбит =====
-- Центры трёх деталей модели в единицах CS (оси кости ножа, из .mdl)
local KARAMBIT_CENTERS = {
	PartA = Vector3.new(0.285, 3.105, 2.83),
	PartB = Vector3.new(0.275, 0.015, -0.235),
	PartC = Vector3.new(0.285, -2.475, -0.3),
}
local KARAMBIT_SCALE = 0.16 -- Студов в единице CS для ножа в руке персонажа

local function createKarambit()
	local source = ServerStorage:FindFirstChild("KarambitModel")
	if not source then
		warn("[Нож] Нет модели KarambitModel в ServerStorage, керамбит не выдаётся")
		return nil
	end
	source = source:Clone()

	local found = {}
	for _, item in ipairs(source:GetDescendants()) do
		if item:IsA("MeshPart") then
			for name in pairs(KARAMBIT_CENTERS) do
				if string.match(item.Name, "^" .. name) then
					found[name] = item
				end
			end
		end
	end
	local a, b, c = found.PartA, found.PartB, found.PartC
	if not (a and b and c) then
		warn("[Нож] В KarambitModel нужны детали PartA, PartB и PartC")
		return nil
	end

	local e = KARAMBIT_CENTERS
	local actual = getPartsFrame(a.Position, b.Position, c.Position)
	local expected = getPartsFrame(e.PartA, e.PartB, e.PartC)
	local size = (a.Position - c.Position).Magnitude / (e.PartA - e.PartC).Magnitude
	local boneFrame = actual * (CFrame.new(expected.Position * size) * expected.Rotation):Inverse()
	-- Обратный хват: кольцо сверху, лезвие вниз и изогнуто вперёд
	local hold = CFrame.Angles(math.pi, 0, 0) * CFrame.new(-e.PartB)

	local pieces = {}
	for _, part in ipairs({ a, b, c }) do
		pcall(removeMetalShine, part)
		local relative = boneFrame:ToObjectSpace(part.CFrame)
		local viewFrame = CFrame.new(relative.Position / size) * relative.Rotation
		local viewSize = part.Size / size
		part:SetAttribute("ViewCF", viewFrame)
		part:SetAttribute("ViewSize", viewSize)
		local offset = hold * viewFrame
		part.Size = viewSize * KARAMBIT_SCALE
		table.insert(pieces, { part = part, offset = CFrame.new(offset.Position * KARAMBIT_SCALE) * offset.Rotation })
	end

	local tool = buildKnifeTool(pieces)
	tool.Name = "Karambit"
	tool.Grip = CFrame.new()
	tool:SetAttribute("Karambit", true)
	disableTouch(tool)
	return tool
end

local karambit = createKarambit()

-- ===== Двойные катаны =====
local KATANA_SCALE = 0.16 -- Студов в единице модели
-- Import 3D поворачивает меш на 180° вокруг вертикали. Если твоя катана ввезена без поворота, поставь 0
local KATANA_IMPORT_TURN = CFrame.Angles(0, math.rad(180), 0)
-- Размеры мешей и хват в осях меша (посчитаны по katana_2.glb и katana_1.glb)
local KATANAS = {
	Right = { model = "KatanaRight", size = Vector3.new(2.74, 21.08, 14.26), grip = Vector3.new(-0.27, -7.02, -4.23),
		blade = Vector3.new(0.088, 0.841, 0.534), edge = Vector3.new(-0.417, -0.456, 0.786) },
	Left = { model = "KatanaLeft", size = Vector3.new(10.24, 22.86, 4.84), grip = Vector3.new(3.11, -7.65, -0.78),
		blade = Vector3.new(-0.394, 0.91, 0.126), edge = Vector3.new(-0.128, -0.19, 0.973) },
}

-- Меш катаны и его положение относительно точки хвата
local function prepareKatana(data)
	local source = ServerStorage:FindFirstChild(data.model)
	local mesh = source and (source:IsA("MeshPart") and source or source:FindFirstChildWhichIsA("MeshPart", true))
	if not mesh then
		warn("[Нож] Нет модели " .. data.model .. " в ServerStorage, катаны не выдаются")
		return nil
	end
	mesh = mesh:Clone()
	mesh:ClearAllChildren()
	local original = source:IsA("MeshPart") and source or source:FindFirstChildWhichIsA("MeshPart", true)
	for _, child in ipairs(original:GetChildren()) do
		if child:IsA("SurfaceAppearance") then
			child:Clone().Parent = mesh
		end
	end
	local size = mesh.Size.Magnitude / data.size.Magnitude
	if (mesh.Size / size - data.size).Magnitude > 1 then
		warn("[Нож] " .. data.model .. ": оси меша не совпадают с файлом, проверь модель (не та катана или повёрнута при импорте)")
	end
	local grip = KATANA_IMPORT_TURN * data.grip
	local blade = KATANA_IMPORT_TURN * data.blade
	local edge = KATANA_IMPORT_TURN * data.edge
	local hold = CFrame.fromMatrix(grip, edge:Cross(blade).Unit, blade):Inverse()
	mesh.Size = mesh.Size / size * KATANA_SCALE
	return mesh, CFrame.new(hold.Position * KATANA_SCALE) * hold.Rotation
end

local function createKatanas()
	local right, rightOffset = prepareKatana(KATANAS.Right)
	local left, leftOffset = prepareKatana(KATANAS.Left)
	if not right or not left then return nil end

	local tool = buildKnifeTool({ { part = right, offset = rightOffset } })
	tool.Name = "Katanas"
	tool:SetAttribute("Katana", true)

	-- Левая катана лежит в инструменте невидимым образцом
	local handle = tool:FindFirstChild("Handle")
	left.Name = "LeftBlade"
	left.Transparency = 1
	left.Anchored = false
	left.CanCollide = false
	left.Massless = true
	left.CFrame = handle.CFrame * leftOffset
	left:SetAttribute("HandOffset", leftOffset)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = handle, left
	weld.Parent = left
	left.Parent = tool
	disableTouch(tool)
	return tool
end

-- Пока катаны в руках, вторую видно в левой руке персонажа
local function attachLeftKatana(tool)
	local shown
	local function remove()
		if shown then
			shown:Destroy()
			shown = nil
		end
	end
	tool.Equipped:Connect(function()
		remove()
		local char = tool.Parent
		local arm = char and char:FindFirstChild("Left Arm")
		local template = tool:FindFirstChild("LeftBlade")
		if not arm or not template then return end
		shown = template:Clone()
		for _, child in ipairs(shown:GetChildren()) do
			if child:IsA("WeldConstraint") then
				child:Destroy()
			end
		end
		shown.Name = "KatanaLeftHand"
		shown.Transparency = 0
		shown.CanQuery = false
		shown.CanTouch = false
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = arm, shown
		weld.C0 = CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(-90), 0, 0) * tool.Grip:Inverse() * template:GetAttribute("HandOffset")
		weld.Parent = shown
		shown.Parent = char
	end)
	tool.Unequipped:Connect(remove)
	tool.Destroying:Connect(remove)
end

local katanas = createKatanas()

local function giveKnife(player)
	local backpack = player:WaitForChild("Backpack")
	local knifeClone = baseKnife:Clone()
	knifeClone.Parent = backpack
	if karambit then
		karambit:Clone().Parent = backpack -- Переключение клавишами 1 и 2
	end
	if katanas then
		local copy = katanas:Clone()
		attachLeftKatana(copy)
		copy.Parent = backpack -- Клавиша 3
	end

	-- Сразу берём нож в руки при спавне
	task.defer(function()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and knifeClone.Parent == backpack then
			hum:EquipTool(knifeClone)
		end
	end)
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function()
		giveKnife(player)
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	if player.Character then
		giveKnife(player)
	end
	player.CharacterAdded:Connect(function()
		giveKnife(player)
	end)
end

-- Меняем детали прямо в выданном ноже. Новые ставим раньше, чем убираем старые, чтобы нож не пропадал
local function replaceMeshes(tool)
	local handle = tool:FindFirstChild("Handle")
	if not handle then return end
	local old = {}
	for _, item in ipairs(tool:GetDescendants()) do
		if item.Name == "KnifeMesh" or item:IsA("Weld") then
			table.insert(old, item)
		end
	end

	local fresh = baseKnife:Clone()
	for _, weld in ipairs(fresh.Handle:GetChildren()) do
		local part = weld.Part1
		part.CFrame = handle.CFrame * weld.C0
		part.Parent = tool
		weld.Part0 = handle
		weld.Parent = handle
	end
	for _, item in ipairs(old) do
		item:Destroy()
	end
	fresh:Destroy()
end

-- Для вида от первого лица нужна копия ножа с отдельными лезвием и рукоятями. Готовить её долго,
-- поэтому делаем это в фоне: обычный нож игроки получают сразу, а копию забирают из KnifeSystem
local function prepareFoldingKnife()
	local startTime = os.clock()
	local copies = {}
	for _, piece in ipairs(butterflyPieces) do
		table.insert(copies, { part = piece.part:Clone(), offset = piece.offset, group = piece.group })
	end

	local result, hadExtra = copies, false
	if not copies[1].group then
		result, hadExtra = splitKnife(copies)
	end
	local foldingKnife = buildKnifeTool(result)
	foldingKnife.Name = "FoldingKnife"
	foldingKnife:SetAttribute("Pieces", #result)
	foldingKnife.Parent = knifeFolder

	-- Нож без лишнего слоя отдаём всем: и новым игрокам, и тем, кто уже с ножом
	if hadExtra then
		baseKnife = foldingKnife:Clone()
		baseKnife.Name = "CombatKnife"
		disableTouch(baseKnife)
		for _, player in ipairs(Players:GetPlayers()) do
			for _, holder in ipairs({ player.Character or false, player:FindFirstChildOfClass("Backpack") or false }) do
				local tool = holder and holder:FindFirstChild("CombatKnife")
				if tool then
					replaceMeshes(tool)
				end
			end
		end
	end
	print(string.format("[Нож] Рукояти бабочки раскрываются. Частей: %d, готово за %.1f с", #result, os.clock() - startTime))
end

task.spawn(function()
	local ok, problem = true, nil
	if butterflyPieces then
		ok, problem = pcall(prepareFoldingKnife)
	end
	if not ok then
		warn("[Нож] Рукояти не отделились, на F будет запасной нож. Причина: " .. tostring(problem))
		if string.find(tostring(problem), "not accessible") then
			warn("[Нож] Включите File > Experience Settings > Security > Allow Mesh / Image APIs")
		end
	end
	if not ok or not butterflyPieces then
		knifeFolder:SetAttribute("NoFoldingKnife", true)
	end
end)

-- 2. Серверная проверка удара и нанесение урона
attackEvent.OnServerEvent:Connect(function(attacker, attackType, targetCharacter, hitPosition)
	if attackType ~= "LMB" and attackType ~= "RMB" then return end

	local char = attacker.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not hum or hum.Health <= 0 or not root or not head then return end

	-- Проверяем, что нож действительно в руках
	local equippedTool = char:FindFirstChildOfClass("Tool")
	if not equippedTool then return end

	-- Проверка кулдауна (защита от автокликеров/читов)
	local now = os.clock()
	local cd = (attackType == "RMB") and CONFIG.RMB_COOLDOWN or CONFIG.LMB_COOLDOWN
	if lastAttackTime[attacker] and (now - lastAttackTime[attacker]) < (cd * 0.85) then
		return
	end
	lastAttackTime[attacker] = now

	-- Валидация цели
	if typeof(targetCharacter) ~= "Instance" or not targetCharacter:IsA("Model") then return end
	if targetCharacter == char then return end

	local targetHum = targetCharacter:FindFirstChildOfClass("Humanoid")
	local targetRoot = targetCharacter:FindFirstChild("HumanoidRootPart")
	if not targetHum or targetHum.Health <= 0 or not targetRoot then return end

	-- Запрет урона по своей команде (Friendly Fire OFF)
	local targetPlayer = Players:GetPlayerFromCharacter(targetCharacter)
	if targetPlayer and attacker.Team and targetPlayer.Team == attacker.Team then
		return
	end

	-- Жёсткая проверка реальной дистанции (никаких киллов за 5 метров)
	local maxRange = ((attackType == "RMB") and CONFIG.RMB_RANGE or CONFIG.LMB_RANGE) + CONFIG.PING_TOLERANCE
	local dist = (head.Position - targetRoot.Position).Magnitude
	if dist > maxRange then
		return
	end

	-- Проверка, что атакующий действительно смотрит в сторону врага (угол обзора).
	-- Считаем только по горизонтали: иначе вплотную или в прыжке разница высот "съедает" угол
	local toTarget = (targetRoot.Position - root.Position) * Vector3.new(1, 0, 1)
	if toTarget.Magnitude > CONFIG.POINT_BLANK_DISTANCE then
		local flatLook = (root.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
		if flatLook:Dot(toTarget.Unit) < 0.35 then
			return
		end
	end

	-- Проверка стен и ящиков через Raycast (нельзя резать сквозь укрытия)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = {char, targetCharacter}

	local wallCheck = Workspace:Raycast(head.Position, targetRoot.Position - head.Position, rayParams)
	if wallCheck then
		return -- Между игроками стена или ящик
	end

	-- Проверка удара в спину (Backstab) через DotProduct векторов взгляда
	local attackerLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local targetLook = Vector3.new(targetRoot.CFrame.LookVector.X, 0, targetRoot.CFrame.LookVector.Z).Unit
	local isBackstab = attackerLook:Dot(targetLook) > 0.52

	-- Расчёт итогового урона
	local damage = (attackType == "RMB") and CONFIG.RMB_DAMAGE or CONFIG.LMB_DAMAGE
	if isBackstab then
		damage = CONFIG.BACKSTAB_DAMAGE
	end

	-- Записываем тег убийцы для будущей системы опыта и звуков (Пункты 4 и 6)
	local oldTag = targetHum:FindFirstChild("creator")
	if oldTag then oldTag:Destroy() end
	local creatorTag = Instance.new("ObjectValue")
	creatorTag.Name = "creator"
	creatorTag.Value = attacker
	creatorTag.Parent = targetHum

	-- Наносим урон
	targetHum:TakeDamage(damage)

	-- Искры и звук видят/слышат все рядом, а прицел краснеет только у attacker (проверяет клиент)
	local effectPos = (typeof(hitPosition) == "Vector3") and hitPosition or targetRoot.Position
	hitEffectEvent:FireAllClients(effectPos, isBackstab or attackType == "RMB", attacker)
end)