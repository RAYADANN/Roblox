--!strict
-- Временная арена из кода — ТОЛЬКО чтобы матч запускался, пока в ServerStorage.Maps нет карт.
-- Не для показа (правило студии: в показ — только финальные карты builder).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)

local FallbackArena = {}

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildWalls(model: Model, half: number, height: number)
	local color = Color3.fromRGB(70, 82, 104)
	local thickness = 4
	local span = half * 2 + thickness * 2
	for i = 0, 3 do
		local angle = math.rad(90 * i)
		local cf = CFrame.Angles(0, angle, 0) * CFrame.new(0, height / 2, -(half + thickness / 2))
		block(model, "Wall", Vector3.new(span, height, thickness), cf, color)
	end
end

local function buildCover(model: Model, half: number, rng: Random)
	local cfg = MatchConfig.Fallback
	local color = Color3.fromRGB(226, 128, 54)
	local margin = 18
	for i = 1, cfg.CoverCount do
		local x = rng:NextNumber(-half + margin, half - margin)
		local z = rng:NextNumber(-half + margin, half - margin)
		local yaw = math.rad(rng:NextInteger(0, 3) * 45)
		local size = cfg.CoverSize
		block(model, `Cover{i}`, size, CFrame.new(x, size.Y / 2, z) * CFrame.Angles(0, yaw, 0), color)
	end
end

local function buildSpawns(model: Model, half: number)
	local cfg = MatchConfig.Fallback
	local folder = Instance.new("Folder")
	folder.Name = MatchConfig.SpawnsFolder
	folder.Parent = model
	local radius = half * 0.8
	for i = 1, cfg.SpawnCount do
		local angle = (i - 1) / cfg.SpawnCount * math.pi * 2
		local pos = Vector3.new(math.cos(angle) * radius, 0.5, math.sin(angle) * radius)
		local spawn = Instance.new("Part")
		spawn.Name = `Spawn{i}`
		spawn.Anchored = true
		spawn.Size = Vector3.new(4, 1, 4)
		spawn.CFrame = CFrame.lookAt(pos, Vector3.new(0, 0.5, 0))
		spawn.Parent = folder
	end
end

function FallbackArena.build(): Model
	local cfg = MatchConfig.Fallback
	local half = cfg.Size / 2
	local model = Instance.new("Model")
	model.Name = MatchConfig.FallbackMapId
	model:SetAttribute("DisplayName", "Test Arena")
	block(model, "Floor", Vector3.new(cfg.Size, 2, cfg.Size), CFrame.new(0, -1, 0), Color3.fromRGB(196, 202, 210))
	buildWalls(model, half, cfg.WallHeight)
	buildCover(model, half, Random.new(cfg.Seed))
	buildSpawns(model, half)
	return model
end

return FallbackArena
