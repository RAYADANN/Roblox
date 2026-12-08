-- Hoarcekat: ReplicatedStorage.UI.stories.KartInventory_Skills — inventory on Skills.
-- React window via mount.window. Do not clone StarterGui.KartInventory.
local mount = require(script.Parent.mount)
local MockData = require(script.Parent.Parent.MockData)

return mount.window("Inventory", { tab = "Skills" }, MockData.player)
