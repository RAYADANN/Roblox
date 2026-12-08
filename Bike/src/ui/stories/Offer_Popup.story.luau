-- Hoarcekat: ReplicatedStorage.UI.stories.Offer_Popup (offers_onboarding 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- Limited Offer popup (PC)
return Screens.Window("Offer", {}, Mocks.player({ offerEndsAt = os.time() + 86352 }))
