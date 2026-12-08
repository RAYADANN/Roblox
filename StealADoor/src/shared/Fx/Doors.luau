--!strict
-- Fx/Doors (vfx v1): «жизнь» дверей-врат + портал.
--   Idle (все двери: конвейер, база, витрины): Float_* парят (синус, сдвиг фазы; Epic — кубы крутятся, Mythic —
--   корона «дышит», осколки 5–8 по орбите), Sun крутится вокруг SunCenter, Halo — вокруг вертикали,
--   Glow_* пульсируют (Glow_Lantern мерцает как огонь). Створки НЕ трогаем (coder-core DoorAnim).
--   Open (Fx.DoorOpen): вихрь портала в Portal + свет на пол + кольцо/искры/пыль; Close — схлопывание.
-- Двигаем только локально (.CFrame на заякоренных частях; приваренные *_Glow едут следом).
local Lib = require(script.Parent:WaitForChild("Lib"))
local Portal = require(script.Parent:WaitForChild("Portal"))

local Doors = {}

Doors.FAR = 220 -- дальше камеры idle-анимация стоит

type Float = { part: BasePart, off: CFrame, phase: number, mode: string, period: number }
type Glow = { part: BasePart, base: number, phase: number, flicker: boolean, rim: boolean }
type Rec = {
	model: Model,
	rarity: string,
	floats: { Float },
	spin: { part: BasePart, off: CFrame, center: CFrame, axis: Vector3, speed: number }?,
	glows: { Glow },
	portal: Portal.Handle?,
	open: boolean,
	paused: boolean,
	spread: number, -- 0..1: Mythic-корона разлетается шире, пока дверь открыта
}

local recs: { [Model]: Rec } = {}
local statics: { Portal.Handle } = {}

-- постоянный вихрь на любой плоскости (порталы на концах конвейера: Lobby.Ends.*.PortalCurtain)
function Doors.StaticPortal(part: BasePart, forward: Vector3, color: Color3, tier: number?)
	if part:FindFirstChild("FxPortal") then
		return
	end
	local h = Portal.new(part, forward, color, nil, tier or 3)
	Portal.Set(h, 1, 0.8)
	table.insert(statics, h)
end

local function rarityOf(model: Model): string
	local r = model:GetAttribute("Rarity")
	return if type(r) == "string" then r else "Common"
end

local function isNeon(p: BasePart): boolean
	return p.Material == Enum.Material.Neon
end

function Doors.Track(model: any): Rec?
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end
	local existing = recs[model]
	if existing then
		return existing
	end
	local pivot = model:GetPivot()
	local rarity = rarityOf(model)
	local rec: Rec = {
		model = model,
		rarity = rarity,
		floats = {},
		spin = nil,
		glows = {},
		portal = nil,
		open = false,
		paused = false,
		spread = 0,
	}
	local seed = math.random() * 10
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		local name = d.Name
		local n = tonumber(name:match("^Float_(%d+)$"))
		if n then
			local mode = "bob"
			if rarity == "Epic" then
				mode = "spin"
			elseif rarity == "Mythic" then
				mode = if n <= 4 then "crown" else "orbit"
			end
			table.insert(rec.floats, {
				part = d,
				off = pivot:ToObjectSpace(d.CFrame),
				phase = seed + n * 1.31,
				mode = mode,
				period = 2.2 + (n % 3) * 0.35,
			})
		elseif name == "Sun" or name == "Halo" then
			local att = d:FindFirstChild(if name == "Sun" then "SunCenter" else "HaloCenter")
			local c = if att and att:IsA("Attachment") then att.WorldCFrame else d.CFrame
			-- Sun — диск лицом вперёд: ось = LookVector модели; Halo — вокруг вертикали
			local axisWorld = if name == "Sun" then pivot.LookVector else pivot.UpVector
			rec.spin = {
				part = d,
				off = pivot:ToObjectSpace(d.CFrame),
				center = pivot:ToObjectSpace(CFrame.new(c.Position)),
				axis = pivot:VectorToObjectSpace(axisWorld),
				speed = if name == "Sun" then math.rad(14) else math.rad(30),
			}
		elseif name:match("^Glow_") and isNeon(d) and not name:match("^Glow_Leaf") and name ~= "Glow_Sun" then
			table.insert(rec.glows, {
				part = d,
				base = d.Transparency,
				phase = seed + #rec.glows * 0.9,
				flicker = name == "Glow_Lantern" or name == "Glow_Gem",
				rim = name == "Glow_Rim",
			})
		end
	end
	recs[model] = rec
	return rec
end

function Doors.Untrack(model: Model)
	local rec = recs[model]
	if rec then
		if rec.portal then
			Portal.Destroy(rec.portal)
		end
		recs[model] = nil
	end
end

function Doors.SetPaused(model: Model, paused: boolean)
	local rec = recs[model]
	if rec then
		rec.paused = paused
	end
end

local function portalPart(model: Model): (BasePart?, Attachment?)
	local p = model:FindFirstChild("Portal", true)
	if p and p:IsA("BasePart") then
		local c = p:FindFirstChild("PortalCenter")
		return p, if c and c:IsA("Attachment") then c else nil
	end
	return nil, nil
end

-- центр проёма (мировые координаты) и «вперёд»
function Doors.PortalCenter(model: Model): (Vector3, Vector3)
	local pivot = model:GetPivot()
	local p, c = portalPart(model)
	if c then
		return c.WorldPosition, pivot.LookVector
	elseif p then
		return p.Position, pivot.LookVector
	end
	return pivot.Position + Vector3.new(0, 5, 0), pivot.LookVector
end

-- Открытие у базы: вихрь (раскрывается вместе со створками), вспышка, кольцо, искры, пыль, свет, лёгкий шейк
function Doors.Open(model: any, silent: boolean?)
	local rec = Doors.Track(model)
	if not rec or rec.open then
		return
	end
	rec.open = true
	local color = Lib.Color(rec.rarity)
	local tier = Lib.Tier(rec.rarity)
	local p, c = portalPart(rec.model)
	if p then
		local h = Portal.new(p, rec.model:GetPivot().LookVector, color, c, tier)
		Portal.Set(h, 1, 0.65, 0.12)
		rec.portal = h
	end
	if silent then
		return
	end
	local center, fwd = Doors.PortalCenter(rec.model)
	local ground = rec.model:GetPivot().Position + fwd * 3
	task.delay(0.12, function()
		Lib.Play("DoorOpen", center + fwd * 0.6, {
			color = color,
			dir = fwd,
			ground = Lib.Ground(ground, { rec.model :: Instance }),
			scale = 0.85 + tier * 0.06,
			count = 0.8 + tier * 0.1,
		})
		Lib.Light(center + fwd * 2, color, 28, 6, 0.7)
		Lib.Shake(0.22 + tier * 0.03, 0.3, center)
	end)
end

function Doors.Close(model: any)
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return
	end
	local rec = recs[model]
	local rarity = if rec then rec.rarity else rarityOf(model)
	local color = Lib.Color(rarity)
	if rec then
		rec.open = false
		if rec.portal then
			Portal.Set(rec.portal, 0, 0.3)
		end
	end
	local center, fwd = Doors.PortalCenter(model)
	task.delay(0.22, function()
		Lib.Play("DoorClose", center, { color = color, dir = fwd })
	end)
end

local TAU = math.pi * 2

function Doors.Step(now: number)
	local cam = Lib.CamPos()
	for i = #statics, 1, -1 do
		local h = statics[i]
		if not h.part.Parent then
			Portal.Destroy(h)
			table.remove(statics, i)
		elseif not cam or (h.part.Position - cam).Magnitude < 400 then
			Portal.Update(h, now)
		end
	end
	for model, rec in recs do
		if not model.Parent then
			Doors.Untrack(model)
			continue
		end
		if rec.portal then
			Portal.Update(rec.portal, now)
		end
		if rec.paused then
			continue
		end
		local pivot = model:GetPivot()
		if cam and (pivot.Position - cam).Magnitude > Doors.FAR then
			continue
		end
		rec.spread += ((if rec.open then 1 else 0) - rec.spread) * 0.06
		for _, f in rec.floats do
			if not f.part.Parent then
				continue
			end
			local s = math.sin(now * TAU / f.period + f.phase)
			local cf: CFrame
			if f.mode == "spin" then
				cf = pivot * f.off * CFrame.new(0, s * 0.22, 0) * CFrame.Angles(0, now * 0.9 + f.phase, 0)
			elseif f.mode == "crown" then
				-- корона дышит вверх-вниз и, пока портал открыт, расходится от центра
				local o = f.off.Position
				local outward = Vector3.new(o.X, math.max(o.Y - 9, 0), 0)
				local push = if outward.Magnitude > 0.1 then outward.Unit * (0.55 * rec.spread) else Vector3.zero
				cf = pivot * CFrame.new(push + Vector3.new(0, s * 0.3 + 0.35 * rec.spread, 0)) * f.off
			elseif f.mode == "orbit" then
				local a = now * 0.8 + f.phase
				cf = pivot * CFrame.new(math.cos(a) * 0.6, math.sin(a) * 0.45, 0) * f.off * CFrame.Angles(a, a * 0.6, 0)
			else
				cf = pivot * f.off * CFrame.new(0, s * 0.25, 0) * CFrame.Angles(0, s * 0.08, 0)
			end
			f.part.CFrame = cf
		end
		local sp = rec.spin
		if sp and sp.part.Parent then
			local rot = CFrame.fromAxisAngle(sp.axis, now * sp.speed)
			sp.part.CFrame = pivot * sp.center * rot * sp.center:Inverse() * sp.off
		end
		for _, g in rec.glows do
			local w: number
			if g.flicker then
				w = 0.5 + 0.5 * math.noise(now * 3.2, g.phase)
				w = math.clamp(w, 0, 1) * 0.35
			else
				w = (0.5 + 0.5 * math.sin(now * 1.7 + g.phase)) * (if g.rim and rec.open then 0.12 else 0.3)
			end
			g.part.Transparency = math.clamp(g.base + w, 0, 0.9)
		end
	end
end

function Doors.Count(): number
	local n = 0
	for _ in recs do
		n += 1
	end
	return n
end

return Doors
