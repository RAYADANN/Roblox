-- Hoarcekat: ReplicatedStorage.UI.stories.Play_V2_A_Unlock — PLAY v2 variant A — ROCK GARDEN locked, next in order, enough Cash → UNLOCK (ui play-race 14.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { variant = "A", line = "Cornice" }, Mocks.player({ unlockedZones = 2, starts = { 3, 1, 0 }, level = 25, cash = 300000 }))
