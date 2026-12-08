-- Hoarcekat: ReplicatedStorage.UI.stories.LobbyHud_Offer_Phone (offers_onboarding 11.11)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- lobby HUD on a phone with the Limited Offer timer plate under the tiles
return Screens.Lobby("phone", Mocks.player({ offerEndsAt = os.time() + 86352 }))
