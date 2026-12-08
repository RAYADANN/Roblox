--!strict
-- Общий код stories (формат Hoarcekat / UI Labs function-story: function(target) -> cleanup).
-- Монтирует App на моке с нужным пресетом; слои — Frame внутри target.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local App = require(script.Parent.Parent.App)
local MockStore = require(script.Parent.Parent.mock.MockStore)
local React = require(ReplicatedStorage.Packages.React)
local ReactRoblox = require(ReplicatedStorage.Packages.ReactRoblox)

local StoryHelper = {}

function StoryHelper.make(preset: string): (Instance) -> () -> ()
    return function(target: Instance)
        local mock = MockStore.new()
        mock.preset(preset)
        local root = ReactRoblox.createRoot(Instance.new("Folder"))
        root:render(React.createElement(App, {
            store = mock.store,
            actions = mock.actions,
            playerGui = target,
            asFrames = true,
            showSigns = false,
        }))
        return function()
            mock.stopDemo()
            root:unmount()
        end
    end
end

return StoryHelper
