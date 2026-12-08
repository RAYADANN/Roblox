-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_CanBuy
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Ski03" }, Mocks.player({ equippedBoard = "Ski02", ownedBoards = { "Ski01", "Ski02", "Ski05" }, cash = 5200 }))
