-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Uber_Combo10
local Screens = require(script.Parent.Screens)

-- ui v3: ×10 MAX combo, full Hype (UBER READY hint under the gauge), exclamation tiers looping in the feed
return Screens.Ride({ kind = "pc", combo = 10, hype = 100, exclaims = true })
