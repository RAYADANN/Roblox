-- Hoarcekat: ReplicatedStorage.UI.stories.Race_Results_DNF — race results — did not finish (ui play-race 14.11)
local Screens = require(script.Parent.Screens)

return Screens.RaceResults("pc", { riders = 6, place = 6, dnf = true })
