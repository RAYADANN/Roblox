-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_Board (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- LOCKER → BOARD: the 8 boards (equip / BOARD SHOP)
return Screens.Window("Locker", { tab = "Board" }, Mocks.lockerPlayer())
