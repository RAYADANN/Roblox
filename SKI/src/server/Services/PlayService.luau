--!strict
-- PlayService (play-menu, 11.11): кнопка PLAY / QUICK PLAY / AGAIN — сразу на точку старта и в заезд, без ходьбы.
--   PlayStart{zone, line} (C→S) → кулдаун → профиль загружен → карта/линия есть в PlayConfig → участок открыт
--   (EconomyConfig.ZoneOpen: FreeZones / UnlockedZones) и старт открыт (play_unlocks: DataService.StartOpen) → RunManager.ClearForPlay (итоги закрываются молча) →
--   DropIn по атрибутам Zone + Line → точка старта: за задней гранью коробки (PlayConfig.BackOffset), на земле, лицом
--   вниз по склону (LookVector DropIn) → свежий персонаж (после краха — новый) → RequestStreamAroundAsync (перелёт в
--   другую зону: сначала область прогружается) → PivotTo → RunManager.BeginRun (доска, Riding, RunStart).
-- Drop-in пешком (RunStartReq) не тронут. Отказ — ShopReply{action = "Play", ok = false, error}.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlayConfig = require(Shared:WaitForChild("PlayConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local TrackService = require(script.Parent:WaitForChild("TrackService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local RunManager = require(script.Parent:WaitForChild("RunManager"))
local Analytics = require(script.Parent:WaitForChild("AnalyticsService")) -- analytics 14.11

local PlayService = {}

local last: { [Player]: number } = {}
local busy: { [Player]: boolean } = {}

-- DropIn участка с атрибутом Line (без атрибута — по имени DropIn<N> = N-я линия из PlayConfig).
function PlayService.FindDropIn(zone: number, line: string): BasePart?
	local map = PlayConfig.Map(zone)
	local index = 0
	for i, l in (if map then map.Lines else {}) do
		if l.Id == line then
			index = i
		end
	end
	local byName: BasePart? = nil
	for _, inst in CollectionService:GetTagged("DropIn") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) and (TrackService.ZoneOf(inst) or 1) == zone then
			if inst:GetAttribute("Line") == line then
				return inst
			elseif inst.Name == "DropIn" .. index then
				byName = inst
			end
		end
	end
	return byName
end

-- Точка старта: за задней гранью DropIn, на земле (луч вниз, только твёрдое), взгляд вниз по склону.
function PlayService.StartCFrame(p: BasePart): CFrame
	local look = p.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, -1)
	local depth = math.abs(p.CFrame.RightVector:Dot(dir)) * p.Size.X / 2 + math.abs(p.CFrame.LookVector:Dot(dir)) * p.Size.Z / 2
	local flat = p.Position - dir * (depth + PlayConfig.BackOffset)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local chars = {}
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(chars, pl.Character)
		end
	end
	params.FilterDescendantsInstances = chars
	local top = flat + Vector3.yAxis * (p.Size.Y / 2 + 40)
	local hit = workspace:Raycast(top, Vector3.yAxis * -PlayConfig.GroundRay, params)
	local y = if hit then hit.Position.Y + PlayConfig.RootHeight else p.Position.Y
	local pos = Vector3.new(flat.X, y, flat.Z)
	return CFrame.lookAt(pos, pos + dir)
end

local function fail(player: Player, err: EconomyService.Err, zone: number?)
	EconomyService.Reply(player, "Play", false, err, if zone then tostring(zone) else nil, zone)
end

local function onPlayStart(player: Player, v: { zone: number, line: string })
	local now = os.clock()
	if busy[player] or (last[player] and now - last[player] < PlayConfig.Cooldown) then
		return
	end
	last[player] = now
	local d = DataService.Get(player)
	local zone, line = v.zone, v.line
	local map = PlayConfig.Map(zone)
	if not d then
		return fail(player, "NotLoaded")
	elseif not map or map.Soon or not PlayConfig.Line(zone, line) then
		return fail(player, "BadId", zone)
	elseif not EconomyConfig.ZoneOpen(zone, d.UnlockedZones) or not DataService.StartOpen(d, zone, line) then
		return fail(player, "Locked", zone) -- play_unlocks: закрытая карта или старт (открываются за Cash)
	end
	local drop = PlayService.FindDropIn(zone, line)
	if not drop then
		warn(("[Play] no DropIn zone %d line %s"):format(zone, line))
		return fail(player, "NoTrack", zone)
	end
	if RunManager.State(player) == "Results" then -- analytics: AGAIN с итогов = Next(Again) + новая сессия Run
		Analytics.RunNext(player, "Again")
		Analytics.RunEntry(player, "Again")
	end
	Analytics.RunStartChosen(player, "Play", line)
	if not RunManager.ClearForPlay(player) then
		return fail(player, "Busy", zone)
	end
	busy[player] = true
	RunManager.SetStarting(player, true)
	local ok, err = pcall(function()
		local cf = PlayService.StartCFrame(drop)
		local char = RunManager.FreshCharacter(player) -- после краха — новый персонаж (риг рэгдолла готов)
		if not char or player.Parent ~= Players then
			error("no character")
		end
		pcall(function()
			player:RequestStreamAroundAsync(cf.Position, 4)
		end)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		char:PivotTo(cf)
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
		RunManager.SetStarting(player, false)
		if not RunManager.BeginRun(player, d, zone, char, cf, "play " .. line) then
			error("BeginRun failed")
		end
	end)
	RunManager.SetStarting(player, false)
	busy[player] = nil
	if not ok then
		warn("[Play] start failed:", err)
		fail(player, "Busy", zone)
	end
end

function PlayService.Start()
	Net.PlayStart.On(onPlayStart)
	Players.PlayerRemoving:Connect(function(p)
		last[p], busy[p] = nil, nil
	end)
end

return PlayService
