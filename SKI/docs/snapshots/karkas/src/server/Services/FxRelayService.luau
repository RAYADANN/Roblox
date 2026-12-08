--!strict
-- FxRelayService (coder-systems v4): ретранслятор эффектов, которые клиент рисует только у себя.
--   Uber: клиент-владелец шлёт Zap UberFx(name) в начале Uber-трюка (RunClient/UberRelay по Ride.Event "UberStart"),
--   сервер проверяет (игрок едет — RideState "Riding", имя из TrickConfig.Ubers, не чаще MIN_GAP) и рассылает
--   UberFxShow(userId, name) всем остальным → их клиент зовёт Fx.Uber(персонаж, name) (эффект по Fx_UberFx игрока).
-- Unreliable: потерянный пакет = один невидимый эффект, не страшно.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local TrickConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig")) :: any
local Analytics = require(script.Parent:WaitForChild("AnalyticsService")) -- analytics 14.11

local FxRelayService = {}

local MIN_GAP = 1.0 -- с между Uber одного игрока (Uber длится дольше; спам отсекаем)
local last: { [Player]: number } = {}

local function onUber(player: Player, v: { name: string })
	local now = os.clock()
	if player:GetAttribute("RideState") ~= "Riding" or (last[player] and now - last[player] < MIN_GAP) then
		return
	end
	local ubers = TrickConfig.Ubers or {}
	local name = if type(v.name) == "string" and ubers[v.name] ~= nil then v.name else ""
	last[player] = now
	if name ~= "" then
		Analytics.RunUber(player, name) -- analytics: воронка Run, шаг FirstUber
	end
	Net.UberFxShow.FireExcept(player, { userId = player.UserId, name = name })
end

function FxRelayService.Start()
	Net.UberFx.On(onUber)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return FxRelayService
