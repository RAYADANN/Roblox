-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Default — PLAY window, PEAK / Main Line (recommended), records
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", nil, Mocks.player({ unlockedZones = 2, starts = { 3, 1, 0 }, records = { { zone = 1, bestDistance = 1290, bestTime = 83.4, finished = true }, { zone = 2, bestDistance = 640, bestTime = 0, finished = false } } }))
