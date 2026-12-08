-- Hoarcekat: ReplicatedStorage.UI.stories.Tutorial_Boost
local Screens = require(script.Parent.Screens)

-- tutorial 11.11 — PC: hint 4 «E BOOST» when the Hype meter is full for the first time
return Screens.Ride({ kind = "pc", tutorial = 4, hype = 100 })
