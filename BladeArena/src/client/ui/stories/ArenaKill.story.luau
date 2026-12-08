--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaKill — убийство: X-хитмаркер, ELIMINATED, TRIPLE KILL, строки наград (повтор каждые 3 с)

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.kill, 3, false)
