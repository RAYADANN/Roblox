-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_BoardGraphic (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- LOCKER → BOARD → GRAPHIC: constructor on the equipped Rookie (Deck_Rookie_*)
return Screens.Window("Locker", { tab = "Board", slot = "Graphic" }, Mocks.lockerPlayer())
