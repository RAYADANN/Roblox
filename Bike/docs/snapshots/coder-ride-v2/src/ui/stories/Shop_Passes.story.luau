-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Passes
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Shop", { section = "Passes" }, Mocks.player())
