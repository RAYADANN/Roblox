--!strict
-- Boot only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local AssetPreload = require(script.core.AssetPreload)
local ClientSystems = require(script.core.ClientSystems)
local LoadingScreen = require(script.ui.LoadingScreen)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local ScreenOrientation = require(script.core.ScreenOrientation)
local UiScreen = require(script.ui.util.UiScreen)
local ViewportLayout = require(script.ui.util.ViewportLayout)
local Zap = require(script.net.NetClient)

Logger.setMinLevel(if RunService:IsStudio() then "debug" else "warn")

pcall(function()
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, true)
end)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

ViewportLayout.start()
ScreenOrientation.apply()

local loading = LoadingScreen.show(playerGui)
loading.setStatus("Loading UI…")
AssetPreload.run(playerGui, function(progress: number)
    loading.setProgress(progress * 0.35)
end)

loading.setStatus("Loading models…")
AssetPreload.warmTemplates(function(progress: number)
    loading.setProgress(0.35 + progress * 0.25)
end)

loading.setStatus("Loading zones…")
pcall(function()
    Zap.WarmZones.Call(0)
end)
AssetPreload.warmStreamedZones(player, function(progress: number)
    loading.setProgress(0.6 + progress * 0.4)
end)

loading.setStatus("Starting…")
loading.setProgress(1)
loading.close()

ClientSystems.start()

local Packages = ReplicatedStorage:WaitForChild("Packages")
local GameRoot = require(script.ui.GameRoot)
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)

local designGui = playerGui:FindFirstChild("ScreenGui")
if designGui ~= nil and designGui:IsA("ScreenGui") then
    designGui.Enabled = false
end

local screenGui = UiScreen.ensure(playerGui, "GameUI", "hud")
local root = ReactRoblox.createRoot(screenGui)
root:render(React.createElement(GameRoot))

Logger.info("client", "boot complete")
