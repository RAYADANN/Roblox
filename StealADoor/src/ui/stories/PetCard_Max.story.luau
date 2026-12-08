-- Hoarcekat: ReplicatedStorage.UI.stories.PetCard_Max
local Screens = require(script.Parent.Screens)
local Mocks = require(script.Parent.Mocks)

return Screens.Window("PetCard", { slot = 1 }, "pc", { base = function(now) return { items = { Mocks.pet(1, "GalaxyDragon", 10, "Crystal") } } end })
