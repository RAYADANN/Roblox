--!nonstrict
-- usePhase (Snowboard ui 09.11): RunClient phase — "Lobby" | "Starting" | "Countdown" | "Riding" | "Crashed" | "Results".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)
local Bridge = require(script.Parent.Parent.Bridge)
local useSignal = require(script.Parent.useSignal)

local function usePhase(): string
	local phase, setPhase = React.useState(Bridge.Run.Phase())
	useSignal(Bridge.Run.PhaseChanged, setPhase)
	return phase
end

return usePhase
