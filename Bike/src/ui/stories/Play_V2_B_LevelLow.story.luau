-- Hoarcekat: ReplicatedStorage.UI.stories.Play_V2_B_LevelLow — PLAY v2 variant B — SLOPESTYLE locked, level too low (grey LVL 30) (ui play-race 14.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { variant = "B", line = "Pillows" }, Mocks.player({ unlockedZones = 1, starts = { 4, 0, 0 }, level = 5 }))
