-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_NotEnough
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "NeonRush" }, Mocks.player({ equippedBike = "Dusty", ownedBikes = { "Rookie", "Dusty", "Asphalt" }, cash = 5200 }))
