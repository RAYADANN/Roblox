-- Hoarcekat: ReplicatedStorage.UI.stories.Race_Hud_Missed — race HUD — MISSED CHECKPOINT, the arrow turns (ui play-race 14.11)
local Screens = require(script.Parent.Screens)

return Screens.RaceHud("pc", { riders = 6, place = 4, gate = 4, missed = 5, spinArrow = true })
