--!nonstrict
-- useDataReady (loading-dataready 19.11): true once the server loaded the player's profile (LocalPlayer attribute
-- DataReady from DataService). PLAY / GO / AGAIN stay grey until then. No LocalPlayer (stories in Edit) → true.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local function read(): boolean
	local p = Players.LocalPlayer
	return p == nil or p:GetAttribute("DataReady") == true
end

local function useDataReady(): boolean
	local ready, setReady = React.useState(read())
	React.useEffect(function()
		local p = Players.LocalPlayer
		if not p then
			return nil
		end
		local c = p:GetAttributeChangedSignal("DataReady"):Connect(function()
			setReady(read())
		end)
		setReady(read())
		return function()
			c:Disconnect()
		end
	end, {})
	return ready
end

return useDataReady
