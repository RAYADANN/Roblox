-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Highlight_Secret (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- lobby showcase: Secret Case pedestal → CASES, Secret Case glows
return Screens.Window("Shop", { section = "Cases", product = "Case.Secret" }, Mocks.player(), "phone")
