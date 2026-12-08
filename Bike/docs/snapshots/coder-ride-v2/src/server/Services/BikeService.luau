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
local BikeRig = require(Shared:WaitForChild("BikeRig")) -- coder-ride v1: сборка/суставы велосипеда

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
-- coder-ride v1 (GDD §4.2 / §7): велосипед. Модель Assets.Bikes.<Id> (части Frame/Fork/…, точки, перёд = −Z),
-- иначе dev-заглушка Shared.BikeRig.BuildPlaceholder (только пока моделей нет). Shared.BikeRig.Prepare строит
-- Motor6D (колёса, вилка+руль, шатун+педали — их крутит клиент Ride), прочие части — WeldConstraint к Frame.
-- «Рама» велосипеда (земля между колёсами, LookVector = перёд) ставится на HRP·(0, −rootHeight, 0); deckOffset —
-- своя поза (статуи). custom (BikeCustom) — до сварки, как раньше (для велосипедов пока ничего не меняет).
function BikeService.Attach(char: Model, bikeId: string, custom: BikeCustom.Custom?, deckOffset: CFrame?): Model?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	BikeService.Remove(char)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local bikes = assets and assets:FindFirstChild("Bikes")
	local src = bikes and bikes:FindFirstChild(bikeId)
	local m: Model
	if src and src:IsA("Model") and BikeRig.IsBike(src) then
		m = src:Clone()
	else
		m = BikeRig.BuildPlaceholder(RARITY_COLOR[BikeConfig.Get(bikeId).Rarity] or RARITY_COLOR.Common)
	end
	m.Name = "Bike"
	m:SetAttribute("BikeId", bikeId)
	BikeAura.Mark(m, if deckOffset then "Showcase" else "Ride") -- vfx: аура Legendary+ (статуя пьедестала = витрина)
	local okCustom, errCustom = pcall(BikeCustom.Apply, m, custom)
	if not okCustom then
		warn("[Bike] custom failed:", errCustom)
	end
	local scale = RideConfig.BikeModelScale or 1
	if math.abs(m:GetScale() - scale) > 1e-3 then
		m:ScaleTo(scale)
	end
	if not BikeRig.Prepare(m, "Rider") then
		warn("[Bike] " .. bikeId .. ": модель не по контракту (части/точки) — заглушка")
		m:Destroy()
		m = BikeRig.BuildPlaceholder(RARITY_COLOR.Common)
		m.Name = "Bike"
		m:SetAttribute("BikeId", bikeId)
		BikeRig.Prepare(m, "Rider")
	end
	local frame = BikeRig.FrameOf(m)
	local primary = m.PrimaryPart
	if not (frame and primary) then
		m:Destroy()
		return nil
	end
	local want = root.CFrame * (deckOffset or CFrame.new(0, -rootHeight(char), 0))
	local primaryCf = want * frame:ToObjectSpace(primary.CFrame)
	m:PivotTo(primaryCf * primary.CFrame:ToObjectSpace(m:GetPivot())) -- рама → want
	local weld = Instance.new("Weld")
	weld.Name = "BikeWeld"
	weld.Part0 = root
	weld.Part1 = primary
	weld.C0 = root.CFrame:ToObjectSpace(primary.CFrame)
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
