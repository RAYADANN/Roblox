-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Weekly (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP: this week's Cash exclusives
return Screens.Window("CashShop", { section = "Weekly" }, Mocks.player({ cash = 245000, level = 14, ownedBikes = { "Rookie", "Dusty", "Frostbite" } }))
