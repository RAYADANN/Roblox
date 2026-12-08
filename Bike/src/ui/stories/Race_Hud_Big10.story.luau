-- Hoarcekat: ReplicatedStorage.UI.stories.Race_Hud_Big10 — race HUD — BIG RACE 10 riders, two finished, DNF timer (ui play-race 14.11)
local Screens = require(script.Parent.Screens)

return Screens.RaceHud("pc", { riders = 10, me = 6, place = 5, gate = 7, time = 88.3, finishedTop = 2, closesIn = 32 })
