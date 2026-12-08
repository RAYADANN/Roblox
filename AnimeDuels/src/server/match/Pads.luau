--!strict
-- Площадки дуэлей: тег DuelPad, атрибут Mode ("1v1".."4v4"), Ranked (contracts §4).
-- Нет площадок в Studio → временные dev-площадки создаются в рантайме (в place не сохраняются).

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Logger = require(game:GetService("ReplicatedStorage").shared.util.Logger)
local MatchConfig = require(script.Parent.MatchConfig)

local Pads = {}

function Pads.modeOf(pad: BasePart): (string?, number)
	local mode = pad:GetAttribute("Mode")
	if typeof(mode) ~= "string" then
		return nil, 0
	end
	local perTeam = MatchConfig.Modes[mode]
	if perTeam == nil then
		return nil, 0
	end
	return mode, perTeam * 2
end

function Pads.list(): { BasePart }
	local out = {}
	for _, inst in CollectionService:GetTagged("DuelPad") do
		if inst:IsA("BasePart") and inst:IsDescendantOf(workspace) and Pads.modeOf(inst) then
			table.insert(out, inst)
		end
	end
	return out
end

-- Стоит ли точка на площадке (в пределах footprint + 0.5, до 8 studs над ней).
function Pads.contains(pad: BasePart, pos: Vector3): boolean
	local rel = pad.CFrame:PointToObjectSpace(pos)
	local half = pad.Size / 2
	return math.abs(rel.X) <= half.X + 0.5 and math.abs(rel.Z) <= half.Z + 0.5 and rel.Y >= -1 and rel.Y <= half.Y + 8
end

-- Точка «встать на площадку» (PlayAgain).
function Pads.standCFrame(pad: BasePart): CFrame
	return CFrame.new(pad.Position + Vector3.new(0, pad.Size.Y / 2 + 3, 0))
end

function Pads.ensureDevPads()
	if #Pads.list() > 0 or not RunService:IsStudio() then
		return
	end
	Logger.warn("Pads", "no DuelPad in workspace — creating temporary dev pads (Studio only)")
	local folder = Instance.new("Folder")
	folder.Name = "DevPads"
	local spawnPos = Vector3.new(0, 0, 0)
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
	if spawn then
		spawnPos = spawn.Position
	end
	for i, mode in { "1v1", "2v2" } do
		local p = Instance.new("Part")
		p.Name = `DevPad_{mode}`
		p.Anchored = true
		p.Size = Vector3.new(10, 1, 10)
		p.Position = spawnPos + Vector3.new(-12 + (i - 1) * 24, 0, -20)
		p.Color = if mode == "1v1" then Color3.fromRGB(80, 170, 255) else Color3.fromRGB(255, 120, 80)
		p.Material = Enum.Material.Neon
		p:SetAttribute("Mode", mode)
		p:SetAttribute("Ranked", false)
		CollectionService:AddTag(p, "DuelPad")
		p.Parent = folder
	end
	folder.Parent = workspace
end

return Pads
