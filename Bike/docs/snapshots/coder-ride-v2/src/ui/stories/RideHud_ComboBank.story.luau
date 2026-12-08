-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_ComboBank
local Screens = require(script.Parent.Screens)

-- loop: x1 → x6 (badge pulses, window drains), BANKED +$ with bills flying into Cash
return Screens.Ride({ kind = "pc", comboLoop = true, comboEnd = "bank" })
