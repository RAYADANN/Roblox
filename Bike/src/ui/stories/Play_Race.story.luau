-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Race — PLAY v2 → RACE tab (course, pads, rewards, your races, FIND RACE) (ui play-race 14.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { tab = "race" }, Mocks.player({ unlockedZones = 2, starts = { 3, 1, 0 }, level = 12, records = { { zone = 1, bestDistance = 1290, bestTime = 83.4, finished = true } }, race = { races = 14, wins = 3, podiums = 8, bestTime = 79.2 } }))
