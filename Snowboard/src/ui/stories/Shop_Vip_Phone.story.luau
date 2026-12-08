-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Vip_Phone (offers_onboarding 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- ROBUX SHOP PASSES on a phone: VIP board Aurora LEGENDARY
return Screens.Window("Shop", { section = "Passes" }, Mocks.player(), "phone")
