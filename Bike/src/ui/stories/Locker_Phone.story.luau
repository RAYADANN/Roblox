-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_Phone (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Locker", { tab = "Rider" }, Mocks.lockerPlayer(), "phone")
