-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_ComboLost
local Screens = require(script.Parent.Screens)

-- loop: combo builds to x6, then COMBO LOST (shake, crack, split)
return Screens.Ride({ kind = "pc", comboLoop = true, comboEnd = "lost" })
