-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Locked_Phone — play_unlocks on an 844×390 phone: PEAK, Cornice Drop
-- selected (LVL 20 too high → grey «LVL 20»), Right Ridge next in order
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { zone = 1, line = "Cornice" }, Mocks.player({ cash = 16000, level = 8, starts = { 2, 0, 0 } }), "phone")
