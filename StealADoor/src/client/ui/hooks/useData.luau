--!nonstrict
-- useData (ui v1): live game state for components.
--   useData.player()  → PlayerDataSync (nil until loaded), re-renders on Systems.DataChanged
--   useData.bases()   → Systems.Bases (re-renders on BaseChanged; returns a version number too)
--   useData.state()   → Run.State ("Lobby" | "InWorld" | "Carrying" | "Spectating")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Bridge = require(script.Parent.Parent.Bridge)
local useSignal = require(script.Parent.useSignal)

local M = {}

function M.player()
	local d, setD = React.useState(Bridge.Data())
	useSignal(Bridge.Systems.DataChanged, function(nd)
		setD(nd)
	end)
	return d
end

function M.bases()
	local v, setV = React.useState(0)
	useSignal(Bridge.Systems.BaseChanged, function()
		setV(function(x)
			return x + 1
		end)
	end)
	return Bridge.Systems.Bases, v
end

function M.state()
	local s, setS = React.useState(Bridge.State())
	useSignal(Bridge.Run.StateChanged, function()
		setS(Bridge.State())
	end)
	return s
end

return M
