-- Hoarcekat: ReplicatedStorage.UI.stories.Daily_Phone
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Daily", nil, Mocks.player({ dailyStreak = 2, dailyNextAt = 0 }), "phone")
