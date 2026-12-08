-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Boards_Phone (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- BOARDS on a phone
return Screens.Window("Shop", { section = "Boards" }, Mocks.player(), "phone")
