-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_Robux
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Ski15" }, Mocks.player({ ownedBoards = { "Ski01" }, cash = 5200 }))
