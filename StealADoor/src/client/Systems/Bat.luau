--!strict
-- Systems/Bat (coder-systems): клиент биты. Tool "Bat" (выдаёт сервер) → Activated → Net.HitWithBat (цель — на сервере).
-- Отклик сразу: Systems.BatSwung + анимация ReplicatedStorage.Assets.Anims.BatSwing (animator), если она есть.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local BaseConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BaseConfig"))

local player = Players.LocalPlayer
local Bat = {}

local last = 0
local hooked: { [Tool]: boolean } = {}

local function playSwing(char: Model)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local anims = assets and assets:FindFirstChild("Anims")
	local anim = anims and anims:FindFirstChild("BatSwing")
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if anim and anim:IsA("Animation") and animator then
		animator:LoadAnimation(anim):Play(0.05)
	end
end

local function hook(tool: Instance, systems: any)
	if not tool:IsA("Tool") or tool.Name ~= "Bat" or hooked[tool] then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(function()
		local now = os.clock()
		if now - last < BaseConfig.Steal.BatCooldown then
			return
		end
		last = now
		local char = player.Character
		if char then
			playSwing(char)
		end
		systems.BatSwung:Fire()
		Net.HitWithBat.Fire()
	end)
	tool.Destroying:Connect(function()
		hooked[tool] = nil
	end)
end

function Bat.Start(systems: any)
	local function watch(container: Instance)
		container.ChildAdded:Connect(function(c)
			hook(c, systems)
		end)
		for _, c in container:GetChildren() do
			hook(c, systems)
		end
	end
	local backpack = player:WaitForChild("Backpack")
	watch(backpack)
	player.CharacterAdded:Connect(watch)
	if player.Character then
		watch(player.Character)
	end
	player.ChildAdded:Connect(function(c)
		if c:IsA("Backpack") then
			watch(c)
		end
	end)
end

return Bat
