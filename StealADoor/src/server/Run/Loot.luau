--!strict
-- Loot (coder-core): лутбокс на пьедестале копии мира (GDD §4.3–§4.6). Модель — DoorConfig.LootboxSource
-- (3d: LootboxVariants.<World>.<DoorRarity> / Lootboxes.<World>) или заглушка-куб. На пьедестале — anchored, нижней гранью на верх Pedestal; взят — приварен над головой
-- владельца; поймали — обратно на пьедестал. Атрибуты модели (для vfx/ui): World, Door, Base, Held (bool).
-- ProximityPrompt «Grab» (GrabPrompt) — на Pedestal; Run подключает Triggered, клиент прячет его у зрителей.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local DoorConfig = require(Shared:WaitForChild("DoorConfig"))
local Types = require(script.Parent.Parent:WaitForChild("Doors"):WaitForChild("Types"))

type Door = Types.Door

local Loot = {}
Loot.__index = Loot

export type Loot = typeof(setmetatable(
	{} :: {
		Model: Model,
		Pedestal: BasePart,
		Prompt: ProximityPrompt,
		Held: boolean,
	},
	Loot
))

local function stub(worldId: string): Model
	local info = WorldConfig.ById[worldId] or WorldConfig.List[1]
	local m = Instance.new("Model")
	local box = Instance.new("Part")
	box.Name = "Box"
	box.Size = Vector3.new(2.6, 2.6, 2.6)
	box.Color = info.Color
	box.Material = Enum.Material.Neon
	box.Parent = m
	m.PrimaryPart = box
	return m
end

local function make(door: Door): Model
	-- v1.2: модель по редкости двери (LootboxVariants.<World>.<Rarity>) → Lootboxes.<World> → заглушка.
	-- Тот же клон и на пьедестале, и над головой (Attach) — отдельной модели «в руках» нет.
	local src = DoorConfig.LootboxSource(door.World, door.Rarity)
	local m = if src then src:Clone() else stub(door.World)
	if not m.PrimaryPart then
		m.PrimaryPart = m:FindFirstChildWhichIsA("BasePart", true)
	end
	m.Name = "Lootbox"
	m:SetAttribute("World", door.World)
	m:SetAttribute("Door", door.Rarity)
	m:SetAttribute("Base", door.Base)
	return m
end

local function setPhysics(m: Model, held: boolean)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = not held
			d.CanCollide = false
			d.CanQuery = not held
			d.CanTouch = false
			d.Massless = held
		elseif d:IsA("WeldConstraint") and d.Name == "CarryWeld" then
			d:Destroy()
		end
	end
end

-- Нижней гранью на верх пьедестала.
local function seat(m: Model, pedestal: BasePart)
	local top = pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2, 0)
	m:PivotTo(top)
	local cf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, top.Position.Y - (cf.Position.Y - size.Y / 2), 0))
end

function Loot.new(door: Door): Loot
	local pedestal = door.Parts.Pedestal
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GrabPrompt"
	prompt.ActionText = "Grab"
	prompt.ObjectText = "Lootbox"
	prompt.HoldDuration = 0.25
	prompt.MaxActivationDistance = WorldConfig.Run.GrabRange
	prompt.RequiresLineOfSight = false
	prompt.Parent = pedestal
	local self = setmetatable({ Model = make(door), Pedestal = pedestal, Prompt = prompt, Held = false }, Loot)
	setPhysics(self.Model, false)
	seat(self.Model, pedestal)
	self.Model.Parent = door.Copy
	return self
end

-- Над головой игрока, приварен к HumanoidRootPart (физика — у клиента владельца вместе с персонажем).
function Loot.Attach(self: Loot, root: BasePart)
	local m = self.Model
	setPhysics(m, true)
	local cf, size = m:GetBoundingBox()
	local target = root.CFrame * CFrame.new(0, WorldConfig.Run.CarryHeight + size.Y / 2, 0)
	m:PivotTo(target * cf:ToObjectSpace(m:GetPivot()))
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Name = "CarryWeld"
			w.Part0, w.Part1 = root, d
			w.Parent = d
		end
	end
	self.Held = true
	self.Prompt.Enabled = false
	m:SetAttribute("Held", true)
end

function Loot.Return(self: Loot)
	setPhysics(self.Model, false)
	seat(self.Model, self.Pedestal)
	self.Held = false
	self.Prompt.Enabled = true
	self.Model:SetAttribute("Held", false)
end

function Loot.Destroy(self: Loot)
	self.Model:Destroy()
	self.Prompt:Destroy()
end

return Loot
