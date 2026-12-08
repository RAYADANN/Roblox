-- Hoarcekat: ReplicatedStorage.UI.stories.SpeedShop_Trails
local Screens = require(script.Parent.Screens)

return Screens.Window("SpeedShop", { tab = "Trails" }, "pc", { data = { trails = { "Spark", "Breeze" }, trail = "Breeze" } })
