-- Hoarcekat: ReplicatedStorage.UI.stories.RideHud_Busy
local Screens = require(script.Parent.Screens)

-- ui v3 worst case: combo x5 + trick in the air (name grows, lands CLEAN + NICE/HUGE) + bonus feed + full Hype (UBER).
-- Everything sits in the left trick column / bottom-centre cluster; the centre 50 % × 50 % stays empty.
return Screens.Ride({ kind = "pc", combo = 5, air = true, bonuses = true, hype = 100 })
