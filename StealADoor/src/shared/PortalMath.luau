--!strict
-- PortalMath (coder-core): геометрия «живого портала» (GDD §21). Общий для сервера (валидация/запасной телепорт)
-- и клиента (переход в тот же кадр, вид сквозь проём). Пара порталов: проём двери у базы ↔ Exit мира — одна и та
-- же «дыра»: шагнул в дверь — вышел из арки Exit в мир; шагнул в Exit — вышел из двери в лобби.
-- Anchor: CFrame на ПОЛУ в плоскости проёма, LookVector — в сторону, с которой входят/куда выходят
-- (дверь: в лобби; Exit: в мир). Локально перед проёмом Z < 0. HalfWidth/Height — проём, Depth — толщина части.
local WorldConfig = require(script.Parent:WaitForChild("WorldConfig"))

export type Anchor = { CFrame: CFrame, HalfWidth: number, Height: number, Depth: number }

local P = WorldConfig.Portal
local ROT = CFrame.Angles(0, math.pi, 0)
local UP = Vector3.new(0, 1, 0)

local PortalMath = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

-- Размер части вдоль мирового направления axis (габарит повёрнутого бокса).
local function extent(part: BasePart, axis: Vector3): number
	local cf, s = part.CFrame, part.Size
	return math.abs(cf.RightVector:Dot(axis)) * s.X + math.abs(cf.UpVector:Dot(axis)) * s.Y + math.abs(cf.LookVector:Dot(axis)) * s.Z
end
PortalMath.Extent = extent

local function make(floor: Vector3, look: Vector3, halfW: number, height: number, depth: number): Anchor
	return { CFrame = CFrame.lookAt(floor, floor + look), HalfWidth = halfW, Height = height, Depth = depth }
end

-- Проём двери у базы: плоскость части Portal, пол — Attachment Threshold (порог), иначе низ модели (pivot).
function PortalMath.DoorAnchor(door: Model): Anchor
	local pivot = door:GetPivot()
	local look = flat(pivot.LookVector)
	local th = door:FindFirstChild("Threshold", true)
	local floorY = if th and th:IsA("Attachment") then th.WorldPosition.Y else pivot.Position.Y
	local portal = door:FindFirstChild("Portal", true)
	if portal and portal:IsA("BasePart") then
		local right = look:Cross(UP)
		local top = portal.Position.Y + extent(portal, UP) / 2
		local c = portal.Position
		return make(Vector3.new(c.X, floorY, c.Z), look, extent(portal, right) / 2, top - floorY, extent(portal, look))
	end
	local s = P.StubAperture
	return make(Vector3.new(pivot.Position.X, floorY, pivot.Position.Z), look, s.X / 2, s.Y, 0.1)
end

-- Exit мира: нормаль Exit, повёрнутая в сторону Entry (вглубь мира); пол — луч вниз по копии (CanCollide).
function PortalMath.ExitAnchor(exit: BasePart, entry: BasePart, copy: Instance): Anchor
	local look = flat(exit.CFrame.LookVector)
	if (entry.Position - exit.Position):Dot(look) < 0 then
		look = -look
	end
	local halfH = extent(exit, UP) / 2
	local floorY = exit.Position.Y - halfH
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { copy }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(exit.Position, Vector3.new(0, -(halfH + P.FloorProbe), 0), params)
	if hit then
		floorY = hit.Position.Y
	end
	local right = look:Cross(UP)
	local c = exit.Position
	return make(Vector3.new(c.X, floorY, c.Z), look, extent(exit, right) / 2, exit.Position.Y + halfH - floorY, extent(exit, look))
end

-- Плоскость срабатывания: на P.TriggerAhead перед проёмом (персонаж касается проёма раньше, чем центр дойдёт).
local function trig(a: Anchor): CFrame
	return a.CFrame * CFrame.new(0, 0, -P.TriggerAhead)
end

-- Перенос src → dst: что за проёмом src, то перед проёмом dst (поворот на 180° вокруг вертикали).
function PortalMath.Transform(src: Anchor, dst: Anchor): CFrame
	return trig(dst) * ROT * trig(src):Inverse()
end

-- CFrame персонажа после перехода: тот же перенос + сдвиг вбок внутрь проёма dst (уже/шире проёмы).
-- → (новый CFrame, полный перенос для камеры/скорости).
function PortalMath.Map(cf: CFrame, src: Anchor, dst: Anchor): (CFrame, CFrame)
	local l = ROT * trig(src):ToObjectSpace(cf)
	local lim = math.max(dst.HalfWidth - P.SideMargin, 0)
	local p = l.Position
	local out = trig(dst) * (CFrame.new(math.clamp(p.X, -lim, lim), p.Y, p.Z) * l.Rotation)
	return out, out * cf:Inverse()
end

-- Пересёк ли центр персонажа плоскость срабатывания спереди назад внутри проёма (prev → cur).
function PortalMath.Crossed(a: Anchor, prev: Vector3, cur: Vector3): boolean
	local t = trig(a)
	local pa, pb = t:PointToObjectSpace(prev), t:PointToObjectSpace(cur)
	return pa.Z < 0
		and pb.Z >= 0
		and pb.Z <= P.MaxPass
		and math.abs(pb.X) <= a.HalfWidth + P.SidePad
		and pb.Y >= -P.FloorPad
		and pb.Y <= a.Height + P.FloorPad
end

-- Точка прибытия перед проёмом (запасной серверный телепорт, отскок): по центру, лицом от проёма.
function PortalMath.Arrive(a: Anchor, up: number): CFrame
	return a.CFrame * CFrame.new(0, up, -P.ArriveAhead)
end

-- Расстояние от точки до проёма (до центра проёма).
function PortalMath.Distance(a: Anchor, pos: Vector3): number
	return (a.CFrame.Position + Vector3.new(0, a.Height / 2, 0) - pos).Magnitude
end

-- Локальные координаты точки относительно проёма (Z < 0 — сторона входа).
function PortalMath.Local(a: Anchor, pos: Vector3): Vector3
	return a.CFrame:PointToObjectSpace(pos)
end

return PortalMath
