--!strict
-- Loading.Cutscene (loading-screen, 11.11): the flyover behind the loading screen, on the real map PEAK (Zone1).
-- One loop (Config.Loop s, repeats while loading):
--   A  0 … SkyEnd     drop from the sky over the lobby down to the start gate (cubic Bezier), ghost waits;
--   B  … HeroStart    chase camera behind the ghost rider down the track, over the kickers (backflip / cork / 360);
--   C  … Loop         crane shot: the ghost rides away, the camera turns back up to the peak and the lobby.
-- Track = Zone1.TrackNodes (Catmull-Rom), ground under the ghost by raycast (fallback: the node height).
-- Camera: Scriptable, handheld noise, FOV grows with speed. Blizzard = ParticleEmitter box around the camera.
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)
local GhostRider = require(script.Parent.GhostRider)

local Cutscene = {}

local nodes: { Vector3 } = {}
local ghost: GhostRider.Ghost? = nil
local holder: Folder? = nil
local snowPart: Part? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local clock = 0
local running = false
local onSeam: (() -> ())? = nil
local seamFired = false
local smoothUp = Vector3.yAxis
local jumpBase: { [number]: { y0: number, y1: number } } = {}
local SNOW_TEXTURE = "rbxassetid://1190797289" -- the project's snowflake (shared/Fx)

-- track ----------------------------------------------------------------------------------------------------------
local function loadNodes()
	nodes = {}
	local mountain = workspace:FindFirstChild("Mountain")
	local zone = mountain and mountain:FindFirstChild(Config.Zone)
	local folder = zone and zone:FindFirstChild("TrackNodes")
	if folder then
		local by: { [number]: Vector3 } = {}
		local maxI = 0
		for _, n in folder:GetChildren() do
			local i = tonumber(string.match(n.Name, "%d+"))
			if i and n:IsA("BasePart") then
				by[i] = n.Position
				maxI = math.max(maxI, i)
			end
		end
		for i = 1, math.min(maxI, 60) do
			if not by[i] then
				break
			end
			nodes[i] = by[i]
		end
	end
	if #nodes < #Config.FallbackNodes then
		nodes = table.clone(Config.FallbackNodes)
	end
end

local function catmull(s: number): Vector3
	local n = #nodes
	s = math.clamp(s, 1, n - 0.001)
	local i = math.floor(s)
	local t = s - i
	local p0 = nodes[math.max(i - 1, 1)]
	local p1 = nodes[i]
	local p2 = nodes[math.min(i + 1, n)]
	local p3 = nodes[math.min(i + 2, n)]
	local t2, t3 = t * t, t * t * t
	return 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3)
end

local function ground(p: Vector3): (number, Vector3)
	local hit = workspace:Raycast(p + Vector3.new(0, 60, 0), Vector3.new(0, -160, 0), rayParams)
	if hit then
		return hit.Position.Y, hit.Normal
	end
	return p.Y - Config.NodeGroundDrop, Vector3.yAxis
end

local function bezier(pts: { Vector3 }, t: number): Vector3
	local u = 1 - t
	return pts[1] * u * u * u + pts[2] * 3 * u * u * t + pts[3] * 3 * u * t * t + pts[4] * t * t * t
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- ghost state at loop time t → deck CFrame, speed (studs/s)
local function ghostParam(t: number): number
	local u = t - Config.GhostStart
	if u <= 0 then
		return 1
	end
	local v = Config.GhostSpeed
	return 1 + v * (if u < 1 then u * u / 2 else u - 0.5)
end

local function trickRot(kind: string, k: number): CFrame
	local a = smooth(k) * math.pi * 2
	if kind == "Backflip" then
		return CFrame.Angles(0, 0, a) -- around the deck's side axis
	elseif kind == "Cork" then
		return CFrame.Angles(a * 0.5, a, 0) -- off-axis 360
	end
	return CFrame.Angles(0, a, 0) -- flat spin
end

local function ghostDeck(t: number): (CFrame, Vector3)
	local s = ghostParam(t)
	local p = catmull(s)
	local ahead = catmull(s + 0.35)
	local dir = ahead - p
	dir = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.new(0, 0, -1)
	local y, normal = ground(p)
	local height = y
	local rot = CFrame.identity
	local airborne = false
	for i, j in Config.Jumps do
		if s >= j.s0 and s <= j.s1 then
			local k = (s - j.s0) / (j.s1 - j.s0)
			local base = jumpBase[i]
			if not base then
				base = { y0 = y, y1 = ground(catmull(j.s1)) }
				jumpBase[i] = base
			end
			height = base.y0 + (base.y1 - base.y0) * k + 4 * j.h * k * (1 - k)
			rot = trickRot(j.trick, math.clamp((k - 0.12) / 0.7, 0, 1))
			airborne = true
		elseif s > j.s1 + 1 then
			jumpBase[i] = nil
		end
	end
	local upTarget = if airborne then Vector3.yAxis else normal
	smoothUp = smoothUp:Lerp(upTarget, 0.15).Unit
	local fwd = (dir - smoothUp * dir:Dot(smoothUp)).Unit
	local pos = Vector3.new(p.X, height + 0.4, p.Z)
	-- deck frame: −X = travel direction
	local deck = CFrame.fromMatrix(pos, -fwd, smoothUp) * CFrame.new(0, 2.6, 0) * rot * CFrame.new(0, -2.6, 0)
	return deck, dir
end

-- camera -------------------------------------------------------------------------------------------------------------
local function handheld(t: number, amp: number): CFrame
	return CFrame.Angles(math.noise(t * 0.7, 1.3) * amp, math.noise(t * 0.6, 7.1) * amp, math.noise(t * 0.5, 3.7) * amp * 0.6)
end

local function clearGround(pos: Vector3, minUp: number): Vector3
	local y = ground(pos)
	if pos.Y < y + minUp then
		return Vector3.new(pos.X, y + minUp, pos.Z)
	end
	return pos
end

local heroFrom: Vector3? = nil

local function chaseCam(t: number, deck: CFrame, dir: Vector3): CFrame
	local p = deck.Position
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	local side = flat:Cross(Vector3.yAxis)
	-- swing out to the side on jumps (profile view of the trick)
	local swing = 0
	local s = ghostParam(t)
	for _, j in Config.Jumps do
		local k = (s - (j.s0 - 1.2)) / (j.s1 - j.s0 + 2)
		if k > 0 and k < 1 then
			swing = math.max(swing, math.sin(k * math.pi))
		end
	end
	local back = Config.ChaseBack * (1 - 0.35 * swing)
	local camPos = p - flat * back + Vector3.yAxis * Config.ChaseUp + side * (Config.ChaseSide + 18 * swing)
	camPos = clearGround(camPos, 6)
	return CFrame.lookAt(camPos, p + dir * Config.ChaseLookAhead * (1 - 0.6 * swing))
end

local function skyCam(t: number): CFrame
	local k = smooth(t / Config.SkyEnd)
	local pos = bezier(Config.SkyPath, k)
	local look = Config.SkyLook[1]:Lerp(Config.SkyLook[2], smooth((k - 0.35) / 0.65))
	return CFrame.lookAt(pos, look)
end

local function heroCam(t: number, deck: CFrame): CFrame
	local k = smooth((t - Config.HeroStart) / (Config.Loop - Config.HeroStart))
	if not heroFrom then
		local d = deck.Position
		local s = ghostParam(t)
		local dir = (catmull(s + 1) - catmull(s)).Unit
		local side = Vector3.new(dir.X, 0, dir.Z).Unit:Cross(Vector3.yAxis)
		heroFrom = clearGround(d + side * Config.HeroSide + Vector3.yAxis * Config.HeroUp + dir * 30, 8)
	end
	local from = heroFrom :: Vector3
	local pos = from + Vector3.yAxis * (28 * k)
	local look = deck.Position:Lerp(Config.PeakLook, smooth((k - 0.15) / 0.75))
	return CFrame.lookAt(pos, look)
end

local function step(dt: number)
	clock += dt
	local t = clock % Config.Loop
	if t < dt * 1.5 then
		heroFrom = nil
		seamFired = false
		table.clear(jumpBase)
	end
	local deck, dir = ghostDeck(t)
	if ghost then
		GhostRider.Place(ghost, deck)
	end
	local cf: CFrame
	if t < Config.SkyEnd then
		cf = skyCam(t)
	elseif t < Config.HeroStart then
		cf = chaseCam(t, deck, dir)
		local b = (t - Config.SkyEnd) / Config.ChaseBlend
		if b < 1 then
			cf = skyCam(Config.SkyEnd):Lerp(cf, smooth(b))
		end
	else
		cf = heroCam(t, deck)
		local b = (t - Config.HeroStart) / 0.5
		if b < 1 then
			cf = chaseCam(Config.HeroStart, deck, dir):Lerp(cf, smooth(b))
		end
	end
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable -- the camera scripts reset it to Custom when the character spawns
	camera.CFrame = cf * handheld(clock, 0.012)
	local speed = if t > Config.GhostStart and t < Config.HeroStart then 1 else 0
	camera.FieldOfView += ((Config.FovBase + Config.FovSpeed * speed) - camera.FieldOfView) * math.min(1, dt * 2)
	if snowPart then
		snowPart.CFrame = CFrame.new(cf.Position + cf.LookVector * 30)
	end
	if not seamFired and t > Config.Loop - Config.LoopDip then
		seamFired = true
		if onSeam then
			onSeam()
		end
	end
end

local function makeSnow(parent: Instance)
	local p = Instance.new("Part")
	p.Name = "LoadingSnow"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(140, 70, 140)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SNOW_TEXTURE
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 420
	e.Lifetime = NumberRange.new(2.5, 4)
	e.Speed = NumberRange.new(6, 14)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Acceleration = Vector3.new(-6, -4, 3)
	e.SpreadAngle = Vector2.new(30, 30)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.25) })
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.15),
		NumberSequenceKeypoint.new(0.85, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	e.LightEmission = 0.4
	e.Parent = p
	p.Parent = parent
	snowPart = p
end

-- character: copy for the ghost rider (nil → board only)
function Cutscene.Start(character: Model?, seam: () -> ())
	if running then
		return
	end
	running = true
	onSeam = seam
	loadNodes()
	local f = Instance.new("Folder")
	f.Name = "LoadingCutscene"
	f.Archivable = false
	f.Parent = workspace
	holder = f
	local okGhost, g = pcall(GhostRider.new, character, f)
	if okGhost then
		ghost = g
	else
		warn("[Loading] ghost rider failed:", g)
	end
	local exclude: { Instance } = { f }
	if character then
		table.insert(exclude, character)
	end
	local mountain = workspace:FindFirstChild("Mountain")
	local zone = mountain and mountain:FindFirstChild(Config.Zone)
	local tn = zone and zone:FindFirstChild("TrackNodes")
	if tn then
		table.insert(exclude, tn)
	end
	rayParams.FilterDescendantsInstances = exclude
	makeSnow(f)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = Config.FovBase
	clock = 0
	RunService:BindToRenderStep("LoadingCutscene", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local ok, err = pcall(step, dt)
		if not ok then
			warn("[Loading] cutscene step:", err)
			RunService:UnbindFromRenderStep("LoadingCutscene")
		end
	end)
end

-- rebuild the ghost with a rider (the character arrived after Start)
function Cutscene.SetRider(character: Model)
	if not running or not holder then
		return
	end
	local okGhost, g = pcall(GhostRider.new, character, holder)
	if okGhost and g then
		GhostRider.Destroy(ghost)
		ghost = g
		local list = rayParams.FilterDescendantsInstances
		table.insert(list, character)
		rayParams.FilterDescendantsInstances = list
	else
		warn("[Loading] ghost rider failed:", g)
	end
end

function Cutscene.Stop()
	if not running then
		return
	end
	running = false
	pcall(function()
		RunService:UnbindFromRenderStep("LoadingCutscene")
	end)
	GhostRider.Destroy(ghost)
	ghost = nil
	if holder then
		holder:Destroy()
		holder = nil
	end
	snowPart = nil
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
end

return Cutscene
