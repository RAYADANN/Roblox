-- Hoarcekat: ReplicatedStorage.UI.stories.Race_Hud_Missed_Phone — race HUD on a phone — MISSED CHECKPOINT (ui play-race 14.11)
local Screens = require(script.Parent.Screens)

return Screens.RaceHud("phone", { riders = 6, place = 3, gate = 4, missed = 5, spinArrow = true })
