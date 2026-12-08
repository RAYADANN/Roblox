--!strict
-- Задания и уровни на клиенте (UI v4 этап 6): QuestClient + окно Tasks (ScreenGui TasksUI, DisplayOrder 40 —
-- над лобби 30 и HUD, под Loadout 92). Окно открыто, пока страница лобби = "Tasks" (док лобби, страницы меню).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local client = script.Parent
local QuestClient = require(client:WaitForChild("quests"):WaitForChild("QuestClient"))
QuestClient.start()

local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)
local LobbyClient = require(client:WaitForChild("lobby"):WaitForChild("LobbyClient"))
local LoadoutController = require(client:WaitForChild("loadout"):WaitForChild("LoadoutController"))
local TasksRoot = require(client:WaitForChild("ui"):WaitForChild("ra"):WaitForChild("tasks"):WaitForChild("TasksRoot"))

local gui = Instance.new("ScreenGui")
gui.Name = "TasksUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 40
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
ReactRoblox.createRoot(gui):render(React.createElement(TasksRoot, {
	quests = QuestClient,
	lobby = LobbyClient,
	loadout = LoadoutController,
}))
