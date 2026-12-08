-- Hoarcekat: ReplicatedStorage.UI.stories.Results_Combos
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- crash after a combo run: Combos $1,140 (best 2,380 x6) first, total $2,151
return Screens.Results(Mocks.comboResult())
