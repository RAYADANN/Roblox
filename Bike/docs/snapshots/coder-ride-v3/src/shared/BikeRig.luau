--!strict
-- BikeRig (coder-ride v1, GDD §4.2 / §7): one place that knows how a bike model is built and moved — used by the
-- client (Ride/Bike) and the server (BikeService). Contract of a bike model (Assets.Bikes.<Id>, 3d role):
--   MeshParts Frame (PrimaryPart) / Fork / Handlebar / WheelFront / WheelBack / Crank / PedalL / PedalR;
--   Attachments (model space = bikes_meta.json points_roblox): HandL, HandR, FootL, FootR, Seat, TrailPoint,
--   AxleFront, AxleBack, BottomBracket, SteerTop, SteerBottom, PedalAxisL, PedalAxisR. Front = −Z (LookVector).
-- Joints (Motor6D, built here, never WeldConstraint — they turn): Frame→Fork (steer axis SteerBottom→SteerTop),
-- Fork→Handlebar (fixed), Fork→WheelFront (AxleFront), Frame→WheelBack (AxleBack), Frame→Crank (BottomBracket),
-- Crank→PedalL / PedalR (PedalAxis*, counter-turned: pedals stay level). Any other part is welded to Frame.
-- «Bike frame» = origin on the ground between the wheels' contacts, LookVector = front, up = +Y. The rider's HRP
-- sits RootHeight above it (Ride.Controller.BikeCFrame).
-- Rotation signs: forward rolling / forward pedalling = negative angle about the joint X; steer + = right.

local BikeRig = {}

export type Rig = {
	Model: Model,
	Motors: { [string]: Motor6D },
	-- rest geometry in the bike frame (studs)
	P: { [string]: Vector3 },
	SteerAxis: Vector3, -- unit, bike frame (up along the head tube)
	WheelR: number,
	WheelBase: number,
	Wheel: number, -- rolling angle (rad), both wheels
	Crank: number, -- crank angle (rad)
	Steer: number, -- rad, + = right
}

local PARTS = { "Frame", "Fork", "Handlebar", "WheelFront", "WheelBack", "Crank", "PedalL", "PedalR" }
BikeRig.Parts = PARTS

-- Placeholder geometry = bikes_meta.json «Rookie» (BMX base, R15 scale). Used only when Assets.Bikes.<Id> is missing.
local ROOKIE = {
	HandL = Vector3.new(-0.88, 3.53, -1.322), HandR = Vector3.new(0.88, 3.53, -1.322),
	FootL = Vector3.new(-0.81, 1.17, 0.94), FootR = Vector3.new(0.81, 1.17, -0.1),
	Seat = Vector3.new(0, 2.5, 1.08), TrailPoint = Vector3.new(0, 0, 1.75),
	AxleFront = Vector3.new(0, 1, -1.8), AxleBack = Vector3.new(0, 1, 1.75),
	BottomBracket = Vector3.new(0, 1.12, 0.42), SteerTop = Vector3.new(0, 2.62, -1.262),
	SteerBottom = Vector3.new(0, 2.05, -1.415), PedalAxisL = Vector3.new(-0.48, 1.12, 0.94),
	PedalAxisR = Vector3.new(0.48, 1.12, -0.1),
}
-- which part carries each point (bikes_meta points_roblox[*].part)
local POINT_PART = {
	HandL = "Handlebar", HandR = "Handlebar", FootL = "PedalL", FootR = "PedalR", Seat = "Frame", TrailPoint = "Frame",
	AxleFront = "Fork", AxleBack = "Frame", BottomBracket = "Frame", SteerTop = "Frame", SteerBottom = "Frame",
	PedalAxisL = "Crank", PedalAxisR = "Crank",
}

local function newPart(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance, cyl: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if cyl then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end

-- a box from a to b (thickness t)
local function tube(name: string, a: Vector3, b: Vector3, t: number, color: Color3, parent: Instance): Part
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	return newPart(name, Vector3.new(t, t, len), CFrame.lookAt(mid, b), color, parent)
end

-- Dev placeholder (GDD task coder-ride v1 §4): a box-and-cylinder bike with the real part names, points and Rookie
-- proportions. Built at the origin (model space = world). Extra parts are named "Deco" and welded to their owner.
function BikeRig.BuildPlaceholder(color: Color3?): Model
	local P = ROOKIE
	local main = color or Color3.fromRGB(40, 132, 220)
	local dark = Color3.fromRGB(28, 32, 40)
	local tire = Color3.fromRGB(20, 20, 22)
	local m = Instance.new("Model")
	m.Name = "Bike"
	local parts: { [string]: BasePart } = {}
	local r = P.AxleBack.Y - P.TrailPoint.Y
	parts.Frame = tube("Frame", P.BottomBracket, P.SteerBottom, 0.22, main, m)
	parts.Fork = tube("Fork", P.SteerBottom + Vector3.new(0, 0.2, 0), P.AxleFront, 0.16, dark, m)
	parts.Handlebar = newPart("Handlebar", Vector3.new((P.HandR - P.HandL).Magnitude + 0.3, 0.14, 0.14),
		CFrame.new((P.HandL + P.HandR) / 2), dark, m)
	local wheelRot = CFrame.Angles(0, 0, 0) -- cylinder axis = X = the axle
	parts.WheelFront = newPart("WheelFront", Vector3.new(0.22, r * 2, r * 2), CFrame.new(P.AxleFront) * wheelRot, tire, m, true)
	parts.WheelBack = newPart("WheelBack", Vector3.new(0.22, r * 2, r * 2), CFrame.new(P.AxleBack) * wheelRot, tire, m, true)
	parts.Crank = newPart("Crank", Vector3.new(0.08, 0.8, 0.8), CFrame.new(P.BottomBracket), dark, m, true)
	parts.PedalL = newPart("PedalL", Vector3.new(0.6, 0.1, 0.35), CFrame.new(P.FootL - Vector3.new(0, 0.05, 0)), dark, m)
	parts.PedalR = newPart("PedalR", Vector3.new(0.6, 0.1, 0.35), CFrame.new(P.FootR - Vector3.new(0, 0.05, 0)), dark, m)
	-- decoration (welded to its owner by BikeRig.Prepare through the attribute)
	local function deco(owner: string, p: Part)
		p.Name = "Deco"
		p:SetAttribute("DecoOf", owner)
	end
	local seatPost = P.Seat - Vector3.new(0, 0.15, 0)
	deco("Frame", tube("Deco", P.BottomBracket, seatPost, 0.2, main, m))
	deco("Frame", tube("Deco", seatPost + Vector3.new(0, -0.2, 0), P.SteerTop - Vector3.new(0, 0.15, 0), 0.18, main, m))
	deco("Frame", tube("Deco", P.BottomBracket, P.AxleBack, 0.14, main, m))
	deco("Frame", tube("Deco", seatPost - Vector3.new(0, 0.1, 0), P.AxleBack, 0.12, main, m))
	deco("Frame", newPart("Deco", Vector3.new(0.45, 0.14, 0.9), CFrame.new(P.Seat), dark, m))
	deco("Handlebar", tube("Deco", P.SteerTop, (P.HandL + P.HandR) / 2, 0.14, dark, m))
	deco("Crank", tube("Deco", P.PedalAxisL, P.PedalAxisR, 0.1, dark, m))
	for name, pos in P do
		local a = Instance.new("Attachment")
		a.Name = name
		local owner = parts[POINT_PART[name]]
		a.Position = owner.CFrame:PointToObjectSpace(pos)
		a.Parent = owner
	end
	m.PrimaryPart = parts.Frame
	m:SetAttribute("Placeholder", true)
	return m
end

local function att(model: Model, name: string): Attachment?
	local a = model:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- World CFrame of the bike frame (see header) from the axle / trail points; nil when the model lacks them.
function BikeRig.FrameOf(model: Model): (CFrame?, number, number)
	local tp, ab, af = att(model, "TrailPoint"), att(model, "AxleBack"), att(model, "AxleFront")
	if not (tp and ab and af) then
		return nil, 0, 0
	end
	local rear, back, front = tp.WorldPosition, ab.WorldPosition, af.WorldPosition
	local r = (back - rear).Magnitude
	local up = if r > 1e-3 then (back - rear) / r else Vector3.yAxis
	local d = front - back
	d -= up * d:Dot(up)
	local base = d.Magnitude
	local fwd = if base > 1e-3 then d / base else Vector3.new(0, 0, -1)
	local right = fwd:Cross(up)
	return CFrame.fromMatrix(rear + fwd * (base / 2), right, up), r, base
end

-- Is this a bike model of the contract (not a legacy snowboard deck)?
function BikeRig.IsBike(model: Model): boolean
	return model:FindFirstChild("WheelBack", true) ~= nil and att(model, "AxleBack") ~= nil
end

local function motor(name: string, p0: BasePart, p1: BasePart, pivot: CFrame): Motor6D
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0, m.Part1 = p0, p1
	m.C0 = p0.CFrame:ToObjectSpace(pivot)
	m.C1 = p1.CFrame:ToObjectSpace(pivot)
	m.Parent = p0
	return m
end

local function isRigJoint(j: Instance): boolean
	return (j:IsA("WeldConstraint") or j:IsA("Weld") or j:IsA("Motor6D")) and j.Name ~= "BikeWeld"
end

-- Unanchors, removes collisions and builds the joints. Call on a model at rest (all joints straight), before it is
-- parented to a character. Idempotent: an already rigged model (attribute BikeRigged) is left as is.
-- Returns false when the model is not a bike of the contract (caller falls back).
function BikeRig.Prepare(model: Model, collisionGroup: string?): boolean
	local parts: { [string]: BasePart } = {}
	for _, n in PARTS do
		local p = model:FindFirstChild(n, true)
		if not (p and p:IsA("BasePart")) then
			return false
		end
		parts[n] = p
	end
	local cf = BikeRig.FrameOf(model)
	if not cf then
		return false
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			if collisionGroup then
				d.CollisionGroup = collisionGroup
			end
		end
	end
	model.PrimaryPart = parts.Frame
	if model:GetAttribute("BikeRigged") then
		return true
	end
	-- old joints between bike parts (an import may weld everything rigidly) → gone
	for _, d in model:GetDescendants() do
		if isRigJoint(d) then
			d:Destroy()
		end
	end
	local rot = cf.Rotation
	local function at(name: string): Vector3
		local a = att(model, name)
		return if a then a.WorldPosition else parts.Frame.Position
	end
	-- steer axis: SteerBottom → SteerTop (falls back to the frame up)
	local sb, st = at("SteerBottom"), at("SteerTop")
	local axis = if (st - sb).Magnitude > 1e-3 then (st - sb).Unit else cf.UpVector
	local steerCf = CFrame.fromMatrix(sb, cf.RightVector, axis)
	motor("Motor_Fork", parts.Frame, parts.Fork, steerCf)
	motor("Motor_Handlebar", parts.Fork, parts.Handlebar, steerCf)
	motor("Motor_WheelFront", parts.Fork, parts.WheelFront, CFrame.new(at("AxleFront")) * rot)
	motor("Motor_WheelBack", parts.Frame, parts.WheelBack, CFrame.new(at("AxleBack")) * rot)
	motor("Motor_Crank", parts.Frame, parts.Crank, CFrame.new(at("BottomBracket")) * rot)
	motor("Motor_PedalL", parts.Crank, parts.PedalL, CFrame.new(at("PedalAxisL")) * rot)
	motor("Motor_PedalR", parts.Crank, parts.PedalR, CFrame.new(at("PedalAxisR")) * rot)
	-- anything else: welded to its owner (DecoOf attribute) or to the frame
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not table.find(PARTS, d.Name) then
			local ownerName = d:GetAttribute("DecoOf")
			local owner = if type(ownerName) == "string" and parts[ownerName] then parts[ownerName] else parts.Frame
			local w = Instance.new("WeldConstraint")
			w.Name = "BikePartWeld"
			w.Part0, w.Part1 = owner, d
			w.Parent = d
		end
	end
	model:SetAttribute("BikeRigged", true)
	return true
end

-- Reads the rig of a prepared model (joints straight → rest geometry). nil when it is not a rigged bike.
function BikeRig.Read(model: Model): Rig?
	local cf, r, base = BikeRig.FrameOf(model)
	if not cf then
		return nil
	end
	local motors: { [string]: Motor6D } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and string.sub(d.Name, 1, 6) == "Motor_" then
			motors[string.sub(d.Name, 7)] = d
			d.Transform = CFrame.identity
		end
	end
	if not (motors.Fork and motors.WheelFront and motors.WheelBack and motors.Crank) then
		return nil
	end
	-- the frame read above may be bent by old transforms on the fork: re-read after the reset
	cf, r, base = BikeRig.FrameOf(model)
	local P: { [string]: Vector3 } = {}
	for name in ROOKIE do
		local a = att(model, name)
		if a then
			P[name] = (cf :: CFrame):PointToObjectSpace(a.WorldPosition)
		end
	end
	local axis = Vector3.yAxis
	if P.SteerTop and P.SteerBottom and (P.SteerTop - P.SteerBottom).Magnitude > 1e-3 then
		axis = (P.SteerTop - P.SteerBottom).Unit
	end
	return {
		Model = model, Motors = motors, P = P, SteerAxis = axis, WheelR = math.max(r, 0.3), WheelBase = base,
		Wheel = 0, Crank = 0, Steer = 0,
	}
end

-- Point of the rig in the bike frame with the current steer / crank (hands follow the bars, feet the pedals).
function BikeRig.Point(rig: Rig, name: string): Vector3?
	local P = rig.P
	local p = P[name]
	if not p then
		return nil
	end
	if (name == "HandL" or name == "HandR") and P.SteerBottom then
		local o = P.SteerBottom
		return o + CFrame.fromAxisAngle(rig.SteerAxis, -rig.Steer):VectorToWorldSpace(p - o)
	elseif (name == "FootL" or name == "FootR") and P.BottomBracket then
		local axisName = if name == "FootL" then "PedalAxisL" else "PedalAxisR"
		local ax = P[axisName] or p
		local bb = P.BottomBracket
		local turned = bb + CFrame.Angles(rig.Crank, 0, 0):VectorToWorldSpace(ax - bb)
		return turned + (p - ax) -- the pedal stays level
	end
	return p
end

-- Writes the joints. dWheel / dCrank = angle increments this frame (rad).
function BikeRig.Drive(rig: Rig, steer: number, dWheel: number, dCrank: number)
	rig.Steer = steer
	rig.Wheel = (rig.Wheel + dWheel) % (2 * math.pi)
	rig.Crank = (rig.Crank + dCrank) % (2 * math.pi)
	local m = rig.Motors
	m.Fork.Transform = CFrame.Angles(0, -steer, 0)
	local w = CFrame.Angles(rig.Wheel, 0, 0)
	m.WheelFront.Transform = w
	m.WheelBack.Transform = w
	m.Crank.Transform = CFrame.Angles(rig.Crank, 0, 0)
	local level = CFrame.Angles(-rig.Crank, 0, 0)
	if m.PedalL then
		m.PedalL.Transform = level
	end
	if m.PedalR then
		m.PedalR.Transform = level
	end
end

function BikeRig.Reset(rig: Rig)
	for _, mt in rig.Motors do
		if mt.Parent then
			mt.Transform = CFrame.identity
		end
	end
end

return BikeRig
