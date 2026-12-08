--!strict
-- Systems/Ragdoll (coder-systems): клиент владельца при рэгдолле (физика персонажа у клиента). Сервер
-- (RagdollService) ставит атрибут персонажа Ragdolled + RagdollImpulse и включает суставы; здесь — Humanoid в
-- Physics + импульс, по окончании — GettingUp и выпрямление. Systems.Ragdolled(bool) — для камеры/звука.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local Ragdoll = {}

local function bind(char: Model, systems: any)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not hum or not root then
		return
	end
	char:GetAttributeChangedSignal("Ragdolled"):Connect(function()
		if char:GetAttribute("Ragdolled") == true then
			hum:ChangeState(Enum.HumanoidStateType.Physics)
			local impulse = char:GetAttribute("RagdollImpulse")
			if typeof(impulse) == "Vector3" then
				root.AssemblyLinearVelocity = impulse
			end
			systems.Ragdolled:Fire(true)
		else
			local look = root.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			root.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 2, 0), root.Position + Vector3.new(0, 2, 0) + (if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis))
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			systems.Ragdolled:Fire(false)
		end
	end)
end

function Ragdoll.Start(systems: any)
	player.CharacterAdded:Connect(function(c)
		bind(c, systems)
	end)
	if player.Character then
		task.spawn(bind, player.Character, systems)
	end
end

return Ragdoll
