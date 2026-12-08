--!strict
-- useWindows (ui-react 07.11): → WindowContext value { open(id, args?), close(id?), current, args, id, accent, openLegacy? }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local WindowContext = require(script.Parent.Parent.context.WindowContext)

local function useWindows()
	return React.useContext(WindowContext)
end

return useWindows
