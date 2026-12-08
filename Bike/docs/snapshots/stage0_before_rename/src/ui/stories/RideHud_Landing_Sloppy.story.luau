-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Landing_Sloppy
local Screens = require(script.Parent.Screens)

-- loop: trick in the air, SLOPPY x0.5 landing
return Screens.Ride({ kind = "pc", air = true, landing = "Sloppy" })
