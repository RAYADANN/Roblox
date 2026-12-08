-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_Equipped
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "Pine" }, Mocks.player({ equippedBike = "Pine", ownedBikes = { "Rookie", "Pine", "Sunset" }, cash = 5200 }))
