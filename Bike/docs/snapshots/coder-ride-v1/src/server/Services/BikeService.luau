--!strict
-- BikeService (coder-systems): доска экипировки на персонаже, создаётся НА СЕРВЕРЕ (видна всем игрокам).
-- character.Bike (Model) из ReplicatedStorage.Assets.Bikes.<Id> (модели роли 3d), иначе — заглушка той же
-- формы, что у Ride/Bike (coder-ride). Приварена Weld "BikeWeld" в HumanoidRootPart: дека под ногами на высоте
-- HipHeight, нос = −X HRP (контракт Ride/Bike). Клиент Ride.Bike.Attach находит готовую character.Bike и
-- переваривает её у себя. Крах: Detach — сварка рвётся, доска получает импульс и исчезает через BikeLifetime.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local BikeConfig = require(Shared:WaitForChild("BikeConfig"))
local RideConfig = require(Shared:WaitForChild("RideConfig"))
local BikeCustom = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("BikeCustom"))
local BikeAura = require(Shared:WaitForChild("BikeAura")) -- vfx: тег ауры (частицы навешивает клиент)

local BikeService = {}

-- Цвета заглушки по редкости (до моделей из Blender; палитра GDD §7)
local RARITY_COLOR: { [string]: Color3 } = {
	Common = Color3.fromRGB(40, 132, 220),
	Uncommon = Color3.fromRGB(70, 170, 110),
	Rare = Color3.fromRGB(60, 90, 200),
	Epic = Color3.fromRGB(150, 70, 190),
	Legendary = Color3.fromRGB(230, 150, 40),
	Mythic = Color3.fromRGB(255, 59, 92), -- v4 (#FF3B5C, как превью 3d)
}
local L, W, T, STANCE = 4.8, 1.25, 0.22, 1.0 -- = RideConfig.BikeLength/Width/Thickness/StanceHalf

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Заглушка: дека вдоль X (нос = −X), верх деки на Y = 0, точки FootFront/FootBack/TrailPoint.
local function placeholder(bikeId: string): Model
	local m = Instance.new("Model")
	local color = RARITY_COLOR[BikeConfig.Get(bikeId).Rarity] or RARITY_COLOR.Common
	local deckLen = L - W
	local deck = part("Deck", Vector3.new(deckLen, T, W), CFrame.new(0, -T / 2, 0), color, m)
	deck:SetAttribute("BikeSlot", "Graphic") -- v3 кастом (BikeCustom): графика/наклейка на деку
	for _, s in { -1, 1 } do
		local tipCf = CFrame.new(s * deckLen / 2, -T / 2 + 0.04, 0) * CFrame.Angles(0, 0, -s * math.rad(10))
		local tip = part("Tip", Vector3.new(T, W, W), tipCf * CFrame.Angles(0, 0, math.rad(90)), color, m)
		tip.Shape = Enum.PartType.Cylinder
	end
	local base = part("Base", Vector3.new(deckLen + 0.1, 0.06, W + 0.04), CFrame.new(0, -T - 0.02, 0), Color3.fromRGB(28, 32, 40), m)
	base:SetAttribute("BikeSlot", "Edge")
	for _, x in { -STANCE, STANCE } do
		local b = part("Binding", Vector3.new(0.7, 0.12, W * 0.92), CFrame.new(x, 0.06, 0), Color3.fromRGB(30, 33, 38), m)
		b:SetAttribute("BikeSlot", "Bindings")
	end
	for name, pos in { FootFront = Vector3.new(-STANCE, T / 2, 0), FootBack = Vector3.new(STANCE, T / 2, 0), TrailPoint = Vector3.new(STANCE + deckLen * 0.35, -T / 2, 0) } do
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = pos
		a.Parent = deck
	end
	m.PrimaryPart = deck
	return m
end

local function findAtt(model: Model, name: string): Attachment?
	local a = model:FindFirstChild(name, true)
	return if a and a:IsA("Attachment") then a else nil
end

-- Пространство «деки»: центр между ног на верхе деки, нос = −X, верх = +Y (как Ride/Bike.deckFrame)
local function deckFrame(model: Model): CFrame
	local ff, fb = findAtt(model, "FootFront"), findAtt(model, "FootBack")
	if ff and fb then
		local a, b = ff.WorldPosition, fb.WorldPosition
		local x = (b - a).Unit
		local up = ff.WorldCFrame.UpVector
		up = (up - x * up:Dot(x)).Unit
		return CFrame.fromMatrix((a + b) / 2, x, up)
	end
	return model:GetPivot()
end

local function rootHeight(char: Model): number
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return (hum and hum.HipHeight or 2) + (root and root.Size.Y / 2 or 1)
end

-- v3: custom — кастом доски игрока (DataService.BikeCustom), применяется до сварки.
-- v4: модель масштабируется RideConfig.BikeModelScale (доска крупнее; FootFront/FootBack масштабируются вместе —
--     клиент Ride.Bike ставит деку по ним, IK ног — по RideConfig.StanceHalf = 1.0 × масштаб).
--     deckOffset — где «пространство деки» (центр между креплений, нос = −X, верх = +Y) относительно HRP;
--     nil = под ногами (езда). Статуи пьедестала передают свою позу доски (Podium/Poses).
function BikeService.Attach(char: Model, bikeId: string, custom: BikeCustom.Custom?, deckOffset: CFrame?): Model?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	BikeService.Remove(char)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local bikes = assets and assets:FindFirstChild("Bikes")
	local src = bikes and bikes:FindFirstChild(bikeId)
	local m: Model = if src and src:IsA("Model") then src:Clone() else placeholder(bikeId)
	m.Name = "Bike"
	m:SetAttribute("BikeId", bikeId)
	BikeAura.Mark(m, if deckOffset then "Showcase" else "Ride") -- vfx: аура Legendary+ (статуя пьедестала = витрина)
	local okCustom, errCustom = pcall(BikeCustom.Apply, m, custom) -- может заменить деку на месте → PrimaryPart берём после
	if not okCustom then
		warn("[Bike] custom failed:", errCustom)
	end
	local primary = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	if not primary then
		m:Destroy()
		return nil
	end
	m.PrimaryPart = primary :: BasePart
	local scale = RideConfig.BikeModelScale or 1
	if math.abs(m:GetScale() - scale) > 1e-3 then
		m:ScaleTo(scale) -- клон из Assets всегда 1.0 → итог ровно scale
	end
	local deckCf = deckFrame(m)
	local want = root.CFrame * (deckOffset or CFrame.new(0, -rootHeight(char), 0))
	local primaryCf = want * deckCf:Inverse() * (primary :: BasePart).CFrame
	m:PivotTo(primaryCf * (primary :: BasePart).CFrame:Inverse() * m:GetPivot()) -- primary → primaryCf
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CollisionGroup = "Rider"
			if d ~= primary then
				local w = Instance.new("WeldConstraint")
				w.Name = "BikePartWeld"
				w.Part0, w.Part1 = primary :: BasePart, d
				w.Parent = d
			end
		end
	end
	local weld = Instance.new("Weld")
	weld.Name = "BikeWeld"
	weld.Part0 = root
	weld.Part1 = primary :: BasePart
	weld.C0 = root.CFrame:Inverse() * (primary :: BasePart).CFrame
	weld.Parent = root
	m.Parent = char
	return m
end

function BikeService.Remove(char: Model)
	local root = char:FindFirstChild("HumanoidRootPart")
	local w = root and root:FindFirstChild("BikeWeld")
	if w then
		w:Destroy()
	end
	local old = char:FindFirstChild("Bike")
	if old then
		old:Destroy()
	end
end

-- Крах: доска отрывается и летит отдельно (видно всем; у владельца своя локальная копия, см. client/Crash).
function BikeService.Detach(char: Model, velocity: Vector3)
	local root = char:FindFirstChild("HumanoidRootPart")
	local w = root and root:FindFirstChild("BikeWeld")
	if w then
		w:Destroy()
	end
	local bike = char:FindFirstChild("Bike") :: Model?
	if not bike then
		return
	end
	bike.Parent = workspace
	local rng = Random.new()
	for _, d in bike:GetDescendants() do
		if d:IsA("BasePart") then
			d.Massless = false
			d.CanCollide = true
		end
	end
	local primary = bike.PrimaryPart
	if primary then
		primary.AssemblyLinearVelocity = velocity + Vector3.new(rng:NextNumber(-1, 1), 1, rng:NextNumber(-1, 1)) * RunConfig.BikeKick
		primary.AssemblyAngularVelocity = rng:NextUnitVector() * 10
	end
	Debris:AddItem(bike, RunConfig.BikeLifetime)
end

return BikeService
