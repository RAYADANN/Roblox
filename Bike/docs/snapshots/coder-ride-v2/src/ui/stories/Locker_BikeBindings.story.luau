-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_BikeBindings (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Locker", { tab = "Bike", slot = "Bindings" }, Mocks.lockerPlayer())
