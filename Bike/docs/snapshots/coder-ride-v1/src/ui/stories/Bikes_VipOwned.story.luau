-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_VipOwned
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "Aurora" }, Mocks.player({ equippedBike = "Aurora", ownedBikes = { "Rookie", "Pine", "Aurora" }, vip = true, cash = 5200 }))
