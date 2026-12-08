--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/hooks/useTheme.luau, unchanged.
-- useTheme (ui-react 07.11): → { T = Shared.UiTheme, S = util/Style, accent = UiTheme.Windows[<this window>] }.
-- Inside a components/Window the accent is that window's (title colour, tab pill, panels, glow); outside — Inventory.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)
local Style = require(script.Parent.Parent.util.Style)
local WindowContext = require(script.Parent.Parent.context.WindowContext)

local function useTheme()
	local w = React.useContext(WindowContext)
	return { T = UiTheme, S = Style, accent = w.accent or UiTheme.Windows.Boards }
end

return useTheme
