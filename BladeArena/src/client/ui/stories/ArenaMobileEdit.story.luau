--!strict
-- Hoarcekat: ReplicatedStorage.UI.stories.ArenaMobileEdit — правка мобильных кнопок (перетаскивание мышью, +/−, RESET)

local MockArena = require(script.Parent.Parent.arena.MockArena)
local story = require(script.Parent.ArenaStory)

return story(function()
	local s = MockArena.playing()
	s.editControls = true
	return s
end, nil, true)
