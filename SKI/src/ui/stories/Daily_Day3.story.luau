-- Hoarcekat: ReplicatedStorage.UI.stories.Daily_Day3
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Daily", nil, Mocks.player({ dailyStreak = 2, dailyNextAt = 0 })) -- days 1-2 claimed, day 3 = today
