-- Hoarcekat: ReplicatedStorage.UI.stories.LobbyHud_FirstRun
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- first runs (totalRuns = 0): PLAY only — the «walk to the edge» hint was removed (play_unlocks)
return Screens.Lobby("pc", Mocks.player({ totalRuns = 0 }))
