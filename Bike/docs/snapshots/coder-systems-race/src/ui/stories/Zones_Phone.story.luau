-- Hoarcekat: ReplicatedStorage.UI.stories.Zones_Phone
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Zones", nil, Mocks.player({ unlockedZones = 2, cash = 8000 }), "phone")
