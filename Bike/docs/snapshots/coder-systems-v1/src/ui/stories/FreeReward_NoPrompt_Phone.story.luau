-- Hoarcekat: ReplicatedStorage.UI.stories.FreeReward_NoPrompt_Phone (group-reward 11.11)
local Screens = require(script.Parent.Screens)

-- no PromptJoinAsync → group name + copyable ID
return Screens.FreeReward("phone", { canPrompt = false })
