-- Hoarcekat: ReplicatedStorage.UI.stories.Play_Unlock_Confirm — play_unlocks: SUNSET PINES affordable → the confirm
-- dialog is open on mount (args.confirm) (UNLOCK → mock server → «UNLOCKED!» burst on the card and the Main Line row)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("Play", { zone = 2, confirm = true }, Mocks.player({ cash = 180000, level = 14, starts = { 3, 0, 0 } }))
