-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Cases_Phone (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASES on a phone
return Screens.Window("Shop", { section = "Cases" }, Mocks.player(), "phone")
