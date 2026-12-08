-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Poor_Phone (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP, little Cash and level 3: grey buttons, LEVEL n locks
return Screens.Window("CashShop", { section = "Boards" }, Mocks.player({ cash = 4200, level = 3 }), "phone")
