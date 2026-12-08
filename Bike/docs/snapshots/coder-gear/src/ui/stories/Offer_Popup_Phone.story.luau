-- Hoarcekat: ReplicatedStorage.UI.stories.Offer_Popup_Phone (offers_onboarding 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- Limited Offer popup on a phone 844x390
return Screens.Window("Offer", {}, Mocks.player({ offerEndsAt = os.time() + 86352 }), "phone")
