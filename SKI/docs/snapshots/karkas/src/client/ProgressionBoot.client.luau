--!nonstrict
-- ProgressionBoot (progression 11.11): клиент заданий, наград за время и табло лобби — отдельно от UiBoot (общий файл).
--   Progression.Start() (данные + счётчики заезда) · окно «Playtime» в ui/windows/Registry (дописывается во время работы,
--   чтобы не править общий Registry) · ProgressionHost (свои ScreenGui SnowQuests / SnowQuestToast) · табло StatBoards.
-- loading-screen (11.11): UI starts after the player leaves the loading screen (ReplicatedFirst/Loading)
require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LoadingGate")).Wait()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("React"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("ReactRoblox"))

local client = script.Parent
local Progression = require(client:WaitForChild("Progression"))
Progression.Start()

local ui = client:WaitForChild("ui")
local Registry = require(ui:WaitForChild("windows"):WaitForChild("Registry"))
if Registry.Playtime == nil then
	(Registry :: any).Playtime = require(ui.windows:WaitForChild("Playtime"))
end
local ProgressionHost = require(ui:WaitForChild("hud"):WaitForChild("ProgressionHost"))
local StatBoards = require(ui:WaitForChild("world"):WaitForChild("StatBoards"))

local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("SnowProgressionRoot")
if old then
	old:Destroy()
end
local holder = Instance.new("ScreenGui") -- пустой корень React (слои — порталы в PlayerGui)
holder.Name = "SnowProgressionRoot"
holder.ResetOnSpawn = false
holder.Parent = pg
local root = ReactRoblox.createRoot(holder)
root:render(React.createElement(ProgressionHost, { playerGui = pg }))

StatBoards.Start(pg, Progression)
print("[Progression] client ready")
