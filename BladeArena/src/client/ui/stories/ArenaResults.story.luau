--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaResults — итоги матча: VICTORY, статистика (повтор 6 с)

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.results, 6, false)
