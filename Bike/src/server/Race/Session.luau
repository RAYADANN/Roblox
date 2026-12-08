--!strict
-- Race/Session (coder-systems race, 14.11): одна гонка — участники (люди + боты), ворота, места, закрытие, награды.
--   new: слоты (люди спереди), боты до RaceConfig.MinRacers, RaceStart → перенос на решётку → RunManager.BeginRun
--        (RunStart с goTime = старт + TeleportLead + Countdown; до GO тело держит клиент — Ride locked).
--   Ворота: клиент шлёт RaceCheckpoint (проверка позиции/порядка/времени) + сервер сам ловит пересечения по
--        серверной позиции корня (10 Гц). Боты проходят ворота по s вдоль пути.
--   Крах человека → через CrashTime респаун на последних воротах (RunManager.RaceRespawn, скорость 0).
--   Закрытие: все люди финишировали/сошли (+CloseDelay на RunEnd с трюками), или DnfAfterFirst после первого
--        финиша, или MaxRaceTime. Итоги: места финишёров по времени, остальные DNF → награды → RaceFinish.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceConfig = require(Shared:WaitForChild("RaceConfig"))
local RaceTrack = require(Shared:WaitForChild("RaceTrack"))
local RacePath = require(Shared:WaitForChild("RacePath"))
local server = script.Parent.Parent
local Services = server:WaitForChild("Services")
local Net = require(server:WaitForChild("net"):WaitForChild("NetServer")) :: any
local DataService = require(Services:WaitForChild("DataService"))
local RunManager = require(Services:WaitForChild("RunManager"))
local Ground = require(script.Parent:WaitForChild("Ground"))
local Gates = require(script.Parent:WaitForChild("Gates"))
local Bots = require(script.Parent:WaitForChild("Bots"))
local Rewards = require(script.Parent:WaitForChild("Rewards"))

local Session = {}
Session.__index = Session

type Entry = {
	Slot: number,
	Player: Player?,
	Bot: Bots.Bot?,
	Name: string,
	UserId: number,
	BikeId: string,
	Grid: CFrame,
	Gates: number, -- пройдено ворот
	PassT: { number }, -- время гонки (с от GO) на каждых воротах
	Finished: boolean,
	FinishTime: number,
	Quit: boolean, -- человек ушёл (лобби / вышел из игры / не перенёсся) — без итогов
	Done: boolean, -- заезд человека кончился без финиша (DNF, ждёт итоги)
	LastPos: Vector3?,
	S: number,
	TrickStyle: number,
	RunEnded: boolean,
	Respawning: boolean,
	Launching: boolean, -- перенос на решётку ещё идёт (новый персонаж может грузиться дольше отсчёта)
}

export type Session = typeof(setmetatable({} :: {
	Id: number,
	Pad: RaceConfig.Pad,
	Path: RacePath.Path,
	Gates: { Gates.Gate },
	GoTime: number,
	Entries: { Entry },
	ByPlayer: { [Player]: Entry },
	FirstPass: { number },
	FirstFinishAt: number, -- server time, 0 = никто
	AllDoneAt: number,
	ClosesAt: number,
	Closed: boolean,
	NextDetect: number,
	NextState: number,
}, Session))

local rng = Random.new()

local function gridCFrame(i: number): CFrame
	local p = RaceTrack.Grid[i]
	local gy = Ground.At(p, 20, 80)
	local at = Vector3.new(p.X, (gy or p.Y) + RaceConfig.Bot.Hip, p.Z)
	return CFrame.lookAt(at, at + RaceTrack.GridLook)
end

local function now(): number
	return workspace:GetServerTimeNow()
end

-- Перенос человека на решётку и старт гоночного заезда (yields).
local function launch(self: Session, e: Entry, racers: { any })
	local player = e.Player :: Player
	local d = DataService.Get(player)
	if not d or not RunManager.ClearForPlay(player) then
		e.Launching = false
		e.Quit = true
		warn(("[Race] %s can't join race %d (busy / no profile)"):format(player.Name, self.Id))
		return
	end
	player:SetAttribute("RaceId", self.Id)
	Net.RaceStart.Fire(player, {
		raceId = self.Id,
		pad = self.Pad.Id,
		goTime = self.GoTime,
		slot = e.Slot,
		racers = racers,
		gates = Gates.Net(),
		length = self.Path.Length,
	})
	RunManager.SetStarting(player, true)
	local ok, err = pcall(function()
		local char = RunManager.FreshCharacter(player)
		if not char or player.Parent ~= Players then
			error("no character")
		end
		pcall(function()
			player:RequestStreamAroundAsync(e.Grid.Position, 4)
		end)
		char:PivotTo(e.Grid)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
		RunManager.SetStarting(player, false)
		if not RunManager.BeginRun(player, d, RaceTrack.Zone, char, e.Grid, "race " .. self.Id, {
			race = self.Id,
			points = RaceTrack.Points,
			length = self.Path.Length,
			goTime = self.GoTime,
		}) then
			error("BeginRun failed")
		end
		e.LastPos = e.Grid.Position
	end)
	RunManager.SetStarting(player, false)
	e.Launching = false
	if not ok then
		warn(("[Race] %s launch failed: %s"):format(player.Name, tostring(err)))
		e.Quit = true
		player:SetAttribute("RaceId", nil)
	end
end

function Session.new(id: number, pad: RaceConfig.Pad, humans: { Player }, path: RacePath.Path): Session
	local t = now()
	local self = setmetatable({
		Id = id,
		Pad = pad,
		Path = path,
		Gates = Gates.List(),
		GoTime = t + RaceConfig.TeleportLead + RaceConfig.Countdown,
		Entries = {},
		ByPlayer = {},
		FirstPass = {},
		FirstFinishAt = 0,
		AllDoneAt = 0,
		ClosesAt = 0,
		Closed = false,
		NextDetect = 0,
		NextState = 0,
	}, Session)
	local total = math.clamp(math.max(#humans, RaceConfig.MinRacers), 1, #RaceTrack.Grid)
	local botNames = Bots.Names(total - #humans)
	local racers = {}
	for slot = 1, total do
		local player = humans[slot]
		local e: Entry = {
			Slot = slot,
			Player = player,
			Bot = nil,
			Name = if player then player.DisplayName else botNames[slot - #humans],
			UserId = if player then player.UserId else 0,
			BikeId = "",
			Grid = gridCFrame(slot),
			Gates = 0,
			PassT = {},
			Finished = false,
			FinishTime = 0,
			Quit = false,
			Done = false,
			LastPos = nil,
			S = 0,
			TrickStyle = 0,
			RunEnded = false,
			Respawning = false,
			Launching = player ~= nil,
		}
		if player then
			local d = DataService.Get(player)
			e.BikeId = if d then DataService.EquippedBike(d) else ""
			self.ByPlayer[player] = e
		else
			local skill = RaceConfig.SkillMix[((slot - #humans - 1) % #RaceConfig.SkillMix) + 1]
			e.BikeId = RaceConfig.BotBikes[rng:NextInteger(1, #RaceConfig.BotBikes)]
			e.Bot = Bots.Spawn(slot, e.Name, skill, e.BikeId, e.Grid, path, id)
			if not e.Bot then
				warn("[Race] bot spawn failed, slot", slot)
			end
		end
		table.insert(self.Entries, e)
		table.insert(racers, {
			slot = slot,
			userId = e.UserId,
			name = string.sub(e.Name, 1, 32),
			bot = player == nil,
			bikeId = string.sub(e.BikeId, 1, 32),
		})
	end
	for _, e in self.Entries do
		if e.Player then
			task.spawn(launch, self, e, racers)
		end
	end
	print(("[Race] race %d (%s): %d players + %d bots, GO in %.1f s"):format(id, pad.Id, #humans, total - #humans,
		self.GoTime - t))
	return self
end

-- Ворота index пройдены участником e.
local function pass(self: Session, e: Entry, index: number, why: string)
	local g = self.Gates[index]
	local t = now() - self.GoTime
	e.Gates = index
	e.PassT[index] = t
	if not self.FirstPass[index] then
		self.FirstPass[index] = t
	end
	if e.Bot then
		e.Bot.LastGateS = g.S
	end
	if g.Finish then
		e.Finished = true
		e.FinishTime = t
		if e.Bot then
			e.Bot.Finished = true
		end
		if self.FirstFinishAt == 0 then
			self.FirstFinishAt = now()
			self.ClosesAt = self.FirstFinishAt + RaceConfig.DnfAfterFirst
		end
		print(("[Race] race %d: %s finished %.2f s (%s)"):format(self.Id, e.Name, t, why))
	end
end

-- Проверка позиции корня у ворот (клиентская заявка). speed — studs/s.
local function nearGate(g: Gates.Gate, pos: Vector3, speed: number): boolean
	local C = RaceConfig.Check
	local slack = C.PosSlack + speed * C.PosSlackPerSpeed
	local lateral = RacePath.Lateral(pos, g.P, g.D)
	local along = (pos - g.P):Dot(g.D)
	local h = pos.Y - g.GroundY
	return lateral <= g.R + RaceConfig.GateSlack + slack
		and along >= -(C.AlongSlack + speed * C.PosSlackPerSpeed)
		and along <= C.AlongSlack + speed * C.PosSlackPerSpeed * 2
		and h <= RaceConfig.GateHeight + slack and h >= -40
end

-- Не слишком быстро от прошлых ворот (прямая между воротами / MaxAvgSpeed).
local function timeOk(self: Session, e: Entry, index: number): boolean
	local prevP = if index > 1 then self.Gates[index - 1].P else e.Grid.Position
	local prevT = if index > 1 then (e.PassT[index - 1] or 0) else 0
	local need = (self.Gates[index].P - prevP).Magnitude / RaceConfig.Check.MaxAvgSpeed
	return now() - self.GoTime - prevT >= need
end

-- C→S RaceCheckpoint
function Session.Checkpoint(self: Session, player: Player, index: number)
	local e = self.ByPlayer[player]
	if not e or e.Quit or e.Done or e.Finished or self.Closed or now() < self.GoTime then
		return
	end
	if index ~= e.Gates + 1 or not self.Gates[index] then
		return -- не по порядку / уже засчитано сервером
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or RunManager.IsCrashed(player) or RunManager.RaceOf(player) ~= self.Id then
		return
	end
	local g = self.Gates[index]
	local speed = root.AssemblyLinearVelocity.Magnitude
	if not nearGate(g, root.Position, speed) then
		warn(("[Race] suspicious %s: gate %d from %.0f studs (lateral %.0f)"):format(player.Name, index,
			(root.Position - g.P).Magnitude, RacePath.Lateral(root.Position, g.P, g.D)))
		return
	elseif not timeOk(self, e, index) then
		warn(("[Race] suspicious %s: gate %d too fast"):format(player.Name, index))
		return
	end
	pass(self, e, index, "client")
end

function Session.OnCrashed(self: Session, player: Player)
	local e = self.ByPlayer[player]
	if not e or e.Finished or e.Quit or self.Closed or e.Respawning then
		return
	end
	e.Respawning = true
	task.delay(RaceConfig.CrashTime, function()
		if self.Closed or e.Finished or e.Quit or RunManager.RaceOf(player) ~= self.Id then
			e.Respawning = false
			return
		end
		local cf = e.Grid
		local g = self.Gates[e.Gates]
		if g then
			local at = Vector3.new(g.P.X, g.GroundY, g.P.Z) + g.D * 6
			local gy = Ground.At(at, 30, 120)
			local p = Vector3.new(at.X, (gy or at.Y) + RaceConfig.RespawnUp, at.Z)
			cf = CFrame.lookAt(p, p + g.D)
		end
		if RunManager.RaceRespawn(player, self.Id, cf) then
			e.LastPos = cf.Position
		end
		e.Respawning = false
	end)
end

function Session.OnRunEnded(self: Session, player: Player, style: number)
	local e = self.ByPlayer[player]
	if e then
		e.RunEnded = true
		e.TrickStyle = math.max(0, style)
	end
end

-- Люди: ушёл / заезд кончился, серверное пересечение ворот, прогресс.
local function humans(self: Session, t: number, detect: boolean)
	for _, e in self.Entries do
		local player = e.Player
		if not player or e.Quit then
			continue
		end
		if player.Parent ~= Players then
			e.Quit = true
			continue
		end
		if e.Launching then
			continue
		end
		if RunManager.RaceOf(player) ~= self.Id and t >= self.GoTime then
			if player:GetAttribute("RideState") == "Lobby" and not e.Finished then
				e.Quit = true -- сошёл с гонки (LEAVE / R до финиша) — без итогов; финишёр, ушедший в лобби, награду получит
				player:SetAttribute("RaceId", nil)
			elseif not e.Finished then
				e.Done = true -- заезд закрыт без финиша — DNF
			end
		end
		if e.Finished or e.Done then
			continue
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			continue
		end
		local pos = root.Position
		if detect and RaceConfig.Check.ServerDetect and e.LastPos and not RunManager.IsCrashed(player) and t >= self.GoTime then
			local g = self.Gates[e.Gates + 1]
			if g then
				local crossed, q = RacePath.Crossed(e.LastPos, pos, g.P, g.D)
				if crossed and q and RacePath.Lateral(q, g.P, g.D) <= g.R + RaceConfig.GateSlack
					and q.Y - g.GroundY <= RaceConfig.GateHeight and q.Y - g.GroundY >= -40 and timeOk(self, e, e.Gates + 1) then
					pass(self, e, e.Gates + 1, "server")
				end
			end
		end
		e.LastPos = pos
	end
end

local function progress(self: Session, e: Entry)
	if e.Bot then
		e.S = e.Bot.S
		return
	end
	local player = e.Player
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local a = if e.Gates > 0 then self.Gates[e.Gates].S else 0
	local nextG = self.Gates[e.Gates + 1]
	local b = if nextG then nextG.S + 400 else self.Path.Length
	e.S = (self.Path:Project(root.Position, math.max(a - 150, 0), b))
end

-- Места: финишёры по времени, дальше — по воротам и s; сошедшие — в конце.
local function standings(self: Session): { Entry }
	local list = table.clone(self.Entries)
	local function key(e: Entry): number
		if e.Finished then
			return 3e9 - e.FinishTime * 1000
		end
		local base = if e.Quit then 0 else 1e9
		return base + e.Gates * 1e6 + math.clamp(e.S, 0, 999999)
	end
	table.sort(list, function(x, y)
		return key(x) > key(y)
	end)
	return list
end

local function sendState(self: Session)
	local list = standings(self)
	local winner = if list[1] and list[1].Finished then list[1].FinishTime else 0
	local entries = {}
	for place, e in list do
		local gap = 0
		if e.Finished then
			gap = e.FinishTime - winner
		elseif e.Gates > 0 and self.FirstPass[e.Gates] then
			gap = (e.PassT[e.Gates] or 0) - self.FirstPass[e.Gates]
		end
		table.insert(entries, {
			slot = e.Slot,
			place = place,
			gates = e.Gates,
			finished = e.Finished,
			dnf = e.Quit or e.Done,
			time = if e.Finished then e.FinishTime else 0,
			gap = math.max(gap, 0),
			progress = if e.Finished then 1 else math.clamp(e.S / self.Path.Length, 0, 1),
		})
	end
	local msg = { raceId = self.Id, closesAt = self.ClosesAt, entries = entries }
	for _, e in self.Entries do
		if e.Player and not e.Quit and e.Player.Parent == Players then
			Net.RaceState.Fire(e.Player, msg)
		end
	end
end

local function close(self: Session, why: string)
	self.Closed = true
	local list = standings(self)
	local place = 0
	local placeOf: { [Entry]: number } = {}
	for _, e in list do
		if e.Finished then
			place += 1
			placeOf[e] = place
		end
	end
	local results = {}
	for _, e in list do
		table.insert(results, {
			slot = e.Slot,
			place = placeOf[e] or 0,
			userId = e.UserId,
			name = string.sub(e.Name, 1, 32),
			bot = e.Bot ~= nil or e.Player == nil,
			finished = e.Finished,
			time = if e.Finished then e.FinishTime else 0,
			cash = 0,
			xp = 0,
			trickBonus = 0,
		})
	end
	local paid: { [Player]: Rewards.Paid } = {}
	for _, e in self.Entries do
		local player = e.Player
		if not player or e.Quit or player.Parent ~= Players then
			continue
		end
		RunManager.EndRace(player, self.Id) -- недоехавшие и финишёры без RunEnd — заезд снимается
		local p = Rewards.Pay(player, placeOf[e], self.Pad.RewardMul, e.TrickStyle, e.Finished, e.FinishTime)
		paid[player] = p
		for _, r in results do
			if r.slot == e.Slot then
				r.cash, r.xp, r.trickBonus = p.cash, p.xp, p.trickBonus
			end
		end
	end
	for player, p in paid do
		player:SetAttribute("RaceId", nil)
		Net.RaceFinish.Fire(player, {
			raceId = self.Id,
			results = results,
			myCash = math.clamp(p.cash, 0, 4294967295),
			myXp = math.clamp(p.xp, 0, 4294967295),
			bestTime = p.bestTime,
			newBest = p.newBest,
		})
	end
	print(("[Race] race %d closed (%s): %d finished of %d"):format(self.Id, why, place, #self.Entries))
	task.delay(6, function() -- боты постоят у финиша, пока открыты итоги
		for _, e in self.Entries do
			if e.Bot then
				Bots.Destroy(e.Bot)
			end
		end
	end)
end

-- Каждый Heartbeat.
function Session.Step(self: Session, dt: number)
	if self.Closed then
		return
	end
	local t = now()
	local go = t >= self.GoTime
	-- лучший живой человек — для rubber band ботов
	local leadS: number? = nil
	for _, e in self.Entries do
		if e.Player and not e.Quit and not e.Done and not e.Finished then
			leadS = math.max(leadS or -math.huge, e.S)
		end
	end
	for _, e in self.Entries do
		local b = e.Bot
		if b then
			Bots.Step(b, dt, os.clock(), go, leadS)
			local nextG = self.Gates[e.Gates + 1]
			if go and nextG and not b.Crashed and b.S >= nextG.S then
				pass(self, e, e.Gates + 1, "bot")
			end
		end
	end
	local detect = t >= self.NextDetect
	if detect then
		self.NextDetect = t + 0.1
	end
	humans(self, t, detect)
	if t >= self.NextState then
		self.NextState = t + 1 / RaceConfig.StateRate
		for _, e in self.Entries do
			progress(self, e)
		end
		sendState(self)
	end
	-- закрытие
	local active, any = 0, 0
	for _, e in self.Entries do
		if e.Player and not e.Quit then
			any += 1
			if not e.Finished and not e.Done then
				active += 1
			end
		end
	end
	local function finish(why: string)
		self.Closed = true -- сразу: следующий Step не зайдёт; награды/итоги — в своём потоке (DataStore может ждать)
		task.spawn(close, self, why)
	end
	local launching = false
	for _, e in self.Entries do
		launching = launching or e.Launching
	end
	if launching then
		return
	elseif any == 0 and t >= self.GoTime then
		finish("no players")
	elseif active == 0 and t >= self.GoTime then
		if self.AllDoneAt == 0 then
			self.AllDoneAt = t
		end
		local waitingRunEnd = false
		for _, e in self.Entries do
			if e.Player and e.Finished and not e.Quit and not e.RunEnded then
				waitingRunEnd = true
			end
		end
		if not waitingRunEnd or t - self.AllDoneAt >= RaceConfig.CloseDelay then
			finish("all players done")
		end
	elseif self.ClosesAt > 0 and t >= self.ClosesAt then
		finish("DNF timer")
	elseif t - self.GoTime >= RaceConfig.MaxRaceTime then
		finish("max time")
	end
end

-- Игрок вышел из игры
function Session.Drop(self: Session, player: Player)
	local e = self.ByPlayer[player]
	if e then
		e.Quit = true
	end
end

return Session
