-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_Equipped
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "Dusty" }, Mocks.player({ equippedBike = "Dusty", ownedBikes = { "Rookie", "Dusty", "Asphalt" }, cash = 5200 }))
