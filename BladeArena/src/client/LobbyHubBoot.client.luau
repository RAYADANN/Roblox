--!strict
-- Лобби BladeHub (coder-lb 30.11): лидерборды + статуи игроков №1 (lobby/LeaderboardBoards) и витрины (lobby/LobbyStands).
-- LobbyClient/LoadoutController — общие модули (init.client их уже запускает; start идемпотентен у них самих).

local client = script.Parent
local LobbyClient = require(client:WaitForChild("lobby"):WaitForChild("LobbyClient"))
local LoadoutController = require(client:WaitForChild("loadout"):WaitForChild("LoadoutController"))
require(client.lobby:WaitForChild("LeaderboardBoards")).start(LobbyClient)
require(client.lobby:WaitForChild("LobbyStands")).start(LobbyClient, LoadoutController)
-- ui-freeskin 01.12: окно FREE EPIC SKIN — подарок в лобби (ProximityPrompt) и ответ сервера (ShopResult "freeSkin").
require(client.lobby:WaitForChild("FreeSkinClient")).start(require(client:WaitForChild("economy"):WaitForChild("EconomyClient")))
