-- Hoarcekat: ReplicatedStorage.UI.stories.Revive_Offer (ui v4)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- crash: REVIVE [R$] 9 bottom-centre, 6 s timer, No thanks (loops)
return Screens.Revive("pc", 9)
