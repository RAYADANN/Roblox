-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Boards (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP (gold) on PC: Cash boards, level locks, owned → EQUIP
return Screens.Window("CashShop", { section = "Boards" }, Mocks.player({ cash = 245000, level = 14, ownedBoards = { "Rookie", "Pine", "Glacier" } }))
