-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Highlight_Comet (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- lobby showcase: WindowStore.open("Shop", { section = "Bikes", product = "Bike.Comet" }) → BIKES, Comet glows
return Screens.Window("Shop", { section = "Bikes", product = "Bike.Comet" }, Mocks.player())
