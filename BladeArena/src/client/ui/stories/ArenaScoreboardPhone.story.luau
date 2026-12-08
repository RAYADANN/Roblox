--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaScoreboardPhone — таблица счёта, телефон (CLOSE / EDIT CONTROLS)

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.scoreboard, nil, true)
