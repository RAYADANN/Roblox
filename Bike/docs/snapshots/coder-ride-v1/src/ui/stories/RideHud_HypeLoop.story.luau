-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_HypeLoop
local Screens = require(script.Parent.Screens)

-- Hype fills 0→100 (gain flashes) → UBER READY → BOOST drain
return Screens.Ride({ kind = "pc", hypeLoop = true })
