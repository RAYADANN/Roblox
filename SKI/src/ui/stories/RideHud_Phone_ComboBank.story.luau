-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Phone_ComboBank
local Screens = require(script.Parent.Screens)

-- phone loop: combo builds, BANKED +$, bills fly to Cash (top-left)
return Screens.Ride({ kind = "phone", comboLoop = true, comboEnd = "bank" })
