--!strict
-- Bones (coder-systems): переломы во время краха (GDD §5). Удар = резкий скачок скорости части тела
-- (|v_prev − v_now| ≥ RunConfig.BoneImpactSpeed за кадр), пока эта часть касается мира (Touched не позже
-- BoneTouchWindow). Ломается следующая целая кость этой части (BoneConfig.ByPart, по Order), каждая — один раз.
-- Деньги для всплывашки = EconomyConfig.BoneCash(..., скорость до удара, x2/VIP игрока) — сервер пересчитает.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoneConfig = require(Shared:WaitForChild("BoneConfig"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))

export type Broken = { bone: string, name: string, part: string, speed: number, cash: number }

local Bones = {}
Bones.__index = Bones

export type Bones = typeof(setmetatable(
	{} :: {
		Char: Model,
		Parts: { BasePart },
		Prev: { [BasePart]: Vector3 },
		Touch: { [string]: number },
		Broken: { [string]: boolean },
		List: { Broken },
		LastBreak: number,
		Conns: { RBXScriptConnection },
		OnBreak: (Broken, BasePart) -> (),
	},
	Bones
))

local function playerMult(): number
	local p = Players.LocalPlayer
	local m = 1
	if p:GetAttribute("CashX2") == true then
		m *= EconomyConfig.CashX2Multiplier
	end
	if p:GetAttribute("Vip") == true then
		m *= EconomyConfig.VipMultiplier
	end
	return m
end

-- colliders: коллайдеры рэгдолла (атрибут BodyPart) — по ним ловим касания; без рига — сами части тела.
function Bones.new(char: Model, colliders: { BasePart }, onBreak: (Broken, BasePart) -> ()): Bones
	local self = setmetatable({
		Char = char,
		Parts = {},
		Prev = {},
		Touch = {},
		Broken = {},
		List = {},
		LastBreak = -math.huge,
		Conns = {},
		OnBreak = onBreak,
	}, Bones)
	for name in BoneConfig.ByPart do
		local p = char:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			table.insert(self.Parts, p)
			self.Prev[p] = p.AssemblyLinearVelocity
		end
	end
	local sources: { BasePart } = if #colliders > 0 then colliders else self.Parts
	for _, c in sources do
		local bodyName = c:GetAttribute("BodyPart")
		local name = if type(bodyName) == "string" then bodyName else c.Name
		table.insert(self.Conns, c.Touched:Connect(function(other: BasePart)
			if other.CanCollide and not other:IsDescendantOf(char) and other.CollisionGroup ~= "Rider" then
				self.Touch[name] = os.clock()
			end
		end))
	end
	return self
end

function Bones.Step(self: Bones)
	local now = os.clock()
	for _, p in self.Parts do
		local v = p.AssemblyLinearVelocity
		local prev = self.Prev[p] or v
		self.Prev[p] = v
		local dv = (prev - v).Magnitude
		if dv >= RunConfig.BoneImpactSpeed
			and now - (self.Touch[p.Name] or -math.huge) <= RunConfig.BoneTouchWindow
			and now - self.LastBreak >= RunConfig.BoneGlobalCooldown
		then
			self:Break(p, prev.Magnitude)
		end
	end
end

function Bones.Break(self: Bones, part: BasePart, speed: number)
	for _, b in BoneConfig.ByPart[part.Name] or {} do
		if not self.Broken[b.Id] then
			self.Broken[b.Id] = true
			self.LastBreak = os.clock()
			local info: Broken = {
				bone = b.Id,
				name = b.Name,
				part = part.Name,
				speed = speed,
				cash = EconomyConfig.BoneCash(b.Base, b.Mult, speed, playerMult()),
			}
			table.insert(self.List, info)
			self.OnBreak(info, part)
			return
		end
	end
end

function Bones.Destroy(self: Bones)
	for _, c in self.Conns do
		c:Disconnect()
	end
	table.clear(self.Conns)
end

return Bones
