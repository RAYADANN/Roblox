-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Race_Fresh — PLAY v2 → RACE tab, no races yet (ui play-race 14.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { tab = "race" }, Mocks.player())
