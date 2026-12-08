--!strict
-- RunManager (coder-systems): жизненный цикл заезда на сервере (GDD §3.1, §9; contracts «Оркестрация заезда»).
--   v4 drop-in: RunStartReq(zone) → проверки (профиль, участок открыт, кулдаун, персонаж живой у коробки DropIn) →
--   доска на персонаже (BikeService) → RunStart (runId, startCFrame, goTime = сейчас, bikeId, ghost, track) → Riding.
--   RunCrashed → RideState Crashed, рэгдолл на сервере (видят все), доска отлетает.
--   RunEnd → RunValidate (античит) → деньги × множитель → рекорды/призрак/статы → RunResult → RideState Results.
--   LeaveResults → RideState Lobby + наверх к LobbyReturn (после краха — новый персонаж). Таймаут без RunEnd →
--   заезд отменяется (без денег). Игроки едут одновременно; друг с другом не сталкиваются (группа Rider).
--   v3: очки крутости (Style) → рекорд BestStyle (участок и общий), опыт (ProgressionService); возрождение за Robux
--   (ReviveReq → покупка Revive.Products[n] / жетон / Studio → GrantRevive → новый персонаж на TrackNode перед местом
--   краха → ReviveGo; заезд продолжается, банки комбо клиент сохраняет; время краха вычитается из проверки финиша).
-- Атрибуты Player: RideState ("Lobby"/"Riding"/"Crashed"/"Results"), Zone (участок заезда),
--   race (14.11): Mode ("Lobby"/"Freeride"/"Race").
-- race (14.11): гоночный заезд = обычный Run с полем Race (RaceService): BeginRun(..., {race, points, length, goTime}) —
--   RunStart с goTime в будущем (клиент: отсчёт); крах → RunEvents.Crashed (респаун ставит RaceService через
--   RaceRespawn, Revive за Robux в гонке нет); RunEnd → RunValidate → RunEvents.RaceRunEnded (бонус за трюки), без
--   выплаты/рекордов/RunResult; EndRace — гонка закрыта (DNF/итоги), заезд снимается молча.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local Ragdoll = require(Shared:WaitForChild("Ragdoll"))
local Base64 = require(script.Parent.Parent:WaitForChild("Util"):WaitForChild("Base64"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local TrackService = require(script.Parent:WaitForChild("TrackService"))
local BikeService = require(script.Parent:WaitForChild("BikeService"))
local CharacterService = require(script.Parent:WaitForChild("CharacterService"))
local LeaderboardService = require(script.Parent:WaitForChild("LeaderboardService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local RunValidate = require(script.Parent:WaitForChild("RunValidate"))
local ProgressionService = require(script.Parent:WaitForChild("ProgressionService"))
local RunEvents = require(script.Parent:WaitForChild("RunEvents")) -- progression: итог заезда для заданий
local LevelConfig = require(Shared:WaitForChild("LevelConfig"))

local RunManager = {}

type Run = {
	Id: number,
	Zone: number,
	BikeId: string,
	GoTime: number,
	Crashed: boolean,
	CrashedAt: number?, -- coder-crash v2: os.clock() прихода RunCrashed (потолки трюков падения)
	Ended: boolean,
	TrackLength: number,
	TrackPickups: number,
	-- v3 возрождение
	Revives: number,
	Reviving: boolean,
	Paused: number, -- с между крахом и возрождением (сумма)
	CrashPos: Vector3?,
	Deadline: number, -- os.clock(): без RunEnd дольше — заезд отменяется
	Race: number?, -- race (14.11): id гонки (RaceService); nil = FREERIDE
	Points: { Vector3 }?, -- race: путь гонки (вместо TrackNode участка)
}

export type BeginOpts = { race: number, points: { Vector3 }, length: number, goTime: number }

local runs: { [Player]: Run } = {}
local lastRequest: { [Player]: number } = {}
local nextId: { [Player]: number } = {}
local starting: { [Player]: boolean } = {}
local returning: { [Player]: boolean } = {} -- v4: возврат наверх (респаун может ждать)

local function setState(player: Player, state: string)
	player:SetAttribute("RideState", state)
	if state == "Lobby" then
		player:SetAttribute("Mode", "Lobby") -- race (14.11): режим игрока; Freeride/Race ставит beginRun
	end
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

-- v3 fix (coder-ride v6: «NetServer writeu32 got nil» в onRunEnd): все числа RunResult → безопасные дефолты 0.
local U32 = { "cashDistance", "cashBones", "cashPickups", "cashFinish", "cashStunts", "cashCombos", "bestCombo", "total",
	"styleScore", "styleCombos", "styleCrash", "xp" }
local F32 = { "distance", "time", "maxSpeed", "tumble", "airtime", "multiplier" }
local function u32(x: any): number
	local n = tonumber(x)
	return if n and n == n then math.clamp(math.floor(n), 0, 4294967295) else 0
end
local function safeResult(t: any): any
	for _, k in U32 do
		t[k] = u32(t[k])
	end
	for _, k in F32 do
		local n = tonumber(t[k])
		t[k] = if n and n == n and math.abs(n) < 1e30 then n else 0
	end
	t.flips = math.clamp(u32(t.flips), 0, 65535)
	t.revives = math.clamp(u32(t.revives), 0, 255)
	local bones = {}
	for i, b in (if type(t.bones) == "table" then t.bones else {}) do
		if i > 32 then
			break
		end
		bones[i] = { bone = tostring(b.bone or ""):sub(1, 32), cash = u32(b.cash) }
	end
	t.bones = bones
	local combos = {}
	for i, b in (if type(t.combos) == "table" then t.combos else {}) do
		if i > 64 then
			break
		end
		combos[i] = { points = u32(b.points), multiplier = math.clamp(u32(b.multiplier), 0, 255), cash = u32(b.cash) }
	end
	t.combos = combos
	if not table.find({ "None", "Distance", "Time", "Cash", "Style" }, t.recordKind) then
		t.recordKind = "None" -- v3 fix «Invalid enumerator»: только значения enum из net.zap
	end
	for _, k in { "accepted", "finished", "aborted", "newRecord", "recordCombo", "recordStyle" } do
		t[k] = t[k] == true
	end
	return t
end

local function cancel(player: Player, run: Run, why: string, silent: boolean?)
	if run.Ended then
		return
	end
	run.Ended = true
	runs[player] = nil
	print(("[Run] cancel %s run %d: %s"):format(player.Name, run.Id, why))
	if silent then
		return -- игрок уже ушёл наверх: итоги не нужны
	end
	Net.RunResult.Fire(player, safeResult({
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
		combos = {},
		cashCombos = 0,
		bestCombo = 0,
		multiplier = 1,
		total = 0,
		newRecord = false,
		recordKind = "None",
		recordCombo = false,
		styleScore = 0,
		styleCombos = 0,
		styleCrash = 0,
		recordStyle = false,
		xp = 0,
		revives = math.clamp(run.Revives, 0, 255),
	}))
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

-- Старт заезда (drop-in и play-menu PlayStart): доска на персонаже, Run, RideState Riding, RunStart клиенту.
-- startCf — точка старта для клиента (drop-in: где стоит персонаж; PLAY: точка у DropIn). true = заезд начат.
local function beginRun(player: Player, d: DataService.Data, zone: number, char: Model, startCf: CFrame, how: string, opts: BeginOpts?): boolean
	local old = runs[player]
	if old and not old.Ended then -- рестарт без RunEnd: старый заезд пропадает без денег
		old.Ended = true
		runs[player] = nil
	end
	starting[player] = true
	local ok, err = pcall(function()
		local bikeId = DataService.EquippedBike(d)
		BikeService.Attach(char, bikeId, DataService.BikeCustom(d, bikeId))
		local track = TrackService.Get(zone)
		local src = if opts then opts.points else track.Points -- race: путь гонки
		local length = if opts then opts.length else track.Length
		local points = {}
		for i = 1, math.min(#src, 512) do
			local p = src[i]
			points[i] = vector.create(p.X, p.Y, p.Z)
		end
		local run: Run = {
			Id = newId(player),
			Zone = zone,
			BikeId = bikeId,
			GoTime = if opts then opts.goTime else workspace:GetServerTimeNow(),
			Crashed = false,
			Ended = false,
			TrackLength = length,
			TrackPickups = if opts then 0 else track.Pickups,
			Revives = 0,
			Reviving = false,
			Paused = 0,
			CrashPos = nil,
			Deadline = os.clock() + length / 20 + RunConfig.RunTimeoutExtra,
			Race = if opts then opts.race else nil,
			Points = if opts then opts.points else nil,
		}
		runs[player] = run
		player:SetAttribute("Zone", zone)
		setState(player, "Riding")
		player:SetAttribute("Mode", if opts then "Race" else "Freeride")
		-- призрак по умолчанию включён (HideGhost = false, Daniil 12.11); в гонке призрака нет
		local showGhost = not opts and not DataService.GetSettings(d).HideGhost
		Net.RunStart.Fire(player, {
			runId = run.Id,
			zone = zone,
			startCFrame = startCf,
			goTime = run.GoTime,
			bikeId = bikeId,
			ghost = if showGhost then ghostFor(d, zone) else nil,
			track = points,
		})
		print(("[Run] %s %s run %d zone %d bike %s (track %d studs, %d pickups)"):format(
			player.Name, how, run.Id, zone, bikeId, math.floor(length), run.TrackPickups))
		task.spawn(function() -- таймаут (возрождение отодвигает Deadline)
			while runs[player] == run and not run.Ended do
				if os.clock() > run.Deadline and not run.Reviving then
					cancel(player, run, "timeout")
					break
				end
				task.wait(2)
			end
		end)
	end)
	starting[player] = nil
	if not ok then
		warn("[Run] start failed:", err)
		setState(player, "Lobby")
	end
	return ok
end

-- v4 drop-in (GDD §3-bis): клиент вошёл в DropIn и идёт к склону → без телепорта и отсчёта. Сервер проверяет, что
-- персонаж (по серверной копии позиции) у коробки DropIn этого участка, живой и не рэгдолл, и сразу подтверждает.
local function onRunStartReq(player: Player, v: { zone: number })
	local now = os.clock()
	if starting[player] or returning[player] or (lastRequest[player] and now - lastRequest[player] < RunConfig.RequestCooldown) then
		return
	end
	lastRequest[player] = now
	local d = DataService.Get(player)
	local zone = v.zone
	if not d then
		return EconomyService.Reply(player, "Run", false, "NotLoaded")
	elseif zone < 1 or zone > RunConfig.ZoneCount then
		return EconomyService.Reply(player, "Run", false, "BadId", tostring(zone))
	elseif not EconomyConfig.ZoneOpen(zone, d.UnlockedZones) then
		return EconomyService.Reply(player, "Run", false, "Locked", tostring(zone), (EconomyConfig.Zones[zone] or {}).Price)
	elseif RunManager.State(player) == "Results" then
		return EconomyService.Reply(player, "Run", false, "Busy")
	end
	local char, _, root = CharacterService.Alive(player)
	if not char or not root or char:GetAttribute("Ragdolled") == true or not Ragdoll.IsBuilt(char) then
		return EconomyService.Reply(player, "Run", false, "Busy")
	end
	local drop, dist = TrackService.NearestDropIn(root.Position, zone)
	if not drop then
		warn("[Run] no DropIn for zone", zone)
		return EconomyService.Reply(player, "Run", false, "NoTrack", tostring(zone))
	elseif dist > RunConfig.DropInServerSlack then
		warn(("[Run] suspicious %s: RunStartReq %.0f studs from DropIn"):format(player.Name, dist))
		return EconomyService.Reply(player, "Run", false, "Busy")
	end
	local dropLine = drop:GetAttribute("Line")
	if type(dropLine) == "string" and not DataService.StartOpen(d, zone, dropLine) then
		-- play_unlocks: пешком на закрытый старт нельзя (как и через PLAY)
		return EconomyService.Reply(player, "Run", false, "Locked", tostring(zone))
	end
	beginRun(player, d, zone, char, root.CFrame, "drop-in")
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
		run.CrashPos = if root then root.Position else nil -- v3: точка возрождения
		char:SetAttribute("Ragdolled", true) -- следующий заезд начнётся с нового персонажа
		Ragdoll.Enable(char)
		BikeService.Detach(char, if root then root.AssemblyLinearVelocity else Vector3.zero)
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
	RunEvents.Crashed:Fire(player, run.Id, run.Race) -- race: респаун на воротах (RaceService)
end

-- Какой рекорд участка побит: v3 очки крутости > время финиша > Cash заезда (v4) > дистанция (пока не пройден).
local function isRecord(d: DataService.Data, zone: number, res: RunValidate.Result, total: number): (boolean, string)
	local r = DataService.Record(d, zone)
	if res.styleCombos + res.styleCrash > r.BestStyle then
		return true, "Style"
	end
	if res.finished and (not r.Finished or res.time < r.BestTime) then
		return true, "Time"
	end
	if total > r.BestCash then
		return true, "Cash"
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
	local paused = run.Paused -- race: паузы крах→респаун копит RaceRespawn (как у возрождения)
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
		combos = v.combos,
	}, {
		zone = run.Zone,
		bikeId = run.BikeId,
		trackLength = run.TrackLength,
		trackPickups = run.TrackPickups,
		serverElapsed = math.max(0, workspace:GetServerTimeNow() - run.GoTime),
		crashElapsed = if run.CrashedAt then os.clock() - run.CrashedAt else nil,
		pausedTime = paused,
	})
	if #res.flags > 0 then
		warn(("[Run] suspicious %s run %d: %s"):format(player.Name, run.Id, table.concat(res.flags, "; ")))
	end
	if run.Race then
		-- race: деньги/опыт/рекорды — по месту (RaceService); здесь только проверенные трюки для бонуса
		setState(player, "Results")
		print(("[Run] %s race run %d end: %s, combos %d, style %d"):format(player.Name, run.Id,
			if res.finished then "FINISH" else "END", #res.combos, res.styleCombos))
		RunEvents.RaceRunEnded:Fire(player, run.Race, res, res.styleCombos)
		return
	end
	local mult = (if d.CashX2 then EconomyConfig.CashX2Multiplier else 1) * (if d.Vip then EconomyConfig.VipMultiplier else 1)
	local total = math.floor(res.subtotal * mult + 0.5)
	local record, kind = isRecord(d, run.Zone, res, total)
	local ghostB64: string? = nil
	local recordCombo = res.bestCombo > DataService.Record(d, run.Zone).BestCombo
	local style = res.styleCombos + res.styleCrash
	local recordStyle = style > DataService.Record(d, run.Zone).BestStyle
	if res.aborted then
		record, kind = false, "None" -- рестарт не ставит рекордов (и не перезаписывает призрака); банки комбо — да
		recordStyle = false
	end
	if run.Revives > 0 then
		ghostB64 = nil -- после возрождения запись призрака — только последний отрезок
	end
	local xp = math.floor(LevelConfig.RunXp(style, res.meters, res.finished, res.aborted)
		* (if (d :: any).XpX2 then EconomyConfig.XpX2Multiplier else 1)) -- v5: game pass x2 XP
	if record and run.Revives == 0 and v.ghost and buffer.len(v.ghost) > 8 then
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
		if not res.aborted then
			r.BestCash = math.max(r.BestCash, total)
		end
		r.BestCombo = math.max(r.BestCombo, res.bestCombo)
		if not res.aborted then
			r.BestStyle = math.max(r.BestStyle, style)
			data.BestStyle = math.max(data.BestStyle, style)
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
	Net.RunResult.Fire(player, safeResult({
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
		combos = res.combos,
		cashCombos = res.cashCombos,
		bestCombo = math.clamp(res.bestCombo, 0, 4294967295),
		multiplier = mult,
		total = total,
		newRecord = record or recordCombo,
		recordKind = kind :: any,
		recordCombo = recordCombo,
		styleScore = math.clamp(style, 0, 4294967295),
		styleCombos = math.clamp(res.styleCombos, 0, 4294967295),
		styleCrash = math.clamp(res.styleCrash, 0, 4294967295),
		recordStyle = recordStyle,
		xp = xp,
		revives = math.clamp(run.Revives, 0, 255),
	}))
	setState(player, "Results")
	print(("[Run] %s end run %d: %s %.0f m %.1f s, bones %d, combos %d ($%d, best %d), cash %d (x%.1f)%s"):format(
		player.Name, run.Id, res.finished and "FINISH" or (run.Crashed and "CRASH" or "ABORT"), res.meters, res.time,
		#res.bones, #res.combos, res.cashCombos, res.bestCombo, total, mult, record and (" RECORD " .. kind) or ""))
	if record or recordCombo or recordStyle then
		LeaderboardService.Broadcast(run.Zone)
	end
	ProgressionService.Grant(player, xp) -- после итогов: LevelUp идёт следом за RunResult
	RunEvents.Ended:Fire(player, RunEvents.Info(run.Id, run.Zone, run.Crashed, run.Revives, res, style)) -- progression: задания
end

-- ── v3 возрождение ────────────────────────────────────────────────────────────────────────────────────
local RV = EconomyConfig.Revive

-- Точка возрождения: TrackNode в начале отрезка ломаной, ближайшего к месту краха (NodesBack = 1), или раньше;
-- высота — по земле (луч вниз) + Height; взгляд — вдоль трассы.
local function reviveCFrame(run: Run): (CFrame, Vector3)
	local pts = TrackService.Get(run.Zone).Points
	local pos = run.CrashPos or (if #pts > 0 then pts[1] else Vector3.zero)
	local dir = Vector3.new(0, 0, -1)
	if #pts >= 2 then
		local bestI, bestD = 1, math.huge
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local ab = b - a
			local t = math.clamp((pos - a):Dot(ab) / math.max(ab:Dot(ab), 1e-6), 0, 1)
			local dist = (a + ab * t - pos).Magnitude
			if dist < bestD then
				bestI, bestD = i, dist
			end
		end
		local j = math.max(1, bestI - (RV.NodesBack - 1))
		pos = pts[j]
		dir = (pts[j + 1] - pts[j]).Unit
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(exclude, p.Character)
		end
	end
	params.FilterDescendantsInstances = exclude
	local hit = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	local ground = if hit then hit.Position else pos
	local at = ground + Vector3.new(0, RV.Height, 0)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	local look = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	return CFrame.lookAt(at, at + look), dir * RV.SafeSpeed
end

local function eligible(run: Run?, now: number): boolean
	return run ~= nil and run.Crashed and not run.Ended and not run.Reviving and run.CrashedAt ~= nil
		and now - run.CrashedAt <= RV.OfferAfterMax + RV.OfferSeconds + RV.BuyTimeout and run.Revives < RV.MaxPerRun
end

local function addToken(player: Player, why: string)
	DataService.Mutate(player, function(d)
		d.ReviveTokens = math.min(d.ReviveTokens + 1, 255)
	end)
	local d = DataService.Get(player)
	print(("[Revive] %s: token saved (%s)"):format(player.Name, why))
	EconomyService.Reply(player, "Revive", false, "Expired", "Token", d and d.ReviveTokens or 1)
end

local function doRevive(player: Player, run: Run)
	run.Reviving = true
	local ok, err = pcall(function()
		local cf, vel = reviveCFrame(run)
		local char = freshCharacter(player) -- рэгдолл → новый персонаж (LoadCharacter) + риг
		if not char or run.Ended or runs[player] ~= run then
			error("no character or run ended")
		end
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position, 3)
		end)
		char:PivotTo(cf)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
		local d = DataService.Get(player)
		BikeService.Attach(char, run.BikeId, if d then DataService.BikeCustom(d, run.BikeId) else nil)
		run.Paused += os.clock() - (run.CrashedAt or os.clock())
		run.Crashed = false
		run.CrashedAt = nil
		run.Revives += 1
		run.Deadline = math.max(run.Deadline, os.clock() + run.TrackLength / 20 + RunConfig.RunTimeoutExtra)
		setState(player, "Riding")
		Net.ReviveGo.Fire(player, {
			runId = run.Id,
			cframe = cf,
			velocity = vector.create(vel.X, vel.Y, vel.Z),
			revives = math.clamp(run.Revives, 0, 255),
		})
		print(("[Revive] %s run %d revive #%d at %s"):format(player.Name, run.Id, run.Revives, tostring(cf.Position)))
	end)
	run.Reviving = false
	if not ok then
		warn("[Revive] failed:", err)
		addToken(player, "revive failed") -- оплачено — не сгорает
	end
end

-- ProcessReceipt (MonetizationService) → оплачено. true = выдано (возрождение или жетон), false = профиль не готов.
function RunManager.GrantRevive(player: Player): boolean
	if not DataService.Get(player) then
		return false
	end
	local run = runs[player]
	if run and not run.Race and eligible(run, os.clock()) then
		task.spawn(doRevive, player, run)
	else
		addToken(player, "run is over")
	end
	return true
end

local function onReviveReq(player: Player, v: { runId: number })
	local now = os.clock()
	local run = runs[player]
	local d = DataService.Get(player)
	if not d then
		return EconomyService.Reply(player, "Revive", false, "NotLoaded")
	elseif run and run.Race then
		return EconomyService.Reply(player, "Revive", false, "NotForSale") -- race: Revive за Robux в гонке не продаётся
	elseif not run or run.Id ~= v.runId or not run.Crashed or run.Ended or run.Reviving or not run.CrashedAt
		or now - run.CrashedAt > RV.OfferAfterMax + RV.OfferSeconds + 1.5 then
		return EconomyService.Reply(player, "Revive", false, "Expired")
	elseif run.Revives >= RV.MaxPerRun then
		return EconomyService.Reply(player, "Revive", false, "Limit")
	end
	if d.ReviveTokens > 0 then
		DataService.Mutate(player, function(data)
			data.ReviveTokens -= 1
		end)
		task.spawn(doRevive, player, run)
		return
	end
	local prod = RV.Products[math.min(run.Revives + 1, #RV.Products)]
	if prod.Id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, prod.Id)
	elseif RunService:IsStudio() then
		print("[Revive] Studio: product id = 0 → free revive")
		task.spawn(doRevive, player, run)
	else
		EconomyService.Reply(player, "Revive", false, "NotForSale")
	end
end

-- v4: наверх к LobbyReturn. После краха тело — рэгдолл → новый персонаж; иначе снимаем доску и переносим.
local function returnToLobby(player: Player)
	local cf = TrackService.LobbyReturnCFrame()
	local char = CharacterService.Alive(player)
	if char and not needsRespawn(player) then
		BikeService.Remove(char)
	else
		char = freshCharacter(player) -- LoadCharacter (SpawnLocation лобби) + ждём рэгдолл-риг
	end
	if not char or not cf or player.Parent ~= Players then
		return
	end
	pcall(function()
		player:RequestStreamAroundAsync((cf :: CFrame).Position, 3)
	end)
	char:PivotTo(cf)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

-- zone2-wire: пад LobbyStart (Zone=N) → перенос к Mountain.ZoneN.Arrival. Только из лобби, участок открыт.
local function onZoneTravel(player: Player, v: { zone: number })
	local d = DataService.Get(player)
	local zone = v.zone
	if not d or returning[player] or starting[player] or RunManager.State(player) ~= "Lobby" then
		return
	elseif zone < 1 or zone > RunConfig.ZoneCount or not EconomyConfig.ZoneOpen(zone, d.UnlockedZones) then
		return
	end
	local char, _, root = CharacterService.Alive(player)
	if not char or not root or char:GetAttribute("Ragdolled") == true then
		return
	end
	local cf = TrackService.ZoneArrivalCFrame(zone)
	if not cf then
		warn("[Run] no ZoneArrival for zone", zone)
		return
	end
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 3)
	end)
	char:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	print(("[Run] %s travel to zone %d"):format(player.Name, zone))
end

-- LeaveResults: итоги закрыты / рестарт R / застрял в лобби. Незаконченный заезд отменяется без денег.
local function onLeave(player: Player)
	if returning[player] or starting[player] then
		return
	end
	local run = runs[player]
	if run and not run.Ended then
		cancel(player, run, "left", true)
	end
	returning[player] = true
	setState(player, "Lobby")
	player:SetAttribute("Zone", nil)
	local ok, err = pcall(returnToLobby, player)
	returning[player] = nil
	if not ok then
		warn("[Run] return to lobby failed:", err)
	end
end

-- ── play-menu (11.11): API для PlayService (кнопка PLAY → сразу на точку старта) ─────────────────────────
RunManager.BeginRun = beginRun
RunManager.FreshCharacter = freshCharacter

-- Можно ли сейчас стартовать по PLAY: не стартуем/не возвращаемся, не едем. Итоги (Results) / зависший заезд
-- закрываются молча (AGAIN = новый старт без возврата в лобби). true = игрок в Lobby.
function RunManager.ClearForPlay(player: Player): boolean
	if starting[player] or returning[player] then
		return false
	end
	local state = RunManager.State(player)
	if state == "Riding" or state == "Crashed" then
		return false
	end
	local run = runs[player]
	if run and not run.Ended then
		cancel(player, run, "play", true)
	end
	if state ~= "Lobby" then
		setState(player, "Lobby")
	end
	return true
end

function RunManager.SetStarting(player: Player, on: boolean)
	starting[player] = if on then true else nil
end

-- ── race (14.11): API для RaceService ───────────────────────────────────────────────────────────────────
-- id гонки текущего заезда игрока (nil = не в гонке / заезд закончен).
function RunManager.RaceOf(player: Player): number?
	local run = runs[player]
	return if run and not run.Ended then run.Race else nil
end

-- Заезд игрока сейчас в состоянии краха (ждёт респаун)?
function RunManager.IsCrashed(player: Player): boolean
	local run = runs[player]
	return run ~= nil and not run.Ended and run.Crashed
end

-- Респаун в гонке после краха (бесплатно, без счётчика Revive): новый персонаж в cf со скоростью 0 → ReviveGo.
-- Повторный вызов во время респауна / после конца гонки — false.
function RunManager.RaceRespawn(player: Player, raceId: number, cf: CFrame): boolean
	local run = runs[player]
	if not run or run.Ended or run.Race ~= raceId or run.Reviving then
		return false
	end
	run.Reviving = true
	local ok, err = pcall(function()
		local char: Model? = nil
		if run.Crashed then
			char = freshCharacter(player) -- рэгдолл → новый персонаж + риг
		else
			char = CharacterService.Alive(player) -- R / MISSED без краха: тот же персонаж
		end
		if not char or run.Ended or runs[player] ~= run then
			error("no character or run ended")
		end
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position, 3)
		end)
		char:PivotTo(cf)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
		if not char:FindFirstChild("Bike") then
			local d = DataService.Get(player)
			BikeService.Attach(char, run.BikeId, if d then DataService.BikeCustom(d, run.BikeId) else nil)
		end
		if run.CrashedAt then
			run.Paused += os.clock() - run.CrashedAt
		end
		run.Crashed = false
		run.CrashedAt = nil
		setState(player, "Riding")
		Net.ReviveGo.Fire(player, {
			runId = run.Id,
			cframe = cf,
			velocity = vector.create(0, 0, 0),
			revives = math.clamp(run.Revives, 0, 255), -- счётчик Revive не растёт (это не покупка)
		})
	end)
	run.Reviving = false
	if not ok then
		warn("[Race] respawn failed:", err)
	end
	return ok
end

-- Гонка закрыта / игрок снят с гонки: заезд заканчивается молча (итоги — RaceFinish), RideState → Results.
function RunManager.EndRace(player: Player, raceId: number)
	local run = runs[player]
	if run and not run.Ended and run.Race == raceId then
		run.Ended = true
		runs[player] = nil
		setState(player, "Results")
		print(("[Run] %s race run %d closed by race %d"):format(player.Name, run.Id, raceId))
	end
end

function RunManager.Start()
	Net.RunStartReq.On(onRunStartReq)
	Net.RunCrashed.On(onCrashed)
	Net.RunEnd.On(onRunEnd)
	Net.LeaveResults.On(onLeave)
	Net.ZoneTravel.On(onZoneTravel)
	Net.ReviveReq.On(onReviveReq)
	local function init(player: Player)
		setState(player, "Lobby")
	end
	Players.PlayerAdded:Connect(init)
	for _, p in Players:GetPlayers() do
		init(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		runs[p], lastRequest[p], nextId[p], starting[p], returning[p] = nil, nil, nil, nil, nil
	end)
	-- новый персонаж: заезд со старым телом (смерть, сброс) отменяется; RideState → Lobby
	CharacterService.OnCharacter:Connect(function(player: Player)
		local run = runs[player]
		if run and not run.Ended and not run.Crashed then
			cancel(player, run, "new character", true)
		end
		if not runs[player] and not starting[player] and not returning[player] then
			setState(player, "Lobby")
		end
	end)
end

return RunManager
