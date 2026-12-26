-- ModuleScript с именем DonateConfig -> ReplicatedStorage
-- создай на create.roblox.com пропуски (Passes) и товары (Developer Products) и впиши их ID. 0 = кнопка скрыта
return {
	OFFERS = { -- порядок = порядок в магазине
		{ key = "starter", kind = "product", id = 0, title = "🔥 Стартовый набор", color = Color3.fromRGB(230, 60, 80),
			info = "Один раз: двойная удача + магнит + автотапер на 60 минут" }, -- советую 79 R$
		{ key = "vip", kind = "pass", id = 0, title = "👑 VIP навсегда", color = Color3.fromRGB(230, 170, 40),
			info = "Инкубатор в 2 раза быстрее и золотой значок над головой" }, -- 149 R$
		{ key = "auto", kind = "pass", id = 0, title = "🤖 Вечный автотапер", color = Color3.fromRGB(70, 130, 220),
			info = "Тапает за тебя всегда, 4 раза в секунду" }, -- 99 R$
		{ key = "double", kind = "product", id = 0, title = "🍀 Двойная удача 30 мин", color = Color3.fromRGB(60, 160, 80),
			info = "Яйца падают в 2 раза чаще" }, -- 29 R$
		{ key = "magnet", kind = "product", id = 0, title = "🧲 Магнит редких 30 мин", color = Color3.fromRGB(150, 80, 220),
			info = "Вес редких и мифических яиц x3" }, -- 39 R$
		{ key = "hatch", kind = "product", id = 0, title = "⚡ Вылупить всё сейчас", color = Color3.fromRGB(230, 120, 40),
			info = "Все яйца в инкубаторе готовы сразу" }, -- 19 R$
	},
}