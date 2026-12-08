-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Cash
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Shop", { section = "Cash" }, Mocks.player())
