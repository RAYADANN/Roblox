-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_Rider (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- LOCKER → RIDER: head slot, mannequin (Studio) wearing the equipped gear
return Screens.Window("Locker", { tab = "Rider" }, Mocks.lockerPlayer())
