-- Hoarcekat: ReplicatedStorage.UI.stories.Inventory_Stats (ui inventory-stats 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- LOCKER → BOARD: Rocket selected vs equipped Glacier — stat bars under the preview, speed up (green), stability/grip down (red)
return Screens.Window("Locker", { tab = "Board", select = "Ski09" }, Mocks.lockerPlayer({ equippedBoard = "Ski03" }))
