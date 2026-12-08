--!strict
-- Combo (v4, GDD §3-bis «Комбо»): the chain of tricks/bonuses. Each one adds its points and +1 to the multiplier
-- (up to MaxMultiplier); the same trick again decays (RepeatDecay^n) and stops adding to the multiplier after
-- RepeatMultMax repeats. The window (ComboWindow s) restarts on each trick/landing, is held in the air and on rails,
-- drains slower while carving. Window over → BANK: cash = TrickConfig.Cash(points, multiplier, factor) (SLOPPY
-- banks at ×0.5). Crash before the bank → LOST. Emits through the callbacks given to Combo.new (Ride signals).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))

export type Emit = {
	Trick: (info: { name: string, points: number, kind: string, variety: number, repeats: number }) -> (),
	Changed: (info: { points: number, multiplier: number, timeLeft: number, chain: { string } }) -> (),
	Banked: (info: { points: number, multiplier: number, cash: number, chain: { string } }) -> (),
	Lost: (info: { points: number, multiplier: number }) -> (),
}

local Combo = {}
Combo.__index = Combo

export type Combo = typeof(setmetatable(
	{} :: {
		Emit: Emit,
		Points: number,
		Count: number, -- multiplier steps earned
		Chain: { string },
		Repeats: { [string]: number },
		TimeLeft: number,
		Active: boolean,
		Pulse: number,
		Banks: { { points: number, multiplier: number, cash: number } }, -- this run (RunEnd.combos)
	},
	Combo
))

function Combo.new(emit: Emit): Combo
	return setmetatable({
		Emit = emit, Points = 0, Count = 0, Chain = {}, Repeats = {}, TimeLeft = 0, Active = false, Pulse = 0, Banks = {},
	}, Combo)
end

function Combo.Multiplier(self: Combo): number
	return math.clamp(self.Count, 1, Trick.MaxMultiplier)
end

function Combo.State(self: Combo): { points: number, multiplier: number, timeLeft: number }
	if not self.Active then
		return { points = 0, multiplier = 1, timeLeft = 0 }
	end
	return { points = math.floor(self.Points), multiplier = self:Multiplier(), timeLeft = math.max(self.TimeLeft, 0) }
end

local function changed(self: Combo)
	self.Pulse = 0
	self.Emit.Changed({
		points = math.floor(self.Points), multiplier = self:Multiplier(), timeLeft = math.max(self.TimeLeft, 0),
		chain = table.clone(self.Chain),
	})
end

local function reset(self: Combo)
	self.Points, self.Count, self.TimeLeft, self.Active = 0, 0, 0, false
	table.clear(self.Chain)
	table.clear(self.Repeats)
end

-- Adds a trick. Returns the points it really gave (after repeat decay).
function Combo.Add(self: Combo, name: string, points: number, kind: string): number
	local r = self.Repeats[name] or 0
	self.Repeats[name] = r + 1
	local variety = Trick.RepeatDecay ^ r -- v5: 1, 0.5, 0.25… (GDD §3-ter «разнообразие»)
	local pts = math.floor(points * variety + 0.5)
	if r < Trick.RepeatMultMax then
		self.Count = math.min(self.Count + 1, Trick.MaxMultiplier)
	end
	self.Points += pts
	table.insert(self.Chain, name)
	self.TimeLeft = Trick.ComboWindow
	self.Active = true
	self.Emit.Trick({ name = name, points = pts, kind = kind, variety = variety, repeats = r })
	changed(self)
	return pts
end

-- A landing / the end of a slide: the window starts again.
function Combo.Refresh(self: Combo)
	if self.Active then
		self.TimeLeft = Trick.ComboWindow
		changed(self)
	end
end

function Combo.Bank(self: Combo, factor: number?)
	if not self.Active then
		return
	end
	local mult = self:Multiplier()
	local cash = Trick.Cash(self.Points, mult, factor)
	local info = { points = math.floor(self.Points), multiplier = mult, cash = cash, chain = table.clone(self.Chain) }
	table.insert(self.Banks, { points = info.points, multiplier = mult, cash = cash })
	reset(self)
	self.Emit.Banked(info)
end

-- Crash before the bank: the combo burns. Returns points × multiplier lost (Crashed.comboLost).
function Combo.Lose(self: Combo): number
	if not self.Active then
		return 0
	end
	local pts, mult = math.floor(self.Points), self:Multiplier()
	reset(self)
	self.Emit.Lost({ points = pts, multiplier = mult })
	return pts * mult
end

-- hold = in the air / on a rail (the window waits); drain = window speed (carving < 1).
function Combo.Step(self: Combo, dt: number, hold: boolean, drain: number)
	if not self.Active then
		return
	end
	if not hold then
		self.TimeLeft -= dt * drain
		if self.TimeLeft <= 0 then
			self:Bank(1)
			return
		end
	end
	self.Pulse += dt
	if self.Pulse >= 0.1 then -- the HUD timer: 10 Hz
		changed(self)
	end
end

return Combo
