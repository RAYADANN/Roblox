-- Hoarcekat: ReplicatedStorage.UI.stories.CashShop_Bikes (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CASH SHOP (gold) on PC: Cash bikes, level locks, owned → EQUIP
return Screens.Window("CashShop", { section = "Bikes" }, Mocks.player({ cash = 245000, level = 14, ownedBikes = { "Rookie", "Dusty", "Frostbite" } }))
