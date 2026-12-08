--!strict
-- Hoarcekat: Index window. Path: ReplicatedStorage.UI.stories.Index
-- Collapse: zone tabs + rarity card chrome.
-- Needs ReplicatedStorage.BrainrotPack (same as Play) for 3D heroes in all zones.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local IndexMockData = require(script.Parent.Parent.index.MockData)
local IndexPanel = require(script.Parent.Parent.index.IndexPanel)
local mount = require(script.Parent.mount)
local types = require(script.Parent.Parent.index.types)

local function Story(): React.Node
    return React.createElement(IndexPanel, {
        items = IndexMockData.items({ unlockAll = true }),
        -- Void/Inferno use the same pack path; start on Forest like Play.
        initialZone = "forest",
        onClose = function()
            print("[Index] close")
        end,
        onSelectZone = function(zoneId: types.IndexZoneId)
            print(`[Index] zone {zoneId}`)
        end,
    })
end

return mount.screen(React.createElement(Story))
