-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Gear (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP: rider gear / effects / bike graphics for Cash
return Screens.Window("CashShop", { section = "Gear" }, Mocks.player({ cash = 245000, level = 14, ownedBikes = { "Rookie", "Dusty", "Frostbite" } }))
