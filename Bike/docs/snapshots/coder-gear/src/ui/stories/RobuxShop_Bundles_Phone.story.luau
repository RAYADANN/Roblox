-- Hoarcekat: ReplicatedStorage.UI.stories.RobuxShop_Bundles_Phone (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- ROBUX SHOP bundles on a phone
return Screens.Window("Shop", { section = "Bundles" }, Mocks.player(), "phone")
