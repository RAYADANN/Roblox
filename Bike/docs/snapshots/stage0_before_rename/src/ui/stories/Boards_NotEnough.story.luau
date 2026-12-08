-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_NotEnough
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Phoenix" }, Mocks.player({ equippedBoard = "Pine", ownedBoards = { "Rookie", "Pine", "Sunset" }, cash = 5200 }))
