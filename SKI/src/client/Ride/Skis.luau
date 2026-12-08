--!strict
-- Skis (SKI v1, coder-ride 15.11; GDD §3.3, contracts «SKI-изменения»): two skis + two poles on the rider. Each piece
-- is its own unit (a BasePart, its decoration welded to it) on its own Weld in the HumanoidRootPart, so the pose
-- (Ride/SkiPose) moves every ski and pole separately by rewriting Weld.C0 each frame:
--   HRP.SkiWeldL / SkiWeldR  → Skis.SkiL / SkiR      (C0 = the boot frame in HRP space; ski nose = HRP −Z)
--   HRP.PoleWeldL / PoleWeldR → Skis.PoleL / PoleR   (C0 = the grip in the hand)
-- Source, in order: an existing character.Skis → ReplicatedStorage.Assets.Skis.<skisId> (SkiL, SkiR: nose = −X of the
-- part, attachments Boot / Tip / Tail / TrailPoint) + Assets.Poles.<skisId> | Assets.Poles.Default (PoleL, PoleR:
-- Grip / TipEnd) → a clean placeholder built here (twin-tips, bindings, poles with grip and basket).
-- Every unit carries attributes for the pose: skis «BootLocal» (Vector3, the Boot point in the part's space); poles
-- «GripLocal» (Vector3), «PoleAxis» (unit Vector3, grip → tip in the part's space) and «PoleLen» (studs).
-- The server still puts a snowboard «Board» on the character (BoardService; RunClient waits for it): it is hidden here
-- for this client (Transparency 1) — skis made on the client are visible to this client only (server side: request in
-- docs/reports/coder-ride_skis_v1.md).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local Skis = {}

Skis.Units = { "SkiL", "SkiR", "PoleL", "PoleR" }
Skis.WeldName = { SkiL = "SkiWeldL", SkiR = "SkiWeldR", PoleL = "PoleWeldL", PoleR = "PoleWeldR" }
-- ski model space → HRP space: the ski nose (−X of the part) points along HRP −Z
Skis.SkiRot = CFrame.Angles(0, -math.pi / 2, 0)

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function att(name: string, pos: Vector3, parent: BasePart)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = pos
	a.Parent = parent
end

-- One placeholder ski around the origin: long axis X (nose = −X), sole of the boot at Boot.
local function buildSki(name: string): Part
	local L, W, T = Config.SkiLength, Config.SkiWidth, Config.SkiThickness
	local tipDeg = math.rad(Config.SkiTipDeg)
	local seg = 0.42 -- each end: two turned-up segments + a rounded end
	local body = L - 2 * (seg * (math.cos(tipDeg * 0.45) + math.cos(tipDeg)) + W * 0.25)
	local holder = Instance.new("Model")
	local main = part(name, Vector3.new(body, T, W), CFrame.identity, Config.SkiColor, holder)
	part("Base", Vector3.new(body, 0.03, W + 0.02), CFrame.new(0, -T / 2 - 0.005, 0), Config.SkiBaseColor, main)
	part("Stripe", Vector3.new(body * 0.9, 0.01, W * 0.22), CFrame.new(0, T / 2 + 0.003, 0), Config.SkiStripeColor, main)
	for _, s in { -1, 1 } do -- −1 = nose, +1 = tail (twin-tip)
		local x, y = s * body / 2, 0
		for i, k in { 0.45, 1 } do
			local a = tipDeg * k
			local cx = x + s * seg / 2 * math.cos(a)
			local cy = y + seg / 2 * math.sin(a)
			part("Tip" .. i, Vector3.new(seg + 0.02, T, W), CFrame.new(cx, cy, 0) * CFrame.Angles(0, 0, s * a), Config.SkiColor, main)
			x += s * seg * math.cos(a)
			y += seg * math.sin(a)
		end
		-- the rounded end: a flat disc in the ski plane
		local end_ = part("End", Vector3.new(T, W, W), CFrame.new(x, y, 0) * CFrame.Angles(0, 0, s * tipDeg + math.pi / 2),
			Config.SkiColor, main, Enum.PartType.Cylinder)
		end_.Name = "End"
	end
	-- binding: plate, toe piece, heel piece
	local plate = Config.SkiPlate
	part("Plate", Vector3.new(1.25, plate, W * 0.72), CFrame.new(0.05, T / 2 + plate / 2, 0), Config.SkiBindingColor, main)
	part("Toe", Vector3.new(0.3, 0.2, W * 0.86), CFrame.new(-0.55, T / 2 + plate + 0.07, 0), Config.SkiBindingColor, main)
	part("Heel", Vector3.new(0.34, 0.26, W * 0.86), CFrame.new(0.6, T / 2 + plate + 0.1, 0), Config.SkiBindingColor, main)
	part("Brake", Vector3.new(0.06, 0.05, W + 0.12), CFrame.new(0.82, T / 2 + 0.04, 0), Config.SkiBaseColor, main)
	att("Boot", Vector3.new(0, T / 2 + plate, 0), main)
	att("Tip", Vector3.new(-L / 2, 0.3, 0), main)
	att("Tail", Vector3.new(L / 2, 0.3, 0), main)
	att("TrailPoint", Vector3.new(body * 0.45, -T / 2, 0), main)
	main.Parent = nil
	holder:Destroy()
	return main
end

-- One placeholder pole: long axis X, grip at −X (Grip), tip at +X (TipEnd).
local function buildPole(name: string): Part
	local len = Config.PoleLength
	local holder = Instance.new("Model")
	local shaft = part(name, Vector3.new(len, 0.075, 0.075), CFrame.identity, Config.PoleColor, holder, Enum.PartType.Cylinder)
	part("Handle", Vector3.new(0.5, 0.15, 0.15), CFrame.new(-len / 2 + 0.2, 0, 0), Config.PoleGripColor, shaft, Enum.PartType.Cylinder)
	part("Cap", Vector3.new(0.08, 0.19, 0.19), CFrame.new(-len / 2 - 0.04, 0, 0), Config.PoleGripColor, shaft, Enum.PartType.Cylinder)
	part("Basket", Vector3.new(0.035, 0.42, 0.42), CFrame.new(len / 2 - 0.22, 0, 0), Config.PoleGripColor, shaft, Enum.PartType.Cylinder)
	part("Spike", Vector3.new(0.14, 0.04, 0.04), CFrame.new(len / 2 + 0.05, 0, 0), Config.SkiBaseColor, shaft, Enum.PartType.Cylinder)
	att("Grip", Vector3.new(-len / 2 + 0.2, 0, 0), shaft)
	att("TipEnd", Vector3.new(len / 2 + 0.12, 0, 0), shaft)
	shaft.Parent = nil
	holder:Destroy()
	return shaft
end

-- Placeholder set: Model «Skis» with SkiL, SkiR, PoleL, PoleR (decorations are children of each unit).
function Skis.BuildPlaceholder(): Model
	local m = Instance.new("Model")
	m.Name = "Skis"
	buildSki("SkiL").Parent = m
	buildSki("SkiR").Parent = m
	buildPole("PoleL").Parent = m
	buildPole("PoleR").Parent = m
	return m
end

local function findAtt(root: Instance, name: string): Attachment?
	local a = root:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- the unit's main part: the named BasePart itself, or the PrimaryPart / first part of a named Model
local function unitPart(m: Model, name: string): BasePart?
	local u = m:FindFirstChild(name)
	if u and u:IsA("BasePart") then
		return u
	elseif u and u:IsA("Model") then
		return u.PrimaryPart or u:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end
Skis.UnitPart = unitPart

-- Makes the unit ride along: no physics of its own, decoration welded to the main part, pose attributes.
local function prepareUnit(unit: Instance, main: BasePart, isPole: boolean)
	for _, d in (unit :: any):GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			if not d:FindFirstChild("SkiPartWeld") then
				local w = Instance.new("WeldConstraint")
				w.Name = "SkiPartWeld"
				w.Part0, w.Part1 = main, d
				w.Parent = d
			end
		end
	end
	main.Anchored, main.CanCollide, main.CanQuery, main.CanTouch, main.Massless = false, false, false, false, true
	local function local_(a: Attachment?): Vector3?
		return if a then main.CFrame:PointToObjectSpace(a.WorldPosition) else nil
	end
	if isPole then
		local g = local_(findAtt(unit, "Grip")) or Vector3.new(-main.Size.X / 2, 0, 0)
		local t = local_(findAtt(unit, "TipEnd")) or Vector3.new(main.Size.X / 2, 0, 0)
		local axis = t - g
		main:SetAttribute("GripLocal", g)
		main:SetAttribute("PoleAxis", if axis.Magnitude > 1e-3 then axis.Unit else Vector3.xAxis)
		main:SetAttribute("PoleLen", math.max(axis.Magnitude, 0.5))
	else
		main:SetAttribute("BootLocal", local_(findAtt(unit, "Boot")) or Vector3.new(0, main.Size.Y / 2, 0))
	end
end

-- Hides the server's snowboard for this client (it stays welded: RunClient / Fx read it).
local function hideBoard(char: Model)
	local board = char:FindFirstChild("Board")
	if board then
		for _, d in board:GetDescendants() do
			if d:IsA("BasePart") then
				d.Transparency = 1
				d.CastShadow = false
			elseif d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = 1
			end
		end
	end
end
Skis.HideBoard = hideBoard

local function cloneUnits(into: Model, src: Instance?, names: { string })
	for _, n in names do
		local u = src and src:FindFirstChild(n)
		if u and (u:IsA("BasePart") or u:IsA("Model")) then
			u:Clone().Parent = into
		end
	end
end

-- Builds / finds the set for skisId. Returns the model and whether we created it (Ride.Stop removes it then).
local function source(char: Model, skisId: string): (Model, boolean)
	local m = char:FindFirstChild("Skis")
	if m and m:IsA("Model") then
		return m, false
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local skisFolder = assets and assets:FindFirstChild("Skis")
	local polesFolder = assets and assets:FindFirstChild("Poles")
	local skiSrc = skisFolder and skisFolder:FindFirstChild(skisId)
	local poleSrc = polesFolder and (polesFolder:FindFirstChild(skisId) or polesFolder:FindFirstChild("Default"))
	local out = Instance.new("Model")
	out.Name = "Skis"
	cloneUnits(out, skiSrc, { "SkiL", "SkiR" })
	cloneUnits(out, poleSrc, { "PoleL", "PoleR" })
	local placeholder: Model? = nil
	for _, n in Skis.Units do
		if not out:FindFirstChild(n) then
			placeholder = placeholder or Skis.BuildPlaceholder()
			local u = (placeholder :: Model):FindFirstChild(n)
			if u then
				u.Parent = out
			end
		end
	end
	if placeholder then
		placeholder:Destroy()
	end
	out:SetAttribute("SkisId", skisId)
	return out, true
end

-- Rest frames in HRP space (standing straight); the pose rewrites them every frame.
local function restC0(name: string, main: BasePart, rootHeight: number): CFrame
	local side = if string.sub(name, -1) == "L" then -1 else 1
	if string.sub(name, 1, 3) == "Ski" then
		local boot = main:GetAttribute("BootLocal") :: Vector3? or Vector3.zero
		return CFrame.new(side * Config.SkiStanceHalf, -rootHeight, 0) * Skis.SkiRot * CFrame.new(-boot)
	end
	local grip = main:GetAttribute("GripLocal") :: Vector3? or Vector3.zero
	local axis = main:GetAttribute("PoleAxis") :: Vector3? or Vector3.xAxis
	local dir = Vector3.new(side * 0.15, -0.6, 0.78).Unit
	return CFrame.new(side * 1.4, -0.9, -0.4) * CFrame.fromRotationBetweenVectors(axis, dir) * CFrame.new(-grip)
end

-- Puts the skis and poles on the character. Welds are made before parenting so nothing falls for a frame.
function Skis.Attach(char: Model, root: BasePart, rootHeight: number, skisId: string): (Model?, boolean)
	hideBoard(char)
	local m, created = source(char, skisId)
	for _, n in Skis.Units do
		local old = root:FindFirstChild(Skis.WeldName[n])
		if old then
			old:Destroy()
		end
	end
	local any = false
	for _, n in Skis.Units do
		local main = unitPart(m, n)
		local unit = m:FindFirstChild(n)
		if not (main and unit) then
			warn("[Ride.Skis] no", n, "in the skis model")
			continue
		end
		prepareUnit(unit, main, string.sub(n, 1, 4) == "Pole")
		local w = Instance.new("Weld")
		w.Name = Skis.WeldName[n]
		w.Part0 = root
		w.Part1 = main
		w.C0 = restC0(n, main, rootHeight)
		w.C1 = CFrame.identity
		w.Parent = root
		any = true
	end
	if not any then
		m:Destroy()
		return nil, false
	end
	m.Parent = char
	return m, created
end

-- Weld + unit part of every piece that is still on the rider (for SkiPose / Crash).
export type Piece = { Name: string, Weld: Weld, Part: BasePart }
function Skis.Pieces(char: Model): { [string]: Piece }
	local out = {}
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return out
	end
	for _, n in Skis.Units do
		local w = root:FindFirstChild(Skis.WeldName[n])
		if w and w:IsA("Weld") and w.Part1 then
			out[n] = { Name = n, Weld = w, Part = w.Part1 }
		end
	end
	return out
end

-- Takes the set off (Ride.Stop): welds go; a set made here is destroyed.
function Skis.Remove(char: Model, root: BasePart, model: Model?, created: boolean)
	for _, n in Skis.Units do
		local w = root:FindFirstChild(Skis.WeldName[n])
		if w then
			w:Destroy()
		end
	end
	if created and model then
		model:Destroy()
	end
end

return Skis
