-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_Effects (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- LOCKER → EFFECTS: trails (procedural looks)
return Screens.Window("Locker", { tab = "Effects" }, Mocks.lockerPlayer())
