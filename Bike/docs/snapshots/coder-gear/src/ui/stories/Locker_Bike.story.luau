-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_Bike (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- LOCKER → BIKE: the 8 bikes (equip / BIKE SHOP)
return Screens.Window("Locker", { tab = "Bike" }, Mocks.lockerPlayer())
