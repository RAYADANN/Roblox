--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaScoreboard — таблица счёта, ПК

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.scoreboard, nil, false)
