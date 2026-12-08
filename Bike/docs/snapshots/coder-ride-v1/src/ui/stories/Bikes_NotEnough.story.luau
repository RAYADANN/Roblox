-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_NotEnough
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "Phoenix" }, Mocks.player({ equippedBike = "Pine", ownedBikes = { "Rookie", "Pine", "Sunset" }, cash = 5200 }))
