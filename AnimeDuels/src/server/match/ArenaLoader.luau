--!strict
-- Клонирует арену из ServerStorage.Arenas в workspace.ActiveArenas.<matchId> со смещением X = слот×1000, Y = +300.
-- Если арен ещё нет (их строит level-designer) — временная серая коробка, создаётся кодом в рантайме.

local ServerStorage = game:GetService("ServerStorage")
local Logger = require(game:GetService("ReplicatedStorage").shared.util.Logger)
local MatchConfig = require(script.Parent.MatchConfig)

local ArenaLoader = {}

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local slots: { [number]: string } = {}
local fallback: Model? = nil
local rng = Random.new()

local function part(parent: Instance, name: string, size: Vector3, pos: Vector3, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = Color3.fromRGB(150, 150, 155)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Временная арена 120×70: пол, стены, 6 укрытий, спавны A (−X) и B (+X).
local function buildFallback(): Model
	local m = Instance.new("Model")
	m.Name = "TempBox"
	local floor = part(m, "Floor", Vector3.new(120, 2, 70), Vector3.new(0, -1, 0))
	m.PrimaryPart = floor
	part(m, "WallN", Vector3.new(120, 16, 2), Vector3.new(0, 8, -36))
	part(m, "WallS", Vector3.new(120, 16, 2), Vector3.new(0, 8, 36))
	part(m, "WallW", Vector3.new(2, 16, 70), Vector3.new(-61, 8, 0))
	part(m, "WallE", Vector3.new(2, 16, 70), Vector3.new(61, 8, 0))
	local covers = { Vector3.new(-25, 3, -15), Vector3.new(-25, 3, 15), Vector3.new(0, 3, 0), Vector3.new(25, 3, -15), Vector3.new(25, 3, 15), Vector3.new(0, 3, -25) }
	for i, pos in covers do
		part(m, `Cover{i}`, Vector3.new(6, 6, 6), pos, { Color = Color3.fromRGB(110, 110, 120) })
	end
	for i = 1, 4 do
		local z = (i - 2.5) * 8
		part(m, `SpawnA_{i}`, Vector3.new(2, 1, 2), Vector3.new(-50, 0.5, z), { Transparency = 1, CanCollide = false, CanQuery = false })
		part(m, `SpawnB_{i}`, Vector3.new(2, 1, 2), Vector3.new(50, 0.5, z), { Transparency = 1, CanCollide = false, CanQuery = false })
	end
	part(m, "ArenaBounds", Vector3.new(124, 60, 74), Vector3.new(0, 28, 0), { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	return m
end

local function template(): (Model, string)
	local folder = ServerStorage:FindFirstChild("Arenas")
	if folder then
		local list = {}
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				table.insert(list, child)
			end
		end
		if #list > 0 then
			local pick = list[rng:NextInteger(1, #list)]
			return pick, pick.Name
		end
	end
	if fallback == nil then
		Logger.warn("ArenaLoader", "ServerStorage.Arenas is empty — using temporary box arena")
		fallback = buildFallback()
	end
	return fallback :: Model, "TempBox"
end

local function activeFolder(): Folder
	local f = workspace:FindFirstChild("ActiveArenas")
	if f == nil then
		local nf = Instance.new("Folder")
		nf.Name = "ActiveArenas"
		nf.Parent = workspace
		f = nf
	end
	return f :: Folder
end

-- Пресеты света (Configuration "LightingPreset", формат — docs/reports/builder_arena_v1.md) копируются в
-- ReplicatedStorage.LightingPresets.<ArenaId> и .Lobby: ServerStorage клиенту не виден, а Lobby/арена
-- при StreamingEnabled могут быть выгружены у клиента. Клиент (client/world/MatchLighting) применяет их по MatchState.
function ArenaLoader.publishLightingPresets()
	local folder = ReplicatedStorage:FindFirstChild("LightingPresets")
	if folder == nil then
		local nf = Instance.new("Folder")
		nf.Name = "LightingPresets"
		nf.Parent = ReplicatedStorage
		folder = nf
	end
	local function publish(source: Instance?, name: string)
		local preset = source and source:FindFirstChild("LightingPreset")
		if preset == nil then
			return
		end
		local old = (folder :: Folder):FindFirstChild(name)
		if old then
			old:Destroy()
		end
		local copy = preset:Clone()
		copy.Name = name
		copy.Parent = folder
	end
	publish(workspace:FindFirstChild("Lobby"), "Lobby")
	local arenas = ServerStorage:FindFirstChild("Arenas")
	if arenas then
		for _, arena in arenas:GetChildren() do
			publish(arena, arena.Name)
		end
	end
end

-- Возвращает (клон арены, id арены).
function ArenaLoader.load(matchId: string): (Model, string)
	local slot = 1
	while slots[slot] do
		slot += 1
	end
	slots[slot] = matchId
	local tpl, arenaId = template()
	local clone = tpl:Clone()
	clone.Name = matchId
	clone:SetAttribute("Slot", slot)
	clone:SetAttribute("ArenaId", arenaId)
	-- Смещение относительно шаблона: X = слот × 1000, Y = +300. Спавны, BotNodes, ArenaBounds — внутри модели, едут вместе с ней.
	clone:PivotTo(tpl:GetPivot() + Vector3.new(slot * MatchConfig.ArenaSpacing, MatchConfig.ArenaLiftY, 0))
	clone.Parent = activeFolder()
	return clone, arenaId
end

function ArenaLoader.release(arena: Model)
	local slot = arena:GetAttribute("Slot")
	if typeof(slot) == "number" then
		slots[slot] = nil
	end
	arena:Destroy()
end

-- CFrame спавна команды ("A"/"B") номер i, лицом к центру арены.
function ArenaLoader.spawnCFrame(arena: Model, team: string, i: number): CFrame
	local spawnPart = arena:FindFirstChild(`Spawn{team}_{i}`, true) or arena:FindFirstChild(`Spawn{team}_1`, true)
	local center = arena:GetPivot().Position
	local pos: Vector3
	if spawnPart and spawnPart:IsA("BasePart") then
		pos = spawnPart.Position + Vector3.new(0, 3.5, 0)
	else
		pos = center + Vector3.new(if team == "A" then -40 else 40, 4, (i - 2.5) * 6)
	end
	local look = Vector3.new(center.X, pos.Y, center.Z)
	if (look - pos).Magnitude < 0.1 then
		return CFrame.new(pos)
	end
	return CFrame.lookAt(pos, look)
end

return ArenaLoader
