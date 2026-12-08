-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Phone_UberWindow (ui v6)
local Screens = require(script.Parent.Screens)

-- v6: phone: UberWindow → the BOOST button is UBER with a pulsing accent ring and «TAP!»
return Screens.Ride({ kind = "phone", hype = 100, combo = 4, uberWindow = true, ride = { speed = 96 } })
