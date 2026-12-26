-- LocalScript в StarterPlayerScripts
-- Убирает лишние кнопки Roblox. Персонажа закрепляет FreezeServer
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")

-- убираем джойстик и кнопку прыжка на телефонах
GuiService.TouchControlsEnabled = false
-- рюкзак, эмоции и полоска здоровья в этой игре не нужны
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)