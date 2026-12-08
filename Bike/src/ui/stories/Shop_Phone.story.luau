-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Phone (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- PASSES on a phone
return Screens.Window("Shop", { section = "Passes" }, Mocks.player(), "phone")
