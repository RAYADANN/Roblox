-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Cases_Secret (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASES: Secret Case first (black-rainbow), Gear / Style below, pity lines
return Screens.Window("Shop", { section = "Cases" }, Mocks.player())
