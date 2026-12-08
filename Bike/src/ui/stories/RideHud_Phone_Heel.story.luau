-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Phone_Heel
local Screens = require(script.Parent.Screens)

return Screens.Ride({ kind = "phone", ride = { lean = -0.3, zone = "Green", speed = 96 }, edge = "Heel", edgeAngle = 34, stance = "Regular" })
