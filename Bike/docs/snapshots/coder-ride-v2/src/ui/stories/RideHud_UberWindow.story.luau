-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_UberWindow (ui v6)
local Screens = require(script.Parent.Screens)

-- v6: Hype full + attribute UberWindow = true: big «UBER — press E» pill on the right edge (not in the centre)
return Screens.Ride({ kind = "pc", hype = 100, combo = 4, uberWindow = true, ride = { speed = 96 } })
