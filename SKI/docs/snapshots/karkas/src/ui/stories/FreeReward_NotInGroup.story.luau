-- Hoarcekat: ReplicatedStorage.UI.stories.FreeReward_NotInGroup (group-reward 11.11)
local Screens = require(script.Parent.Screens)

-- CLAIM pressed without the group → «Join the group first…»
return Screens.FreeReward("pc", { claim = true })
