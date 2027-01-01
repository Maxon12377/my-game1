-- SocialServer (Script): ServerScriptService
-- Кланы на время сессии, личные каналы чата, регион сервера. Боёвку не трогает.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local TextChatService = game:GetService("TextChatService")

local folder = Instance.new("Folder")
folder.Name = "SocialRemotes"
local Social = Instance.new("RemoteEvent")
Social.Name = "Social"
Social.Parent = folder
folder.Parent = RS

local lastCall = {}

local function tooSoon(player, kind, delay)
	lastCall[player] = lastCall[player] or {}
	if os.clock() - (lastCall[player][kind] or -delay) < delay then return true end
	lastCall[player][kind] = os.clock()
	return false
end

local function setClan(player, tag)
	if tag == "" then
		player:SetAttribute("ClanTag", "")
		return
	end
	if #tag < 2 or #tag > 5 or not string.match(tag, "^%w+$") then
		Social:FireClient(player, "clanError", "Use 2–5 latin letters or digits.")
		return
	end
	if tooSoon(player, "clan", 3) then
		Social:FireClient(player, "clanError", "Wait a few seconds and try again.")
		return
	end
	local ok, filtered = pcall(function()
		return TextService:FilterStringAsync(tag, player.UserId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok or filtered ~= tag then
		Social:FireClient(player, "clanError", "This tag is not allowed.")
		return
	end
	player:SetAttribute("ClanTag", tag)
end

local function whisper(player, targetId)
	local target = Players:GetPlayerByUserId(targetId)
	if not target or target == player or tooSoon(player, "whisper" .. targetId, 2) then return end
	local low, high = math.min(player.UserId, targetId), math.max(player.UserId, targetId)
	local name = "PM_" .. low .. "_" .. high

	local channel = TextChatService:FindFirstChild(name)
	if not channel then
		local ok, eligible = pcall(function()
			return TextChatService:CanUsersDirectChatAsync(player.UserId, { targetId })
		end)
		if not ok or not table.find(eligible, targetId) then
			Social:FireClient(player, "chatError", "Roblox chat settings do not allow a private chat with this player.")
			return
		end
		channel = TextChatService:FindFirstChild(name) -- мог появиться, пока ждали
		if not channel then
			channel = Instance.new("TextChannel")
			channel.Name = name
			channel.Parent = TextChatService
		end
	end
	local joined = {}
	for _, item in ipairs(channel:GetChildren()) do
		if item:IsA("TextSource") then joined[item.UserId] = true end
	end
	for _, userId in ipairs({ player.UserId, targetId }) do
		local ok, source = true, true
		if not joined[userId] then
			ok, source = pcall(channel.AddUserAsync, channel, userId)
		end
		if not ok or not source then
			Social:FireClient(player, "chatError", "Could not open the private chat.")
			return
		end
	end
	Social:FireClient(player, "channel", name, targetId)
	Social:FireClient(target, "channel", name, player.UserId)
end

Social.OnServerEvent:Connect(function(player, action, value)
	if action == "clan" and type(value) == "string" and #value <= 20 then
		setClan(player, value)
	elseif action == "whisper" and type(value) == "number" and value == value then
		whisper(player, value)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastCall[player] = nil
	for _, channel in ipairs(TextChatService:GetChildren()) do
		if channel:IsA("TextChannel") then
			local low, high = string.match(channel.Name, "^PM_(%d+)_(%d+)$")
			if tonumber(low) == player.UserId or tonumber(high) == player.UserId then
				channel:Destroy()
			end
		end
	end
end)

-- Регион сервера по IP. Нужен Game Settings → Security → Allow HTTP Requests.
task.spawn(function()
	local ok, info = pcall(function()
		return HttpService:JSONDecode(HttpService:GetAsync("https://ipinfo.io/json"))
	end)
	if ok and info.country then
		workspace:SetAttribute("ServerRegion", info.country .. (info.city and ", " .. info.city or ""))
	end
end)
