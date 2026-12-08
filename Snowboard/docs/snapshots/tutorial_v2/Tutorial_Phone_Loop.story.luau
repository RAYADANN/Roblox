-- Hoarcekat: ReplicatedStorage.UI.stories.Tutorial_Phone_Loop
local Screens = require(script.Parent.Screens)

-- tutorial 11.11 — phone: all 4 hints with pointers, NICE! pop on each
return Screens.Ride({ kind = "phone", tutorialLoop = true })
