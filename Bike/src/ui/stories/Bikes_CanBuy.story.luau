-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_CanBuy
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "Frostbite" }, Mocks.player({ equippedBike = "Dusty", ownedBikes = { "Rookie", "Dusty", "Asphalt" }, cash = 5200 }))
