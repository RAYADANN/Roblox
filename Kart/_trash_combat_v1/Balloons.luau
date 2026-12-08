--!nonstrict
-- Balloons: the 3 balloons on a kart (contract: Model.Balloons.Balloon1..3, Part tied to Chassis; string = Beam).
-- Rigid Weld to the chassis (Massless): they move with the kart's network owner, so no replication lag. The old
-- AlignPosition trail lagged 10+ studs behind on clients and floated right in front of the chase camera.
-- Bob/sway and the driver's own layout are local visuals (ItemClient.BalloonView edits Weld.C0 per frame).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fx = require(Shared:WaitForChild("Fx"))
local Cfg = require(Shared:WaitForChild("ItemConfig")).Balloon

local Balloons = {}

local D = Cfg.Diameter
local H = D * Cfg.Stretch

local function balloonPart(i: number, color: Color3, cf: CFrame): Part
	local b = Instance.new("Part")
	b.Name = "Balloon" .. i
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(D, D, D)
	b.Material = Enum.Material.SmoothPlastic
	b.Reflectance = 0.12
	b.Color = color
	b.CanCollide, b.CanTouch, b.CanQuery, b.CastShadow, b.Massless = false, false, false, false, true
	b.CollisionGroup = "KartVisual"
	b.CFrame = cf
	-- a slight egg shape + knot so it reads as a balloon, not a ball
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, Cfg.Stretch, 1)
	mesh.Parent = b
	local knot = Instance.new("Part")
	knot.Name = "Knot"
	knot.Size = Vector3.new(0.4, 0.3, 0.4)
	knot.Color = color:Lerp(Color3.new(0, 0, 0), 0.25)
	knot.Material = Enum.Material.SmoothPlastic
	knot.CanCollide, knot.CanTouch, knot.CanQuery, knot.CastShadow, knot.Massless = false, false, false, false, true
	knot.CollisionGroup = "KartVisual"
	knot.CFrame = cf * CFrame.new(0, -H * 0.5, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = b, knot
	w.Parent = knot
	knot.Parent = b
	return b
end

function Balloons.Attach(kart: Model, count: number, color: Color3, _owner: Player?)
	local chassis = kart:FindFirstChild("Chassis") :: BasePart
	local old = kart:FindFirstChild("Balloons")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Balloons"
	for i = 1, count do
		local off = Cfg.Slots[(i - 1) % #Cfg.Slots + 1]
		local b = balloonPart(i, color, chassis.CFrame * CFrame.new(off))
		local stale = chassis:FindFirstChild("BalloonAnchor" .. i)
		if stale then
			stale:Destroy()
		end
		local anchor = Instance.new("Attachment")
		anchor.Name = "BalloonAnchor" .. i
		anchor.Position = Vector3.new(off.X * 0.35, 0.8, 3.2)
		anchor.Parent = chassis
		local knotAtt = Instance.new("Attachment")
		knotAtt.Name = "Knot"
		knotAtt.Position = Vector3.new(0, -H * 0.5 - 0.1, 0)
		knotAtt.Parent = b
		local str = Instance.new("Beam")
		str.Name = "String"
		str.Attachment0, str.Attachment1 = anchor, knotAtt
		str.Width0, str.Width1 = 0.07, 0.07
		str.Color = ColorSequence.new(Color3.new(1, 1, 1))
		str.LightInfluence = 1
		str.FaceCamera = true
		str.Segments = 6
		str.CurveSize0 = 0.4
		str.Parent = b
		local weld = Instance.new("Weld")
		weld.Name = "Hold"
		weld.Part0, weld.Part1 = chassis, b
		weld.C0 = CFrame.new(off)
		weld.Parent = b
		b:SetAttribute("Slot", i)
		b.Parent = model
	end
	model.Parent = kart
end

local function top(kart: Model): BasePart?
	local m = kart:FindFirstChild("Balloons")
	if not m then
		return nil
	end
	for i = 3, 1, -1 do
		local b = m:FindFirstChild("Balloon" .. i)
		if b and b:GetAttribute("Popped") ~= true then
			return b :: BasePart
		end
	end
	return nil
end

local function remove(b: BasePart)
	b:SetAttribute("Popped", true)
	for _, d in b:GetDescendants() do
		if d:IsA("Constraint") or d:IsA("Beam") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Transparency = 1
		end
	end
	b.Transparency = 1
	-- kept for a moment so Fx.BalloonPop on clients still gets a valid part (position + colour)
	Debris:AddItem(b, 0.6)
end

-- Pop the top balloon with the full effect.
function Balloons.Pop(kart: Model)
	local b = top(kart)
	if b then
		Fx.BalloonPop(b, b.Color)
		remove(b)
	end
end

-- Quietly trim to n balloons (sudden death).
function Balloons.Trim(kart: Model, n: number)
	local m = kart:FindFirstChild("Balloons")
	if not m then
		return
	end
	for i = 3, n + 1, -1 do
		local b = m:FindFirstChild("Balloon" .. i)
		if b and b:GetAttribute("Popped") ~= true then
			Fx.BalloonPop(b, b.Color)
			remove(b)
		end
	end
end

return Balloons
