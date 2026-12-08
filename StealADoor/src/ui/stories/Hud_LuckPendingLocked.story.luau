-- Hoarcekat: ReplicatedStorage.UI.stories.Hud_LuckPendingLocked
local Screens = require(script.Parent.Screens)

return Screens.Hud("pc", { luck = 754, data = { pending = 2, cash = 61000 }, base = function(now) return { protectedUntil = now + 45 } end })
