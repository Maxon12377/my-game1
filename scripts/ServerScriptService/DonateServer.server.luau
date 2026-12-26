-- Script с именем DonateServer -> ServerScriptService
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Donate = require(ReplicatedStorage:WaitForChild("DonateConfig"))
local hook = ServerStorage:WaitForChild("EggShopHook")

local PASS_ATTRIBUTE = { vip = "PassVIP", auto = "PassAuto" }

local function vipTag(player)
	local head = player.Character and player.Character:WaitForChild("Head", 5)
	if not head or head:FindFirstChild("VipTag") then return end
	local tag = Instance.new("BillboardGui")
	tag.Name, tag.Size, tag.StudsOffset = "VipTag", UDim2.fromScale(3, 0.8), Vector3.new(0, 2.4, 0)
	tag.MaxDistance = 60
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	label.Text, label.TextScaled, label.Font = "👑 VIP", true, Enum.Font.FredokaOne
	label.TextColor3, label.TextStrokeTransparency = Color3.fromRGB(255, 210, 60), 0
	label.Parent = tag
	tag.Parent = head
end

local function givePass(player, key)
	player:SetAttribute(PASS_ATTRIBUTE[key], true)
	if key == "vip" then task.spawn(vipTag, player) end
end

local function onJoin(player)
	player.CharacterAdded:Connect(function()
		if player:GetAttribute("PassVIP") then vipTag(player) end
	end)
	for _, offer in ipairs(Donate.OFFERS) do
		if offer.kind == "pass" and offer.id > 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, offer.id)
			if ok and owns then givePass(player, offer.key) end
		end
	end
end

Players.PlayerAdded:Connect(onJoin)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onJoin, player)
end

-- это событие приходит на сервер от самого Roblox
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
	if not bought then return end
	for _, offer in ipairs(Donate.OFFERS) do
		if offer.kind == "pass" and offer.id == passId then givePass(player, offer.key) end
	end
end)

-- товар считается выданным только после того, как прогресс сохранён
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player then
		for _, offer in ipairs(Donate.OFFERS) do
			if offer.kind == "product" and offer.id == receipt.ProductId then
				local ok, saved = pcall(hook.Invoke, hook, player, offer.key, receipt.PurchaseId)
				if ok and saved then
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
				if not ok then warn("[ДОНАТ] " .. tostring(saved)) end
			end
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end