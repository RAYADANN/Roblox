-- Hoarcekat: ReplicatedStorage.UI.stories.Bikes_Phone18 (ui v6)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Bikes", { select = "Hoverbike" }, Mocks.player({ level = 33, cash = 100000 }), "phone")
