-- Hoarcekat: ReplicatedStorage.UI.stories.Locker_Empty (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- new player: nothing owned — prices / levels / cases on the cards
return Screens.Window("Locker", { tab = "Rider" }, Mocks.player())
