-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Phone_Switch
local Screens = require(script.Parent.Screens)

return Screens.Ride({ kind = "phone", ride = { lean = 0.2, zone = "Green", speed = 88 }, edge = "Toe", edgeAngle = 22, stance = "Goofy", switch = true })
