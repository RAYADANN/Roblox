--!strict
-- Race/Ground (coder-systems race, 14.11): луч вниз к рельефу/рампам для гонки на сервере (ворота, решётка, боты,
-- респаун). Игнорирует персонажей, ботов, ворота и пады; только твёрдое (RespectCanCollide); вода = поверхность.
local Players = game:GetService("Players")

local Ground = {}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = false
local extra: { Instance } = {}
local lastRefresh = -math.huge

-- Папки гонки (боты, ворота, пады) — не земля.
function Ground.Ignore(inst: Instance)
	if not table.find(extra, inst) then
		table.insert(extra, inst)
		lastRefresh = -math.huge
	end
end

local function refresh()
	local now = os.clock()
	if now - lastRefresh < 1 then
		return
	end
	lastRefresh = now
	local list = table.clone(extra)
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, m in workspace:GetChildren() do
		if m.Name == "Bike" and m:IsA("Model") then
			table.insert(list, m) -- велосипеды, отлетевшие при крахе
		end
	end
	params.FilterDescendantsInstances = list
end

-- Высота земли под точкой (x, z): луч с from.Y + up вниз на up + down. → (Y, нормаль) или (nil, nil).
function Ground.At(from: Vector3, up: number?, down: number?): (number?, Vector3?)
	refresh()
	local u = up or 40
	local hit = workspace:Raycast(from + Vector3.new(0, u, 0), Vector3.new(0, -(u + (down or 200)), 0), params)
	if hit then
		return hit.Position.Y, hit.Normal
	end
	return nil, nil
end

-- Высокий луч (рампы, перила, мосты выше точки схемы): сначала с from + 400 вниз на 900.
function Ground.Deep(from: Vector3): (number?, Vector3?)
	return Ground.At(from, 400, 900)
end

return Ground
