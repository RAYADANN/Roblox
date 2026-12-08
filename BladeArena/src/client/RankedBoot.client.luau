--!strict
-- Ranked на клиенте (UI v4 этап 8): RankedClient + окно Ranked (ScreenGui RankedUI, DisplayOrder 40 — как TasksUI:
-- над лобби 30 и HUD, под Loadout 92). Окно открыто, пока страница лобби = "Ranked" (док лобби, страницы меню).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local client = script.Parent
local RankedClient = require(client:WaitForChild("ranked"):WaitForChild("RankedClient"))
RankedClient.start()

local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)
local LobbyClient = require(client:WaitForChild("lobby"):WaitForChild("LobbyClient"))
local LoadoutController = require(client:WaitForChild("loadout"):WaitForChild("LoadoutController"))
local MatchClient = require(client:WaitForChild("match"):WaitForChild("MatchClient"))
local RankedRoot = require(client:WaitForChild("ui"):WaitForChild("ra"):WaitForChild("ranked"):WaitForChild("RankedRoot"))

local gui = Instance.new("ScreenGui")
gui.Name = "RankedUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 40
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
ReactRoblox.createRoot(gui):render(React.createElement(RankedRoot, {
	ranked = RankedClient,
	lobby = LobbyClient,
	loadout = LoadoutController,
	match = MatchClient,
}))
