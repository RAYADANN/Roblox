-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Offer (offers_onboarding 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- ROBUX SHOP FEATURED (PC): Limited Offer card on top
return Screens.Window("Shop", { section = "Featured" }, Mocks.player({ offerEndsAt = os.time() + 86352 }))
