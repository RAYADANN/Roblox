--!strict
-- Launch (coder-crash v2): вылет тела по типу падения (GDD §4-bis «Падение v2»).
-- Тип: crashType от Ride (SKI v1: EdgeCatch / Washout / OverNose / OnBack / Impact / Fall / Generic; Heel/Toe остались
-- для DevForceCrash).
-- Старое "EdgeCatch" (Ride v2) делится на Heel/Toe: куда angularVelocity Ride валит корпус (к носкам = Toe),
-- без него — по боковой скорости (едем в сторону носков = зацеп переднего канта).
-- Оси (U — мир вверх, d — ход по горизонтали, f — куда смотрит грудь = сторона носков):
--   Heel: сальто назад a = f×U; Toe: через голову вперёд a = U×f + колесо вокруг f; Washout: винт вокруг d;
--   OverNose: a = U×d; OnBack: a = d×U; Impact: отражение скорости назад + a = d×U + спин вокруг U.
-- Apply ставит КАЖДОЙ части тела v + ω×(p − центр масс) и ω: после разрыва суставов у каждой части своя сборка,
-- и без этого конечности стартуют «с нуля» и тянут тело вниз («камень»).
local CrashConfig = require(script.Parent:WaitForChild("CrashConfig"))
local SKI = true -- SKI v1: Ride шлёт один симметричный «EdgeCatch» (лыжи), не делим на Heel/Toe

local Launch = {}

export type Kick = { Type: string, V: Vector3, W: Vector3 }

local KNOWN = {
	EdgeCatch = true, EdgeCatchHeel = true, EdgeCatchToe = true, Washout = true, OverNose = true,
	OnBack = true, Impact = true, Fall = true, Generic = true,
}

local function flat(v: Vector3): Vector3?
	local h = Vector3.new(v.X, 0, v.Z)
	return if h.Magnitude > 1e-3 then h.Unit else nil
end

-- crashType Ride → наш тип
function Launch.Resolve(crashType: string?, vel: Vector3, facing: Vector3, av: Vector3?): string
	local t = crashType or "Generic"
	if t == "EdgeCatch" and SKI then
		return "EdgeCatch" -- SKI v1: лыжник смотрит по ходу, «носки/пятки» нет — вылет по оси Ride (Compute)
	elseif t == "EdgeCatch" then
		if av and av.Magnitude > 0.5 then
			local fallDir = av:Cross(Vector3.yAxis) -- куда уходит «верх» корпуса
			return if fallDir:Dot(facing) > 0 then "EdgeCatchToe" else "EdgeCatchHeel"
		end
		return if vel:Dot(facing) > 0 then "EdgeCatchToe" else "EdgeCatchHeel"
	end
	return if KNOWN[t] then t else "Generic"
end

function Launch.Compute(kind: string, vel: Vector3, root: CFrame, av: Vector3?, rng: Random): Kick
	local cfg = CrashConfig.Launch[kind] or CrashConfig.Launch.Generic
	local U = Vector3.yAxis
	local f = flat(root.LookVector) or Vector3.new(0, 0, -1)
	local d = flat(vel) or flat(-root.RightVector) or f:Cross(U)
	local speed = vel.Magnitude
	local share = math.clamp(speed / CrashConfig.SpinFullSpeed, CrashConfig.SpinMinShare, 1)
	local jit = 1 + rng:NextNumber(-CrashConfig.SpinJitter, CrashConfig.SpinJitter)
	local sgn = if rng:NextNumber() < 0.5 then -1 else 1

	local main, extra, throw = U:Cross(d), U * sgn, Vector3.zero
	local v = vel * cfg.Keep
	if kind == "EdgeCatchHeel" then
		main, extra, throw = f:Cross(U), U * sgn, -f
	elseif kind == "EdgeCatchToe" then
		main, extra, throw = U:Cross(f), f * sgn, f
	elseif kind == "EdgeCatch" then
		-- SKI v1: ось кувырка — из Ride (через канты вбок), + через носки лыж; бросок в сторону падения
		local side = if av and av.Magnitude > 0.5 then av:Cross(U) else d:Cross(U) * sgn
		side = flat(side) or d:Cross(U)
		main = if av and av.Magnitude > 0.5 then av.Unit else U:Cross(side)
		extra, throw = U:Cross(d), side
	elseif kind == "Washout" then
		local side = d:Cross(U) -- вправо от хода
		local s = if av and av.Magnitude > 0.5 then (if av:Dot(d) >= 0 then 1 else -1) else sgn
		main, extra, throw = d * s, U:Cross(d), -side * s
	elseif kind == "OverNose" then
		main, extra = U:Cross(d), d * sgn
	elseif kind == "OnBack" then
		main, extra = d:Cross(U), U * sgn
	elseif kind == "Impact" then
		-- отражаем только горизонталь: тело отлетает от дерева назад, падение вниз сохраняется
		local vh = Vector3.new(vel.X, 0, vel.Z)
		v = vh * cfg.Keep + Vector3.new(0, math.max(vel.Y, 0), 0)
		main, extra = d:Cross(U), U * sgn
	elseif (kind == "Fall" or kind == "Generic") and av and av.Magnitude > 0.5 then
		main = av.Unit -- направление Ride, своя сила
	end
	local hop = math.min(cfg.Hop + (if cfg.Hop > 0 then speed * CrashConfig.HopPerSpeed else 0), CrashConfig.HopMax)
	v += U * hop + throw * cfg.Throw
	local w = main * (cfg.Spin * share * jit) + extra * (cfg.Extra * share)
	return { Type = kind, V = v, W = w }
end

-- Тело R15 без коллайдеров рига, HRP и аксессуаров (у них своя масса, но едут с головой).
function Launch.BodyParts(char: Model): { BasePart }
	local out = {}
	for _, p in char:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(out, p)
		end
	end
	return out
end

function Launch.Center(parts: { BasePart }): Vector3
	local sum, m = Vector3.zero, 0
	for _, p in parts do
		local mass = p:GetMass()
		sum += p.Position * mass
		m += mass
	end
	return if m > 0 then sum / m else (parts[1] and parts[1].Position or Vector3.zero)
end

function Launch.Apply(parts: { BasePart }, kick: Kick)
	local c = Launch.Center(parts)
	for _, p in parts do
		if not p.Anchored then
			p.AssemblyLinearVelocity = kick.V + kick.W:Cross(p.Position - c)
			p.AssemblyAngularVelocity = kick.W
		end
	end
end

return Launch
