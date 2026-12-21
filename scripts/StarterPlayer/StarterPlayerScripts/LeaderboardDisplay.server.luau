--==================================================
-- CRAZY NEIGHBOR & HIS TREASURES
-- LEADERBOARD DISPLAY V1
--==================================================
-- CRAZY_NEIGHBOR_STAGE_13
-- Клиентская подстановка аватарок
-- на глобальные стенды рейтингов.
--==================================================
-- rbxthumb не требует API-сервисов:
-- картинка запрашивается по UserId.
--==================================================

local Players = game:GetService("Players")

local player = Players.LocalPlayer

--==================================================
-- НАСТРОЙКИ
--==================================================

local REFRESH_SECONDS = 10

--==================================================
-- ОБНОВЛЕНИЕ АВАТАРОК
--==================================================

local applied = {}

local function updateAvatars()

	local stands = workspace:FindFirstChild(

		"LeaderboardStands"

	)

	if not stands then

		return

	end

	for _, stand in ipairs(stands:GetChildren()) do

		local board = stand:FindFirstChild("Board")

		if not board then

			continue

		end

		local gui = board:FindFirstChild("BoardGui")

		if not gui then

			continue

		end

		local rows = gui:FindFirstChild("Rows")

		if not rows then

			continue

		end

		for _, row in ipairs(rows:GetChildren()) do

			if not row:IsA("Frame") then

				continue

			end

			local avatar = row:FindFirstChild("Avatar")

			local userId = row:GetAttribute("UserId")

			if not avatar or not userId
				or userId == 0 then

				continue

			end

			local key = stand.Name .. row.Name

			if applied[key] == userId then

				continue

			end

			avatar.Image = "rbxthumb://type=HeadShot&id="
				.. userId
				.. "&w=420&h=420"

			applied[key] = userId

		end

	end

end

--==================================================
-- ОПРОС
--==================================================

task.spawn(function()

	while true do

		pcall(updateAvatars)

		task.wait(REFRESH_SECONDS)

	end

end)

-- Первое обновление сразу

task.delay(2, function()

	pcall(updateAvatars)

end)

--==================================================
-- ЗАПУСК
--==================================================

print("==========================================")

print("✅ LEADERBOARD DISPLAY ЗАПУЩЕН")

print("✅ Аватарки:", REFRESH_SECONDS, "с")

print("==========================================")
