-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Offer_Phone (offers_onboarding 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- ROBUX SHOP FEATURED on a phone: Limited Offer card on top (timer, struck 199, -50%)
return Screens.Window("Shop", { section = "Featured" }, Mocks.player({ offerEndsAt = os.time() + 86352 }), "phone")
