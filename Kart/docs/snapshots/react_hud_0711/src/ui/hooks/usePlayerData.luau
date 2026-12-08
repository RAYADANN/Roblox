--!strict
-- usePlayerData (ui-react 07.11): → { data, equip(kind, id, slot?) } from context/PlayerDataContext.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local PlayerDataContext = require(script.Parent.Parent.context.PlayerDataContext)

local function usePlayerData()
	return React.useContext(PlayerDataContext)
end

return usePlayerData
