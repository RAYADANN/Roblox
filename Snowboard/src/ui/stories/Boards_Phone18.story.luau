-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_Phone18 (ui v6)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Boards", { select = "Hover" }, Mocks.player({ level = 33, cash = 100000 }), "phone")
