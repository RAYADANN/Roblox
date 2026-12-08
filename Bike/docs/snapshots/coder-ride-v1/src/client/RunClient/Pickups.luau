--!strict
-- Pickups (coder-systems): подбор снежинок/монет (тег Pickup) во время заезда. Касание ловит Ride
-- (Ride.Event("Pickup", part)); здесь — одна группа (модель снежинки) = один пикап за заезд, группа прячется
-- локально (LocalTransparencyModifier, у других игроков остаётся) и возвращается на следующем заезде.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fx")) :: any

local Pickups = {}

local taken: { [Instance]: boolean } = {}
local count = 0

local function group(part: Instance): Instance
	local parent = part.Parent
	if parent and parent:IsA("Model") and not CollectionService:HasTag(parent, "Pickup") then
		return parent
	end
	return part
end

local function setHidden(g: Instance, hidden: boolean)
	local list = if g:IsA("BasePart") then { g :: Instance } else g:GetDescendants()
	for _, d in list do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if hidden then 1 else 0
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
			(d :: any).Enabled = not hidden
		end
	end
end

-- true = новый пикап (засчитан)
function Pickups.Take(part: Instance): boolean
	if not CollectionService:HasTag(part, "Pickup") then
		return false
	end
	local g = group(part)
	if taken[g] then
		return false
	end
	taken[g] = true
	count += 1
	setHidden(g, true)
	if part:IsA("BasePart") then
		local f = Fx.Pickup
		if type(f) == "function" then
			pcall(f, part)
		end
	end
	return true
end

function Pickups.Count(): number
	return count
end

function Pickups.Reset()
	for g in taken do
		if g.Parent then
			setHidden(g, false)
		end
	end
	table.clear(taken)
	count = 0
end

return Pickups
