-- BA VFX Preview — плагин Studio (Daniil / BladeArena). Отчёт: docs/reports/vfx_preview_plugin.md
-- Кнопка «VFX Preview»: эффекты Workspace.VFX_Showcase проигрываются в Edit по кругу (~3 с), повторное нажатие — всё как было.
-- Кнопка «Повторить выбранный»: проиграть эффект выделенного в Explorer (слот, манекен, шаблон Vfx.Combat/KillFx, скин KnifeFx).
-- Лежит в ServerStorage (в игре не запускается). Установка: ПКМ по скрипту → Save as Local Plugin…
local RunService = game:GetService("RunService")
if not plugin or not RunService:IsEdit() then return end
local Core = require(script:WaitForChild("Core"))

local toolbar = plugin:CreateToolbar("BA VFX")
local bToggle = toolbar:CreateButton("BA_VfxPreview_Toggle", "Проигрывать эффекты витрин VFX_Showcase без Play (вкл/выкл)", "", "VFX Preview")
local bReplay = toolbar:CreateButton("BA_VfxPreview_Replay", "Повторить эффект выделенного объекта", "", "Повторить выбранный")
bToggle.ClickableWhenViewportHidden = true
bReplay.ClickableWhenViewportHidden = true

Core.onState(function(active, loop) bToggle:SetActive(loop == true) end)
bToggle.Click:Connect(function() Core.toggle() end)
bReplay.Click:Connect(function()
	Core.replaySelected()
	bReplay:SetActive(false)
end)
plugin.Unloading:Connect(function() Core.stop() end)
