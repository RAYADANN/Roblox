--!strict
-- Bike (coder-ride v1, GDD §4.2 / §7): puts the bicycle under the rider. Order: existing character.Bike (made by the
-- server BikeService) → ReplicatedStorage.Assets.Bikes.<bikeId> (3d role's Blender models) → dev placeholder
-- (Shared.BikeRig.BuildPlaceholder, Rookie proportions) — only while the model is missing.
-- The bike is welded to the HumanoidRootPart (Weld "BikeWeld" in HRP): its «bike frame» (ground between the wheel
-- contacts, front = HRP LookVector) sits RootHeight below the HRP. Wheels / fork+bars / crank+pedals turn on Motor6D
-- (Shared.BikeRig); Bike.Drive(rig, …) writes them every frame.
-- NOTE: a bike made on the client is visible to this client only (the server BikeService makes the shared one).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("RideConfig"))
local BikeRig = require(Shared:WaitForChild("BikeRig"))

local Bike = {}
Bike.Rig = BikeRig

function Bike.BuildPlaceholder(): Model
	return BikeRig.BuildPlaceholder(Config.BikeColor)
end

local function source(bikeId: string): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local bikes = assets and assets:FindFirstChild("Bikes")
	local src = bikes and bikes:FindFirstChild(bikeId)
	if src and src:IsA("Model") and BikeRig.IsBike(src) then
		return src:Clone()
	end
	if src then
		warn("[Ride.Bike] Assets.Bikes." .. bikeId .. " is not a bike of the contract (parts/points) — placeholder")
	end
	return Bike.BuildPlaceholder()
end

-- Returns the bike, whether we created it (then Ride.Stop removes it) and its rig (nil = not animatable).
function Bike.Attach(char: Model, root: BasePart, rootHeight: number, bikeId: string): (Model?, boolean, BikeRig.Rig?)
	local created = false
	local model = char:FindFirstChild("Bike") :: Model?
	if model and model:IsA("Model") and not BikeRig.IsBike(model) then
		-- a legacy deck from an older server build: replace it by a bike on this client
		model.Parent = nil
		model = nil
	end
	if not (model and model:IsA("Model")) then
		model = source(bikeId)
		created = true
	end
	local m = model :: Model
	m.Name = "Bike"
	if created and not m:GetAttribute("AuraMode") then -- vfx: аура и на велосипеде, созданном клиентом
		m:SetAttribute("BikeId", bikeId)
		m:SetAttribute("AuraMode", "Ride")
		CollectionService:AddTag(m, "BikeAura")
	end
	local scale = Config.BikeModelScale or 1
	if created and math.abs(m:GetScale() - scale) > 1e-3 then
		m:ScaleTo(scale)
	end
	local old = root:FindFirstChild("BikeWeld")
	if old then
		old:Destroy()
	end
	-- joints first (at rest), then the frame is read from the attachments
	if not BikeRig.Prepare(m, "Rider") then
		warn("[Ride.Bike] bike model has no rig — placeholder")
		if created then
			m:Destroy()
		end
		m = Bike.BuildPlaceholder()
		created = true
		BikeRig.Prepare(m, "Rider")
	end
	local rig = BikeRig.Read(m)
	local frame = BikeRig.FrameOf(m)
	local primary = m.PrimaryPart :: BasePart
	if not (frame and primary) then
		warn("[Ride.Bike] bike frame not found")
		return nil, false, nil
	end
	-- weld before parenting so the bike never falls for a frame: bike frame → HRP·(0, −rootHeight, 0)
	local want = root.CFrame * CFrame.new(0, -rootHeight, 0)
	local primaryCf = want * frame:ToObjectSpace(primary.CFrame)
	m:PivotTo(primaryCf * primary.CFrame:ToObjectSpace(m:GetPivot()))
	m.Parent = char
	local weld = Instance.new("Weld")
	weld.Name = "BikeWeld"
	weld.Part0 = root
	weld.Part1 = primary
	weld.C0 = root.CFrame:ToObjectSpace(primaryCf)
	weld.C1 = CFrame.identity
	weld.Parent = root
	return m, created, rig
end

return Bike
