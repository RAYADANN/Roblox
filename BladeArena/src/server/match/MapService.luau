--!strict
-- Карты матча: список из ServerStorage.Maps (данные, без правки кода), загрузка в workspace,
-- точки спавна и патруля ботов. Нет ни одной карты — арена-заглушка из кода (только для запуска).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local FallbackArena = require(script.Parent.FallbackArena)

local MapService = {}

local currentId = ""
local currentMap: Instance? = nil
local spawnPoints: { CFrame } = {}
local botPoints: { Vector3 } = {}

local function mapsFolder(): Instance?
	return ServerStorage:FindFirstChild(MatchConfig.MapsFolder)
end

local function isMap(child: Instance): boolean
	return child:IsA("Model") or child:IsA("Folder")
end

-- Id всех карт. Пусто в ServerStorage — { FallbackMapId }.
function MapService.available(): { string }
	local out: { string } = {}
	local folder = mapsFolder()
	if folder then
		for _, child in folder:GetChildren() do
			if isMap(child) then
				table.insert(out, child.Name)
			end
		end
	end
	table.sort(out)
	-- Ротация из MatchConfig.MapRotation: только перечисленные (и существующие) карты, в заданном порядке.
	local rotation = (MatchConfig :: any).MapRotation
	if typeof(rotation) == "table" and #rotation > 0 then
		local picked: { string } = {}
		for _, id in rotation do
			if typeof(id) == "string" and table.find(out, id) then
				table.insert(picked, id)
			end
		end
		if #picked > 0 then
			out = picked
		end
	end
	if #out == 0 then
		table.insert(out, MatchConfig.FallbackMapId)
	end
	return out
end

-- Карта первого матча сервера: MatchConfig.StartMap, если она есть, иначе первая по имени.
function MapService.startMap(): string
	local list = MapService.available()
	local wanted = MatchConfig.StartMap
	if typeof(wanted) == "string" and table.find(list, wanted) then
		return wanted
	end
	if typeof(wanted) == "string" and wanted ~= "" then
		Logger.warn("Match", `StartMap '{wanted}' not found, using '{list[1]}'`)
	end
	return list[1]
end

function MapService.displayName(id: string): string
	local folder = mapsFolder()
	local source = if folder then folder:FindFirstChild(id) else nil
	local name = if source then source:GetAttribute("DisplayName") else nil
	if typeof(name) == "string" and name ~= "" then
		return name
	end
	return if id == MatchConfig.FallbackMapId then "Test Arena" else id
end

-- Точка спавна: верх части (ноги на поверхности) или мировой CFrame аттачмента.
local function readPoint(inst: Instance): CFrame?
	if inst:IsA("BasePart") then
		inst.Transparency = 1
		inst.CanCollide = false
		inst.CanQuery = false
		inst.CanTouch = false
		return inst.CFrame + inst.CFrame.UpVector * (inst.Size.Y / 2)
	elseif inst:IsA("Attachment") then
		return inst.WorldCFrame
	end
	return nil
end

local function collectPoints(map: Instance, folderName: string): { CFrame }
	local out: { CFrame } = {}
	local folder = map:FindFirstChild(folderName)
	if not folder then
		return out
	end
	for _, inst in folder:GetDescendants() do
		local cf = readPoint(inst)
		if cf then
			table.insert(out, cf)
		end
	end
	return out
end

local function instantiate(id: string): (string, Instance)
	local folder = mapsFolder()
	local source = if folder then folder:FindFirstChild(id) else nil
	if source and isMap(source) then
		return id, source:Clone()
	end
	if id ~= MatchConfig.FallbackMapId then
		Logger.warn("Match", `map '{id}' not found in ServerStorage.{MatchConfig.MapsFolder}, using fallback arena`)
	end
	return MatchConfig.FallbackMapId, FallbackArena.build()
end

-- Загружает карту (старая удаляется). Возвращает фактический id.
function MapService.load(id: string): string
	if currentMap then
		currentMap:Destroy()
		currentMap = nil
	end
	local loadedId, map = instantiate(id)
	map.Name = MatchConfig.ActiveMapName
	map:SetAttribute("MapId", loadedId)
	map.Parent = workspace
	currentId = loadedId
	currentMap = map

	spawnPoints = collectPoints(map, MatchConfig.SpawnsFolder)
	if #spawnPoints == 0 then
		Logger.error("Match", `map '{loadedId}' has no {MatchConfig.SpawnsFolder} — spawning at origin`)
		table.insert(spawnPoints, CFrame.new(0, 5, 0))
	end
	botPoints = {}
	for _, cf in collectPoints(map, MatchConfig.BotPointsFolder) do
		table.insert(botPoints, cf.Position)
	end
	if #botPoints == 0 then
		for _, cf in spawnPoints do
			table.insert(botPoints, cf.Position)
		end
	end
	Logger.info("Match", `map loaded: {loadedId} ({#spawnPoints} spawns)`)
	return loadedId
end

function MapService.currentId(): string
	return currentId
end

function MapService.spawnPoints(): { CFrame }
	return spawnPoints
end

function MapService.botPoints(): { Vector3 }
	return botPoints
end

return MapService
