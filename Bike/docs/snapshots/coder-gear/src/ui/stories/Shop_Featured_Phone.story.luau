-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Featured_Phone (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- FEATURED on a phone 844x390 (canvas 1180x560, x0.7)
return Screens.Window("Shop", { section = "Featured" }, Mocks.player(), "phone")
