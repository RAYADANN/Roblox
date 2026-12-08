-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Phone — PLAY window on an 844×390 phone (finger-sized rows)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { zone = 1, line = "Cornice" }, Mocks.player({ unlockedZones = 2, starts = { 5, 1, 0 }, level = 30 }), "phone")
