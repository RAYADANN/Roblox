-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Soon — future map (ICE CANYON) selected: COMING SOON
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { zone = 3 }, Mocks.player({ unlockedZones = 2, starts = { 2, 1, 0 } }))
