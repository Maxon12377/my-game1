-- ModuleScript с именем DonateConfig -> ReplicatedStorage
-- создай на create.roblox.com пропуски (Passes) и товары (Developer Products) и впиши их ID.
-- id = 0: в игре товар скрыт, а в Studio показывается с пометкой "нет ID"
return {
	BOOST_MINUTES = 30, -- удача и магнит
	STARTER_MINUTES = 60, -- всё из стартового набора
	VIP_DAILY_BONUS = 0.5, -- +50% монет к награде дня

	OFFERS = { -- порядок = порядок в магазине
		{ key = "starter", kind = "product", id = 3752790234, section = "🔥 ДЛЯ СТАРТА", badge = "1 РАЗ",
			title = "Стартовый набор", color = Color3.fromRGB(230, 60, 80),
			info = "🍀 Двойная удача\n🧲 Магнит редких\n🤖 Автотапер\nВсё на 60 минут" }, -- советую 79 R$
		{ key = "vip", kind = "pass", id = 2133914404, section = "👑 НАВСЕГДА", badge = "НАВСЕГДА",
			title = "👑 VIP", color = Color3.fromRGB(215, 150, 30),
			info = "⚡ Инкубатор в 2 раза быстрее\n💰 +50% монет к награде дня\n✨ Золотой значок в профиле" }, -- 149 R$
		{ key = "auto", kind = "pass", id = 2133616870, section = "👑 НАВСЕГДА", badge = "НАВСЕГДА",
			title = "🤖 Вечный автотапер", color = Color3.fromRGB(70, 130, 220),
			info = "Тапает за тебя всегда, 4 раза в секунду" }, -- 99 R$
		{ key = "double", kind = "product", id = 3752790484, section = "⚡ БУСТЫ",
			title = "🍀 Двойная удача", color = Color3.fromRGB(50, 145, 80),
			info = "Яйца падают в 2 раза чаще, 30 минут" }, -- 29 R$
		{ key = "magnet", kind = "product", id = 3752790743, section = "⚡ БУСТЫ",
			title = "🧲 Магнит редких", color = Color3.fromRGB(140, 75, 215),
			info = "Редкие и мифические почти в 3 раза чаще, 30 минут" }, -- 39 R$
		{ key = "hatch", kind = "product", id = 3752791027, section = "⚡ БУСТЫ",
			title = "⚡ Вылупить всё", color = Color3.fromRGB(220, 110, 35),
			info = "Все яйца в инкубаторе готовы сразу" }, -- 19 R$
	},
}