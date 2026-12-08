-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Bonuses
local Screens = require(script.Parent.Screens)

-- v3 loop: NEAR MISS / SPEED / BIG AIR / LONG CARVE / GRIND as one feed queue (max 2 lines, 1 s each)
return Screens.Ride({ kind = "pc", bonuses = true, combo = 3 })
