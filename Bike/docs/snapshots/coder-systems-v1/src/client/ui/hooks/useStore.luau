--!nonstrict
-- useStore (Snowboard ui 09.11): RunClient.Store.Data as React state (re-renders on DataChanged). nil until the
-- first PlayerDataSync.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Bridge = require(script.Parent.Parent.Bridge)

local function useStore()
	local data, setData = React.useState(Bridge.Store.Data)
	React.useEffect(function()
		setData(Bridge.Store.Data)
		local c = Bridge.Store.DataChanged:Connect(function(d)
			setData(d)
		end)
		return function()
			c:Disconnect()
		end
	end, {})
	return data
end

return useStore
