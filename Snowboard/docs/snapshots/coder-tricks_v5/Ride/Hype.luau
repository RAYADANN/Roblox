--!strict
-- Hype (v5, GDD §0-bis «очки крутости»): 0..HypeMax. Tricks fill it (points × HypePerPoint, + CLEAN / − SLOPPY),
-- Boost spends it (HypeBoostDrain /s), full = Uber ready (an Uber empties it). Emits Changed({value, max, uberReady})
-- on a visible change (≥ 0.5) or when uberReady flips, at most 20 Hz.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))

local Hype = {}
Hype.__index = Hype

export type Info = { value: number, max: number, uberReady: boolean }
export type Hype = typeof(setmetatable(
	{} :: { Value: number, Sent: number, SentReady: boolean, Age: number, OnChanged: (Info) -> () },
	Hype
))

function Hype.new(onChanged: (Info) -> ()): Hype
	return setmetatable({ Value = 0, Sent = -1, SentReady = false, Age = 1, OnChanged = onChanged }, Hype)
end

function Hype.Full(self: Hype): boolean
	return self.Value >= Trick.HypeMax - 1e-6
end

function Hype.Info(self: Hype): Info
	return { value = math.floor(self.Value * 10 + 0.5) / 10, max = Trick.HypeMax, uberReady = self:Full() }
end

function Hype.Add(self: Hype, amount: number)
	self.Value = math.clamp(self.Value + amount, 0, Trick.HypeMax)
end

function Hype.Reset(self: Hype)
	self.Value = 0
end

-- Sends Changed when it moved enough (call every frame).
function Hype.Step(self: Hype, dt: number)
	self.Age += dt
	local ready = self:Full()
	if (math.abs(self.Value - self.Sent) >= 0.5 and self.Age >= 0.05) or ready ~= self.SentReady then
		self.Sent, self.SentReady, self.Age = self.Value, ready, 0
		self.OnChanged(self:Info())
	end
end

return Hype
