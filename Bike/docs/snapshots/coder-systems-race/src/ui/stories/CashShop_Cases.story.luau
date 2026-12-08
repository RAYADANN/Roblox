-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Cases (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP: cases for Cash only (x1 / x3 / x10 inside the buttons, ribbons on the buttons)
return Screens.Window("CashShop", { section = "Cases" }, Mocks.player({ cash = 245000, level = 14, ownedBikes = { "Rookie", "Dusty", "Frostbite" } }))
