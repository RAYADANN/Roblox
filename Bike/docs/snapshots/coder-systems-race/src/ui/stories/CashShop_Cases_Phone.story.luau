-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Cases_Phone (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP cases on a phone
return Screens.Window("CashShop", { section = "Cases" }, Mocks.player({ cash = 245000, level = 14, ownedBikes = { "Rookie", "Dusty", "Frostbite" } }), "phone")
