-- Hoarcekat: ReplicatedStorage.UI.stories.RobuxShop_Cases_Phone (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- ROBUX SHOP cases on a phone: R$ buttons only, Secret Case first
return Screens.Window("Shop", { section = "Cases" }, Mocks.player(), "phone")
