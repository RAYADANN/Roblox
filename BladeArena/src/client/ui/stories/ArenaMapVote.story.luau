--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaMapVote — голосование за карту

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.vote, nil, false)
