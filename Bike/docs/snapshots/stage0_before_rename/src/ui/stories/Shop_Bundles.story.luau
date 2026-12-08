-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Bundles (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- BUNDLES: 5 sets, struck value, -N%, one OWNED
return Screens.Window("Shop", { section = "Bundles" }, Mocks.player({ bundles = { "Viper" }, ownedBoards = { "Rookie", "NeonViper" } }))
