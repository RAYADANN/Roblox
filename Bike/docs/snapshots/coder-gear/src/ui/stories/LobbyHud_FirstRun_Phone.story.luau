-- Hoarcekat: ReplicatedStorage.UI.stories.LobbyHud_FirstRun_Phone
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- phone: first runs (totalRuns = 0), no drop-in hint any more (play_unlocks)
return Screens.Lobby("phone", Mocks.player({ totalRuns = 0 }))
