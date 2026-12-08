-- Hoarcekat: ReplicatedStorage.UI.stories.Tutorial_Loop
local Screens = require(script.Parent.Screens)

-- tutorial 11.11 — PC: all 4 hints in order, NICE! pop on each, then the HUD without hints
return Screens.Ride({ kind = "pc", tutorialLoop = true })
