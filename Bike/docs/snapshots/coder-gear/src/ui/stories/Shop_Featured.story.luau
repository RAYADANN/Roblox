-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Featured (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- FEATURED: Starter Pack, weekly teaser + timer, best bundle
return Screens.Window("Shop", { section = "Featured" }, Mocks.player())
