--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaDeath — смерть: виньетка, лента, карточка убийцы, RESPAWN с отсчётом (повтор 7 с)

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.death, 7, false)
