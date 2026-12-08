-- Витрина боевых эффектов (Script, RunContext = Client). Цикл повтора каждые ~3 с + клик по подставке.
-- Играет те же шаблоны и тот же код, что в бою: StarterPlayerScripts.client.vfx.CombatFx.
local Players = game:GetService("Players")
local root = script.Parent
local player = Players.LocalPlayer
local ps = player:WaitForChild("PlayerScripts")
local mod = ps:WaitForChild("client", 30) and ps.client:WaitForChild("vfx", 30) and ps.client.vfx:WaitForChild("CombatFx", 30)
if not mod then return end
local CombatFx = require(mod)

local function playSlot(slot)
	local kind = slot:GetAttribute("Effect")
	local at = slot:FindFirstChild("At")
	if not at then return end
	local cf = at.CFrame
	if kind == "Release" then
		CombatFx.play("ThrowRelease", cf)
	elseif kind == "Trail" then
		local knife = slot:FindFirstChild("FlyKnife")
		if knife then
			local tr = knife:FindFirstChildWhichIsA("Trail", true)
			local a, b = slot:FindFirstChild("From"), slot:FindFirstChild("To")
			if tr and a and b then
				tr.Enabled = true
				for i = 0, 24 do
					local p = a.Position:Lerp(b.Position, i / 24)
					knife:PivotTo(CFrame.lookAt(p, b.Position) * CFrame.Angles(0, 0, i * 0.9))
					task.wait(1 / 60)
				end
				tr.Enabled = false
				CombatFx.playImpact("Concrete", b.Position, (a.Position - b.Position).Unit)
			end
		end
	elseif kind == "Hit" then
		CombatFx.play("Hit_Player", cf)
	elseif kind == "Death" then
		CombatFx.play("Death", cf)
		task.delay(0.45, function() CombatFx.play("DeathDissolve", cf) end)
	elseif kind == "Spawn" then
		CombatFx.play("Spawn", cf)
	else
		CombatFx.playImpact(kind, cf.Position, cf.UpVector)
	end
end

local slots = {}
for _, s in root:GetChildren() do
	if s:GetAttribute("Effect") then
		table.insert(slots, s)
		local cd = s:FindFirstChildWhichIsA("ClickDetector", true)
		if cd then cd.MouseClick:Connect(function() playSlot(s) end) end
	end
end
table.sort(slots, function(a, b) return a.Name < b.Name end)
while root.Parent do
	if root:GetAttribute("Loop") ~= false then
		for _, s in slots do task.spawn(playSlot, s) task.wait(0.25) end
	end
	task.wait(3)
end
