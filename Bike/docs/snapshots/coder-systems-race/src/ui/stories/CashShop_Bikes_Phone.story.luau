-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Bikes_Phone (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP on a phone 844×390: Cash balance by the X, Cash bikes
return Screens.Window("CashShop", { section = "Bikes" }, Mocks.player({ cash = 245000, level = 14, ownedBikes = { "Rookie", "Dusty", "Frostbite" } }), "phone")
