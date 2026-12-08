-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Contents_Gear (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CONTENTS of the Gear case: every item + chance
return Screens.Window("Shop", { section = "Cases", contents = "Gear" }, Mocks.player())
