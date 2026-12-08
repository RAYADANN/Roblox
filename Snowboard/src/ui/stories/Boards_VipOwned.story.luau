-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_VipOwned
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Aurora" }, Mocks.player({ equippedBoard = "Aurora", ownedBoards = { "Rookie", "Pine", "Aurora" }, vip = true, cash = 5200 }))
