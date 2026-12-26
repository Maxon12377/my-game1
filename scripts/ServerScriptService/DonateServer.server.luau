-- Script с именем DonateServer -> ServerScriptService
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Donate = require(ReplicatedStorage:WaitForChild("DonateConfig"))
local hook = ServerStorage:WaitForChild("EggShopHook")

local PASS_ATTRIBUTE = { vip = "PassVIP", auto = "PassAuto" }

local function givePass(player, key)
	player:SetAttribute(PASS_ATTRIBUTE[key], true)
end

local function onJoin(player)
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
		if offer.kind == "pass" and offer.id == passId then
			local had = player:GetAttribute(PASS_ATTRIBUTE[offer.key])
			givePass(player, offer.key)
			-- ускоряем уже лежащие яйца только в момент покупки
			if offer.key == "vip" and not had then pcall(hook.Invoke, hook, player, "vip") end
		end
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