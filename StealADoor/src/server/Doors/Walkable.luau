--!strict
-- Walkable (coder-core, сервер): проём двери у базы проходимым шагом (GDD §21, живой портал).
-- Frame (MeshPart) сталкивается коробкой-оболочкой и закрывает проём — у двери на базе его коллизия выключается,
-- вместо неё невидимые части Col_*: косяки, перемычка, порог (до Attachment Threshold) и пандусы к порогу
-- спереди/сзади, чтобы на порог заходили без прыжка. Размеры — из габаритов Frame и части Portal.
local Walkable = {}

local RAMP = 2.5 -- studs длина пандуса к порогу

local function col(model: Model, name: string, class: string, cf: CFrame, size: Vector3)
	if size.X <= 0.05 or size.Y <= 0.05 or size.Z <= 0.05 then
		return
	end
	local p = Instance.new(class) :: BasePart
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = false
	p.CanQuery = true -- лучи пола (PortalMath, камера) видят порог
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = model
end

-- Габарит части в осях pivot (min, max).
local function box(pivot: CFrame, part: BasePart): (Vector3, Vector3)
	local c = pivot:PointToObjectSpace(part.Position)
	local r = pivot.Rotation:Inverse() * part.CFrame.Rotation
	local s = part.Size
	local function ax(v: Vector3): number
		return math.abs(v.X) * s.X + math.abs(v.Y) * s.Y + math.abs(v.Z) * s.Z
	end
	local h = Vector3.new(ax(Vector3.new(r.XVector.X, r.YVector.X, r.ZVector.X)), ax(Vector3.new(r.XVector.Y, r.YVector.Y, r.ZVector.Y)), ax(Vector3.new(r.XVector.Z, r.YVector.Z, r.ZVector.Z))) / 2
	return c - h, c + h
end

local function region(model: Model, pivot: CFrame, name: string, lo: Vector3, hi: Vector3)
	col(model, name, "Part", pivot * CFrame.new((lo + hi) / 2), hi - lo)
end

function Walkable.Apply(model: Model)
	local frame = model:FindFirstChild("Frame", true)
	local portal = model:FindFirstChild("Portal", true)
	if not (frame and frame:IsA("BasePart") and portal and portal:IsA("BasePart")) then
		return -- заглушка: проём не нужен (вход — запасной EnterDoor)
	end
	local pivot = model:GetPivot()
	local f0, f1 = box(pivot, frame)
	local p0, p1 = box(pivot, portal)
	local th = model:FindFirstChild("Threshold", true)
	local sill = if th and th:IsA("Attachment") then pivot:PointToObjectSpace(th.WorldPosition).Y else f0.Y
	sill = math.clamp(sill, f0.Y, p0.Y)
	frame.CanCollide = false
	region(model, pivot, "Col_JambL", Vector3.new(f0.X, f0.Y, f0.Z), Vector3.new(p0.X, f1.Y, f1.Z))
	region(model, pivot, "Col_JambR", Vector3.new(p1.X, f0.Y, f0.Z), Vector3.new(f1.X, f1.Y, f1.Z))
	region(model, pivot, "Col_Lintel", Vector3.new(p0.X, p1.Y, f0.Z), Vector3.new(p1.X, f1.Y, f1.Z))
	local h = sill - f0.Y
	if h > 0.05 then
		region(model, pivot, "Col_Sill", Vector3.new(p0.X, f0.Y, f0.Z), Vector3.new(p1.X, sill, f1.Z))
		local w = p1.X - p0.X
		local mid = (p0.X + p1.X) / 2
		-- WedgePart: высокая сторона — +Z. Спереди (−Z) пандус растёт к двери; сзади — повёрнут на 180°.
		col(model, "Col_RampFront", "WedgePart", pivot * CFrame.new(mid, f0.Y + h / 2, f0.Z - RAMP / 2), Vector3.new(w, h, RAMP))
		col(model, "Col_RampBack", "WedgePart", pivot * CFrame.new(mid, f0.Y + h / 2, f1.Z + RAMP / 2) * CFrame.Angles(0, math.pi, 0), Vector3.new(w, h, RAMP))
	end
end

return Walkable
