-- Hoarcekat: ReplicatedStorage.UI.stories.Shop_Highlight_Comet (ui shop v7)
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

-- lobby showcase: WindowStore.open("Shop", { section = "Boards", product = "Board.Ski15" }) → BOARDS, Comet glows
return Screens.Window("Shop", { section = "Boards", product = "Board.Ski15" }, Mocks.player())
