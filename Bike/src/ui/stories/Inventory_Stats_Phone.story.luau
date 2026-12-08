-- Hoarcekat: ReplicatedStorage.UI.stories.Inventory_Stats_Phone (ui inventory-stats 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- phone 844×390: Thunder selected vs equipped Pine — every stat up (green deltas)
return Screens.Window("Locker", { tab = "Bike", select = "Thunderbolt" }, Mocks.lockerPlayer({ equippedBike = "Dusty" }), "phone")
