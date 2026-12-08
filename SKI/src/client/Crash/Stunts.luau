--!strict
-- Stunts (coder-crash v2): счётчики зрелищности падения (GDD §4-bis): TUMBLE (м пути тела), AIRTIME (с в воздухе,
-- отрезки ≥ AirMinSegment), FLIPS (полные обороты торса; вращение медленнее FlipMinSpin не считается).
-- Пишет атрибуты персонажа CrashTumble / CrashAirtime / CrashFlips (для HUD) и зовёт onStunt для всплывашек:
--   { kind = "Flip" | "Air" | "Tumble", value = число (обороты / секунды полёта / метры), cash = Cash для показа }.
-- Деньги — EconomyConfig.StuntCash (сервер пересчитает сам по присланным итогам).
-- SKI v1: YardSale(points) — бонус «YARD SALE» (разлетелись обе лыжи и обе палки, GDD §5): всплывашка
--   { kind = "YardSale", value = очки, cash = очки × EconomyConfig.Combo.CashPerPoint × x2/VIP } и totals.yardSale = true.
--   Сервер пока его не платит (RunEnd.stunts без поля yardSale) — запрос в docs/reports/coder-ride_skis_v1.md.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local CrashConfig = require(script.Parent:WaitForChild("CrashConfig"))

export type Totals = { tumble: number, airtime: number, flips: number, yardSale: boolean? }
export type Event = { kind: string, value: number, cash: number }

local Stunts = {}
Stunts.__index = Stunts

export type Stunts = typeof(setmetatable(
	{} :: {
		Char: Model,
		Torso: BasePart,
		LastPos: Vector3,
		LastCf: CFrame,
		Studs: number,
		Air: number,
		AirSeg: number,
		Angle: number,
		Flips: number,
		NextTumble: number,
		YardSale: boolean,
		OnStunt: (Event) -> (),
	},
	Stunts
))

local function playerMult(): number
	local p = Players.LocalPlayer
	local m = 1
	if p:GetAttribute("CashX2") == true then
		m *= EconomyConfig.CashX2Multiplier
	end
	if p:GetAttribute("Vip") == true then
		m *= EconomyConfig.VipMultiplier
	end
	return m
end

function Stunts.new(char: Model, torso: BasePart, onStunt: (Event) -> ()): Stunts
	local self = setmetatable({
		Char = char,
		Torso = torso,
		LastPos = torso.Position,
		LastCf = torso.CFrame,
		Studs = 0,
		Air = 0,
		AirSeg = 0,
		Angle = 0,
		Flips = 0,
		NextTumble = CrashConfig.TumblePopupEvery,
		YardSale = false,
		OnStunt = onStunt,
	}, Stunts)
	self:Publish()
	return self
end

function Stunts.Meters(self: Stunts): number
	return self.Studs * RunConfig.MetersPerStud
end

function Stunts.Publish(self: Stunts)
	self.Char:SetAttribute("CrashTumble", math.floor(self:Meters() * 10) / 10)
	self.Char:SetAttribute("CrashAirtime", math.floor(self.Air * 100) / 100)
	self.Char:SetAttribute("CrashFlips", self.Flips)
end

function Stunts.Emit(self: Stunts, kind: string, value: number, amount: number)
	self.OnStunt({ kind = kind, value = value, cash = EconomyConfig.StuntCash(kind, amount, playerMult()) })
end

-- SKI v1: YARD SALE (once per crash).
function Stunts.YardSalePaid(self: Stunts, points: number)
	if self.YardSale then
		return
	end
	self.YardSale = true
	self.Char:SetAttribute("CrashYardSale", true)
	local perPoint = (EconomyConfig.Combo and EconomyConfig.Combo.CashPerPoint) or 0
	self.OnStunt({ kind = "YardSale", value = points, cash = math.floor(points * perPoint * playerMult() + 0.5) })
end

function Stunts.EndAir(self: Stunts)
	if self.AirSeg >= CrashConfig.AirMinSegment then
		self.Air += self.AirSeg
		self:Emit("Air", math.floor(self.AirSeg * 10) / 10, self.AirSeg)
	end
	self.AirSeg = 0
end

-- grounded: торс у снега (Body.Ground)
function Stunts.Step(self: Stunts, dt: number, grounded: boolean)
	local pos, cf = self.Torso.Position, self.Torso.CFrame
	local step = (pos - self.LastPos).Magnitude
	if step < CrashConfig.MaxSpeed * dt * 1.5 then -- телепорт (Guard/респаун) не считаем
		self.Studs += step
	end
	self.LastPos = pos
	-- обороты: угол поворота торса за кадр, только при заметном вращении
	local _, angle = (self.LastCf:ToObjectSpace(cf)):ToAxisAngle()
	self.LastCf = cf
	if math.abs(angle) / math.max(dt, 1e-3) >= CrashConfig.FlipMinSpin then
		self.Angle += math.abs(angle)
		local full = math.floor(self.Angle / (2 * math.pi))
		if full > self.Flips then
			self.Flips = full
			self:Emit("Flip", full, 1)
		end
	end
	-- полёт
	if grounded then
		self:EndAir()
	else
		self.AirSeg += dt
	end
	local m = self:Meters()
	if m >= self.NextTumble then
		self:Emit("Tumble", math.floor(m), CrashConfig.TumblePopupEvery)
		self.NextTumble += CrashConfig.TumblePopupEvery
	end
	self:Publish()
end

function Stunts.Totals(self: Stunts): Totals
	self:EndAir()
	self:Publish()
	return {
		tumble = math.floor(self:Meters() * 10) / 10,
		airtime = math.floor(self.Air * 100) / 100,
		flips = self.Flips,
		yardSale = self.YardSale or nil,
	}
end

return Stunts
