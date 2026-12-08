--!strict
-- Скольжение вдоль стен и укрытий на бегу (movement_slowdown_fix).
-- Почему: Humanoid, которого ведут «в стену» под углом, упирается корпусом — трение и упор гасят скорость
-- вплоть до нуля (замер: 14° к стене → 0 studs/s). Здесь вектор ходьбы заранее проецируется на плоскость
-- стены, и при небольшом угле скорость вдоль неё сохраняется полностью (MovementConfig.WallSlide).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MovementConfig = require(ReplicatedStorage.shared.config.MovementConfig)
local Types = require(script.Parent.ParkourTypes)

type Body = Types.Body

local CFG = MovementConfig.WallSlide
local IS_CLIENT = RunService:IsClient()

local WallSlide = {}

-- Ближайшая «стена» по направлению dir (единичный, горизонтальный) на высотах корпуса (не ступенька).
local function castWall(params: RaycastParams, body: Body, dir: Vector3, distance: number): Vector3?
	local root = body.root.Position
	for _, dy in CFG.HeightOffsets do
		local hit = workspace:Spherecast(root + Vector3.new(0, dy, 0), CFG.Radius, dir * distance, params)
		if hit and math.abs(hit.Normal.Y) <= CFG.MaxNormalY then
			local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
			if n.Magnitude > 1e-3 then
				return n.Unit
			end
		end
	end
	return nil
end

-- Вектор, которым вести Humanoid: planar без составляющей «в стену». Скорость вдоль стены:
-- min(1, cos(угол) · KeepSpeedBoost) от исходной — до ~45° полная, в лоб плавно уходит в 0 (стоим у стены).
function WallSlide.apply(params: RaycastParams, body: Body, planar: Vector3, dt: number): Vector3
	if not CFG.Enabled or (IS_CLIENT and not CFG.PlayerEnabled) then
		return planar
	end
	local speed = planar.Magnitude
	if speed < CFG.MinSpeed then
		return planar
	end
	local out = planar
	for _ = 1, 2 do -- угол из двух стен: вторая проекция
		local s = out.Magnitude
		if s < 1e-3 then
			return planar -- в лоб: Humanoid просто стоит у стены, ничего не меняем
		end
		local dir = out / s
		local n = castWall(params, body, dir, CFG.Reach + s * dt)
		if not n then
			break
		end
		local into = out:Dot(n)
		if into >= 0 then
			break
		end
		local along = out - n * into
		local alongMag = along.Magnitude
		if alongMag < 1e-3 then
			return planar
		end
		local keep = math.min(1, (alongMag / s) * CFG.KeepSpeedBoost)
		out = along * (s * keep / alongMag)
	end
	return out
end

-- Корпус без трения: о стены и углы укрытий персонаж скользит, а не «прилипает» (MovementConfig.BodyFriction).
-- Только сталкиваемые части; плотность и упругость — как у материала части.
function WallSlide.applyBodyFriction(character: Model)
	local cfg = MovementConfig.BodyFriction
	if not cfg.Enabled or (RunService:IsStudio() and workspace:GetAttribute("BA_MoveLegacy") == true) then
		return
	end
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") and part.CanCollide then
			local cur = part.CurrentPhysicalProperties
			part.CustomPhysicalProperties =
				PhysicalProperties.new(cur.Density, cfg.Friction, cur.Elasticity, cfg.FrictionWeight, cur.ElasticityWeight)
		end
	end
end

return WallSlide
