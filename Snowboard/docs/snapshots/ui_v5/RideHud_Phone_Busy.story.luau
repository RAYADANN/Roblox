-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Phone_Busy
local Screens = require(script.Parent.Screens)

-- ui v3 worst case on a phone (844 × 390): combo x5 + air trick + bonus feed + UBER on the BOOST button, touch controls.
return Screens.Ride({ kind = "phone", combo = 5, air = true, bonuses = true, hype = 100 })
