-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_VipOwned
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "GoldenAurora" }, Mocks.player({ equippedBike = "GoldenAurora", ownedBikes = { "Rookie", "Dusty", "GoldenAurora" }, vip = true, cash = 5200 }))
