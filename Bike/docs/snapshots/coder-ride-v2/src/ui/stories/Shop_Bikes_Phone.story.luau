-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Bikes_Phone (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- BIKES on a phone
return Screens.Window("Shop", { section = "Bikes" }, Mocks.player(), "phone")
