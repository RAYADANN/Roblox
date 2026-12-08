--!strict
-- Рэгдолл при смерти (GDD §4.3): Motor6D → BallSocketConstraint + импульс от попадания.
-- Вызывать НА СЕРВЕРЕ (тело реплицируется всем). Идемпотентно (атрибут "Ragdolled").
-- Для рэгдолла у Humanoid должно быть BreakJointsOnDeath = false (ставит тот, кто спавнит).
-- Используют: боты (src/server/bots) и, по желанию, CombatServer coder-systems для игроков.

local Ragdoll = {}

function Ragdoll.prepare(humanoid: Humanoid)
	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
end

function Ragdoll.apply(character: Model, impulse: Vector3?)
	if character:GetAttribute("Ragdolled") then
		return
	end
	character:SetAttribute("Ragdolled", true)
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:ChangeState(Enum.HumanoidStateType.Physics)
		hum.AutoRotate = false
	end
	for _, m in character:GetDescendants() do
		if m:IsA("Motor6D") and m.Part0 and m.Part1 then
			local a0 = Instance.new("Attachment")
			a0.Name = "RagA0"
			a0.CFrame = m.C0
			a0.Parent = m.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "RagA1"
			a1.CFrame = m.C1
			a1.Parent = m.Part1
			local bs = Instance.new("BallSocketConstraint")
			bs.Attachment0 = a0
			bs.Attachment1 = a1
			bs.LimitsEnabled = true
			bs.TwistLimitsEnabled = true
			bs.UpperAngle = 60
			bs.TwistLowerAngle = -45
			bs.TwistUpperAngle = 45
			bs.Parent = m.Part0
			m.Enabled = false
		end
	end
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			p.CanCollide = true
		end
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.CanCollide = false
		if impulse then
			root:ApplyImpulse(impulse * root.AssemblyMass)
		end
	end
end

return Ragdoll
