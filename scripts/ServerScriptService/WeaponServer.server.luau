-- WeaponServer (Script): ServerScriptService
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local Sheets = require(RS.WeaponSheets)
local Config = require(RS.ShopConfig)
local Artifacts = require(RS.ArtifactConfig)

local START_COINS, START_CASH = 100000, 200 -- тестовый запас, уменьшите перед релизом
local MUZZLE_OFFSET = Vector3.new(0, 0.3, 0)

Players.CharacterAutoLoads = false -- в лобби персонажа нет, он создаётся по кнопке Battlezone

local remotes = Instance.new("Folder")
remotes.Name = "WeaponRemotes"
local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local Action, Aim, Fx = remote("Action"), remote("Aim"), remote("Fx")
local room = Instance.new("Folder")
room.Name = "RoomState"
remotes.Parent = RS
room.Parent = RS

local allowed, host = {}, nil
for _, id in ipairs(Sheets.Order) do
	allowed[id] = true
end
local function publishRoom()
	room:SetAttribute("Allowed", HttpService:JSONEncode(allowed))
	room:SetAttribute("HostId", host and host.UserId or 0)
end
publishRoom()

local data = {}

local function publish(player)
	local d = data[player]
	if not d then return end
	player:SetAttribute("Coins", d.coins)
	player:SetAttribute("InMatch", d.inMatch)
	player:SetAttribute("XP", d.xp)
	player:SetAttribute("Level", 1 + d.xp // 1000)
	player:SetAttribute("Kills", d.kills)
	player:SetAttribute("Deaths", d.deaths)
	local spent = 0
	for name, value in pairs(d.skills) do
		player:SetAttribute(name, value)
		spent += value
	end
	player:SetAttribute("SkillPoints", 15 + 3 * (d.xp // 1000) - spent)
	player:SetAttribute("Cash", d.cash)
	player:SetAttribute("Owned", HttpService:JSONEncode(d.owned))
	player:SetAttribute("Loadout", HttpService:JSONEncode(d.loadout))
	player:SetAttribute("Slot", d.slot)
	local id = d.loadout[d.slot]
	player:SetAttribute("Ammo", id and d.ammo[id] or 0)
	player:SetAttribute("Reloading", d.reloading ~= nil)
	player:SetAttribute("Grenades", d.count.grenade or 0)
	player:SetAttribute("GasGrenades", d.count.gas_grenade or 0)
	player:SetAttribute("Mines", d.count.mine or 0)
	player:SetAttribute("SmokeGrenades", d.count.smoke_grenade or 0)
	player:SetAttribute("Dynamite", d.count.dynamite or 0)
	player:SetAttribute("Artifacts", HttpService:JSONEncode(d.artifacts))
	if player.Character then
		player.Character:SetAttribute("Weapon", id or "")
	end
end

local function aliveRoot(player)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return c, root
	end
	return nil
end

local function damage(attacker, model, amount, allowSelf)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or amount <= 0 then return end
	local victim = Players:GetPlayerFromCharacter(model)
	if victim == attacker and not allowSelf then return end
	if victim and victim ~= attacker and not attacker.Neutral and victim.Team == attacker.Team then return end
	hum:TakeDamage(amount)
	local d = data[attacker]
	if d and victim and victim ~= attacker and hum.Health <= 0 then
		d.kills += 1
		d.xp += 100
		d.coins += 50
		publish(attacker)
	end
end

local function explode(attacker, position, w)
	local seen = {}
	for _, part in ipairs(workspace:GetPartBoundsInRadius(position, w.radius)) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and not seen[model] and model:FindFirstChildOfClass("Humanoid") then
			seen[model] = true
			local distance = (model:GetPivot().Position - position).Magnitude
			local falloff = math.clamp(1 - distance / (w.radius * 1.5), 0.25, 1)
			damage(attacker, model, math.random(w.minDmg, w.maxDmg) * falloff, true)
		end
	end
	Fx:FireAllClients("Explosion", position, w.radius)
end

local function reload(player)
	local d = data[player]
	local id = d.loadout[d.slot]
	local w = id and Config.Weapons[id]
	if not w or d.reloading or d.ammo[id] >= w.ammo then return end
	local token = {}
	d.reloading = token
	publish(player)
	task.delay(w.reload, function()
		if data[player] == d and d.reloading == token then
			d.reloading = nil
			d.ammo[id] = w.ammo
			publish(player)
		end
	end)
end

local function fire(player, angle)
	local d = data[player]
	local character, root = aliveRoot(player)
	local id = d.loadout[d.slot]
	local w = id and Config.Weapons[id]
	if not character or not w or not d.owned[id] or not allowed[id] or d.reloading then return end
	local now = os.clock()
	if now - (d.lastShot[id] or 0) < w.interval * 0.9 then return end
	if d.ammo[id] <= 0 then
		reload(player)
		return
	end
	d.lastShot[id] = now
	d.ammo[id] -= 1

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local origin = root.Position + MUZZLE_OFFSET
	local ends = {}
	for _ = 1, w.pellets do
		local a = angle + math.rad((math.random() - 0.5) * w.spread)
		local dir = Vector3.new(math.cos(a), math.sin(a), 0)
		local hit = workspace:Raycast(origin, dir * w.range, params)
		local point = hit and hit.Position or origin + dir * w.range
		table.insert(ends, point)
		if w.radius > 0 then
			explode(player, point, w)
		elseif hit then
			damage(player, hit.Instance:FindFirstAncestorOfClass("Model"), math.random(w.minDmg, w.maxDmg))
		end
	end
	Fx:FireAllClients("Shot", player, id, ends)
	publish(player)
end

local function spawnGadget(player, id)
	local d = data[player]
	local _, root = aliveRoot(player)
	local w = Config.Weapons[id]
	if not root or not w or not allowed[id] or (d.count[id] or 0) <= 0 then return end
	if os.clock() - d.lastThrow < 0.8 then return end
	d.lastThrow = os.clock()
	d.count[id] -= 1

	local part = Instance.new("Part")
	part.Name = "Gadget_" .. id
	part.Size = Vector3.new(1, 1, 1)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Position = root.Position
	local board = Instance.new("BillboardGui")
	local sprite = Sheets.GetSpriteProps(id)
	board.Size = UDim2.fromScale(sprite.sourceSize.X * 0.03, sprite.sourceSize.Y * 0.03)
	local image = Instance.new("ImageLabel")
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	Sheets.Apply(image, id)
	image.Parent = board
	board.Parent = part
	part.Parent = workspace

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character, part }

	if w.slotType == "Mine" then
		local floor = workspace:Raycast(root.Position, Vector3.new(0, -12, 0), params)
		if floor then
			part.Position = floor.Position + Vector3.new(0, 0.5, 0)
		end
		task.spawn(function()
			task.wait(1)
			local born = os.clock()
			while part.Parent and os.clock() - born < 60 do
				for _, other in ipairs(Players:GetPlayers()) do
					local _, otherRoot = aliveRoot(other)
					local enemy = other ~= player and (player.Neutral or other.Team ~= player.Team)
					if enemy and otherRoot and (otherRoot.Position - part.Position).Magnitude < 4 then
						explode(player, part.Position, w)
						part:Destroy()
						return
					end
				end
				task.wait(0.1)
			end
			part:Destroy()
		end)
		publish(player)
		return
	end

	local a = player.Character:GetAttribute("AimAngle") or 0
	local velocity = Vector3.new(math.cos(a), math.sin(a), 0) * 55
	local age = 0
	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		age += dt
		velocity += Vector3.new(0, -workspace.Gravity * 0.4 * dt, 0)
		local hit = workspace:Raycast(part.Position, velocity * dt, params)
		if hit then
			local n = hit.Normal
			velocity = (velocity - 2 * velocity:Dot(n) * n) * 0.45
			velocity = Vector3.new(velocity.X, velocity.Y, 0)
		else
			part.Position += velocity * dt
		end
		if age >= w.fuse then
			connection:Disconnect()
			explode(player, part.Position, w)
			part:Destroy()
		end
	end)
	publish(player)
end

local function buy(player, id)
	local d, w = data[player], Config.Weapons[id]
	if not w then return end
	local gadget = w.slotType == "Throwable" or w.slotType == "Mine"
	if not gadget and d.owned[id] then return end
	if gadget and (d.count[id] or 0) >= 9 then return end -- не списывать деньги за полный запас
	if d.coins < w.coins or d.cash < w.cash then return end
	if d.skills.Accuracy < w.accuracy or d.skills.Strength < w.strength or d.skills.Explosions < w.explosions then return end
	d.coins -= w.coins
	d.cash -= w.cash
	if gadget then
		d.count[id] = math.min((d.count[id] or 0) + 3, 9)
	else
		d.owned[id] = true
		d.ammo[id] = w.ammo
	end
end

local function buyArtifact(player, id)
	local d, artifact = data[player], Artifacts.ById[id]
	if not artifact or d.artifacts[id] then return end
	if d.coins < artifact.coins or d.cash < artifact.cash then return end
	d.coins -= artifact.coins
	d.cash -= artifact.cash
	d.artifacts[id] = true
end

local function applyArtifacts(player, humanoid)
	for id in pairs(data[player] and data[player].artifacts or {}) do
		local artifact = Artifacts.ById[id]
		if artifact.health then
			humanoid.MaxHealth += artifact.health
			humanoid.Health = humanoid.MaxHealth
		end
		if artifact.speed then
			humanoid.WalkSpeed += artifact.speed
		end
		if artifact.jump then
			if humanoid.UseJumpPower then
				humanoid.JumpPower += artifact.jump
			else
				humanoid.JumpHeight += artifact.jump / 5
			end
		end
	end
end

-- Купленное оружие встаёт в свободный слот 1..9, иначе заменяет текущий
local function equip(player, id)
	local d = data[player]
	if not d.owned[id] then return end
	local slot = table.find(d.loadout, id)
	if not slot then
		slot = #d.loadout < 9 and #d.loadout + 1 or d.slot
		d.loadout[slot] = id
	end
	d.slot = slot
	d.reloading = nil
end

local function deploy(player)
	local d = data[player]
	if not d or d.loading then return end
	d.inMatch, d.loading = true, true
	publish(player)
	player:LoadCharacter()
	d.loading = false
	if not d.inMatch and player.Character then
		player.Character:Destroy()
		player.Character = nil
	end
end

local function leaveMatch(player)
	local d = data[player]
	d.inMatch, d.reloading = false, nil
	if player.Character then
		player.Character:Destroy()
		player.Character = nil
	end
end

Action.OnServerEvent:Connect(function(player, action, a, b)
	local d = data[player]
	if not d then return end
	if action == "fire" then
		if type(a) == "number" and a == a and math.abs(a) <= math.pi * 2 then
			fire(player, a)
		end
		return
	end
	if action == "deploy" then
		if not d.inMatch then deploy(player) end
		return
	elseif action == "leave" then
		leaveMatch(player)
	elseif action == "skill" and (a == "Accuracy" or a == "Strength" or a == "Explosions") then
		if (player:GetAttribute("SkillPoints") or 0) > 0 then
			d.skills[a] += 1
		end
	elseif action == "exchange" then
		if d.coins >= 1000 then
			d.coins -= 1000
			d.cash += 5
		end
	elseif action == "reload" then
		reload(player)
	elseif action == "slot" and type(a) == "number" and d.loadout[a] then
		d.slot = a
		d.reloading = nil
	elseif action == "buy" and type(a) == "string" then
		buy(player, a)
	elseif action == "buyArtifact" and type(a) == "string" then
		buyArtifact(player, a)
	elseif action == "equip" and type(a) == "string" then
		equip(player, a)
	elseif action == "throw" and (a == "grenade" or a == "gas_grenade" or a == "smoke_grenade" or a == "dynamite") then
		spawnGadget(player, a)
	elseif action == "mine" then
		spawnGadget(player, "mine")
	elseif action == "allow" and player == host and Config.Weapons[a] and type(b) == "boolean" then
		allowed[a] = b
		publishRoom()
	elseif action == "allowAll" and player == host and type(a) == "boolean" then
		for _, id in ipairs(Sheets.Order) do
			allowed[id] = a
		end
		publishRoom()
	end
	publish(player)
end)

Aim.OnServerEvent:Connect(function(player, angle)
	if player.Character and type(angle) == "number" and angle == angle and math.abs(angle) <= math.pi * 2 then
		player.Character:SetAttribute("AimAngle", angle)
	end
end)

local function onJoin(player)
	data[player] = {
		inMatch = false, loading = false, xp = 0, kills = 0, deaths = 0,
		skills = { Accuracy = 0, Strength = 0, Explosions = 0 },
		coins = START_COINS, cash = START_CASH, slot = 1, lastThrow = 0,
		owned = { glock = true, uzi = true }, loadout = { "glock", "uzi" },
		ammo = { glock = Config.Weapons.glock.ammo, uzi = Config.Weapons.uzi.ammo },
		count = { grenade = 2, gas_grenade = 1, mine = 1 }, lastShot = {}, artifacts = {},
	}
	if not host then
		host = player
		publishRoom()
	end
	player.CharacterAdded:Connect(function(character)
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 10)
			if not humanoid then return end
			applyArtifacts(player, humanoid)
			humanoid.Died:Connect(function()
				local current = data[player]
				if not current then return end
				current.deaths += 1
				publish(player)
				task.wait(3)
				if current.inMatch and player.Character == character then
					deploy(player)
				end
			end)
		end)
		local d = data[player]
		d.reloading = nil
		for id in pairs(d.owned) do
			d.ammo[id] = Config.Weapons[id].ammo
		end
		task.defer(publish, player)
	end)
	if player.Character then
		player.Character:Destroy()
		player.Character = nil
	end
	publish(player)
end
Players.PlayerAdded:Connect(onJoin)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, player)
end
Players.PlayerRemoving:Connect(function(player)
	data[player] = nil
	if player == host then
		host = nil
		for _, other in ipairs(Players:GetPlayers()) do
			if data[other] then
				host = other
				break
			end
		end
		publishRoom()
	end
end)
