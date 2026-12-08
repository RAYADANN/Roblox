-- Hoarcekat: ReplicatedStorage.UI.stories.RobuxShop_Phone (ui shops v8)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- ROBUX SHOP (green) on a phone: Featured — Starter Pack price block (struck value + −93 % above the button)
return Screens.Window("Shop", { section = "Featured" }, Mocks.player(), "phone")
