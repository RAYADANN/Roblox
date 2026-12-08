-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Owned (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- everything owned: passes OWNED, Starter hidden, bundles OWNED
return Screens.Window("Shop", { section = "Featured" }, Mocks.player({ vip = true, cashX2 = true, xpX2 = true, starterPack = true, bundles = { "MudRider", "Viper", "Rocket" }, ownedBikes = { "Rookie", "GoldenAurora", "RocketRider", "NeonViper" } }))
