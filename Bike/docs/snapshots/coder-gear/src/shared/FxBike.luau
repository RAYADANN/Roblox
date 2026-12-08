--!nonstrict
-- FxBike (coder-systems v1 Bike, 13.11): движок проигрывания шаблонов VFX v2 из ReplicatedStorage.Assets.Vfx на велосипеде.
-- Контракт шаблонов — docs/reports/vfx_v2.md §3 (vfx):
--   Attachment / Part / BillboardGui / Trail с атрибутом Anchor: RearAxle | FrontAxle | Wheels (обе оси) | Root | Seat | Head |
--     Tail | Ground | GroundFront | GroundMid (старые RearWheel = RearAxle, FrontWheel = FrontAxle); Offset — в пространстве
--     байка (−Z вперёд). Trail: A0 / A1 — оффсеты двух аттачментов от якоря. Flat = true — ось эмиссии по нормали земли.
--   Эмиттеры: Loop — MaxRate; OneShot — Emit + Delay. PointLight: Loop / Flicker; one-shot — Brightness, Duration, Delay.
--   Beam с Bolt (Dur, Delay, Width, Flicker) — молния; BillboardGui с Pop — punch-in текста.
-- Якоря считаются от Attachment велосипеда (BikeRig: AxleBack / AxleFront / TrailPoint / Seat), не от FootFront/FootBack.
-- Всё созданное — Archivable = false, атрибут FxBike = true. Только клиент (на сервере — no-op у вызывающих).
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BikeRig = require(script.Parent:WaitForChild("BikeRig"))

local FxBike = {}
FxBike.RIDE_RATE = 0.5 -- Loop-эмиттеры в заезде: MaxRate × это (vfx_v2: «в заезде ~×0.5»)

-- Биом под колесом (GDD §3): Forest — грунт/трава/грязь, Canyon — песок/песчаник/камень. Water — река.
FxBike.Canyon = {
	[Enum.Material.Sand] = true, [Enum.Material.Sandstone] = true, [Enum.Material.Rock] = true, [Enum.Material.Slate] = true,
	[Enum.Material.Basalt] = true, [Enum.Material.Limestone] = true, [Enum.Material.Salt] = true, [Enum.Material.CrackedLava] = true,
	[Enum.Material.Pavement] = true, [Enum.Material.Concrete] = true, [Enum.Material.Granite] = true,
}
FxBike.Leafy = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }

function FxBike.Root(): Instance?
	local a = ReplicatedStorage:FindFirstChild("Assets")
	return a and a:FindFirstChild("Vfx")
end

-- шаблон по пути: FxBike.Tpl("DustTrail", "Forest")
function FxBike.Tpl(...: string): Instance?
	local cur = FxBike.Root()
	for _, n in { ... } do
		cur = cur and cur:FindFirstChild(n)
	end
	return cur
end

function FxBike.Biome(mat: Enum.Material?): string
	return if mat and FxBike.Canyon[mat] then "Canyon" else "Forest"
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
-- материал и нормаль под точкой (вниз до depth); water = true → вода тоже попадание
function FxBike.Ground(pos: Vector3, ignore: { Instance }?, depth: number?, water: boolean?): (Enum.Material?, Vector3?, Vector3)
	ray.FilterDescendantsInstances = ignore or {}
	ray.IgnoreWater = not water
	local hit = workspace:Raycast(pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -(depth or 6) - 1.5, 0), ray)
	if hit then
		return hit.Material, hit.Position, hit.Normal
	end
	return nil, nil, Vector3.yAxis
end

local function mark(i: Instance)
	i.Archivable = false
	i:SetAttribute("FxBike", true)
end

-- ── якоря ──────────────────────────────────────────────────────────────────────────────────────────────────────────
export type Anchors = { [string]: CFrame }

local function att(m: Instance, n: string): Attachment?
	local a = m:FindFirstChild(n, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- Якоря велосипеда в мире + часть-носитель (Frame). nil, если это не велосипед контракта.
function FxBike.Anchors(bike: Model): (Anchors?, BasePart?)
	local F, r, base = BikeRig.FrameOf(bike)
	local host = bike:FindFirstChild("Frame") or bike.PrimaryPart
	if not (F and host and host:IsA("BasePart")) then
		return nil, nil
	end
	local rot = F.Rotation
	local ab, af, seat = att(bike, "AxleBack"), att(bike, "AxleFront"), att(bike, "Seat")
	local rear = CFrame.new((ab :: Attachment).WorldPosition) * rot
	local front = CFrame.new((af :: Attachment).WorldPosition) * rot
	local h = 3.6
	pcall(function()
		h = bike:GetExtentsSize().Y
	end)
	local A: Anchors = {}
	A.RearAxle, A.FrontAxle = rear, front
	A.RearWheel, A.FrontWheel = rear, front
	A.GroundMid = F * CFrame.new(0, 0.05, 0)
	A.Ground = F * CFrame.new(0, 0.05, base / 2)
	A.GroundFront = F * CFrame.new(0, 0.05, -base / 2)
	A.Root = F * CFrame.new(0, math.max(h * 0.5, r * 1.6), 0)
	A.Seat = if seat then CFrame.new(seat.WorldPosition) * rot else F * CFrame.new(0, h - 0.35, base * 0.3)
	A.Head = F * CFrame.new(0, h - 0.25, -base / 2 - 0.4)
	A.Tail = rear * CFrame.new(0, 0, r + 0.2)
	return A, host :: BasePart
end

-- Якоря вокруг точки (крах без велосипеда, превью): cf — земля, LookVector — вперёд.
function FxBike.PointAnchors(cf: CFrame): Anchors
	local A: Anchors = {}
	for _, k in { "Ground", "GroundMid", "GroundFront" } do
		A[k] = cf + Vector3.new(0, 0.05, 0)
	end
	A.Root = cf + Vector3.new(0, 1.5, 0)
	A.Seat = cf + Vector3.new(0, 3, 0)
	A.Head = cf * CFrame.new(0, 3, -2)
	A.RearAxle = cf * CFrame.new(0, 1.3, 1.8)
	A.FrontAxle = cf * CFrame.new(0, 1.3, -1.8)
	A.Tail = cf * CFrame.new(0, 1.3, 3.3)
	A.RearWheel, A.FrontWheel = A.RearAxle, A.FrontAxle
	return A
end

local function anchorList(name: string): { string }
	if name == "Wheels" then
		return { "RearAxle", "FrontAxle" }
	end
	return { name }
end

local function offsetOf(i: Instance): CFrame
	local o = i:GetAttribute("Offset")
	return if typeof(o) == "Vector3" then CFrame.new(o) else CFrame.new()
end

-- ── Mount: петли и трейлы, приклеенные к велосипеду ───────────────────────────────────────────────────────────────────
export type Handle = {
	Objs: { Instance },
	Emitters: { { e: ParticleEmitter, max: number } },
	Trails: { Trail },
	Lights: { { l: PointLight, b: number, flicker: number? } },
	Rate: number,
	On: boolean,
}

local Mount = {}
Mount.__index = Mount

-- k: 0..1 доля MaxRate (× rateMul монтирования). Трейлы — Enabled при k > 0 (если не trails = false).
function Mount:Set(k: number, trails: boolean?)
	k = math.clamp(k, 0, 1)
	for _, it in self.Emitters do
		local r = it.max * k * self.RateMul
		it.e.Rate = r
		it.e.Enabled = r > 0.05
	end
	local tOn = if trails == nil then k > 0 else trails
	for _, t in self.Trails do
		t.Enabled = tOn
	end
	for _, it in self.Lights do
		it.l.Enabled = k > 0
	end
	self.K = k
end

function Mount:Color(seq: ColorSequence, names: { [string]: boolean }?)
	for _, t in self.Trails do
		if not names or names[t.Name] then
			t.Color = seq
		end
	end
end

function Mount:Alive(): boolean
	local o = self.Objs[1]
	return o ~= nil and o.Parent ~= nil
end

function Mount:Destroy()
	for _, o in self.Objs do
		pcall(o.Destroy, o)
	end
	table.clear(self.Objs)
	table.clear(self.Emitters)
	table.clear(self.Trails)
	table.clear(self.Lights)
end

-- Ставит шаблон tpl на велосипед. opts: { rateMul: number?, anchors: Anchors?, host: BasePart?, start: number? (0..1) }
-- Возвращает handle (Set / Color / Destroy) или nil. Эмиттеры стартуют выключенными (start = 0).
function FxBike.Mount(tpl: Instance?, bike: Model?, opts: any?)
	opts = opts or {}
	if not tpl then
		return nil
	end
	local A, host = opts.anchors, opts.host
	if not A and bike then
		A, host = FxBike.Anchors(bike)
	end
	if not (A and host) then
		return nil
	end
	local h = setmetatable({ Objs = {}, Emitters = {}, Trails = {}, Lights = {}, RateMul = opts.rateMul or 1, K = 0 }, Mount)
	local function prep(root: Instance)
		for _, d in root:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				local mx = d:GetAttribute("MaxRate")
				if type(mx) == "number" then
					table.insert(h.Emitters, { e = d, max = mx })
				end
				d.Rate = 0
				d.Enabled = false
			elseif d:IsA("PointLight") and d:GetAttribute("Loop") then
				table.insert(h.Lights, { l = d, b = d:GetAttribute("Brightness") or d.Brightness, flicker = d:GetAttribute("Flicker") })
				d.Brightness = d:GetAttribute("Brightness") or d.Brightness
				d.Enabled = false
			elseif d:IsA("Trail") then
				d.Enabled = false
				table.insert(h.Trails, d)
			end
		end
	end
	for _, src in tpl:GetDescendants() do
		local anc = src:GetAttribute("Anchor")
		if type(anc) ~= "string" then
			continue
		end
		if src:IsA("Attachment") and not src.Parent:IsA("BasePart") then
			for _, an in anchorList(anc) do
				local c = src:Clone()
				mark(c)
				c.Parent = host
				c.WorldCFrame = (A[an] or A.Root) * offsetOf(src) * src.CFrame
				prep(c)
				table.insert(h.Objs, c)
			end
		elseif src:IsA("Trail") then
			local ac = A[anc] or A.RearAxle
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Name, a1.Name = src.Name .. "_A0", src.Name .. "_A1"
			mark(a0)
			mark(a1)
			a0.Parent, a1.Parent = host, host
			local o0, o1 = src:GetAttribute("A0"), src:GetAttribute("A1")
			a0.WorldCFrame = ac * CFrame.new(if typeof(o0) == "Vector3" then o0 else Vector3.zero)
			a1.WorldCFrame = ac * CFrame.new(if typeof(o1) == "Vector3" then o1 else Vector3.yAxis)
			local t = src:Clone()
			mark(t)
			t.Attachment0, t.Attachment1 = a0, a1
			t.Enabled = false
			t.Parent = host
			table.insert(h.Trails, t)
			table.insert(h.Objs, t)
			table.insert(h.Objs, a0)
			table.insert(h.Objs, a1)
		elseif src:IsA("BasePart") then
			local c = src:Clone()
			mark(c)
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.Massless = false, false, false, false, true
			c.Transparency = 1
			c.CFrame = (A[anc] or A.Root) * offsetOf(src)
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = host, c
			w.Parent = c
			c.Parent = host
			prep(c)
			table.insert(h.Objs, c)
		end
	end
	if #h.Objs == 0 then
		return nil
	end
	h:Set(opts.start or 0)
	return h
end

-- ── OneShot: разовый эффект в мире ───────────────────────────────────────────────────────────────────────────────────
local function popText(g: BillboardGui, delay: number)
	local base = g.Size
	local off = g.StudsOffsetWorldSpace
	g.Size = UDim2.new(base.X.Scale * 0.3, base.X.Offset * 0.3, base.Y.Scale * 0.3, base.Y.Offset * 0.3)
	g.Enabled = false
	task.delay(delay, function()
		if not g.Parent then
			return
		end
		g.Enabled = true
		local big = UDim2.new(base.X.Scale * 1.3, base.X.Offset * 1.3, base.Y.Scale * 1.3, base.Y.Offset * 1.3)
		local t1 = TweenService:Create(g, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = big })
		t1:Play()
		t1.Completed:Wait()
		if not g.Parent then
			return
		end
		TweenService:Create(g, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = base }):Play()
		task.wait(0.55)
		if not g.Parent then
			return
		end
		TweenService:Create(g, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { StudsOffsetWorldSpace = off + Vector3.new(0, 1.2, 0) }):Play()
		for _, d in g:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			end
		end
	end)
end

local function bolt(b: Beam)
	local dur = b:GetAttribute("Dur") or 0.25
	local delay = b:GetAttribute("Delay") or 0
	local w = b:GetAttribute("Width") or 3
	local flick = b:GetAttribute("Flicker") or 4
	b.Enabled = false
	task.delay(delay, function()
		local t0 = os.clock()
		b.Enabled = true
		while b.Parent and os.clock() - t0 < dur do
			local u = (os.clock() - t0) / dur
			local k = (1 - u) * (if math.random() < 1 / math.max(flick, 1) then 0.35 else 1)
			b.Width0, b.Width1 = w * k, w * 0.6 * k
			b.CurveSize0 = (math.random() - 0.5) * 6
			b.CurveSize1 = (math.random() - 0.5) * 6
			task.wait(1 / 30)
		end
		if b.Parent then
			b.Enabled = false
		end
	end)
end

local function emitAll(root: Instance, opts: any)
	local nk = opts.count or 1
	for _, d in root:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			if opts.color then
				d.Color = opts.color
			end
			if opts.scale and opts.scale ~= 1 then
				local kp = {}
				for _, p in d.Size.Keypoints do
					table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * opts.scale, p.Envelope * opts.scale))
				end
				d.Size = NumberSequence.new(kp)
			end
			d.Enabled = false
			local e = d:GetAttribute("Emit")
			if type(e) == "number" then
				local n = math.max(1, math.floor(e * (if e <= 1 then 1 else nk) + 0.5))
				local dl = d:GetAttribute("Delay")
				if type(dl) == "number" and dl > 0 then
					task.delay(dl, function()
						if d.Parent then
							d:Emit(n)
						end
					end)
				else
					d:Emit(n)
				end
			end
		elseif d:IsA("PointLight") and not d:GetAttribute("Loop") then
			local b = d:GetAttribute("Brightness") or d.Brightness
			local dur = d:GetAttribute("Duration") or 0.25
			d.Enabled = false
			d.Brightness = b
			task.delay(d:GetAttribute("Delay") or 0, function()
				if not d.Parent then
					return
				end
				d.Enabled = true
				TweenService:Create(d, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
			end)
		elseif d:IsA("Beam") and d:GetAttribute("Bolt") then
			bolt(d)
		elseif d:IsA("BillboardGui") and d:GetAttribute("Pop") then
			popText(d, d:GetAttribute("Delay") or 0)
		end
	end
end

-- Разовый эффект. where: Model (велосипед) | Anchors | CFrame (земля). opts: { scale, count, color: ColorSequence,
--   life, ignore = {Instance} (луч Flat) }. Эффект остаётся в мире там, где сработал.
function FxBike.OneShot(tpl: Instance?, where: any, opts: any?)
	opts = opts or {}
	if not tpl or not (RunService:IsClient() or not RunService:IsRunning()) then
		return nil
	end
	local A: Anchors?
	if typeof(where) == "CFrame" then
		A = FxBike.PointAnchors(where)
	elseif typeof(where) == "Instance" and where:IsA("Model") then
		A = FxBike.Anchors(where)
	elseif type(where) == "table" then
		A = where
	end
	if not A then
		return nil
	end
	local holder = Instance.new("Part")
	holder.Name = "Fx_" .. tpl.Name
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.CastShadow = true, false, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = A.Root
	mark(holder)
	local c = tpl:Clone()
	local gPos, gN = nil, nil
	for _, d in c:GetDescendants() do
		local anc = d:GetAttribute("Anchor")
		if type(anc) ~= "string" then
			continue
		end
		local base = A[anc] or A.Root
		if d:IsA("Attachment") and not d.Parent:IsA("BasePart") then
			local cf = base * offsetOf(d)
			if d:GetAttribute("Flat") then
				if not gPos then
					local _, p, n = FxBike.Ground(cf.Position, opts.ignore, 8)
					gPos, gN = p or cf.Position, n
				end
				local up = gN :: Vector3
				local fwd = base.LookVector - up * base.LookVector:Dot(up)
				fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.new(0, 0, -1)
				cf = CFrame.fromMatrix(gPos + up * (offsetOf(d).Y + 0.05), fwd:Cross(up), up)
			end
			d.Parent = holder
			d.WorldCFrame = cf
		elseif d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			d.Transparency = 1
			d.CFrame = base * offsetOf(d)
			d.Parent = holder
		elseif d:IsA("BillboardGui") then
			local a = Instance.new("Attachment")
			a.Name = d.Name .. "_At"
			a.Parent = holder
			a.WorldCFrame = base * offsetOf(d)
			d.Parent = a
			d.Adornee = a
		end
	end
	c:Destroy()
	holder.Parent = workspace -- клиентский объект: не реплицируется
	emitAll(holder, opts)
	Debris:AddItem(holder, (opts.life or tpl:GetAttribute("Life") or 3) + 1.5)
	return holder
end

return FxBike
