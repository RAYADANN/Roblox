--!nonstrict
-- ItemModels (ui-react 07.11): 3D content for ViewportFrames — karts (ReplicatedStorage.KartRoster, path from
-- KartConfig.Cars[id].Path). Skills are 2D pictures (Shared.CardIcons); fill returns false when a skill has no
-- picture so the inventory can highlight it. Moved here from the old KartInventoryView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KartConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("KartConfig"))
local CardIcons = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardIcons"))
local Icons = require(script.Parent.Parent.Parent:WaitForChild("Hud"):WaitForChild("Icons"))

local ItemModels = {}

local function roster(): Instance?
	return ReplicatedStorage:FindFirstChild("KartRoster") or workspace:FindFirstChild("_VehicleRoster")
end

function ItemModels.kart(id: string): Model?
	local car = KartConfig.Cars[id]
	local node = roster()
	for part in string.gmatch(car and car.Path or "", "[^/]+") do
		node = node and node:FindFirstChild(part)
	end
	if not node then
		return nil
	end
	local m = node:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")
			or d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("Constraint") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	return m
end

function ItemModels.clear(vf: ViewportFrame)
	for _, c in vf:GetChildren() do
		if c:IsA("Model") or c:IsA("BasePart") or c:IsA("WorldModel") then
			c:Destroy()
		end
	end
	vf:SetAttribute("CardId", nil)
	vf:SetAttribute("Center", nil)
end

-- camera on the model: 3/4 front view (karts face -Z); Center attribute = orbit pivot
function ItemModels.frame(vf: ViewportFrame, model: Instance, fill: number)
	local cf, size = (model :: any):GetBoundingBox()
	local cam = vf.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = 30
	local r = size.Magnitude * 0.5
	local dist = r / math.tan(math.rad(cam.FieldOfView * 0.5)) * fill
	local c = cf.Position
	cam.CFrame = CFrame.lookAt(c + Vector3.new(0.75, 0.42, -0.78).Unit * dist, c)
	cam.Parent = vf
	vf.CurrentCamera = cam
	vf:SetAttribute("Center", c)
end

-- fill a viewport with an item: kind "Kart" | "Skill" (KillFx has no model yet → false, show the glyph)
function ItemModels.fill(vf: ViewportFrame, kind: string, id: string, fill: number?): boolean
	ItemModels.clear(vf)
	if kind == "Kart" then
		local m = ItemModels.kart(id)
		if m then
			m.Name = "Icon"
			m.Parent = vf
			ItemModels.frame(vf, m, fill or 1)
			return true
		end
	elseif kind == "Skill" then
		Icons.SetCard(vf, id, fill)
		return type(CardIcons[id]) == "string"
	end
	return false
end

-- turn the camera around the Center attribute by `deg`
function ItemModels.orbit(vf: ViewportFrame, deg: number)
	local cam, c = vf.CurrentCamera, vf:GetAttribute("Center")
	if cam and c then
		cam.CFrame = CFrame.lookAt(c + CFrame.Angles(0, math.rad(deg), 0) * (cam.CFrame.Position - c), c)
	end
end

return ItemModels
