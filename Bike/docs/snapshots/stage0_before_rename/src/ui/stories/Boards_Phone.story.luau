-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_Phone
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Glacier" }, Mocks.player({ equippedBoard = "Pine", ownedBoards = { "Rookie", "Pine", "Sunset" }, cash = 5200 }), "phone")
