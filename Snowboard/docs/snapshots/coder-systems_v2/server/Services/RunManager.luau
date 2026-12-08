--!strict
-- RunManager (coder-systems): жизненный цикл заезда на сервере (GDD §3.1, §9; contracts «Оркестрация заезда»).
--   RequestRun(zone) → проверки (профиль, участок открыт, кулдаун, есть StartGate) → при надобности респаун
--   (после краха тело — рэгдолл) → доска на персонаже (BoardService) → телепорт на StartGate → стрим вокруг
--   старта → RunStart (runId, startCFrame, goTime, boardId, ghost, track) → RideState Countdown → Riding в goTime.
--   RunCrashed → RideState Crashed, рэгдолл на сервере (видят все), доска отлетает.
--   RunEnd → RunValidate (античит) → деньги × множитель → рекорды/призрак/статы → RunResult → RideState Results.
--   LeaveResults → RideState Lobby + респаун в лобби. Таймаут без RunEnd → заезд отменяется (без денег).
-- Атрибуты Player: RideState ("Lobby"/"Countdown"/"Riding"/"Crashed"/"Results"), Zone (участок заезда).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local Ragdoll = require(Shared:WaitForChild("Ragdoll"))
local Base64 = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("Base64"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local TrackService = require(script.Parent:WaitForChild("TrackService"))
local BoardService = require(script.Parent:WaitForChild("BoardService"))
local CharacterService = require(script.Parent:WaitForChild("CharacterService"))
local LeaderboardService = require(script.Parent:WaitForChild("LeaderboardService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local RunValidate = require(script.Parent:WaitForChild("RunValidate"))

local RunManager = {}

type Run = {
	Id: number,
	Zone: number,
	BoardId: string,
	GoTime: number,
	Crashed: boolean,
	CrashedAt: number?, -- coder-crash v2: os.clock() прихода RunCrashed (потолки трюков падения)
	Ended: boolean,
	TrackLength: number,
	TrackPickups: number,
}

local runs: { [Player]: Run } = {}
local lastRequest: { [Player]: number } = {}
local nextId: { [Player]: number } = {}
local starting: { [Player]: boolean } = {}

local function setState(player: Player, state: string)
	player:SetAttribute("RideState", state)
end

function RunManager.State(player: Player): string
	local s = player:GetAttribute("RideState")
	return if type(s) == "string" then s else "Lobby"
end

local function newId(player: Player): number
	local id = ((nextId[player] or 0) % 65535) + 1
	nextId[player] = id
	return id
end

-- Нужен свежий персонаж: мёртв, рэгдолл после краха, нет рига.
local function needsRespawn(player: Player): boolean
	local char, hum = CharacterService.Alive(player)
	if not char or not hum then
		return true
	end
	if char:GetAttribute("Ragdolled") == true then
		return true
	end
	return false -- риг ещё строится (CharacterService) — дождёмся в freshCharacter
end

local function freshCharacter(player: Player): Model?
	if needsRespawn(player) then
		CharacterService.Respawn(player)
	end
	local t0 = os.clock()
	while player.Parent == Players and os.clock() - t0 < RunConfig.RespawnWait do
		local char = CharacterService.Alive(player)
		if char and Ragdoll.IsBuilt(char) and char:GetAttribute("Ragdolled") ~= true then
			return char
		end
		task.wait(0.1)
	end
	return nil
end

local function cancel(player: Player, run: Run, why: string)
	if run.Ended then
		return
	end
	run.Ended = true
	runs[player] = nil
	print(("[Run] cancel %s run %d: %s"):format(player.Name, run.Id, why))
	Net.RunResult.Fire(player, {
		runId = run.Id,
		zone = run.Zone,
		accepted = false,
		finished = false,
		aborted = true,
		distance = 0,
		time = 0,
		maxSpeed = 0,
		bones = {},
		cashDistance = 0,
		cashBones = 0,
		cashPickups = 0,
		cashFinish = 0,
		tumble = 0,
		airtime = 0,
		flips = 0,
		cashStunts = 0,
		multiplier = 1,
		total = 0,
		newRecord = false,
		recordKind = "None",
	})
	setState(player, "Results")
end

local function ghostFor(d: DataService.Data, zone: number): buffer?
	local r = d.Records[tostring(zone)]
	if not r or type(r.Ghost) ~= "string" or r.Ghost == "" then
		return nil
	end
	local b = Base64.Decode(r.Ghost)
	if b and buffer.len(b) <= 24576 then
		return b
	end
	return nil
end

local function onRequestRun(player: Player, v: { zone: number })
	local now = os.clock()
	if starting[player] or (lastRequest[player] and now - lastRequest[player] < RunConfig.RequestCooldown) then
		return
	end
	lastRequest[player] = now
	local d = DataService.Get(player)
	local zone = v.zone
	if not d then
		return EconomyService.Reply(player, "Run", false, "NotLoaded")
	elseif zone < 1 or zone > RunConfig.ZoneCount then
		return EconomyService.Reply(player, "Run", false, "BadId", tostring(zone))
	elseif zone > d.UnlockedZones then
		return EconomyService.Reply(player, "Run", false, "Locked", tostring(zone), (EconomyConfig.Zones[zone] or {}).Price)
	end
	local startCf = TrackService.StartCFrame(zone)
	if not startCf then
		warn("[Run] no StartGate for zone", zone)
		return EconomyService.Reply(player, "Run", false, "NoTrack", tostring(zone))
	end
	local old = runs[player]
	if old and not old.Ended then -- рестарт без RunEnd: старый заезд пропадает без денег
		old.Ended = true
		runs[player] = nil
	end
	starting[player] = true
	local ok, err = pcall(function()
		local char = freshCharacter(player)
		if not char then
			EconomyService.Reply(player, "Run", false, "Busy")
			setState(player, "Lobby")
			return
		end
		local boardId = DataService.EquippedBoard(d)
		BoardService.Attach(char, boardId)
		char:PivotTo(startCf)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
		end
		pcall(function()
			player:RequestStreamAroundAsync(startCf.Position, 3)
		end)
		local track = TrackService.Get(zone)
		local points = {}
		for i = 1, math.min(#track.Points, 512) do
			local p = track.Points[i]
			points[i] = vector.create(p.X, p.Y, p.Z)
		end
		local run: Run = {
			Id = newId(player),
			Zone = zone,
			BoardId = boardId,
			GoTime = workspace:GetServerTimeNow() + RunConfig.CountdownLead + RunConfig.CountdownSeconds,
			Crashed = false,
			Ended = false,
			TrackLength = track.Length,
			TrackPickups = track.Pickups,
		}
		runs[player] = run
		player:SetAttribute("Zone", zone)
		setState(player, "Countdown")
		Net.RunStart.Fire(player, {
			runId = run.Id,
			zone = zone,
			startCFrame = startCf,
			goTime = run.GoTime,
			boardId = boardId,
			ghost = ghostFor(d, zone),
			track = points,
		})
		print(("[Run] %s start run %d zone %d board %s (track %d studs, %d pickups)"):format(
			player.Name, run.Id, zone, boardId, math.floor(track.Length), track.Pickups))
		task.delay(RunConfig.CountdownLead + RunConfig.CountdownSeconds, function()
			if runs[player] == run and not run.Ended and not run.Crashed then
				setState(player, "Riding")
			end
		end)
		local timeout = RunConfig.CountdownLead + RunConfig.CountdownSeconds + track.Length / 20 + RunConfig.RunTimeoutExtra
		task.delay(timeout, function()
			if runs[player] == run and not run.Ended then
				cancel(player, run, "timeout")
			end
		end)
	end)
	starting[player] = nil
	if not ok then
		warn("[Run] RequestRun failed:", err)
		setState(player, "Lobby")
	end
end

local function onCrashed(player: Player, v: { runId: number })
	local run = runs[player]
	if not run or run.Id ~= v.runId or run.Ended or run.Crashed then
		return
	end
	run.Crashed = true
	run.CrashedAt = os.clock()
	setState(player, "Crashed")
	local char = player.Character
	if char then
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		char:SetAttribute("Ragdolled", true) -- следующий заезд начнётся с нового персонажа
		Ragdoll.Enable(char)
		BoardService.Detach(char, if root then root.AssemblyLinearVelocity else Vector3.zero)
		-- coder-crash v2: после разрыва суставов у каждой части тела своя сборка; авто-владение может на миг
		-- отдать её серверу → у владельца тело дёргается/«падает камнем». Закрепляем за игроком сейчас и после
		-- шага физики (когда сборки уже разделены).
		local function own()
			for _, p in char:GetChildren() do
				if p:IsA("BasePart") and not p.Anchored and p:IsDescendantOf(workspace) then
					pcall(p.SetNetworkOwner, p, player)
				end
			end
		end
		own()
		task.delay(0.1, own)
	end
end

local function isRecord(d: DataService.Data, zone: number, res: RunValidate.Result): (boolean, string)
	local r = DataService.Record(d, zone)
	if res.finished and (not r.Finished or res.time < r.BestTime) then
		return true, "Time"
	end
	if not r.Finished and res.meters > r.BestDistance + 0.5 then
		return true, "Distance"
	end
	return false, "None"
end

local function onRunEnd(player: Player, v: any)
	local run = runs[player]
	if not run or run.Id ~= v.runId or run.Ended or v.zone ~= run.Zone then
		return
	end
	local d = DataService.Get(player)
	if not d then
		return
	end
	run.Ended = true
	runs[player] = nil
	local res = RunValidate.Check({
		finished = v.finished,
		aborted = v.aborted,
		crashed = run.Crashed,
		distance = v.distance,
		time = v.time,
		maxSpeed = v.maxSpeed,
		pickups = v.pickups,
		bones = v.bones,
		stunts = v.stunts,
	}, {
		zone = run.Zone,
		boardId = run.BoardId,
		trackLength = run.TrackLength,
		trackPickups = run.TrackPickups,
		serverElapsed = math.max(0, workspace:GetServerTimeNow() - run.GoTime),
		crashElapsed = if run.CrashedAt then os.clock() - run.CrashedAt else nil,
	})
	if #res.flags > 0 then
		warn(("[Run] suspicious %s run %d: %s"):format(player.Name, run.Id, table.concat(res.flags, "; ")))
	end
	local mult = (if d.CashX2 then EconomyConfig.CashX2Multiplier else 1) * (if d.Vip then EconomyConfig.VipMultiplier else 1)
	local total = math.floor(res.subtotal * mult + 0.5)
	local record, kind = isRecord(d, run.Zone, res)
	if res.aborted then
		record, kind = false, "None" -- рестарт не ставит рекордов (и не перезаписывает призрака)
	end
	local ghostB64: string? = nil
	if record and v.ghost and buffer.len(v.ghost) > 8 then
		local s = Base64.Encode(v.ghost)
		if #s <= DataService.MaxGhostBase64 then
			ghostB64 = s
		end
	end
	DataService.Mutate(player, function(data)
		data.Cash += total
		local r = DataService.Record(data, run.Zone)
		r.BestDistance = math.max(r.BestDistance, math.floor(res.meters * 10) / 10)
		if res.finished then
			if not r.Finished or res.time < r.BestTime then
				r.BestTime = math.floor(res.time * 100) / 100
			end
			r.Finished = true
		end
		if record then
			r.Ghost = ghostB64 or r.Ghost
			r.GhostKind = if ghostB64 then kind else r.GhostKind
		end
		local st = data.Stats
		st.Runs += 1
		st.Crashes += if run.Crashed then 1 else 0
		st.Finishes += if res.finished then 1 else 0
		st.BonesBroken += #res.bones
		st.CashEarned += total
	end)
	Net.RunResult.Fire(player, {
		runId = run.Id,
		zone = run.Zone,
		accepted = true,
		finished = res.finished,
		aborted = res.aborted,
		distance = res.meters,
		time = res.time,
		maxSpeed = res.maxSpeed,
		bones = res.bones,
		cashDistance = res.cashDistance,
		cashBones = res.cashBones,
		cashPickups = res.cashPickups,
		cashFinish = res.cashFinish,
		tumble = res.tumble,
		airtime = res.airtime,
		flips = res.flips,
		cashStunts = res.cashStunts,
		multiplier = mult,
		total = total,
		newRecord = record,
		recordKind = kind :: any,
	})
	setState(player, "Results")
	print(("[Run] %s end run %d: %s %.0f m %.1f s, bones %d, cash %d (x%.1f)%s"):format(
		player.Name, run.Id, res.finished and "FINISH" or (run.Crashed and "CRASH" or "ABORT"), res.meters, res.time,
		#res.bones, total, mult, record and (" RECORD " .. kind) or ""))
	if record then
		LeaderboardService.Broadcast(run.Zone)
	end
end

local function onLeave(player: Player)
	if RunManager.State(player) == "Lobby" or starting[player] then
		return
	end
	local run = runs[player]
	if run and not run.Ended then
		cancel(player, run, "left results")
	end
	setState(player, "Lobby")
	player:SetAttribute("Zone", nil)
	CharacterService.Respawn(player) -- обратно в лобби (со склона / из рэгдолла)
end

function RunManager.Start()
	Net.RequestRun.On(onRequestRun)
	Net.RunCrashed.On(onCrashed)
	Net.RunEnd.On(onRunEnd)
	Net.LeaveResults.On(onLeave)
	local function init(player: Player)
		setState(player, "Lobby")
	end
	Players.PlayerAdded:Connect(init)
	for _, p in Players:GetPlayers() do
		init(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		runs[p], lastRequest[p], nextId[p], starting[p] = nil, nil, nil, nil
	end)
	-- новый персонаж вне заезда (смерть/LoadCharacter) → Lobby; во время Countdown нового персонажа делает сам RequestRun
	CharacterService.OnCharacter:Connect(function(player: Player)
		local run = runs[player]
		if not run and not starting[player] then
			setState(player, "Lobby")
		end
	end)
end

return RunManager
