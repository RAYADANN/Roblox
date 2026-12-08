--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaHudPhone — HUD матча, телефон (кнопки, ножи по центру снизу)

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.playing, nil, true)
