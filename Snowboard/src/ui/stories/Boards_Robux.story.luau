-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_Robux
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Comet" }, Mocks.player({ ownedBoards = { "Rookie" }, cash = 5200 }))
