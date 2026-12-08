-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_BikeGraphic (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- LOCKER → BIKE → GRAPHIC: constructor on the equipped Rookie (Deck_Rookie_*)
return Screens.Window("Locker", { tab = "Bike", slot = "Graphic" }, Mocks.lockerPlayer())
