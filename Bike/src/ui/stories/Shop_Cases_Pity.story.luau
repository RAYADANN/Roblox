-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Cases_Pity (ui v6)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- v6: «Epic+ in N opens» from Store.CasePity: Gear 7 left (x1: in 7 opens, x3: in 7 opens, x10: inside!), Style 1 left (NEXT open)
return Screens.Window("Shop", { section = "Cases" }, Mocks.player({ casePity = { { caseId = "Gear", left = 7, every = 10 }, { caseId = "Style", left = 1, every = 10 } } }))
