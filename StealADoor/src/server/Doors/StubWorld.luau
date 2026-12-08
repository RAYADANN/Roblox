--!strict
-- StubWorld (coder-core): ВРЕМЕННЫЙ мир-заглушка, пока builder не сделал ServerStorage.Worlds.<World>.
-- Прямой открытый коридор длины WorldConfig RouteLength с теми же именами точек, что у настоящего шаблона:
-- Exit (портал назад) → Entry → SafeZone (~20 studs у выхода) → … → Pedestal → GuardianSpawn, + CutsceneCam.Cam1..3.
-- Строится в локальных координатах: Entry в начале координат, маршрут вдоль −Z (LookVector), WorldPivot = identity.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WorldConfig"))

local StubWorld = {}

local S = WorldConfig.Stub

-- s — расстояние вдоль маршрута от Entry (вглубь), x — вбок, y — вверх.
local function at(s: number, y: number, x: number?): Vector3
	return Vector3.new(x or 0, y, -s)
end

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = model
	return p
end

local GHOST = { CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1 }

function StubWorld.Build(worldId: string): Model
	local info = WorldConfig.ById[worldId] or WorldConfig.List[1]
	local L, W, H = info.RouteLength, S.Width, S.WallHeight
	local back, front = -S.EntryOffset - 6, L + 10 -- от и до (вдоль маршрута)
	local m = Instance.new("Model")
	m.Name = "Stub_" .. info.Id
	local dark = info.Color:Lerp(Color3.new(0, 0, 0), 0.55)

	part(m, "Floor", Vector3.new(W, 1, front - back), CFrame.new(at((back + front) / 2, -0.5)), info.Color:Lerp(Color3.new(1, 1, 1), 0.1), { Material = Enum.Material.Grass })
	for _, side in { -1, 1 } do
		part(m, "Wall", Vector3.new(1, H, front - back), CFrame.new(at((back + front) / 2, H / 2, side * (W / 2 + 0.5))), dark)
	end
	part(m, "BackWall", Vector3.new(W, H, 1), CFrame.new(at(back - 0.5, H / 2)), dark)
	part(m, "EndWall", Vector3.new(W, H, 1), CFrame.new(at(front + 0.5, H / 2)), dark)

	part(m, "Exit", Vector3.new(10, 12, 1), CFrame.new(at(-S.EntryOffset, 6)), Color3.fromRGB(120, 220, 255), {
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		CanCollide = false,
	})
	part(m, "Entry", Vector3.new(6, 0.2, 6), CFrame.new(at(0, 0.1)), Color3.new(1, 1, 1), GHOST)
	local safeLen = S.SafeLength + S.EntryOffset
	part(m, "SafeZone", Vector3.new(W, 12, safeLen), CFrame.new(at(safeLen / 2 - S.EntryOffset, 6)), Color3.fromRGB(80, 255, 140), {
		Material = Enum.Material.ForceField,
		Transparency = 0.6,
		CanCollide = false,
		CanQuery = false,
	})
	part(m, "Pedestal", Vector3.new(5, 3, 5), CFrame.new(at(L, 1.5)), Color3.fromRGB(200, 200, 210), { Material = Enum.Material.Marble })
	local spawnPos = at(L + 6, 0.5)
	part(m, "GuardianSpawn", Vector3.new(2, 1, 2), CFrame.lookAt(spawnPos, spawnPos + Vector3.zAxis), Color3.new(1, 1, 1), GHOST)

	local cams = Instance.new("Folder")
	cams.Name = "CutsceneCam"
	cams.Parent = m
	local target = at(L + 6, 4)
	local camPos = { at(L - 45, 22, W / 2 - 3), at(L - 25, 11, -4), at(L - 12, 6, 2) }
	for i, pos in camPos do
		part(m, "Cam" .. i, Vector3.new(1, 1, 1), CFrame.lookAt(pos, target), Color3.new(1, 1, 1), GHOST).Parent = cams
	end

	m.WorldPivot = CFrame.identity
	return m
end

return StubWorld
