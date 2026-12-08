-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Sunset — SUNSET PINES selected, start zone 2 (Left Pines)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { zone = 2, line = "Left" }, Mocks.player({ unlockedZones = 2, starts = { 5, 2, 0 }, level = 30, records = { { zone = 2, bestDistance = 640, bestTime = 0, finished = false } } }))
