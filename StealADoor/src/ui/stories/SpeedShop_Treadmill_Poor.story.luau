-- Hoarcekat: ReplicatedStorage.UI.stories.SpeedShop_Treadmill_Poor
local Screens = require(script.Parent.Screens)

return Screens.Window("SpeedShop", { tab = "Treadmill" }, "pc", { data = { cash = 20, speedX2 = true, groupReward = true } })
