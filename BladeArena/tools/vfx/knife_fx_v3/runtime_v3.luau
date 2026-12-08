--!strict
-- KnifeFx.Runtime v3 — анимация скинов куная (только клиент). docs/reports/vfx_skins_v3.md
-- Запуск: скрипт FX_Anim из шаблона -> Runtime.run(body, fxName). Один Heartbeat на нож.
-- Координаты — локальные Body ножа Kunai при нативном масштабе (×FxScale): клинок +Z (0.16 гарда .. 0.69 острие),
-- ширина X, толщина Y; рукоять Z -0.55..0.10.
-- Управляется атрибутами детей Body (ставит билдер шаблонов):
--   Attachment FX_EA_<x> + ParticleEmitter внутри (Rate 0): атрибуты Spawn ("blade"|"edge"|"handle"|"all"|"tip"),
--     PerSec (частиц/с), Burst (шт. за раз) — Runtime переносит точку на случайное место поверхности и делает Emit.
--   Beam с атрибутами Spin (рад/с), Flap (рад), FlapFreq (Гц), HingeP (Vector3), HingeAxis (Vector3), Bob (studs):
--     Runtime вращает его Attachment0/1 вокруг шарнира (крылья машут, кристаллы кружат).
--   Beam с атрибутом Sweep (период, с): блик едет по клинку от гарды к острию.
--   Light с атрибутом Flicker (0..1): мерцание по шуму.
--   Body.Glow: пульс яркости (атрибут шаблона GlowPulse — период, с).
local RunService = game:GetService("RunService")
local Runtime = {}

local EDGE = { {0.16, 0.085}, {0.20, 0.10}, {0.30, 0.123}, {0.42, 0.095}, {0.55, 0.05}, {0.69, 0.004} }
local function halfWidth(z: number): number
	if z <= EDGE[1][1] then return EDGE[1][2] end
	for i = 1, #EDGE - 1 do
		local a, b = EDGE[i], EDGE[i + 1]
		if z <= b[1] then
			local t = (z - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * t
		end
	end
	return 0.004
end
Runtime.halfWidth = halfWidth

local rng = Random.new()
local function surf(kind: string): Vector3
	if kind == "all" then
		kind = if rng:NextNumber() < 0.68 then "blade" elseif rng:NextNumber() < 0.5 then "edge" else "handle"
	end
	if kind == "tip" then
		local z = rng:NextNumber(0.55, 0.68)
		return Vector3.new(rng:NextNumber(-1, 1) * halfWidth(z), 0, z)
	elseif kind == "edge" then
		local z = rng:NextNumber(0.18, 0.67)
		return Vector3.new((rng:NextNumber() < 0.5 and -1 or 1) * halfWidth(z), 0, z)
	elseif kind == "handle" then
		local z = rng:NextNumber(-0.55, 0.08)
		local a = rng:NextNumber(0, math.pi * 2)
		return Vector3.new(math.cos(a) * 0.055, math.sin(a) * 0.04, z)
	end
	local z = rng:NextNumber(0.18, 0.66)
	local hw = halfWidth(z)
	return Vector3.new(rng:NextNumber(-0.9, 0.9) * hw, (rng:NextNumber() < 0.5 and -0.022 or 0.022), z)
end
Runtime.surf = surf

function Runtime.run(body: BasePart, fxName: string)
	if not RunService:IsClient() then return end
	local function S(): number
		local s = body:GetAttribute("FxScale")
		return if typeof(s) == "number" then s else 1
	end
	local lite = body:GetAttribute("FxLite") == true

	-- spawners
	type Sp = { att: Attachment, em: ParticleEmitter, kind: string, per: number, burst: number, acc: number }
	local spawners: { Sp } = {}
	-- movers
	type Mv = { a0: Attachment, a1: Attachment, c0: CFrame, c1: CFrame, spin: number, flap: number, freq: number, hp: Vector3, ha: Vector3, bob: number, ph: number }
	local movers: { Mv } = {}
	type Sw = { beam: Beam, a0: Attachment, a1: Attachment, period: number, t0: number }
	local sweeps: { Sw } = {}
	local lights: { { l: Light, b: number, f: number } } = {}
	type Ar = { beam: Beam, a0: Attachment, a1: Attachment, period: number, nextT: number }
	local arcs: { Ar } = {}
	for _, c in body:GetChildren() do
		if c:IsA("Attachment") and c:GetAttribute("Spawn") then
			local em = c:FindFirstChildOfClass("ParticleEmitter")
			if em then
				table.insert(spawners, { att = c, em = em, kind = c:GetAttribute("Spawn") :: string,
					per = ((c:GetAttribute("PerSec") :: number?) or 4) * (if lite then 0.4 else 1),
					burst = (c:GetAttribute("Burst") :: number?) or 1, acc = rng:NextNumber() })
			end
		elseif c:IsA("Beam") and c.Attachment0 and c.Attachment1 then
			if c:GetAttribute("Spin") or c:GetAttribute("Flap") then
				table.insert(movers, { a0 = c.Attachment0, a1 = c.Attachment1, c0 = c.Attachment0.CFrame, c1 = c.Attachment1.CFrame,
					spin = (c:GetAttribute("Spin") :: number?) or 0, flap = (c:GetAttribute("Flap") :: number?) or 0,
					freq = (c:GetAttribute("FlapFreq") :: number?) or 0.6, hp = (c:GetAttribute("HingeP") :: Vector3?) or Vector3.zero,
					ha = ((c:GetAttribute("HingeAxis") :: Vector3?) or Vector3.zAxis).Unit, bob = (c:GetAttribute("Bob") :: number?) or 0,
					ph = (c:GetAttribute("Phase") :: number?) or rng:NextNumber(0, 6.28) })
			elseif c:GetAttribute("Arc") then
				table.insert(arcs, { beam = c, a0 = c.Attachment0, a1 = c.Attachment1, period = c:GetAttribute("Arc") :: number, nextT = 0 })
			elseif c:GetAttribute("Sweep") then
				table.insert(sweeps, { beam = c, a0 = c.Attachment0, a1 = c.Attachment1, period = c:GetAttribute("Sweep") :: number, t0 = rng:NextNumber(0, 2) })
				c.Enabled = false
			end
		elseif c:IsA("Attachment") then
			for _, l in c:GetChildren() do
				if l:IsA("Light") and l:GetAttribute("Flicker") then
					table.insert(lights, { l = l, b = l.Brightness, f = l:GetAttribute("Flicker") :: number })
				end
			end
		end
	end
	local glow = body:FindFirstChild("Glow") :: BasePart?
	local glowBase = glow and glow.Color
	local pulse = body:GetAttribute("GlowPulse") :: number?

	local t = rng:NextNumber(0, 10)
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function(dt)
		if not body.Parent or body:GetAttribute("KnifeFxName") ~= fxName then
			conn:Disconnect()
			if glow and glowBase then glow.Color = glowBase end
			return
		end
		if body:GetAttribute("FxHidden") == true then return end
		t += dt
		local s = S()
		-- дальний LOD: дальше 70 studs от камеры только статика
		local cam = workspace.CurrentCamera
		local far = cam and (cam.CFrame.Position - body.Position).Magnitude > 70
		if not far then
			for _, sp in spawners do
				sp.acc += sp.per * dt
				while sp.acc >= 1 do
					sp.acc -= 1
					for _ = 1, sp.burst do
						sp.att.Position = surf(sp.kind) * s
						sp.em:Emit(1)
					end
				end
			end
		end
		for _, m in movers do
			local ang = m.spin * t + m.flap * math.sin((t * m.freq + m.ph) * math.pi * 2)
			local hp = m.hp * s
			local rot = CFrame.new(hp) * CFrame.fromAxisAngle(m.ha, ang) * CFrame.new(-hp)
			local bob = if m.bob ~= 0 then CFrame.new(0, m.bob * s * math.sin(t * 1.7 + m.ph), 0) else CFrame.identity
			m.a0.CFrame = bob * rot * m.c0
			m.a1.CFrame = bob * rot * m.c1
		end
		for _, sw in sweeps do
			local u = ((t + sw.t0) % sw.period) / 0.45
			if u <= 1 then
				sw.beam.Enabled = true
				local z = (0.17 + 0.52 * u) * s
				local hw = halfWidth(z / s) * s * 1.05
				sw.a0.Position = Vector3.new(-hw, 0.03 * s, z - 0.04 * s)
				sw.a1.Position = Vector3.new(hw, 0.03 * s, z + 0.04 * s)
			elseif sw.beam.Enabled then
				sw.beam.Enabled = false
			end
		end
		-- электрические дуги: короткие разряды между точками кромки / наружу
		for _, a in arcs do
			if t >= a.nextT then
				a.nextT = t + a.period * rng:NextNumber(0.6, 1.6)
				if rng:NextNumber() < (if far then 0 else 0.55) then
					local p0 = surf("edge")
					local out = Vector3.new(math.sign(p0.X) * rng:NextNumber(0.06, 0.16), rng:NextNumber(-0.06, 0.06), rng:NextNumber(-0.12, 0.12))
					local p1 = if rng:NextNumber() < 0.5 then p0 + out else surf("edge")
					a.a0.Position = p0 * s; a.a1.Position = p1 * s
					a.beam.CurveSize0 = rng:NextNumber(-0.06, 0.06) * s; a.beam.CurveSize1 = rng:NextNumber(-0.06, 0.06) * s
					a.beam.Enabled = true
				else
					a.beam.Enabled = false
				end
			end
		end
		for _, L in lights do
			L.l.Brightness = L.b * (1 - L.f * 0.5 + L.f * math.noise(t * 6, 0.3))
		end
		if glow and glowBase and pulse then
			local k = 0.5 + 0.5 * math.sin(t * math.pi * 2 / pulse)
			glow.Color = glowBase:Lerp(Color3.new(1, 1, 1), 0.35 * k)
		end
	end)
	return conn
end

return Runtime
