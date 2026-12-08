-- Hoarcekat: ReplicatedStorage.UI.stories.Race_Hud_Phone — race HUD on a phone (top 3 + me) (ui play-race 14.11)
local Screens = require(script.Parent.Screens)

return Screens.RaceHud("phone", { riders = 8, me = 3, place = 5, gate = 2 })
