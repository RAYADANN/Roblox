--!strict
-- Fx/Lootbox (vfx v1): лутбокс.
--   Idle: «дыхание» масштабом 1.00↔1.03 (1.6 с), Glow_* пульс, блёстки и мотыльки цвета редкости (Loop.Lootbox),
--   крышка подпрыгивает раз в ~3 с, Float_* по орбите, Halo крутится (только не на пьедестале: та коробка
--   становится Held — её сварку не трогаем). На пьедестале — свой PointLight.
--   Held (атрибут Held / модель HeldItem): шлейф Trail + искорки, без масштаба.
--   Charge (лутбокс на базе, последние 2.2 с до ReadyAt): тряска нарастает, частицы стягиваются, свет растёт,
--   за 0.2 с крышка распахивается и бьёт вспышка; дальше раскрытие питомца — Fx.Unpack (по смене модели в слоте).
local Lib = require(script.Parent:WaitForChild("Lib"))

local Lootbox = {}

Lootbox.FAR = 140
Lootbox.CHARGE = 2.2

type Part = BasePart
type Rec = {
	model: Model,
	kind: string, -- "pedestal" | "base" | "showcase" | "held"
	color: Color3,
	tier: number,
	pivot: CFrame, -- исходный pivot (масштаб 1)
	glows: { { part: Part, base: number, phase: number } },
	aura: { Instance },
	held: { Instance },
	charge: { Instance },
	light: PointLight?,
	lid: { part: Part, weld: WeldConstraint?, hinge: CFrame, off: CFrame, sign: number }?,
	orbit: { { part: Part, weld: WeldConstraint?, off: CFrame, phase: number } },
	halo: { part: Part, weld: WeldConstraint?, off: CFrame }?,
	center: CFrame, -- центр коробки относительно pivot
	phase: number,
	lidT: number, -- время последнего подскока крышки
	lidAngle: number,
	charging: boolean,
	popped: boolean,
	auraOn: boolean,
	heldOn: boolean,
}

local recs: { [Model]: Rec } = {}

local function rarityOf(m: Model): string
	local r = m:GetAttribute("Door")
	if type(r) ~= "string" then
		r = m:GetAttribute("Rarity")
	end
	return if type(r) == "string" then r else "Common"
end

local function weldOf(model: Model, part: Part): WeldConstraint?
	for _, w in model:GetDescendants() do
		if w:IsA("WeldConstraint") and (w.Part0 == part or w.Part1 == part) and w.Name ~= "CarryWeld" then
			local other = if w.Part0 == part then w.Part1 else w.Part0
			if other and other.Name == "Body" then
				return w
			end
		end
	end
	return nil
end

function Lootbox.Track(model: any, kind: string): Rec?
	if typeof(model) ~= "Instance" or not model:IsA("Model") then
		return nil
	end
	local ex = recs[model]
	if ex then
		ex.kind = kind
		return ex
	end
	local pp = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not pp then
		return nil
	end
	local rarity = rarityOf(model)
	local pivot = model:GetPivot()
	local bcf, bsize = model:GetBoundingBox()
	local rec: Rec = {
		model = model,
		kind = kind,
		color = Lib.Color(rarity),
		tier = Lib.Tier(rarity),
		pivot = pivot,
		glows = {},
		aura = {},
		held = {},
		charge = {},
		light = nil,
		lid = nil,
		orbit = {},
		halo = nil,
		center = pivot:ToObjectSpace(bcf),
		phase = math.random() * 6,
		lidT = os.clock() + math.random() * 3,
		lidAngle = 0,
		charging = false,
		popped = false,
		auraOn = false,
		heldOn = false,
	}
	local animParts = kind ~= "pedestal" and kind ~= "held"
	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") then
			continue
		end
		if d.Name:match("^Glow_") and d.Material == Enum.Material.Neon then
			table.insert(rec.glows, { part = d, base = d.Transparency, phase = #rec.glows * 0.8 })
		elseif animParts and d.Name == "Lid" then
			local h = d:FindFirstChild("LidHinge") or pp:FindFirstChild("LidHinge")
			if h and h:IsA("Attachment") then
				local hinge = CFrame.new(h.WorldPosition) * pivot.Rotation
				-- знак: крышка должна подниматься (центр крышки выше после поворота)
				local test = hinge * CFrame.Angles(math.rad(60), 0, 0) * hinge:ToObjectSpace(d.CFrame)
				local sign = if test.Position.Y > d.Position.Y then 1 else -1
				rec.lid = { part = d, weld = weldOf(model, d), hinge = pivot:ToObjectSpace(hinge), off = hinge:ToObjectSpace(d.CFrame), sign = sign }
			end
		elseif animParts and d.Name:match("^Float_%d+$") then
			table.insert(rec.orbit, { part = d, weld = weldOf(model, d), off = pivot:ToObjectSpace(d.CFrame), phase = #rec.orbit * 1.57 })
		elseif animParts and d.Name == "Halo" then
			rec.halo = { part = d, weld = weldOf(model, d), off = pivot:ToObjectSpace(d.CFrame) }
		end
	end
	-- аура: держатель по габариту коробки
	local aura = Lib.Loop("Lootbox", pp, rec.color)
	for _, n in aura do
		if n:IsA("BasePart") then
			n.Size = bsize + Vector3.new(0.8, 0.8, 0.8)
			n.CFrame = bcf
		end
	end
	rec.aura = aura
	if kind == "pedestal" or kind == "showcase" then
		local l = Instance.new("PointLight")
		l.Name = "FxBoxLight"
		l.Color = rec.color
		l.Range = 10
		l.Brightness = 1.2
		l.Shadows = false
		l.Parent = pp
		rec.light = l
	end
	recs[model] = rec
	return rec
end

local function release(rec: Rec)
	-- вернуть сварку частям, которые мы двигали (на случай, если коробку унесут)
	local pivot = rec.model:GetPivot()
	if rec.lid and rec.lid.weld and rec.lid.part.Parent then
		rec.lid.part.CFrame = pivot * rec.lid.hinge * rec.lid.off
		rec.lid.weld.Enabled = true
	end
	for _, o in rec.orbit do
		if o.weld and o.part.Parent then
			o.part.CFrame = pivot * o.off
			o.weld.Enabled = true
		end
	end
	if rec.halo and rec.halo.weld and rec.halo.part.Parent then
		rec.halo.part.CFrame = pivot * rec.halo.off
		rec.halo.weld.Enabled = true
	end
end

function Lootbox.Untrack(model: Model)
	local rec = recs[model]
	if not rec then
		return
	end
	recs[model] = nil
	for _, n in rec.aura do
		n:Destroy()
	end
	for _, n in rec.held do
		n:Destroy()
	end
	for _, n in rec.charge do
		n:Destroy()
	end
	if rec.light then
		rec.light:Destroy()
	end
	if model.Parent then
		release(rec)
	end
end

local function setHeld(rec: Rec, on: boolean)
	if on == rec.heldOn then
		return
	end
	rec.heldOn = on
	if on and #rec.held == 0 then
		local pp = rec.model.PrimaryPart or rec.model:FindFirstChildWhichIsA("BasePart", true)
		if pp then
			local _, size = rec.model:GetBoundingBox()
			local nodes = Lib.Loop("Held", pp, rec.color)
			local a0 = Instance.new("Attachment")
			a0.Name = "FxTrail0"
			a0.Position = Vector3.new(0, size.Y * 0.35, 0)
			a0.Parent = pp
			local a1 = Instance.new("Attachment")
			a1.Name = "FxTrail1"
			a1.Position = Vector3.new(0, -size.Y * 0.35, 0)
			a1.Parent = pp
			for _, n in nodes do
				if n:IsA("Trail") then
					n.Attachment0 = a0
					n.Attachment1 = a1
				end
			end
			table.insert(nodes, a0)
			table.insert(nodes, a1)
			rec.held = nodes
		end
	end
	Lib.SetRate(rec.held, if on then 1 else 0)
end

local function setLid(rec: Rec, angle: number, pivot: CFrame)
	local lid = rec.lid
	if not lid or not lid.part.Parent then
		return
	end
	if lid.weld and lid.weld.Enabled then
		lid.weld.Enabled = false
	end
	rec.lidAngle = angle
	lid.part.CFrame = pivot * lid.hinge * CFrame.Angles(math.rad(angle * lid.sign), 0, 0) * lid.off
end

local serverNow = function(): number
	return workspace:GetServerTimeNow()
end

-- Charge: вызывается Step для base-лутбокса с ReadyAt; left — секунд до распаковки
local function chargeStep(rec: Rec, left: number, now: number, pivot: CFrame): CFrame
	local x = math.clamp(1 - left / Lootbox.CHARGE, 0, 1) -- 0 → 1
	if not rec.charging then
		rec.charging = true
		local nodes = Lib.Loop("UnpackCharge", rec.model, rec.color)
		for _, n in nodes do
			if n:IsA("BasePart") then
				n.CFrame = pivot * rec.center
			end
		end
		rec.charge = nodes
	end
	Lib.SetRate(rec.charge, 0.25 + 0.75 * x)
	if rec.light == nil then
		local pp = rec.model.PrimaryPart
		if pp then
			local l = Instance.new("PointLight")
			l.Name = "FxBoxLight"
			l.Color = rec.color
			l.Range = 12
			l.Shadows = false
			l.Parent = pp
			rec.light = l
		end
	end
	if rec.light then
		rec.light.Brightness = 0.5 + 4 * x * x
	end
	if left <= 0.2 and not rec.popped then
		rec.popped = true
		local pos = (pivot * rec.center).Position
		Lib.Play("LootboxGrab", pos, { color = rec.color, scale = 0.7, count = 0.6 })
		Lib.Light(pos, rec.color, 18, 5, 0.4)
	end
	-- тряска: амплитуда и частота растут; после «хлопка» — коробка замирает с открытой крышкой
	if rec.popped then
		setLid(rec, math.min(rec.lidAngle + 14, 110), pivot)
		return pivot
	end
	local amp = 0.04 + 0.22 * x * x
	local f = 18 + 26 * x
	local r = math.rad(2 + 7 * x * x)
	local sx, sz = math.sin(now * f), math.cos(now * f * 1.3)
	setLid(rec, (0.5 + 0.5 * math.sin(now * f * 0.8)) * 14 * x, pivot)
	return pivot * CFrame.new(sx * amp, math.abs(sz) * amp * 0.5, sz * amp * 0.6) * CFrame.Angles(sz * r, 0, sx * r)
end

function Lootbox.Step(now: number)
	local cam = Lib.CamPos()
	local scaled = 0
	for model, rec in recs do
		if not model.Parent then
			Lootbox.Untrack(model)
			continue
		end
		local held = model:GetAttribute("Held") == true or rec.kind == "held"
		setHeld(rec, held)
		local pivotNow = model:GetPivot()
		local far = cam ~= nil and (pivotNow.Position - cam).Magnitude > Lootbox.FAR
		local auraWant = not far
		if auraWant ~= rec.auraOn then
			rec.auraOn = auraWant
			Lib.SetRate(rec.aura, if auraWant then (if rec.tier >= 4 then 1 else 0.7) else 0)
		end
		for _, g in rec.glows do
			g.part.Transparency = math.clamp(g.base + (0.5 + 0.5 * math.sin(now * 2.6 + g.phase)) * 0.35, 0, 0.9)
		end
		if held or far then
			continue
		end
		local base = rec.pivot
		-- держатель ауры едет за коробкой (если её передвинули)
		for _, n in rec.aura do
			if n:IsA("BasePart") then
				n.CFrame = base * rec.center
			end
		end
		local readyAt = tonumber(model:GetAttribute("ReadyAt"))
		local left = if rec.kind == "base" and readyAt and readyAt > 0 then readyAt - serverNow() else math.huge
		local target: CFrame
		local scale = 1
		if left <= Lootbox.CHARGE and left > -6 then
			target = chargeStep(rec, left, now, base)
			scale = 1 + 0.08 * math.clamp(1 - left / Lootbox.CHARGE, 0, 1)
		else
			target = base
			scale = 1 + 0.03 * (0.5 + 0.5 * math.sin(now * math.pi * 2 / 1.6 + rec.phase))
			-- крышка подпрыгивает на 1–2° каждые ~3 с
			if rec.lid then
				local t = now - rec.lidT
				if t > 3 then
					rec.lidT = now + math.random() * 0.8
					t = 0
				end
				local a = if t < 0.35 then math.sin(t / 0.35 * math.pi) * 6 else 0
				if math.abs(a - rec.lidAngle) > 0.01 then
					setLid(rec, a, base)
				end
			end
		end
		if scaled < 16 then
			scaled += 1
			if math.abs(model:GetScale() - scale) > 1e-3 then
				model:ScaleTo(scale)
			end
			model:PivotTo(target)
		end
		-- орбита Float_* и вращение Halo (уже после масштаба/тряски)
		local p = model:GetPivot()
		local c = rec.center
		for _, o in rec.orbit do
			if o.part.Parent then
				if o.weld and o.weld.Enabled then
					o.weld.Enabled = false
				end
				local rot = CFrame.new(c.Position) * CFrame.Angles(0, now * 0.9, 0) * CFrame.new(-c.Position)
				o.part.CFrame = p * rot * o.off * CFrame.new(0, math.sin(now * 2 + o.phase) * 0.18, 0)
			end
		end
		local h = rec.halo
		if h and h.part.Parent then
			if h.weld and h.weld.Enabled then
				h.weld.Enabled = false
			end
			local hp = h.off.Position
			local rot = CFrame.new(hp) * CFrame.Angles(0, now * 1.2, 0) * CFrame.new(-hp)
			h.part.CFrame = p * rot * h.off
		end
	end
end

function Lootbox.Get(model: Model): Rec?
	return recs[model]
end

-- снимок цвета/позиции перед удалением модели (для раскрытия)
function Lootbox.WasCharging(model: Model): boolean
	local r = recs[model]
	return r ~= nil and r.charging
end

return Lootbox
