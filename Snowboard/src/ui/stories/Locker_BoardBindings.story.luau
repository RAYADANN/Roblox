-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_BoardBindings (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Locker", { tab = "Board", slot = "Bindings" }, Mocks.lockerPlayer())
