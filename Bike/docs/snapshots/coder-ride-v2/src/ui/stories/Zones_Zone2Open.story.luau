-- Hoarcekat: ReplicatedStorage.UI.stories.Zones_Zone2Open
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Zones", nil, Mocks.player({ unlockedZones = 2, cash = 8000, records = { { zone = 1, bestDistance = 1290, bestTime = 83.4, finished = true } } }))
