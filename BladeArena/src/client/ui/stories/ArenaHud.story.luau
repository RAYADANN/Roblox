--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaHud — HUD матча, ПК (таймер, топ-5, кил-фид, стрик, ножи, клавиши, прицел)

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(MockArena.playing, nil, false)
