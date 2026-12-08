-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_Robux
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "RocketRider" }, Mocks.player({ ownedBikes = { "Rookie" }, cash = 5200 }))
