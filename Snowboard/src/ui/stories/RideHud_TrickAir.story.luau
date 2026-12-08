-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_TrickAir
local Screens = require(script.Parent.Screens)

-- loop: trick name grows in the air (OLLIE → BACKFLIP 540 INDY), +1,250, CLEAN!
return Screens.Ride({ kind = "pc", air = true, combo = 4 })
