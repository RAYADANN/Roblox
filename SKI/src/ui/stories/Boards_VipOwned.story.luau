-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_VipOwned
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Ski11" }, Mocks.player({ equippedBoard = "Ski11", ownedBoards = { "Ski01", "Ski02", "Ski11" }, vip = true, cash = 5200 }))
