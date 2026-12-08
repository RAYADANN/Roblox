-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Contents_Phone (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- CONTENTS on a phone
return Screens.Window("Shop", { section = "Cases", contents = "Secret" }, Mocks.player(), "phone")
