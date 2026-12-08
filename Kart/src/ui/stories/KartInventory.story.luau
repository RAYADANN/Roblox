-- Hoarcekat: ReplicatedStorage.UI.stories.KartInventory — React inventory (Karts).
-- The StarterGui.KartInventory template is gone. Cloning it throws
-- "[stories] StarterGui.KartInventory is missing" and the preview stays blank.
-- Open the same React window the game mounts (mount.window), not Screens
-- (a story session can still be holding the old Screens.Inventory closure).
local mount = require(script.Parent.mount)
local MockData = require(script.Parent.Parent.MockData)

return mount.window("Inventory", nil, MockData.player)
