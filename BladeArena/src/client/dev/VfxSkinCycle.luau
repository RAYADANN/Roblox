--!strict
-- Только Studio: F9 в Play — следующий скин из 11 с эффектами v7 (Ripper, Chandelier, Rift, Legion, 4 Rainbow Crystal,
-- FrostDemon, SugarRush, Boo). Надпись с именем скина сверху. Сервер пускает без покупки при workspace.BA_VfxV7 = true.
-- docs/reports/vfx_v7_howto.md
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local M = {}

local LIST = {
	{ "Tactical", "Ripper" },
	{ "RoyalStiletto", "Chandelier" },
	{ "Fang", "Rift" },
	{ "Fang", "Legion" },
	{ "TwinFang", "AmethystFrost" },
	{ "TwinFang", "RoseOpal" },
	{ "TwinFang", "Aurora" },
	{ "TwinFang", "BlackOpal" },
	{ "Dragon", "FrostDemon" },
	{ "Dragon", "SugarRush" },
	{ "Dragon", "Boo" },
}

local started = false
function M.start()
	if started or not RunService:IsStudio() then
		return
	end
	started = true
	local ok, Zap = pcall(function()
		return require(script.Parent.Parent.net.NetClient)
	end)
	if not ok then
		warn("[VfxSkinCycle] нет NetClient")
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "VfxSkinCycle"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 200
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 8)
	label.Size = UDim2.fromOffset(280, 26)
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.BackgroundTransparency = 0.45
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.Text = "F9 — скины v7"
	label.Parent = gui
	Instance.new("UICorner", label).CornerRadius = UDim.new(0, 6)

	local i = 0
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode ~= Enum.KeyCode.F9 then -- F9 открывает консоль Roblox: processed не проверяем
			return
		end
		if workspace:GetAttribute("BA_VfxV7") ~= true then
			label.Text = "BA_VfxV7 выключен"
			return
		end
		i = i % #LIST + 1
		local knife, skin = LIST[i][1], LIST[i][2]
		label.Text = `{i}/{#LIST}  {knife} · {skin}`
		Zap.LoadoutEquip.Fire({ kind = "Knife", id = knife })
		Zap.LoadoutEquip.Fire({ kind = "Skin", id = knife .. "@" .. skin })
	end)
end

return M
