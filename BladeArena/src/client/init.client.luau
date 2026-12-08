--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.shared.util.Logger)
local ViewportLayout = require(script.ui.util.ViewportLayout)
local UiScreen = require(script.ui.util.UiScreen)
local ScreenOrientation = require(script.core.ScreenOrientation)
local VfxController = require(script.core.VfxController)
local VfxNetBridge = require(script.core.VfxNetBridge)
local CombatClient = require(script.combat.CombatClient)
local MatchClient = require(script.match.MatchClient)
local MoveStateNet = require(script.movement.MoveStateNet)
local ThirdPersonAnims = require(script.thirdperson.ThirdPersonAnims)
local LoadoutController = require(script.loadout.LoadoutController)

local RunService = game:GetService("RunService")
Logger.applyDevFlag(workspace, RunService:IsStudio()) -- coder-hitreg: debug только при workspace.BA_DevLogs = true

ViewportLayout.start()
ScreenOrientation.apply()
VfxController.start()
VfxNetBridge.start()
CombatClient.start()
MatchClient.start()
MoveStateNet.start() -- MoveState игрока → сервер (атрибут персонажа для других)
ThirdPersonAnims.start() -- кунаи в руках и анимации тела других игроков/ботов (animator)

local Packages = ReplicatedStorage:WaitForChild("Packages")
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)
local GameRoot = require(script.ui.GameRoot)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = UiScreen.ensure(playerGui, "GameUI", "hud")
local root = ReactRoblox.createRoot(screenGui)
root:render(React.createElement(GameRoot))

-- Loadout (ui_loadout_v1): отдельный ScreenGui поверх HUD; клавиша B / геймпад Y, LOADOUT в таблице на телефоне.
LoadoutController.start()
if RunService:IsStudio() then
	require(script.dev.VfxSkinCycle).start() -- F9: смена скина по кругу среди 11 скинов v7 (только Studio)
end
local LoadoutRoot = require(script.ui.loadout.LoadoutRoot)
local loadoutGui = UiScreen.ensure(playerGui, "LoadoutUI", "modal")
loadoutGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- ZIndex внутри карточек относительно родителя
ReactRoblox.createRoot(loadoutGui):render(React.createElement(LoadoutRoot, { controller = LoadoutController }))

-- Лобби (UI v4 этап 3, ui-lobby 22.11): режим лобби + HUD лобби и страницы меню (свой ScreenGui под Loadout).
local LobbyClient = require(script.lobby.LobbyClient)
LobbyClient.start()
local LobbyRoot = require(script.ui.ra.lobby.LobbyRoot)
local lobbyGui = UiScreen.ensure(playerGui, "LobbyUI", "hud")
lobbyGui.DisplayOrder = 30 -- над HUD матча (20), под Loadout (92)
lobbyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ReactRoblox.createRoot(lobbyGui):render(React.createElement(LobbyRoot, { lobby = LobbyClient, loadout = LoadoutController, match = MatchClient }))

-- Настройки (UI v4 этап 4, ui-settings 22.11): профиль, привязки клавиш, применение, окно SettingsUI (P / док / матч).
require(script.settings.SettingsClient).start()

Logger.info("client", "boot complete")
