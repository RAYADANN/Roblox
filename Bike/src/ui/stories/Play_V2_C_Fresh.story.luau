-- Hoarcekat: ReplicatedStorage.UI.stories.Play_V2_C_Fresh — PLAY v2 variant C — fresh profile (only FLOW open, no records) (ui play-race 14.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { variant = "C" }, Mocks.player({ starts = { 1, 0, 0 } }))
