--!strict
-- RunEvents (progression, 11.11): серверная шина событий заезда — чтобы новые системы (задания и т.п.) узнавали итог
-- заезда, не правя RunManager. RunManager.onRunEnd в самом конце: RunEvents.Ended:Fire(player, info).
--   info = { runId, zone, finished, aborted, crashed, style, meters, time, maxSpeed (studs/s), bones (кол-во),
--            bestCombo, maxMult, tumble, flips (обороты в падении), revives }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Signal = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("Signal")) :: any

local RunEvents = {}
RunEvents.Ended = Signal.new()
-- race (14.11): райдер упал (RunCrashed принят) — (player, runId, raceId?); гонка ставит респаун через CrashTime.
RunEvents.Crashed = Signal.new()
-- race (14.11): RunEnd гоночного заезда проверен (RunValidate) — (player, raceId, res, style); денег RunManager не платит.
RunEvents.RaceRunEnded = Signal.new()

-- сборка info из того, что уже посчитал RunManager (RunValidate.Result + style)
function RunEvents.Info(runId: number, zone: number, crashed: boolean, revives: number, res: any, style: number): { [string]: any }
	local maxMult = 0
	for _, c in res.combos or {} do
		maxMult = math.max(maxMult, tonumber(c.multiplier) or 0)
	end
	return {
		runId = runId,
		zone = zone,
		finished = res.finished == true,
		aborted = res.aborted == true,
		crashed = crashed,
		style = math.max(0, tonumber(style) or 0),
		meters = tonumber(res.meters) or 0,
		time = tonumber(res.time) or 0,
		maxSpeed = tonumber(res.maxSpeed) or 0,
		bones = if type(res.bones) == "table" then #res.bones else 0,
		bestCombo = tonumber(res.bestCombo) or 0,
		maxMult = maxMult,
		tumble = tonumber(res.tumble) or 0,
		flips = tonumber(res.flips) or 0,
		revives = revives,
	}
end

return RunEvents
