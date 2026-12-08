-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Locked_Map — play_unlocks: SUNSET PINES not bought, not enough Cash
-- (grey UNLOCK MAP button; tap → toast «Need N more Cash»)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { zone = 2 }, Mocks.player({ cash = 41200, level = 12, starts = { 3, 0, 0 } }))
