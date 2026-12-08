-- Hoarcekat: ReplicatedStorage.UI.stories.Boards_LevelLocked (ui v6)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- level 20: Cloud..Crystal open, Ice Blade (LVL 25) selected = lock on the card + locked REACH LEVEL 25 button
return Screens.Window("Boards", { select = "IceBlade" }, Mocks.player({ level = 20, cash = 80000 }))
