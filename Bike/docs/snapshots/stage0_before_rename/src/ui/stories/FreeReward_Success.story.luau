-- Hoarcekat: ReplicatedStorage.UI.stories.FreeReward_Success (group-reward 11.11)
local Screens = require(script.Parent.Screens)

-- joined → CLAIM → confetti + EQUIP
return Screens.FreeReward("pc", { member = true, claim = true })
