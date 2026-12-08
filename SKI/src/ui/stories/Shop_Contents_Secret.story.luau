-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Contents_Secret (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CONTENTS of the Secret Case: 5 boards, chances, Mythic+ in 4
return Screens.Window("Shop", { section = "Cases", contents = "Secret" }, Mocks.player())
