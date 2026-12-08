--!nonstrict
-- FxShapes (owner: vfx, v2 10.11) — the «wow» layer of the sold one-shot cosmetics (Landing / UberFx / CrashFinisher).
-- Daniil 10.11 18:15: v1 effects were particle-only and read as weak from the chase camera (10–14 studs behind), so v2
-- adds 3D volumes on top of the particles: neon / ForceField spheres and rings (shock waves), light pillars, radial
-- crystals and rays, ballistic pieces with trails, spiral orbiters, billboard sprites and comic text, a Highlight on the
-- rider and a short screen punch for the local player. Everything follows the rider (attached for its life), starts with
-- a 1–3-frame flash held at full size (the «hit pause»), then the volume, secondaries and the fade.
-- API
--   FxShapes.Play(tpl, ctx)  tpl = Assets.Vfx.Cosmetic.<Slot>.<Id> (its particle Attachments are played on a pooled carrier
--     that follows ctx.follow), then FxShapes.Scripts[<Id>](e) builds the 3D layers.
--     ctx = { pos: Vector3 (centre = rider root / torso), follow: BasePart?, rider: Model?, ignore: {Instance}?,
--             scale: number?, isLocal: boolean? (screen punch; default = rider is the LocalPlayer character) }
--   FxShapes.Prewarm(cosRoot)  carriers + part pools (no hitch on the first show)
--   FxShapes.SetTimeScale(k)   0 = freeze (showcase screenshots), 1 = normal; also freezes the carriers' particles
-- Perf: parts are pooled (cap MAX_PARTS alive, MAX_FX effects at once — extra effects play particles only); one runner
-- loop for every animation; far effects (> 110 studs) halve their pieces. Folder workspace._FxShapes is Archivable=false.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local FxCosmetic = require(script.Parent:WaitForChild("FxCosmetic"))
local FxPro = require(script.Parent:WaitForChild("FxPro")) -- vfx-v3: pro-pack recipes for the 12 one-shots
local IMG = FxCosmetic.IMG

local FxShapes = {}
FxShapes.MAX_PARTS = 140
FxShapes.MAX_FX = 8
FxShapes.TimeScale = 1

local V = Vector3.new
local rgb = Color3.fromRGB
local TAU = math.pi * 2
local FAR = CFrame.new(0, -50000, 0)
local ROT_UP = CFrame.Angles(0, 0, math.pi / 2) -- Cylinder axis X → world Y (flat ring / vertical pillar)
local RNG = Random.new()

local C = {
	White = Color3.new(1, 1, 1),
	Snow = rgb(240, 248, 255),
	Frost = rgb(190, 236, 255),
	Ice = rgb(110, 214, 255),
	IceDeep = rgb(40, 130, 255),
	GoldHot = rgb(255, 244, 170),
	Gold = rgb(255, 205, 60),
	Orange = rgb(255, 140, 30),
	Fire = rgb(255, 84, 30),
	FireDeep = rgb(190, 24, 16),
	Cyan = rgb(80, 240, 255),
	Violet = rgb(170, 90, 255),
	Indigo = rgb(70, 60, 200),
	Pink = rgb(255, 90, 200),
	Balloon = rgb(255, 70, 150),
	Red = rgb(235, 45, 60),
	Lime = rgb(120, 255, 120),
	Rock = rgb(58, 50, 56),
	Void = rgb(12, 6, 22),
}
FxShapes.C = C
local function cs(...)
	local t = { ... }
	local k = {}
	for i, c in t do
		table.insert(k, ColorSequenceKeypoint.new((i - 1) / math.max(#t - 1, 1), c))
	end
	if #k == 1 then
		table.insert(k, ColorSequenceKeypoint.new(1, t[1]))
	end
	return ColorSequence.new(k)
end

-- easing
local function lerp(a, b, u)
	return a + (b - a) * u
end
local function oQ(u)
	return 1 - (1 - u) * (1 - u)
end
local function oC(u)
	local v = 1 - u
	return 1 - v * v * v
end
local function iQ(u)
	return u * u
end
local function iC(u)
	return u * u * u
end
local function oB(u)
	local c1 = 1.9
	local v = u - 1
	return 1 + (c1 + 1) * v * v * v + c1 * v * v
end
local function wob(u) -- inflate with a rubbery wobble
	return oC(u) + math.sin(u * 22) * 0.06 * (1 - u)
end
FxShapes.Ease = { oQ = oQ, oC = oC, iQ = iQ, iC = iC, oB = oB, wob = wob }
local function fadeA(u, a0, a1, fade)
	if u <= fade then
		return a0
	end
	return lerp(a0, a1, iQ((u - fade) / math.max(1 - fade, 1e-3)))
end
local function rr(r)
	if type(r) == "table" then
		return RNG:NextNumber(r[1], r[2])
	end
	return r
end

-- ── holder + part pool ─────────────────────────────────────────────────────────────────────────────────────────
local holderF: Folder? = nil
local function holder(): Folder
	if holderF and holderF.Parent then
		return holderF
	end
	local f = workspace:FindFirstChild("_FxShapes")
	if not f then
		f = Instance.new("Folder")
		f.Name = "_FxShapes"
		f.Archivable = false
		f.Parent = workspace
	end
	holderF = f
	return f
end

local free: { [string]: { BasePart } } = {}
local alive = 0
local function newPart(key: string): BasePart
	local p: BasePart
	if key == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if key == "Cyl" then
			(p :: Part).Shape = Enum.PartType.Cylinder
		elseif key == "Sph" then
			local m = Instance.new("SpecialMesh")
			m.Name = "M"
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
	end
	p.Name = "FxS_" .. key
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Archivable = false
	p.CFrame = FAR
	return p
end
local function take(key: string): BasePart?
	if alive >= FxShapes.MAX_PARTS then
		return nil
	end
	local list = free[key]
	local p = list and table.remove(list)
	while p and p.Parent == nil do
		p = list and table.remove(list)
	end
	if not p then
		p = newPart(key)
	end
	alive += 1
	p.Transparency = 1
	p.Reflectance = 0
	p.Parent = holder()
	return p
end
local function give(p: BasePart?, key: string)
	if not p then
		return
	end
	alive -= 1
	if not p.Parent then
		return
	end
	p.CFrame = FAR
	p.Transparency = 1
	for _, c in p:GetChildren() do
		if c.Name ~= "M" then
			c:Destroy()
		end
	end
	local list = free[key]
	if not list then
		list = {}
		free[key] = list
	end
	if #list < 60 then
		table.insert(list, p)
	else
		p:Destroy()
	end
end

-- ── runner: one loop animates everything (works in Edit too: task.wait, no Heartbeat) ─────────────────────────────
type Job = { t0: number, dur: number, fn: (number, number, number) -> (), start: (() -> ())?, stop: (() -> ())?, started: boolean? }
local jobs: { Job } = {}
local clock = 0
local running = false
local function runner()
	running = true
	local last = os.clock()
	while #jobs > 0 do
		task.wait()
		local now = os.clock()
		local dt = math.min(now - last, 0.1) * FxShapes.TimeScale
		last = now
		clock += dt
		for i = #jobs, 1, -1 do
			local j = jobs[i]
			if not j then
				continue
			end
			local t = clock - j.t0
			if t >= 0 then
				if not j.started then
					j.started = true
					if j.start then
						local ok, err = pcall(j.start)
						if not ok then
							warn("[FxShapes] start", err)
						end
					end
				end
				local u = if j.dur > 0 then math.clamp(t / j.dur, 0, 1) else 1
				local ok, err = pcall(j.fn, u, math.min(t, j.dur), dt)
				if not ok then
					warn("[FxShapes]", err)
					u = 1
				end
				if u >= 1 then
					local k = table.find(jobs, j)
					if k then
						table.remove(jobs, k)
					end
					if j.stop then
						pcall(j.stop)
					end
				end
			end
		end
	end
	running = false
end
local function job(delay: number, dur: number, fn, start, stop)
	table.insert(jobs, { t0 = clock + delay, dur = dur, fn = fn, start = start, stop = stop })
	if not running then
		task.spawn(runner)
	end
end
local function noop() end

-- ── carriers: particle Attachments of a template on a pooled invisible part that follows the rider ───────────────────
local carriers = {}
local function carrier(tpl: Instance)
	local c = carriers[tpl]
	if c then
		local first = c.list[1]
		if not (first and first.part.Parent) then
			c = nil
		end
	end
	if not c then
		c = { list = {}, i = 0 }
		for _ = 1, 3 do
			local part = Instance.new("Part")
			part.Name = "FxC_" .. tpl.Name
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
			part.Transparency = 1
			part.Size = V(0.2, 0.2, 0.2)
			part.Archivable = false
			part.CFrame = FAR
			local ent = { part = part, atts = {}, base = {} }
			for _, a in tpl:GetChildren() do
				if a:IsA("Attachment") then
					local cl = a:Clone()
					cl.Parent = part
					table.insert(ent.atts, cl)
					for _, em in cl:GetChildren() do
						if em:IsA("ParticleEmitter") then
							ent.base[em] = em.Size
						end
					end
				end
			end
			part.Parent = holder()
			table.insert(c.list, ent)
		end
		carriers[tpl] = c
	end
	c.i = c.i % #c.list + 1
	return c.list[c.i]
end
local function scaleSeq(seq: NumberSequence, k: number): NumberSequence
	if k == 1 then
		return seq
	end
	local kp = {}
	for _, p in seq.Keypoints do
		table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(kp)
end

-- ── effect context ─────────────────────────────────────────────────────────────────────────────────────────────
local Ctx = {}
Ctx.__index = Ctx

function Ctx:base(): Vector3
	local f = self.follow
	if f and f.Parent then
		self.last = f.Position + self.fofs
	end
	return self.last
end
-- world point: offset (scaled) from the centre, or from the snow under it (ground = true)
function Ctx:at(off: Vector3?, ground: boolean?): Vector3
	local b = self:base()
	if ground then
		b += V(0, self.g, 0)
	end
	return b + (off or Vector3.zero) * self.k
end
function Ctx:job(delay, dur, fn, start, stop)
	job(delay, dur, fn, start, stop)
end
function Ctx:after(delay: number, fn)
	job(delay, 0, function() end, fn, nil)
end

-- grow/fade volume. o = { kind = "Sph"|"Cyl"|"Block", at, ground, pos (absolute), s0, s1 (Vector3, part axes; Cyl: X =
-- thickness/length, Y = Z = diameter), ease, color, mat, a0, a1, fade (0..1 of life before fading), rot (CFrame),
-- spin (rad/s around world Y), bottom (Cyl pillar grows up from its base), rise (Vector3 drift), refl }
function Ctx:shape(delay: number, dur: number, o)
	local key = o.kind or "Sph"
	local p: BasePart? = nil
	local yaw0 = RNG:NextNumber(0, TAU)
	local k = self.k
	local rot = o.rot or (if key == "Cyl" then ROT_UP else CFrame.identity)
	local fixed: Vector3? = o.pos
	job(delay, dur, function(u, t)
		if not p then
			return
		end
		local e = (o.ease or oC)(u)
		local size = o.s0:Lerp(o.s1, e) * k
		p.Size = V(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
		p.Transparency = fadeA(u, o.a0 or 0, o.a1 or 1, o.fade or 0.35)
		local pos = (fixed or self:at(o.at, o.ground))
		if o.rise then
			pos += o.rise * (k * oQ(u))
		end
		if o.bottom then
			pos += V(0, size.X / 2, 0)
		end
		p.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw0 + (o.spin or 0) * t, 0) * rot
	end, function()
		p = take(key)
		if p then
			p.Color = o.color or C.White
			p.Material = o.mat or Enum.Material.Neon
			p.Reflectance = o.refl or 0
			if fixed == nil and o.world then
				fixed = self:at(o.at, o.ground)
			end
		end
	end, function()
		give(p, key)
	end)
end

-- radial crystals / rays from the centre. o = { n, len {lo,hi}, w {lo,hi}, color, mat, a0, grow, hold, out (fade s),
-- tilt {lo,hi} (dir.Y), dist, at, ground, thin (rays: width → 0), shatter (shards opts, spawned at each crystal) }
function Ctx:spikes(delay: number, o)
	local n = if self.far then math.ceil(o.n / 2) else o.n
	local grow, hold, out = o.grow or 0.1, o.hold or 0.3, o.out or 0.2
	for i = 1, n do
		local yaw = (i / n) * TAU + RNG:NextNumber(-0.3, 0.3)
		local dir = V(math.cos(yaw), rr(o.tilt or 0), math.sin(yaw)).Unit
		local L, W = rr(o.len), rr(o.w)
		local roll = RNG:NextNumber(0, TAU)
		local p: BasePart? = nil
		local lastC: Vector3? = nil
		local d0 = RNG:NextNumber(0, o.stagger or 0.05)
		job(delay + d0, grow + hold + out, function(_, t)
			if not p then
				return
			end
			local g = if t < grow then oB(t / grow) else 1
			local f = if t > grow + hold then math.clamp((t - grow - hold) / out, 0, 1) else 0
			local len = L * math.max(g, 0.02) * (if o.thin then 1 + 0.3 * f else 1 - 0.5 * f) * self.k
			local wid = W * (if o.thin then 1 - f else 1 - 0.6 * f) * self.k
			local c = self:at(o.at, o.ground) + dir * ((o.dist or 1) * self.k + len / 2)
			lastC = c
			p.Size = V(math.max(wid, 0.05), math.max(wid, 0.05), math.max(len, 0.05))
			p.CFrame = CFrame.lookAt(c, c + dir) * CFrame.Angles(0, 0, roll)
			p.Transparency = lerp(o.a0 or 0, 1, if o.thin then f * 0.5 else iQ(f))
		end, function()
			p = take("Block")
			if p then
				p.Color = o.color or C.White
				p.Material = o.mat or Enum.Material.Neon
			end
		end, function()
			give(p, "Block")
			if o.shatter and lastC then
				local s = table.clone(o.shatter)
				s.pos = lastC
				s.dir = dir
				self:shards(0, s)
			end
		end)
	end
end

-- ballistic pieces. o = { n, kind ("Sph"/"Block"/"Wedge"), size (Vector3), var (0..1), color | colors {Color3}, mat,
-- a0, speed {lo,hi}, up {lo,hi} (Y of the launch dir; sphere = {-1,1}), dir (bias Vector3), grav, drag, life {lo,hi},
-- spin (rad/s), at, ground, pos (absolute), trail (ColorSequence | true = colour), trailW, trailLife, floor (bool) }
function Ctx:shards(delay: number, o)
	local n = if self.far then math.ceil(o.n / 2) else o.n
	for _ = 1, n do
		local key = o.kind or "Block"
		local p: BasePart? = nil
		local p0, vel, axis, sz, floorY
		local life = rr(o.life or { 0.7, 1 })
		local spin = RNG:NextNumber(-1, 1) * (o.spin or 8)
		local drag = o.drag or 0
		local g = o.grav or -60
		job(delay, life, function(u, t)
			if not p then
				return
			end
			local dpos = if drag > 0 then vel * ((1 - math.exp(-drag * t)) / drag) else vel * t
			local pos = p0 + dpos + V(0, 0.5 * g * t * t, 0)
			if floorY and pos.Y < floorY then
				pos = V(pos.X, floorY, pos.Z)
			end
			local s = if u > 0.7 then 1 - (u - 0.7) / 0.3 else 1
			p.Size = sz * math.max(s, 0.05)
			p.CFrame = CFrame.new(pos) * CFrame.fromAxisAngle(axis, spin * t)
			p.Transparency = fadeA(u, o.a0 or 0, 0.6, 0.75)
		end, function()
			p = take(key)
			if not p then
				return
			end
			local yaw = RNG:NextNumber(0, TAU)
			local up = rr(o.up or { 0.3, 1 })
			local dir = V(math.cos(yaw), up, math.sin(yaw)).Unit
			if o.dir then
				dir = (dir * 0.6 + o.dir.Unit).Unit
			end
			vel = dir * rr(o.speed or { 20, 30 }) * self.k
			p0 = o.pos or self:at(o.at, o.ground)
			floorY = if o.floor then self:at(nil, true).Y + 0.3 else nil
			axis = RNG:NextUnitVector()
			sz = (o.size or V(1, 1, 1)) * (1 + RNG:NextNumber(-1, 1) * (o.var or 0.3)) * self.k
			local col = if o.colors then o.colors[RNG:NextInteger(1, #o.colors)] else (o.color or C.White)
			p.Color = col
			p.Material = o.mat or Enum.Material.Neon
			p.Size = sz
			if o.trail then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				local w = (o.trailW or 0.6) * self.k
				a0.Position, a1.Position = V(0, w / 2, 0), V(0, -w / 2, 0)
				a0.Parent, a1.Parent = p, p
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.FaceCamera = true
				tr.LightEmission, tr.LightInfluence = 1, 0
				tr.Lifetime = o.trailLife or 0.35
				tr.Color = if typeof(o.trail) == "ColorSequence" then o.trail else cs(C.White, col)
				tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
				tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
				tr.Parent = p
			end
			p.CFrame = CFrame.new(p0)
		end, function()
			give(p, key)
		end)
	end
end

-- spiral orbiters with trails. o = { n, r0, r1, h0, h1, turns, size, color, mat, trail (ColorSequence), trailW,
-- trailLife, ease, at, part (orbit another part, e.g. Head) }
function Ctx:orbit(delay: number, dur: number, o)
	local n = o.n
	for i = 1, n do
		local p: BasePart? = nil
		local ph = (i / n) * TAU
		job(delay, dur, function(u)
			if not p then
				return
			end
			local e = (o.ease or oQ)(u)
			local th = ph + TAU * (o.turns or 1) * e
			local r = lerp(o.r0, o.r1, e) * self.k
			local h = lerp(o.h0 or 0, o.h1 or 0, e) * self.k
			local c = if o.part and o.part.Parent then o.part.Position else self:at(o.at)
			p.CFrame = CFrame.new(c + V(math.cos(th) * r, h, math.sin(th) * r))
			p.Transparency = fadeA(u, 0, 1, o.fade or 0.8)
		end, function()
			p = take("Sph")
			if not p then
				return
			end
			p.Color = o.color or C.White
			p.Material = o.mat or Enum.Material.Neon
			p.Size = V(1, 1, 1) * (o.size or 1) * self.k
			if o.trail then
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				local w = (o.trailW or 1) * self.k
				a0.Position, a1.Position = V(0, w / 2, 0), V(0, -w / 2, 0)
				a0.Parent, a1.Parent = p, p
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.FaceCamera = true
				tr.LightEmission, tr.LightInfluence = 1, 0
				tr.Lifetime = o.trailLife or 0.3
				tr.Color = o.trail
				tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
				tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
				tr.Parent = p
			end
		end, function()
			give(p, "Sph")
		end)
	end
end

-- billboard sprite / comic text. o = { image | text, at, ground, pos, s0, s1 (Vector2 studs), popT (s, size ease time),
-- ease, color, stroke (text outline colour), a0, a1, fade, rot, spin (deg/s), flicker, vel (Vector3), grav, world,
-- orbit = { part, r, h, w (rad/s), ph }, shake (studs, first 0.25 s), bright }
function Ctx:sprite(delay: number, dur: number, o)
	local p: BasePart? = nil
	local bb: BillboardGui? = nil
	local lbl: GuiObject? = nil
	local stroke: UIStroke? = nil
	local p0: Vector3? = nil
	job(delay, dur, function(u, t)
		if not (p and bb and lbl) then
			return
		end
		local e = (o.ease or oB)(math.clamp(t / (o.popT or 0.18), 0, 1))
		local s = o.s0:Lerp(o.s1, e) * self.k
		bb.Size = UDim2.new(math.max(s.X, 0.05), 0, math.max(s.Y, 0.05), 0)
		local a = fadeA(u, o.a0 or 0, o.a1 or 1, o.fade or 0.6)
		local rot = (o.rot or 0) + (o.spin or 0) * t
		if o.flicker then
			rot += RNG:NextNumber(-25, 25)
			a = math.min(1, a + RNG:NextNumber(0, 0.35))
		end
		lbl.Rotation = rot
		if o.text then
			(lbl :: TextLabel).TextTransparency = a
			if stroke then
				stroke.Transparency = a
			end
		else
			(lbl :: ImageLabel).ImageTransparency = a
		end
		local pos
		if o.orbit then
			local ob = o.orbit
			local c = if ob.part and ob.part.Parent then ob.part.Position else self:at(o.at)
			local th = (ob.ph or 0) + (ob.w or 6) * t
			pos = c + V(math.cos(th) * ob.r, ob.h or 0, math.sin(th) * ob.r) * self.k
		elseif o.vel and p0 then
			pos = p0 + o.vel * (t * self.k) + V(0, 0.5 * (o.grav or -50) * t * t, 0)
		elseif p0 and o.world then
			pos = p0
		else
			pos = if o.pos then o.pos else self:at(o.at, o.ground)
		end
		if o.shake and t < 0.25 then
			pos += RNG:NextUnitVector() * o.shake * (1 - t / 0.25)
		end
		p.CFrame = CFrame.new(pos)
	end, function()
		p = take("Block")
		if not p then
			return
		end
		p.Size = V(0.2, 0.2, 0.2)
		p0 = o.pos or self:at(o.at, o.ground)
		p.CFrame = CFrame.new(p0)
		local g = Instance.new("BillboardGui")
		g.LightInfluence = 0
		g.Brightness = o.bright or 1.4
		g.AlwaysOnTop = false
		g.MaxDistance = 400
		g.Size = UDim2.new(0.1, 0, 0.1, 0)
		local l: GuiObject
		if o.text then
			local tl = Instance.new("TextLabel")
			tl.Text = o.text
			tl.Font = Enum.Font.LuckiestGuy
			tl.TextScaled = true
			tl.TextColor3 = o.color or C.White
			tl.BackgroundTransparency = 1
			local st = Instance.new("UIStroke")
			st.Thickness = o.strokeW or 5
			st.Color = o.stroke or C.Void
			st.LineJoinMode = Enum.LineJoinMode.Round
			st.Parent = tl
			stroke = st
			l = tl
		else
			local il = Instance.new("ImageLabel")
			il.Image = o.image
			il.ImageColor3 = o.color or C.White
			il.BackgroundTransparency = 1
			l = il
		end
		l.Size = UDim2.fromScale(1, 1)
		l.Parent = g
		g.Parent = p
		bb, lbl = g, l
	end, function()
		give(p, "Block")
	end)
end

-- rider tint (Highlight): o = { fill, outline, a0 (fill transparency), fade, outlineA }
function Ctx:highlight(delay: number, dur: number, o)
	local m = self.rider
	if not (m and m.Parent) then
		return
	end
	local h: Highlight? = nil
	job(delay, dur, function(u)
		if h then
			h.FillTransparency = fadeA(u, o.a0 or 0.2, 1, o.fade or 0.4)
			h.OutlineTransparency = fadeA(u, o.outlineA or 0, 1, o.fade or 0.4)
		end
	end, function()
		local x = Instance.new("Highlight")
		x.Name = "FxCosHighlight"
		x.FillColor = o.fill or C.White
		x.OutlineColor = o.outline or C.White
		x.DepthMode = Enum.HighlightDepthMode.Occluded
		x.FillTransparency = o.a0 or 0.2
		x.Archivable = false
		x.Adornee = m
		x.Parent = m
		h = x
	end, function()
		if h then
			h:Destroy()
		end
	end)
end

-- short point light (lights the snow around the impact). o = { at, ground, pos, color, range, b }
function Ctx:light(delay: number, dur: number, o)
	local p: BasePart? = nil
	local l: PointLight? = nil
	job(delay, dur, function(u)
		if p and l then
			l.Brightness = (o.b or 4) * (1 - oQ(u))
			p.CFrame = CFrame.new(o.pos or self:at(o.at, o.ground))
		end
	end, function()
		p = take("Block")
		if p then
			p.Size = V(0.2, 0.2, 0.2)
			local x = Instance.new("PointLight")
			x.Color = o.color or C.White
			x.Range = (o.range or 20) * self.k
			x.Shadows = false
			x.Parent = p
			l = x
		end
	end, function()
		give(p, "Block")
	end)
end

-- local player only: a 0.18 s brightness/contrast pop (the «hit» frame)
local cc: ColorCorrectionEffect? = nil
function Ctx:punch(delay: number, amt: number)
	if not self.isLocal then
		return
	end
	job(delay, 0.2, function(u)
		if not (cc and cc.Parent) then
			cc = Lighting:FindFirstChild("FxCosPunch") :: ColorCorrectionEffect?
			if not cc then
				local x = Instance.new("ColorCorrectionEffect")
				x.Name = "FxCosPunch"
				x.Archivable = false
				x.Parent = Lighting
				cc = x
			end
		end
		local v = (1 - u) * (1 - u)
		cc.Brightness = amt * v
		cc.Contrast = amt * 0.8 * v
		cc.Saturation = amt * 0.6 * v
	end)
end

-- ── play ───────────────────────────────────────────────────────────────────────────────────────────────────────
FxShapes.Scripts = {} :: { [string]: (any) -> () }
local liveFx = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function playParticles(tpl: Instance, e)
	local ent = carrier(tpl)
	local tok = {}
	ent.owner = tok
	ent.part.CFrame = CFrame.new(e:base())
	for _, a in ent.atts do
		if a:GetAttribute("Flat") then
			a.CFrame = CFrame.new(0, e.g + 0.15, 0)
		else
			local lift = a:GetAttribute("Lift")
			a.CFrame = CFrame.new(0, (if type(lift) == "number" then lift else 0) * e.k, 0) * CFrame.Angles(0, RNG:NextNumber(0, TAU), 0)
		end
		for _, em in a:GetChildren() do
			if em:IsA("ParticleEmitter") then
				local base = ent.base[em]
				if base then
					em.Size = scaleSeq(base, e.k)
				end
				em.TimeScale = math.clamp(FxShapes.TimeScale, 0, 1)
				local n = em:GetAttribute("Emit") or 1
				if e.far and n > 2 then
					n = math.ceil(n / 2)
				end
				local d = em:GetAttribute("Delay")
				if type(d) == "number" and d > 0 then
					job(d, 0, noop, function()
						if em.Parent then
							em:Emit(n)
						end
					end)
				else
					em:Emit(n)
				end
			end
		end
	end
	job(0, tpl:GetAttribute("Life") or 2.5, function()
		if ent.owner == tok then
			ent.part.CFrame = CFrame.new(e:base())
		end
	end)
end

function FxShapes.Play(tpl: Instance, ctx)
	if typeof(tpl) ~= "Instance" or type(ctx) ~= "table" or typeof(ctx.pos) ~= "Vector3" then
		return
	end
	local follow = ctx.follow
	if typeof(follow) ~= "Instance" or not follow:IsA("BasePart") then
		follow = nil
	end
	local rider = ctx.rider
	local isLocal = ctx.isLocal
	if isLocal == nil then
		local lp = Players.LocalPlayer
		isLocal = lp ~= nil and rider ~= nil and lp.Character == rider and RunService:IsClient()
	end
	local cam = workspace.CurrentCamera
	local e = setmetatable({
		follow = follow,
		fofs = if follow then ctx.pos - follow.Position else Vector3.zero,
		last = ctx.pos,
		rider = rider,
		head = rider and rider:FindFirstChild("Head"),
		k = ctx.scale or 1,
		isLocal = isLocal,
		far = cam ~= nil and RunService:IsRunning() and (cam.CFrame.Position - ctx.pos).Magnitude > 110,
		g = -2.8,
	}, Ctx)
	local ignore = { holder() }
	for _, x in ctx.ignore or {} do
		table.insert(ignore, x)
	end
	if rider then
		table.insert(ignore, rider)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(ctx.pos + V(0, 1, 0), V(0, -16, 0), rayParams)
	if hit then
		e.g = hit.Position.Y - ctx.pos.Y
	end
	if FxPro.Has(tpl.Name) then -- v3: Landing / UberFx / CrashFinisher = FxPro recipes (no Part primitives)
		FxPro.Play(tpl.Name, e)
		return
	end
	playParticles(tpl, e)
	local s = FxShapes.Scripts[tpl.Name]
	if s and liveFx < FxShapes.MAX_FX then
		liveFx += 1
		job(tpl:GetAttribute("Life") or 2.5, 0, noop, function()
			liveFx -= 1
		end)
		local ok, err = pcall(s, e)
		if not ok then
			warn("[FxShapes] " .. tpl.Name, err)
		end
	end
end

function FxShapes.SetTimeScale(k: number)
	FxShapes.TimeScale = k
	FxPro.SetTimeScale(k)
	for _, c in carriers do
		for _, ent in c.list do
			for _, a in ent.atts do
				for _, em in a:GetChildren() do
					if em:IsA("ParticleEmitter") then
						em.TimeScale = math.clamp(k, 0, 1)
					end
				end
			end
		end
	end
end

function FxShapes.Prewarm(cosRoot: Instance?)
	pcall(FxPro.Prewarm)
	if cosRoot then
		for _, slot in { "Landing", "UberFx", "CrashFinisher" } do
			local sf = cosRoot:FindFirstChild(slot)
			for _, t in sf and sf:GetChildren() or {} do
				carrier(t)
			end
		end
	end
	local warm = {}
	for _, key in { "Sph", "Sph", "Sph", "Sph", "Sph", "Sph", "Cyl", "Cyl", "Cyl", "Block", "Block", "Block", "Block", "Block", "Block", "Wedge", "Wedge" } do
		local p = take(key)
		if p then
			table.insert(warm, { p, key })
		end
	end
	for _, w in warm do
		give(w[1], w[2])
	end
end

-- ══ SCRIPTS (per Id) ═════════════════════════════════════════════════════════════════════════════════════════════
-- Centre = rider root (Landing / Uber) or torso (CrashFinisher); e.g = snow offset (≈ −2.8); chase camera 10–14 studs
-- behind → main volumes 12–30 studs across, everything peaks within 0.15 s.
local S = FxShapes.Scripts
local NEON, FF, SMOOTH, ICE = Enum.Material.Neon, Enum.Material.ForceField, Enum.Material.SmoothPlastic, Enum.Material.Ice

-- LANDING ───────────────────────────────────────────────────────────────────────────────────────────────────────
-- Snow Bomb (Common): a snowball pops out of the snow under the board and bursts into flying snowballs + powder dome
S.LandPuff = function(e)
	e:punch(0, 0.12)
	e:shape(0, 0.14, { kind = "Sph", ground = true, s0 = V(11, 2, 11), s1 = V(13, 2.4, 13), color = C.White, a0 = 0, fade = 0.4 })
	e:shape(0, 0.12, { kind = "Sph", ground = true, at = V(0, 1.6, 0), s0 = V(4, 3.4, 4), s1 = V(7, 5.6, 7), ease = oB, color = C.Snow, mat = SMOOTH, a0 = 0, a1 = 0.3, fade = 0.85 })
	e:shards(0.1, { n = 11, kind = "Sph", ground = true, at = V(0, 2, 0), size = V(1.5, 1.5, 1.5), var = 0.45, color = C.Snow, mat = SMOOTH,
		speed = { 22, 34 }, up = { 0.5, 1.2 }, grav = -75, drag = 0.5, life = { 0.7, 0.95 }, spin = 6, floor = true })
	e:shape(0.06, 0.5, { kind = "Sph", ground = true, s0 = V(5, 3, 5), s1 = V(20, 8, 20), color = C.Frost, mat = FF, a0 = 0, fade = 0.25 })
	e:shape(0.02, 0.5, { kind = "Cyl", ground = true, at = V(0, 0.3, 0), s0 = V(1.4, 4, 4), s1 = V(0.6, 30, 30), color = C.White, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(0.04, 0.35, { kind = "Cyl", ground = true, at = V(0, 0.25, 0), s0 = V(0.3, 3, 3), s1 = V(0.15, 22, 22), color = C.Ice, a0 = 0.15, fade = 0.3 })
end
-- Star Slam (Uncommon): gold shock ring races out, a light beam shoots up, a fountain of big cartoon stars
S.LandStars = function(e)
	e:punch(0, 0.14)
	e:shape(0, 0.13, { kind = "Sph", ground = true, s0 = V(10, 2.4, 10), s1 = V(13, 2.6, 13), color = C.GoldHot, a0 = 0, fade = 0.4 })
	e:shape(0, 0.45, { kind = "Cyl", ground = true, at = V(0, 0.3, 0), s0 = V(0.45, 4, 4), s1 = V(0.2, 32, 32), color = C.Gold, a0 = 0, fade = 0.35 })
	e:shape(0.04, 0.5, { kind = "Cyl", ground = true, at = V(0, 0.35, 0), s0 = V(1.6, 3, 3), s1 = V(1, 24, 24), color = C.GoldHot, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(0, 0.4, { kind = "Cyl", ground = true, bottom = true, s0 = V(2, 5, 5), s1 = V(26, 0.8, 0.8), color = C.GoldHot, a0 = 0, fade = 0.3 })
	for i = 1, 8 do
		local yaw = i / 8 * TAU + RNG:NextNumber(-0.3, 0.3)
		local sp = RNG:NextNumber(10, 17)
		e:sprite(0.03, RNG:NextNumber(0.85, 1.05), { image = IMG.Star5, ground = true, at = V(0, 1.5, 0), s0 = Vector2.new(1, 1), s1 = Vector2.new(3.4, 3.4),
			popT = 0.15, vel = V(math.cos(yaw) * sp, RNG:NextNumber(26, 34), math.sin(yaw) * sp), grav = -62, spin = RNG:NextNumber(-360, 360),
			fade = 0.7, bright = 1.2 })
	end
	e:light(0, 0.4, { ground = true, at = V(0, 2, 0), color = C.Gold, range = 24, b = 5 })
end
-- Thunder Slam (Rare): electric dome + double ring, six lightning bolts stand up around the landing
S.LandShock = function(e)
	e:punch(0, 0.15)
	e:shape(0, 0.11, { kind = "Sph", ground = true, s0 = V(11, 2.4, 11), s1 = V(12, 2.6, 12), color = C.White, a0 = 0, fade = 0.4 })
	e:shape(0, 0.42, { kind = "Sph", ground = true, s0 = V(4, 3, 4), s1 = V(21, 10, 21), color = C.Cyan, mat = FF, a0 = 0, fade = 0.25 })
	e:shape(0, 0.36, { kind = "Cyl", ground = true, at = V(0, 0.3, 0), s0 = V(0.35, 4, 4), s1 = V(0.2, 34, 34), color = C.White, a0 = 0, fade = 0.35 })
	e:shape(0.1, 0.4, { kind = "Cyl", ground = true, at = V(0, 0.3, 0), s0 = V(1.3, 2, 2), s1 = V(0.8, 24, 24), color = C.Violet, mat = FF, a0 = 0, fade = 0.3 })
	for i = 1, 6 do
		local a = i / 6 * TAU
		e:sprite(0.02 + i * 0.025, 0.3, { image = IMG.BoltBig, ground = true, at = V(math.cos(a) * 7, 5.5, math.sin(a) * 7), s0 = Vector2.new(4, 11),
			s1 = Vector2.new(5, 12), popT = 0.05, color = C.Cyan, flicker = true, fade = 0.5, bright = 2 })
	end
	e:sprite(0, 0.22, { image = IMG.BoltBig, ground = true, at = V(0, 7, 0), s0 = Vector2.new(6, 15), s1 = Vector2.new(6, 15), popT = 0.01,
		color = C.White, flicker = true, fade = 0.4, bright = 2.5 })
	e:light(0, 0.35, { ground = true, at = V(0, 3, 0), color = C.Cyan, range = 26, b = 6 })
end
-- Meteor Crater (Epic): a fire column erupts, fire ring, glowing crater, flaming rocks fly out
S.LandMeteor = function(e)
	e:punch(0, 0.18)
	e:shape(0, 0.13, { kind = "Sph", ground = true, s0 = V(12, 3, 12), s1 = V(14, 3.4, 14), color = C.GoldHot, a0 = 0, fade = 0.4 })
	e:shape(0, 0.45, { kind = "Cyl", ground = true, bottom = true, s0 = V(3, 7, 7), s1 = V(26, 1.2, 1.2), color = C.Orange, a0 = 0, fade = 0.35 })
	e:shape(0, 0.5, { kind = "Cyl", ground = true, bottom = true, s0 = V(3, 10, 10), s1 = V(17, 3.5, 3.5), color = C.Fire, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(0.02, 0.5, { kind = "Cyl", ground = true, at = V(0, 0.35, 0), s0 = V(1.5, 4, 4), s1 = V(1, 32, 32), color = C.Orange, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(0, 1.4, { kind = "Cyl", ground = true, at = V(0, 0.12, 0), s0 = V(0.2, 9, 9), s1 = V(0.2, 11, 11), color = C.FireDeep, a0 = 0.1, fade = 0.45, world = true })
	e:shards(0.03, { n = 9, kind = "Block", ground = true, at = V(0, 1.5, 0), size = V(1.3, 1.1, 1.5), var = 0.5, color = C.Rock, mat = Enum.Material.Basalt,
		speed = { 20, 32 }, up = { 0.8, 1.5 }, grav = -80, life = { 0.8, 1 }, spin = 9, trail = ColorSequence.new(C.GoldHot, C.FireDeep), trailW = 0.8, trailLife = 0.3, floor = true })
	e:light(0, 0.55, { ground = true, at = V(0, 3, 0), color = C.Orange, range = 30, b = 7 })
end

-- UBER ──────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Frost Nova (Uncommon): implode, flash, eight ice crystals burst out of the body and shatter, frost ring
S.UberFrost = function(e)
	e:punch(0.08, 0.12)
	e:highlight(0, 0.8, { fill = C.Ice, outline = C.White, a0 = 0.15, fade = 0.35 })
	e:shape(0, 0.08, { kind = "Sph", s0 = V(11, 11, 11), s1 = V(2, 2, 2), ease = iQ, color = C.Ice, mat = FF, a0 = 0.2, a1 = 0.2, fade = 1 })
	e:shape(0.08, 0.13, { kind = "Sph", s0 = V(7, 7, 7), s1 = V(9.5, 9.5, 9.5), color = C.White, a0 = 0, fade = 0.4 })
	e:spikes(0.08, { n = 8, len = { 6, 8.5 }, w = { 1.1, 1.5 }, color = C.Frost, mat = ICE, a0 = 0.1, grow = 0.12, hold = 0.45, out = 0.12, tilt = { -0.5, 0.7 }, dist = 0.8,
		shatter = { n = 2, kind = "Wedge", size = V(0.5, 1.2, 1), color = C.Frost, mat = ICE, speed = { 12, 20 }, grav = -40, life = { 0.4, 0.6 }, spin = 12 } })
	e:shape(0.08, 0.45, { kind = "Cyl", s0 = V(1, 4, 4), s1 = V(0.6, 28, 28), color = C.Ice, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(0.08, 0.4, { kind = "Sph", s0 = V(3, 3, 3), s1 = V(16, 16, 16), color = C.IceDeep, mat = FF, a0 = 0.15, fade = 0.25 })
end
-- Supernova (Rare): gold flash, twelve sun rays shoot out, two spinning halo rings
S.UberSparks = function(e)
	e:punch(0, 0.12)
	e:highlight(0, 0.6, { fill = C.Gold, outline = C.White, a0 = 0.25, fade = 0.3 })
	e:shape(0, 0.13, { kind = "Sph", s0 = V(8, 8, 8), s1 = V(10.5, 10.5, 10.5), color = C.GoldHot, a0 = 0, fade = 0.4 })
	e:spikes(0, { n = 12, len = { 10, 15 }, w = { 0.35, 0.5 }, color = C.GoldHot, grow = 0.08, hold = 0.08, out = 0.25, tilt = { -0.6, 0.8 }, dist = 1.5, thin = true })
	e:shape(0.02, 0.75, { kind = "Cyl", rot = CFrame.Angles(math.rad(35), 0, 0) * ROT_UP, s0 = V(0.8, 6, 6), s1 = V(0.5, 15, 15), spin = 7, color = C.Gold, mat = FF, a0 = 0, fade = 0.5 })
	e:shape(0.02, 0.75, { kind = "Cyl", rot = CFrame.Angles(math.rad(-35), 0, 0) * ROT_UP, s0 = V(0.8, 5, 5), s1 = V(0.5, 13, 13), spin = -7, color = C.Orange, mat = FF, a0 = 0, fade = 0.5 })
	e:shape(0, 0.35, { kind = "Sph", s0 = V(3, 3, 3), s1 = V(15, 15, 15), color = C.GoldHot, mat = FF, a0 = 0, fade = 0.3 })
	e:light(0, 0.4, { color = C.Gold, range = 26, b = 5 })
end
-- Phoenix Spiral (Epic): three fireballs spiral out of the body with fire trails, fire dome + ring
S.UberFlames = function(e)
	e:punch(0, 0.13)
	e:highlight(0, 0.7, { fill = C.Orange, outline = C.GoldHot, a0 = 0.25, fade = 0.35 })
	e:shape(0, 0.13, { kind = "Sph", s0 = V(8, 8, 8), s1 = V(11, 11, 11), color = C.Orange, a0 = 0, fade = 0.4 })
	e:orbit(0.02, 0.8, { n = 3, r0 = 2, r1 = 10, h0 = -3, h1 = 7, turns = 1.4, size = 2, color = C.GoldHot, trail = cs(C.GoldHot, C.Orange, C.FireDeep), trailW = 1.8, trailLife = 0.4 })
	e:shape(0, 0.45, { kind = "Sph", s0 = V(3, 3, 3), s1 = V(16, 16, 16), color = C.Fire, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(0.03, 0.45, { kind = "Cyl", s0 = V(1.2, 4, 4), s1 = V(0.7, 26, 26), color = C.Orange, mat = FF, a0 = 0, fade = 0.3 })
	e:light(0, 0.5, { color = C.Orange, range = 26, b = 5 })
end
-- Black Hole (Legendary): a void sphere with a spinning accretion disk sucks stars in, collapses, then explodes violet
S.UberGalaxy = function(e)
	local T = 0.62 -- collapse → release
	e:highlight(0, T + 0.5, { fill = C.Violet, outline = C.Pink, a0 = 0.3, fade = 0.6 })
	e:shape(0, 0.12, { kind = "Sph", s0 = V(0.5, 0.5, 0.5), s1 = V(5.5, 5.5, 5.5), ease = oB, color = C.Void, mat = SMOOTH, a0 = 0, a1 = 0, fade = 1 })
	e:shape(0.12, T - 0.12, { kind = "Sph", s0 = V(5.5, 5.5, 5.5), s1 = V(0.3, 0.3, 0.3), ease = iC, color = C.Void, mat = SMOOTH, a0 = 0, a1 = 0, fade = 1 })
	e:shape(0, T, { kind = "Sph", s0 = V(8, 8, 8), s1 = V(0.5, 0.5, 0.5), ease = iC, color = C.Violet, mat = FF, a0 = 0, a1 = 0.2, fade = 0.9 })
	local tilt = CFrame.Angles(math.rad(22), 0, math.rad(8)) * ROT_UP
	e:shape(0, T, { kind = "Cyl", rot = tilt, s0 = V(0.6, 6, 6), s1 = V(0.6, 15, 15), spin = 9, color = C.Pink, mat = FF, a0 = 0, a1 = 0.5, fade = 0.85 })
	e:shape(0, T, { kind = "Cyl", rot = tilt, s0 = V(0.15, 4, 4), s1 = V(0.12, 11, 11), spin = -12, color = C.Violet, a0 = 0.2, a1 = 0.6, fade = 0.85 })
	e:orbit(0, T, { n = 5, r0 = 9, r1 = 0.5, h0 = 1.5, h1 = 0, turns = 1.6, ease = iQ, size = 0.8, color = C.White, trail = cs(C.White, C.Pink, C.Violet), trailW = 0.8, trailLife = 0.3, fade = 0.95 })
	-- release
	e:punch(T, 0.2)
	e:shape(T, 0.15, { kind = "Sph", s0 = V(5, 5, 5), s1 = V(13, 13, 13), color = C.White, a0 = 0, fade = 0.4 })
	e:shape(T, 0.5, { kind = "Sph", s0 = V(4, 4, 4), s1 = V(24, 24, 24), color = C.Violet, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(T, 0.42, { kind = "Cyl", s0 = V(0.4, 4, 4), s1 = V(0.2, 34, 34), color = C.Pink, a0 = 0, fade = 0.35 })
	e:spikes(T, { n = 10, len = { 11, 15 }, w = { 0.35, 0.5 }, color = C.White, grow = 0.07, hold = 0.06, out = 0.25, tilt = { -0.7, 0.8 }, dist = 1.5, thin = true })
	e:light(T, 0.5, { color = C.Violet, range = 30, b = 6 })
end

-- CRASH FINISHER ─────────────────────────────────────────────────────────────────────────────────────────────────
-- Balloon Pop (Uncommon): a huge pink balloon inflates out of the body, wobbles… POP! confetti cannon + «POP!»
S.FinConfetti = function(e)
	local T = 0.62
	e:shape(0, T, { kind = "Sph", at = V(0, 2.5, 0), s0 = V(1.5, 1.7, 1.5), s1 = V(9, 10.5, 9), ease = wob, rise = V(0, 2, 0), color = C.Balloon, mat = SMOOTH, refl = 0.2, a0 = 0, a1 = 0, fade = 1 })
	e:shape(0, T, { kind = "Sph", at = V(-1.8, 5.2, -1.8), s0 = V(0.3, 0.5, 0.3), s1 = V(1.6, 2.6, 1.6), ease = wob, rise = V(0, 2, 0), color = C.White, a0 = 0.15, a1 = 0.15, fade = 1 })
	e:shape(0, T, { kind = "Sph", at = V(0, -2.7, 0), s0 = V(0.4, 0.4, 0.4), s1 = V(1.1, 1.1, 1.1), color = C.Balloon, mat = SMOOTH, a0 = 0, a1 = 0, fade = 1 })
	-- POP
	e:punch(T, 0.2)
	e:shape(T, 0.13, { kind = "Sph", at = V(0, 4.5, 0), s0 = V(9, 9, 9), s1 = V(15, 15, 15), color = C.White, a0 = 0, fade = 0.35 })
	e:shape(T, 0.45, { kind = "Cyl", at = V(0, 4.5, 0), s0 = V(0.8, 6, 6), s1 = V(0.4, 30, 30), color = C.Pink, mat = FF, a0 = 0, fade = 0.3 })
	e:shards(T, { n = 9, kind = "Wedge", at = V(0, 4.5, 0), size = V(0.25, 1.8, 1.4), var = 0.4, color = C.Balloon, mat = SMOOTH, speed = { 26, 40 }, up = { -0.3, 1 }, grav = -45, drag = 1.2, life = { 0.7, 0.9 }, spin = 12 })
	e:sprite(T, 1.25, { text = "POP!", at = V(0, 9.5, 0), s0 = Vector2.new(3, 1.6), s1 = Vector2.new(12, 6), popT = 0.2, rot = -8, color = C.GoldHot, stroke = C.Balloon, strokeW = 6, fade = 0.7, shake = 0.5, bright = 1.3 })
end
-- K.O. Stars (Rare): comic flash, «K.O.!» slams onto the body, cartoon stars circle the head
S.FinSkull = function(e)
	e:punch(0, 0.2)
	e:shape(0, 0.11, { kind = "Sph", s0 = V(7, 7, 7), s1 = V(9, 9, 9), color = C.White, a0 = 0, fade = 0.4 })
	e:sprite(0, 0.3, { image = IMG.Burst, s0 = Vector2.new(5, 5), s1 = Vector2.new(17, 17), popT = 0.12, ease = oC, color = C.GoldHot, spin = 120, fade = 0.3, bright = 2 })
	e:sprite(0.04, 1.7, { text = "K.O.!", at = V(0, 6.5, 0), s0 = Vector2.new(30, 14), s1 = Vector2.new(13, 6), popT = 0.14, ease = oC, rot = -10, color = rgb(255, 222, 60), stroke = C.Red, strokeW = 7, fade = 0.8, shake = 0.6, bright = 1.3 })
	e:shape(0, 0.4, { kind = "Cyl", s0 = V(1, 4, 4), s1 = V(0.6, 24, 24), color = C.Gold, mat = FF, a0 = 0, fade = 0.3 })
	local head = e.head
	for i = 1, 5 do
		e:sprite(0.08, 3, { image = IMG.Star5, s0 = Vector2.new(0.5, 0.5), s1 = Vector2.new(1.9, 1.9), popT = 0.2, spin = 200, fade = 0.85, bright = 1.2,
			orbit = { part = head or e.follow, r = 2.4, h = 1.6, w = 7, ph = i / 5 * TAU } })
	end
	for i = 1, 6 do
		local yaw = i / 6 * TAU
		e:sprite(0.02, 0.8, { image = IMG.Star5, s0 = Vector2.new(1, 1), s1 = Vector2.new(2.6, 2.6), popT = 0.12, vel = V(math.cos(yaw) * 16, 18, math.sin(yaw) * 16), grav = -45,
			spin = 300, fade = 0.6 })
	end
end
-- Firework Rocket (Epic): a rocket blasts out of the body, corkscrews 34 studs up and bursts into a firework
S.FinExplosion = function(e)
	local T, H = 0.85, 34
	e:punch(0, 0.15)
	e:shape(0, 0.12, { kind = "Sph", s0 = V(6, 6, 6), s1 = V(8.5, 8.5, 8.5), color = C.GoldHot, a0 = 0, fade = 0.4 })
	local p0 = e:at()
	local parts = {}
	local apex = p0 + V(0, H * e.k, 0)
	e:job(0, T, function(u)
		if not parts.body then
			return
		end
		local y = iQ(u) * H * e.k
		local r = 1.4 * (1 - u) * e.k
		local th = u * TAU * 2.2
		local pos = p0 + V(math.cos(th) * r, y, math.sin(th) * r)
		local cf = CFrame.new(pos) * CFrame.Angles(math.sin(th) * 0.25, 0, math.cos(th) * 0.25)
		parts.body.CFrame = cf * ROT_UP
		parts.nose.CFrame = cf * CFrame.new(0, 1.8 * e.k, 0)
		parts.fin1.CFrame = cf * CFrame.new(0, -1.1 * e.k, 0)
		parts.fin2.CFrame = cf * CFrame.new(0, -1.1 * e.k, 0) * CFrame.Angles(0, math.pi / 2, 0)
	end, function()
		parts.body = take("Cyl")
		parts.nose = take("Sph")
		parts.fin1 = take("Block")
		parts.fin2 = take("Block")
		if not (parts.body and parts.nose and parts.fin1 and parts.fin2) then
			parts.body = nil
			return
		end
		local k = e.k
		parts.body.Size, parts.body.Color, parts.body.Material, parts.body.Transparency = V(3, 1.1, 1.1) * k, C.Red, SMOOTH, 0
		parts.nose.Size, parts.nose.Color, parts.nose.Material, parts.nose.Transparency = V(1.1, 1.6, 1.1) * k, C.White, SMOOTH, 0
		parts.fin1.Size, parts.fin1.Color, parts.fin1.Material, parts.fin1.Transparency = V(2, 1.1, 0.15) * k, C.Gold, SMOOTH, 0
		parts.fin2.Size, parts.fin2.Color, parts.fin2.Material, parts.fin2.Transparency = V(2, 1.1, 0.15) * k, C.Gold, SMOOTH, 0
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = V(-1.5 * k, 0, 0.7 * k), V(-1.5 * k, 0, -0.7 * k)
		a0.Parent, a1.Parent = parts.body, parts.body
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.FaceCamera, tr.LightEmission, tr.LightInfluence, tr.Lifetime = true, 1, 0, 0.5
		tr.Color = cs(C.White, C.GoldHot, C.Orange, C.FireDeep)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3), NumberSequenceKeypoint.new(1, 0.2) })
		tr.Parent = parts.body
		local pe = Instance.new("ParticleEmitter")
		pe.Texture, pe.Rate, pe.LightEmission, pe.LightInfluence = IMG.Dot, 70, 1, 0
		pe.Lifetime, pe.Speed, pe.SpreadAngle, pe.Drag = NumberRange.new(0.3, 0.5), NumberRange.new(3, 7), Vector2.new(30, 30), 3
		pe.EmissionDirection = Enum.NormalId.Left
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 * k), NumberSequenceKeypoint.new(1, 0) })
		pe.Color = cs(C.GoldHot, C.Orange)
		pe.Parent = a0
	end, function()
		give(parts.body, "Cyl")
		give(parts.nose, "Sph")
		give(parts.fin1, "Block")
		give(parts.fin2, "Block")
	end)
	-- burst
	e:shape(T, 0.15, { kind = "Sph", pos = apex, s0 = V(6, 6, 6), s1 = V(16, 16, 16), color = C.White, a0 = 0, fade = 0.35 })
	e:shape(T, 0.5, { kind = "Cyl", pos = apex, s0 = V(0.6, 6, 6), s1 = V(0.3, 34, 34), color = C.Gold, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(T, 0.45, { kind = "Cyl", pos = apex, rot = CFrame.Angles(math.rad(70), 0, 0) * ROT_UP, s0 = V(0.3, 5, 5), s1 = V(0.2, 26, 26), color = C.Pink, a0 = 0, fade = 0.3 })
	e:shards(T, { n = 28, kind = "Sph", pos = apex, size = V(0.8, 0.8, 0.8), var = 0.2, colors = { C.Pink, C.Gold, C.Cyan, C.Lime, C.Violet, C.White },
		speed = { 30, 40 }, up = { -1, 1 }, grav = -16, drag = 1.6, life = { 1.1, 1.4 }, spin = 0, trail = true, trailW = 0.6, trailLife = 0.45 })
	e:shards(T + 0.25, { n = 14, kind = "Sph", pos = apex, size = V(0.45, 0.45, 0.45), var = 0.3, color = C.GoldHot, speed = { 8, 14 }, up = { -1, 1 }, grav = -9, drag = 1,
		life = { 1, 1.4 }, spin = 0 })
	e:light(T, 0.6, { pos = apex, color = C.Gold, range = 45, b = 8 })
	e:punch(T, 0.12)
end
-- Ice Statue (Legendary): the body flash-freezes inside ice crystals, holds a beat… and shatters into ice shards
S.FinLightning = function(e)
	local T = 0.95
	e:punch(0, 0.2)
	e:highlight(0, T + 0.12, { fill = C.Frost, outline = C.White, a0 = 0.05, fade = 0.88 })
	e:shape(0, 0.12, { kind = "Sph", s0 = V(7, 7, 7), s1 = V(9.5, 9.5, 9.5), color = C.White, a0 = 0, fade = 0.4 })
	e:shape(0, T, { kind = "Sph", s0 = V(4, 4, 4), s1 = V(9, 9, 9), color = C.Frost, mat = FF, a0 = 0.25, fade = 0.6 })
	e:spikes(0.02, { n = 11, len = { 4.5, 7 }, w = { 1.2, 1.8 }, color = C.Frost, mat = ICE, a0 = 0.15, grow = 0.14, hold = T - 0.18, out = 0.04, tilt = { -0.4, 1.3 }, dist = -0.6,
		stagger = 0.1, shatter = { n = 2, kind = "Wedge", size = V(0.6, 1.6, 1.2), var = 0.4, color = C.Frost, mat = ICE, speed = { 24, 38 }, up = { -0.2, 1 }, grav = -70,
			life = { 0.8, 1 }, spin = 12, floor = true } })
	e:shape(0, T, { kind = "Cyl", ground = true, at = V(0, 0.2, 0), s0 = V(0.4, 3, 3), s1 = V(0.4, 12, 12), color = C.Ice, mat = FF, a0 = 0.1, fade = 0.7 })
	-- shatter
	e:punch(T, 0.22)
	e:shape(T, 0.13, { kind = "Sph", s0 = V(6, 6, 6), s1 = V(13, 13, 13), color = C.White, a0 = 0, fade = 0.35 })
	e:shape(T, 0.45, { kind = "Cyl", s0 = V(1, 4, 4), s1 = V(0.6, 32, 32), color = C.Ice, mat = FF, a0 = 0, fade = 0.3 })
	e:shape(T, 0.35, { kind = "Cyl", s0 = V(0.25, 3, 3), s1 = V(0.15, 22, 22), color = C.White, a0 = 0.1, fade = 0.3 })
	e:shards(T, { n = 10, kind = "Wedge", size = V(0.4, 1.3, 1), var = 0.4, color = C.Ice, mat = ICE, speed = { 26, 40 }, up = { -0.2, 1 }, grav = -70, life = { 0.8, 1 }, spin = 12, floor = true })
	e:light(T, 0.45, { color = C.Ice, range = 26, b = 6 })
end

return FxShapes
