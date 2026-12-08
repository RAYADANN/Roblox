-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Locked_Fresh — play_unlocks: a fresh profile — PEAK Main Line open,
-- Left Ridge next (6,000, can buy), the rest locked with prices / LVL; SUNSET PINES card locked (120,000 · LVL 10)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { zone = 1, line = "Left" }, Mocks.player({ cash = 8420, level = 3, totalRuns = 2 }))
