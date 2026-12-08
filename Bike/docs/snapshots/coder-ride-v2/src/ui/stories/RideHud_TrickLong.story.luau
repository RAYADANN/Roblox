-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_TrickLong
local Screens = require(script.Parent.Screens)

-- long off-axis name on 2 lines + tweak bar → REPEAT ×0.5 + exclamation
return Screens.Ride({ kind = "pc", trickLong = true, combo = 3, hype = 60 })
