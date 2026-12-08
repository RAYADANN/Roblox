-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Weekly (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- WEEKLY: 3 exclusives + timer to the change
return Screens.Window("Shop", { section = "Weekly" }, Mocks.player({ cash = 52000 }))
