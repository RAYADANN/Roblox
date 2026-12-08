--!strict
-- Kill FX v2 (vfx): ТРАНСФОРМАЦИЯ ТЕЛА жертвы — главный носитель эффекта (принцип Revolver Arena).
-- Тело копируется в «прокси» (анкерные копии частей без текстур/одежды, поза на момент смерти — работает и на рэгдолле),
-- оригинал прячется (LocalTransparencyModifier), прокси меняют Material/Color/Transparency и распадаются.
-- Частицы — в шаблоне ReplicatedStorage.Assets.Vfx.KillFx.<Имя> (фазы по EmitDelay), здесь только «по частям тела»:
--   Attachment «P» в держателе, его эмиттеры с атрибутом PartCount испускаются в точке каждой части при её распаде.
-- Режим задаётся атрибутом держателя BodyMode: Default | Midas | Prism | Void | Derez | Petals.
-- Отчёт: docs/reports/killfx_v2.md.

local RunService = game:GetService("RunService")

local KillFxBody = {}
KillFxBody.speed = 1 -- отладка: 0.25 = замедление x0.25 (проверка таймингов/кадры), в игре всегда 1

local C = Color3.fromRGB
local MAX_ACTIVE = 6 -- одновременно трансформаций тела (дальше — только частицы)
local MAX_CUBES = 48 -- Derez: вокселей на эффект
local activeCount = 0

type Proxy = {
	p: BasePart,
	orig: BasePart?,
	cf0: CFrame,
	size0: Vector3,
	h: number, -- 0 низ .. 1 верх
	dir: Vector3, -- от центра наружу
	spin: Vector3,
	t0: number?, -- момент «распада» части
	done: boolean?,
}

local function rnd(a: number, b: number): number
	return a + (b - a) * math.random()
end

local function easeOut(t: number): number
	return 1 - (1 - t) ^ 3
end

local function easeIn(t: number): number
	return t * t * t
end

local function hideOrig(orig: BasePart?)
	if orig and orig.Parent then
		(orig :: any).LocalTransparencyModifier = 1
		for _, ch in orig:GetChildren() do
			if ch:IsA("Decal") or ch:IsA("Texture") then
				(ch :: any).LocalTransparencyModifier = 1
			end
		end
	end
end

-- Копия части без детей и текстур (прокси). ~0,25 мс на часть: у частей тела много детей (Motor6D, Attachment,
-- WrapTarget, SurfaceAppearance…), Clone копирует их, потом они удаляются.
local function cloneProxy(d: BasePart): BasePart?
	local okC, c = pcall(function()
		local a = d.Archivable
		d.Archivable = true
		local cl = d:Clone()
		d.Archivable = a
		return cl
	end)
	if not okC or not c then
		return nil
	end
	local cp = c :: BasePart
	for _, ch in cp:GetChildren() do
		if ch:IsA("SpecialMesh") then
			ch.TextureId = ""
		else
			ch:Destroy()
		end
	end
	if cp:IsA("MeshPart") then
		pcall(function()
			(cp :: MeshPart).TextureID = ""
		end)
	end
	cp.Anchored = true
	cp.CanCollide = false
	cp.CanQuery = false
	cp.CanTouch = false
	cp.CastShadow = false
	cp.Transparency = 1
	cp.Reflectance = 0
	return cp
end

local function eligible(d: Instance): boolean
	-- слоистая одежда (WrapLayer) без деформации выглядит криво — пропускаем
	return d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d:FindFirstChildOfClass("WrapLayer") == nil
end

-- perf-match 30.11: прокси тела готовятся заранее — после появления бойца, порциями ≤ PREP_BUDGET на кадр.
-- Раньше 21 клон части делался в кадре убийства (5–9 мс на каждое убийство). Части, которых нет в заготовке
-- (одежда пришла позже), клонируются как раньше. Studio A/B: workspace.BA_PerfLegacy = true / "match" — без заготовок.
local PREP_DELAY = 0.6 -- с после появления: наряд/аксессуары успевают прийти
local PREP_BUDGET = 0.001 -- с на кадр
local prepared: { [Model]: { [BasePart]: BasePart } } = {}
local prepQ: { { victim: Model, at: number } } = {}
local prepConn: RBXScriptConnection? = nil
local prepIter: { victim: Model, list: { BasePart }, i: number }? = nil

local function prepOff(): boolean
	local v = workspace:GetAttribute("BA_PerfLegacy")
	return RunService:IsStudio() and (v == true or v == "match")
end

local function dropPrepared(victim: Model)
	local map = prepared[victim]
	if map then
		prepared[victim] = nil
		for _, cp in map do
			cp:Destroy()
		end
	end
end

local function prepStep()
	local t0 = os.clock()
	while os.clock() - t0 < PREP_BUDGET do
		local it = prepIter
		if not it then
			local q = prepQ[1]
			if not q or os.clock() < q.at then
				break
			end
			table.remove(prepQ, 1)
			if q.victim.Parent == nil or prepared[q.victim] then
				continue
			end
			local list: { BasePart } = {}
			for _, d in q.victim:GetDescendants() do
				if eligible(d) then
					table.insert(list, d :: BasePart)
				end
			end
			prepared[q.victim] = {}
			prepIter = { victim = q.victim, list = list, i = 1 }
			continue
		end
		local map = prepared[it.victim]
		local d = it.list[it.i]
		if not map or not d or it.victim.Parent == nil then
			prepIter = nil
			continue
		end
		it.i += 1
		if d.Parent and not map[d] then
			local cp = cloneProxy(d)
			if cp then
				map[d] = cp
			end
		end
	end
	if #prepQ == 0 and not prepIter and prepConn then
		prepConn:Disconnect()
		prepConn = nil
	end
end

-- Боец появился: через PREP_DELAY заготовить прокси его тела (в фоне).
function KillFxBody.prewarm(victim: Model)
	if prepOff() or prepared[victim] then
		return
	end
	table.insert(prepQ, { victim = victim, at = os.clock() + PREP_DELAY })
	victim.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			dropPrepared(victim)
		end
	end)
	if not prepConn then
		prepConn = RunService.Heartbeat:Connect(prepStep)
	end
end

local function buildProxies(victim: Model, parent: Instance): ({ Proxy }, Vector3, Model)
	local model = Instance.new("Model")
	model.Name = "KillFxBody"
	model.Archivable = false -- не попадает в сохранение place (превью в Edit)
	local list: { Proxy } = {}
	local minY, maxY = math.huge, -math.huge
	local sum = Vector3.zero
	local pre = prepared[victim]
	prepared[victim] = nil
	if prepIter and prepIter.victim == victim then
		prepIter = nil
	end
	for _, d in victim:GetDescendants() do
		if eligible(d) and (d :: BasePart).Transparency < 0.95 then
			local bp = d :: BasePart
			local cp = if pre then pre[bp] else nil
			if pre then
				pre[bp] = nil
			end
			if cp and cp.Size ~= bp.Size then
				cp:Destroy()
				cp = nil
			end
			if not cp then
				cp = cloneProxy(bp)
			end
			if not cp then
				continue
			end
			cp.CFrame = d.CFrame
			cp.Parent = model
			sum += d.Position
			minY = math.min(minY, d.Position.Y)
			maxY = math.max(maxY, d.Position.Y)
			table.insert(list, { p = cp, orig = d, cf0 = d.CFrame, size0 = cp.Size, h = 0, dir = Vector3.yAxis, spin = Vector3.zero })
		end
	end
	if pre then
		for _, cp in pre do
			cp:Destroy() -- заготовки частей, которых уже нет (щит спавна снят и т. п.)
		end
	end
	if RunService:IsStudio() then -- счётчик для замеров (perf-match): убийств с заготовкой / без
		local a = if pre then "BA_KfxPrepHit" else "BA_KfxPrepMiss"
		workspace:SetAttribute(a, (workspace:GetAttribute(a) or 0) + 1)
	end
	local center = if #list > 0 then sum / #list else Vector3.zero
	local span = math.max(maxY - minY, 0.5)
	for _, x in list do
		x.h = math.clamp((x.cf0.Position.Y - minY) / span, 0, 1)
		local off = x.cf0.Position - center
		x.dir = if off.Magnitude > 0.05 then off.Unit else Vector3.new(rnd(-1, 1), 0.5, rnd(-1, 1)).Unit
		x.spin = Vector3.new(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * rnd(4, 9)
	end
	model.Parent = parent
	return list, center, model
end

local function style(x: Proxy, mat: Enum.Material, color: Color3, tr: number, refl: number?)
	x.p.Material = mat
	x.p.Color = color
	x.p.Transparency = tr
	x.p.Reflectance = refl or 0
end

local function highlight(model: Model, outline: Color3, fill: Color3?, fillTr: number?): Highlight
	local h = Instance.new("Highlight")
	h.Adornee = model
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.OutlineColor = outline
	h.OutlineTransparency = 0
	h.FillColor = fill or outline
	h.FillTransparency = fillTr or 1
	h.Parent = model
	return h
end

-- испустить «по частям» эмиттеры Attachment P держателя в точке pos
local function emitAt(holder: BasePart?, pos: Vector3, mul: number?)
	local a = holder and holder:FindFirstChild("P")
	if not (a and a:IsA("Attachment")) then
		return
	end
	a.WorldPosition = pos
	for _, e in a:GetChildren() do
		if e:IsA("ParticleEmitter") then
			local n = e:GetAttribute("PartCount")
			if typeof(n) == "number" and n > 0 then
				e:Emit(math.max(1, math.floor(n * (mul or 1) + 0.5)))
			end
		end
	end
end

-- разлёт части: наружу + вращение + сжатие (+ гравитация)
local function flyPart(x: Proxy, k: number, dist: number, grav: number, scaleEnd: number)
	local e = easeOut(k)
	local pos = x.cf0.Position + x.dir * dist * e - Vector3.new(0, grav * k * k, 0)
	local rot = CFrame.fromEulerAnglesXYZ(x.spin.X * k * 0.6, x.spin.Y * k * 0.6, x.spin.Z * k * 0.6)
	x.p.CFrame = CFrame.new(pos) * (x.cf0 - x.cf0.Position) * rot
	local s = 1 + (scaleEnd - 1) * easeIn(k)
	x.p.Size = x.size0 * math.max(s, 0.01)
end

---------------------------------------------------------------- режимы
-- каждый: step(state, e) -> boolean (true = закончили)
type State = {
	list: { Proxy },
	center: Vector3,
	model: Model,
	holder: BasePart?,
	hl: Highlight?,
	extra: { Instance },
	flag: { [string]: boolean },
}

local MODES: { [string]: { dur: number, init: (State) -> (), step: (State, number) -> () } } = {}

-- Default: тело — белая вспышка с тёмной обводкой, части разлетаются и сжимаются (≈0.55 с). Читается на светлом небе.
MODES.Default = {
	dur = 0.6,
	init = function(s)
		for _, x in s.list do
			style(x, Enum.Material.Neon, C(255, 255, 255), 0)
			hideOrig(x.orig)
		end
		s.hl = highlight(s.model, C(45, 30, 70))
	end,
	step = function(s, e)
		local pop = if e < 0.06 then 1 + 0.08 * (e / 0.06) else 1.08
		for _, x in s.list do
			if e < 0.1 then
				x.p.Size = x.size0 * pop
			else
				local k = math.clamp((e - 0.1) / 0.42, 0, 1)
				flyPart(x, k, 2.6, 1.2, 0)
				x.p.Color = C(255, 255, 255):Lerp(C(255, 86, 110), math.clamp(k * 2.5, 0, 1))
				if k > 0 and x.p.Material ~= Enum.Material.SmoothPlastic then
					x.p.Material = Enum.Material.SmoothPlastic
				end
			end
		end
		if s.hl then
			s.hl.OutlineTransparency = math.clamp((e - 0.25) / 0.3, 0, 1)
		end
	end,
}

-- Midas: волна золота сверху вниз → статуя, блик-полоса проходит по телу → статуя тает в золотую пыль (≈1.3 с)
local GOLD, GOLD_HI = C(255, 196, 28), C(255, 248, 200)
MODES.Midas = {
	dur = 1.32,
	init = function(s)
		-- заливка тёплым золотом держит яркость на любом свете (без неё SmoothPlastic в тени уходит в хаки)
		s.hl = highlight(s.model, C(255, 240, 160), C(255, 210, 40), 1)
		s.hl.OutlineTransparency = 1
	end,
	step = function(s, e)
		for _, x in s.list do
			local ta = (1 - x.h) * 0.2
			if e >= ta then
				if not x.done then
					x.done = true
					style(x, Enum.Material.SmoothPlastic, GOLD_HI, 0, 0.12)
					hideOrig(x.orig)
				end
				local k = math.clamp((e - ta) / 0.16, 0, 1)
				local c = GOLD_HI:Lerp(GOLD, k)
				-- блик: полоса сверху вниз 0.42..0.72
				local band = 0.42 + (1 - x.h) * 0.22
				local g = math.max(0, 1 - math.abs(e - band) / 0.07)
				x.p.Color = c:Lerp(C(255, 255, 240), g)
				-- таяние статуи
				if e > 0.95 then
					local f = math.clamp((e - 0.95 - x.h * 0.12) / 0.22, 0, 1)
					x.p.Transparency = f
					x.p.CFrame = x.cf0 - Vector3.new(0, 0.25 * f, 0)
					if f > 0 and not s.flag[tostring(x)] then
						s.flag[tostring(x)] = true
						emitAt(s.holder, x.cf0.Position, 1)
					end
				end
			end
		end
		if s.hl then
			local out = if e < 0.15 then 1 - e / 0.15 else math.clamp((e - 0.95) / 0.3, 0, 1)
			s.hl.OutlineTransparency = out
			s.hl.FillTransparency = 0.55 + 0.45 * out
		end
	end,
}

-- Prism: стеклянное тело с переливом (радуга по высоте) → раскол на осколки (≈1.25 с)
MODES.Prism = {
	dur = 1.25,
	init = function(s)
		for _, x in s.list do
			style(x, Enum.Material.Glass, C(210, 240, 255), 0.22, 0.25)
			hideOrig(x.orig)
		end
		s.hl = highlight(s.model, C(255, 255, 255), C(190, 235, 255), 0.7)
	end,
	step = function(s, e)
		for _, x in s.list do
			local hue = (x.h * 0.55 + e * 1.4) % 1
			x.p.Color = Color3.fromHSV(hue, 0.22, 1)
			if e < 0.08 then
				x.p.Size = x.size0 * (1 + 0.06 * e / 0.08)
			elseif e < 0.6 then
				x.p.Size = x.size0 * 1.06
			else
				local k = math.clamp((e - 0.6) / 0.6, 0, 1)
				flyPart(x, k, rnd(3.4, 3.6), 5, 0.25)
				x.p.Transparency = 0.22 + 0.78 * math.clamp((k - 0.45) / 0.55, 0, 1)
			end
		end
		if s.hl then
			s.hl.FillTransparency = if e < 0.6 then 0.7 + 0.2 * math.sin(e * 30) ^ 2 else 1
			s.hl.OutlineTransparency = math.clamp((e - 0.6) / 0.25, 0, 1)
		end
	end,
}

-- Void: тело чернеет в фиолетово-обведённый силуэт, дрожит и схлопывается в точку (≈1.1 с)
local VOID_A, VOID_B = C(70, 24, 120), C(14, 6, 26)
MODES.Void = {
	dur = 0.9,
	init = function(s)
		for _, x in s.list do
			style(x, Enum.Material.SmoothPlastic, VOID_A, 0)
			hideOrig(x.orig)
		end
		s.hl = highlight(s.model, C(190, 100, 255), C(150, 60, 255), 0.85)
	end,
	step = function(s, e)
		for _, x in s.list do
			x.p.Color = VOID_A:Lerp(VOID_B, math.clamp(e / 0.15, 0, 1))
			if e < 0.35 then
				local j = if e > 0.12 then 0.06 else 0
				x.p.CFrame = x.cf0 + Vector3.new(rnd(-j, j), rnd(-j, j), rnd(-j, j))
			else
				local k = math.clamp((e - 0.35) / 0.45, 0, 1)
				local ek = easeIn(k)
				local pos = x.cf0.Position:Lerp(s.center, ek)
				local rot = CFrame.Angles(0, ek * 4, 0)
				local rel = (x.cf0 - x.cf0.Position)
				x.p.CFrame = CFrame.new(s.center) * rot * CFrame.new(pos - s.center) * rel
				x.p.Size = x.size0 * math.max(1 - ek * 0.95, 0.02)
				x.p.Transparency = if k >= 1 then 1 else 0
			end
		end
		if s.hl then
			s.hl.OutlineTransparency = if e < 0.8 then 0 else 1
			s.hl.FillTransparency = if e < 0.8 then 0.85 else 1
		end
	end,
}

-- Derez: цифровое тело (циан), глитч-сдвиги, скан-плоскость сверху вниз режет тело на кубики-воксели, они всплывают и гаснут ступеньками (≈1.25 с)
local CYAN, MAGENTA, WHITE = C(40, 225, 255), C(255, 60, 200), C(235, 255, 255)
MODES.Derez = {
	dur = 1.3,
	init = function(s)
		for _, x in s.list do
			style(x, Enum.Material.SmoothPlastic, CYAN, 0)
			hideOrig(x.orig)
		end
		s.hl = highlight(s.model, MAGENTA)
		-- скан-плоскость
		local scan = Instance.new("Part")
		scan.Name = "Scan"
		scan.Shape = Enum.PartType.Cylinder
		scan.Material = Enum.Material.Neon
		scan.Color = CYAN
		scan.Transparency = 1
		scan.Anchored = true
		scan.CanCollide = false
		scan.CanQuery = false
		scan.CanTouch = false
		scan.CastShadow = false
		scan.Size = Vector3.new(0.06, 3.6, 3.6)
		scan.Parent = s.model
		table.insert(s.extra, scan)
		;(s :: any).cubes = {}
		;(s :: any).budget = MAX_CUBES
	end,
	step = function(s, e)
		local cubes = (s :: any).cubes :: { { p: Part, t0: number, v: Vector3, s0: number, pos: Vector3 } }
		local scan = s.extra[1] :: Part
		local top, bot = -math.huge, math.huge
		for _, x in s.list do
			top = math.max(top, x.cf0.Position.Y + 0.6)
			bot = math.min(bot, x.cf0.Position.Y - 0.6)
		end
		-- скан 0.32..0.72
		local sk = math.clamp((e - 0.32) / 0.4, 0, 1)
		local scanY = top + (bot - top) * sk
		if e >= 0.3 and e <= 0.76 then
			scan.Transparency = 0.35
			scan.CFrame = CFrame.new(s.center.X, scanY, s.center.Z) * CFrame.Angles(0, 0, math.rad(90))
		else
			scan.Transparency = 1
		end
		for _, x in s.list do
			if not x.done then
				-- глитч
				if e < 0.3 or x.cf0.Position.Y < scanY then
					local g = math.random() < 0.18
					x.p.Color = if g then (if math.random() < 0.5 then MAGENTA else WHITE) else CYAN
					x.p.CFrame = if g then x.cf0 + Vector3.new(rnd(-0.18, 0.18), 0, rnd(-0.18, 0.18)) else x.cf0
				else
					-- воксели
					x.done = true
					x.p.Transparency = 1
					local vol = x.size0.X * x.size0.Y * x.size0.Z
					local n = math.clamp(math.floor(vol / 0.35 + 0.5), 1, 4)
					n = math.min(n, (s :: any).budget)
					;(s :: any).budget -= n
					for _ = 1, n do
						local c = Instance.new("Part")
						c.Anchored = true
						c.CanCollide = false
						c.CanQuery = false
						c.CanTouch = false
						c.CastShadow = false
						c.Material = Enum.Material.Neon
						local r = math.random()
						c.Color = if r < 0.55 then CYAN elseif r < 0.85 then MAGENTA else WHITE
						local sz = rnd(0.38, 0.58)
						c.Size = Vector3.one * sz
						local off = Vector3.new(rnd(-0.5, 0.5) * x.size0.X, rnd(-0.5, 0.5) * x.size0.Y, rnd(-0.5, 0.5) * x.size0.Z)
						local pos = x.cf0:PointToWorldSpace(off)
						c.CFrame = CFrame.new(pos) -- ось-выровнено: «пиксельно»
						c.Parent = s.model
						table.insert(cubes, { p = c, t0 = e, v = Vector3.new(rnd(-1, 1), rnd(2.5, 5), rnd(-1, 1)), s0 = sz, pos = pos })
					end
					emitAt(s.holder, x.cf0.Position, 1)
				end
			end
		end
		for _, cb in cubes do
			local a = e - cb.t0
			local k = math.clamp(a / 0.55, 0, 1)
			-- ступенчатое сжатие (как пиксели): шаг 0.08 с
			local q = math.floor(k * 6) / 6
			cb.p.Size = Vector3.one * math.max(cb.s0 * (1 - q), 0.01)
			cb.p.CFrame = CFrame.new(cb.pos + cb.v * a * (1 - a * 0.6))
			cb.p.Transparency = if k >= 1 then 1 else (if q > 0.66 then 0.3 else 0)
		end
		if s.hl then
			s.hl.OutlineTransparency = math.clamp((e - 0.6) / 0.15, 0, 1)
		end
	end,
}

-- Petals: тело розовеет и рассыпается лепестками сверху вниз (≈1.4 с)
local PINK, PINK_HI = C(255, 150, 196), C(255, 232, 242)
MODES.Petals = {
	dur = 1.0,
	init = function(s)
		for _, x in s.list do
			style(x, Enum.Material.SmoothPlastic, PINK_HI, 0)
			hideOrig(x.orig)
		end
		s.hl = highlight(s.model, C(205, 52, 115))
	end,
	step = function(s, e)
		for _, x in s.list do
			x.p.Color = PINK_HI:Lerp(PINK, math.clamp(e / 0.15, 0, 1))
			local ts = 0.18 + (1 - x.h) * 0.42
			if e >= ts then
				if not x.done then
					x.done = true
					emitAt(s.holder, x.cf0.Position, math.clamp(x.size0.Magnitude / 1.6, 0.6, 1.6))
				end
				local k = math.clamp((e - ts) / 0.26, 0, 1)
				x.p.Size = x.size0 * math.max(1 - easeIn(k), 0.01)
				x.p.CFrame = x.cf0 + Vector3.new(0, 0.3 * k, 0)
				x.p.Transparency = if k >= 1 then 1 else 0.3 * k
			end
		end
		if s.hl then
			s.hl.OutlineTransparency = math.clamp((e - 0.55) / 0.3, 0, 1)
		end
	end,
}

function KillFxBody.has(mode: string): boolean
	return MODES[mode] ~= nil
end

-- mode: BodyMode; holder: проигрываемый держатель (для «по частям» эмиттеров); parent: папка эффектов;
-- isActive(): false → тело восстановили (витрина/респаун) — убираем прокси сразу; onDone(): по окончании.
function KillFxBody.play(mode: string, victim: Model, holder: BasePart?, parent: Instance, isActive: () -> boolean, onDone: (() -> ())?): boolean
	local m = MODES[mode]
	if not m or activeCount >= MAX_ACTIVE then
		return false
	end
	local list, center, model = buildProxies(victim, parent)
	if #list == 0 then
		model:Destroy()
		return false
	end
	activeCount += 1
	local s: State = { list = list, center = center, model = model, holder = holder, hl = nil, extra = {}, flag = {} }
	m.init(s)
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local e = (os.clock() - t0) * KillFxBody.speed
			if not isActive() then
				break
			end
			m.step(s, math.min(e, m.dur))
			if e >= m.dur then
				break
			end
			RunService.Heartbeat:Wait()
		end
		model:Destroy()
		activeCount -= 1
		if onDone then
			onDone()
		end
	end)
	return true
end

-- Центр тела (для рэгдолла точнее, чем HumanoidRootPart).
function KillFxBody.bodyCenter(victim: Model): Vector3?
	local ok, cf = pcall(function()
		return (victim:GetBoundingBox())
	end)
	return if ok and cf then (cf :: CFrame).Position else nil
end

return KillFxBody
