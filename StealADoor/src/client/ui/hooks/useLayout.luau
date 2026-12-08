--!nonstrict
-- useLayout (ui v1): { size, scale, tier } of the UI root (Context.Layout, measured by Root). One hook per component.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Context = require(script.Parent.Parent.Context)

local function useLayout()
	return React.useContext(Context.Layout)
end

return useLayout
