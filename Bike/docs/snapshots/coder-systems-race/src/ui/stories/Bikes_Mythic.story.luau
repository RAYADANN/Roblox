-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_Mythic (ui v6)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- 18 bikes (grid scrolls to the selected row): Dragon = Mythic #FF3B5C card + plate + preview, level 14 -> the bikes above
-- level 14 are veiled with a lock and «LVL n»; Dragon: «REACH LEVEL 60» locked button
return Screens.Window("Bikes", { select = "Dragon" }, Mocks.player({ level = 14, cash = 300000, ownedBikes = { "Rookie", "Dusty", "Frostbite" } }))
