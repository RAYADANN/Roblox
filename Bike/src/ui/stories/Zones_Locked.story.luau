-- Hoarcekat: ReplicatedStorage.UI.stories.Zones_Locked
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Zones", { focus = 2 }, Mocks.player({ unlockedZones = 1, cash = 2100 }))
