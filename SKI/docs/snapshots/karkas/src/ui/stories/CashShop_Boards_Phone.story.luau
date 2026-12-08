-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Boards_Phone (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP on a phone 844×390: Cash balance by the X, Cash boards
return Screens.Window("CashShop", { section = "Boards" }, Mocks.player({ cash = 245000, level = 14, ownedBoards = { "Rookie", "Pine", "Glacier" } }), "phone")
