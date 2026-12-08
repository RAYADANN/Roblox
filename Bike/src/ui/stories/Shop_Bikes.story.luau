-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Bikes (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- BIKES: 4 Robux bikes spinning, stats; Comet owned -> EQUIP
return Screens.Window("Shop", { section = "Bikes" }, Mocks.player({ ownedBikes = { "Rookie", "RocketRider" } }))
