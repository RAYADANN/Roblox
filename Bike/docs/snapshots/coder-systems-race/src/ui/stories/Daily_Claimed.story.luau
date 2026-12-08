-- Hoarcekat: ReplicatedStorage.UI.stories.Daily_Claimed
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Daily", nil, Mocks.player({ dailyStreak = 3, dailyNextAt = os.time() + 17 * 3600 })) -- COME BACK IN
