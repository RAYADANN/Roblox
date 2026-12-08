--!strict
-- BladeArena (ui-snowstyle 20.11): copy of Snowboard/src/client/ui/context/WindowContext.luau, unchanged.
-- WindowContext (ui-react 07.11): open / close windows from inside React + the accent of the window being drawn.
--   value = { open(id, args?), close(id?), current: string?, args: table?, id: string? (this window), accent = UiTheme.Windows[id] }
-- App provides open/close/current; components/Window re-provides it with its own id + accent for its children.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local UiTheme = require(script.Parent.Parent.Theme)

return React.createContext({
	open = function(_id: string, _args: any?) end,
	close = function(_id: string?) end,
	current = nil :: string?,
	args = nil :: any?,
	id = nil :: string?,
	accent = UiTheme.Windows.Boards,
	-- game-only hooks (nil in stories): open a window that is still an old StarterGui template (KartShop)
	openLegacy = nil :: ((string) -> ())?,
})
