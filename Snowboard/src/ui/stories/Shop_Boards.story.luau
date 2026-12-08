-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Boards (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- BOARDS: 4 Robux boards spinning, stats; Comet owned -> EQUIP
return Screens.Window("Shop", { section = "Boards" }, Mocks.player({ ownedBoards = { "Rookie", "Comet" } }))
