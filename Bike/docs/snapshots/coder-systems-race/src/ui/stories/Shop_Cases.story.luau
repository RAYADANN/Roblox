-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Cases (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- SHOP → Cases: Gear / Style × x1 / x3 / x10 (Cash + Robux), x10 EPIC+ GUARANTEED
return Screens.Window("Shop", { section = "Cases" }, Mocks.player())
