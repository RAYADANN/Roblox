--!nonstrict
-- Drive (every frame): turns the goal/path into throttle + steer for KartService.SetBotInput.
-- Speed keepers: string-pulling (skip a waypoint once the next one is in sight), waypoints pushed away from walls,
-- wall feelers ahead-left/right, U-turns at full lock + full gas so the auto-drift takes them (no braking), lava
-- pits jumped from a lined-up run or passed on the near side, hammer/meteor shadows steered around.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig"))
local KartService = require(script.Parent.Parent:WaitForChild("KartService"))
local Geo = require(script.Parent.Geo)
local Nav = require(script.Parent.Nav)
local Targets = require(script.Parent.Targets)

local B = Config.Bot
local Drive = {}
Drive.Params = nil :: RaycastParams?

-- wall margin per waypoint (static geometry → cached by rounded position)
local marginCache: { [Vector3]: Vector3 } = {}
local DIRS = {}
for i = 0, 7 do
	local a = i * math.pi / 4
	table.insert(DIRS, Vector3.new(math.cos(a), 0, math.sin(a)))
end

local function awayFromWalls(p: Vector3): Vector3
	local key = Vector3.new(math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(p.Z + 0.5))
	local cached = marginCache[key]
	if cached then
		return cached
	end
	local push = Vector3.zero
	local origin = p + Vector3.new(0, 2, 0)
	for _, d in DIRS do
		local r = workspace:Raycast(origin, d * B.WallMargin, Drive.Params)
		if r and r.Normal.Y < 0.55 then
			push -= d * (B.WallMargin - r.Distance)
		end
	end
	if push.Magnitude > B.WallMargin * 0.8 then
		push = push.Unit * B.WallMargin * 0.8
	end
	local out = p + push
	marginCache[key] = out
	return out
end

local function wallDist(origin: Vector3, dir: Vector3, len: number): number
	local r = workspace:Raycast(origin, dir * len, Drive.Params)
	return (r and r.Normal.Y < 0.55) and r.Distance or len
end

-- wall/crate feelers ahead-left, ahead-right and straight ahead: returns a steer correction (+ = right)
local function feelers(c: BasePart, speed: number): number
	local len = B.FeelerLen * math.clamp(speed / 55, 0.6, 1.4) * math.max(1, c.Parent:GetAttribute("ScaleMult") or 1)
	local origin = c.Position + Vector3.new(0, 1, 0)
	local fwd = Geo.Unit(c.CFrame.LookVector)
	local dl = wallDist(origin, CFrame.Angles(0, math.rad(B.FeelerAngle), 0):VectorToWorldSpace(fwd), len)
	local dr = wallDist(origin, CFrame.Angles(0, -math.rad(B.FeelerAngle), 0):VectorToWorldSpace(fwd), len)
	local corr = (1 - dl / len) * B.FeelerPush - (1 - dr / len) * B.FeelerPush
	-- something dead ahead (a crate between the side rays): swerve hard to the freer side
	local dc = wallDist(origin, fwd, len * 0.9)
	if dc < len * 0.9 then
		local k = 1 - dc / (len * 0.9)
		corr += (dl >= dr and -1 or 1) * k * B.FeelerPush * 1.5
	end
	return corr
end

-- string-pulling sight check two kart-widths wide: a thin ray cut crate corners
local function wideVisible(a: Vector3, b: Vector3): boolean
	if B.PullWidth <= 0 then
		return Nav.Visible(a, b)
	end
	local side = Geo.Unit(b - a):Cross(Vector3.yAxis) * B.PullWidth
	return Nav.Visible(a + side, b + side) and Nav.Visible(a - side, b - side)
end

local function dangerSteer(env, c: BasePart): number
	local corr = 0
	for _, d in env.Items.Dangers do
		local lv = c.CFrame:VectorToObjectSpace(Geo.Flat(d.Pos - c.Position))
		local ahead = -lv.Z
		if ahead > -d.Radius and ahead < d.Radius + B.DangerAvoid + 20 and math.abs(lv.X) < d.Radius + B.DangerAvoid then
			corr += (lv.X >= 0 and -1 or 1) * 0.9
		end
	end
	return math.clamp(corr, -1, 1)
end

function Drive.Step(env, kart: Model, c: BasePart, st, dt: number)
	local pos = c.Position
	-- string-pulling: next waypoint already in sight → skip the current one
	while #st.Path > 1 and (Geo.Flat(st.Path[1] - pos).Magnitude < B.WaypointReach
		or (st.PullCheck or 0) < os.clock() and wideVisible(pos, st.Path[2]) and math.abs(st.Path[2].Y - pos.Y) < 5) do
		table.remove(st.Path, 1)
		st.PullCheck = os.clock() + 0.25
	end
	local target = st.Path[1] or st.Goal or pos
	if #st.Path > 1 then
		target = awayFromWalls(target)
	end
	if st.GoalKart and #st.Path == 1 then
		local gc = st.GoalKart:FindFirstChild("Chassis")
		target = gc and (gc.Position + Geo.Flat(gc.AssemblyLinearVelocity) * B.LeadTime) or target
	end
	local ang = Geo.AngleTo(c, target)
	local s = math.clamp(ang / B.SteerFullAngle, -1, 1)
	-- goal far off the nose: hold one side at full lock (±180° would flip sign every frame)
	if math.abs(ang) > B.DriftTurnAngle then
		st.TurnSign = st.TurnSign or (ang >= 0 and 1 or -1)
		s = st.TurnSign
	else
		st.TurnSign = nil
	end
	local v = c.AssemblyLinearVelocity
	local speed = Geo.Flat(v).Magnitude
	local throttle = 1
	if math.abs(ang) <= B.DriftTurnAngle then
		s = math.clamp(s + feelers(c, speed) + dangerSteer(env, c), -1, 1)
	end
	-- lava pits: commit to a lined-up jump (full gas, straight), otherwise pass on the side we are on
	local now = os.clock()
	if (st.JumpUntil or 0) > now then
		s = math.clamp(Geo.AngleTo(c, pos + st.JumpDir * 60) / B.SteerFullAngle, -1, 1)
		KartService.SetBotInput(kart, 1, s, false)
		return
	end
	for _, hz in env.Hazards do
		if kart:GetAttribute("Hover") == true then
			break
		end
		local lv = c.CFrame:VectorToObjectSpace(Geo.Flat(hz.Pos - pos))
		local ahead = -lv.Z
		if ahead > -hz.HalfLen and ahead < B.LavaLookAhead and math.abs(lv.X) < hz.HalfWidth + 5 then
			if env.JumpReady(c, hz) then
				st.JumpUntil = now + B.JumpCommitTime
				st.JumpDir = hz.Axis * (Geo.Flat(v):Dot(hz.Axis) >= 0 and 1 or -1)
			else
				s = lv.X >= 0 and -1 or 1
				if ahead < 12 and math.abs(lv.X) < hz.HalfWidth and speed > 40 then
					throttle = B.LavaSlowThrottle
				end
			end
			break
		end
	end
	-- unstick: reverse with opposite lock, then a detour
	if st.ReverseT > 0 then
		st.ReverseT -= dt
		throttle, s = -1, -s
	elseif speed < B.StuckSpeed and kart:GetAttribute("Spinning") ~= true then
		st.StuckT += dt
		if st.StuckT > B.StuckTime then
			st.StuckT, st.ReverseT = 0, B.ReverseTime
			-- anti-softlock: reversing keeps failing (a bot wedged on geometry) → back onto the nearest waypoint
			st.Stucks = st.Stucks or {}
			table.insert(st.Stucks, now)
			while st.Stucks[1] and now - st.Stucks[1] > B.HardStuckWindow do
				table.remove(st.Stucks, 1)
			end
			if #st.Stucks >= B.HardStuckCount then
				table.clear(st.Stucks)
				local best, bd = nil, math.huge
				for _, n in Nav.Nodes() do
					local d = (n.Pos - pos).Magnitude
					if d > 8 and d < bd then
						best, bd = n, d
					end
				end
				local g = best and workspace:Raycast(best.Pos + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), Drive.Params)
				if g then
					KartService.ResetTo(kart, CFrame.lookAt(g.Position, g.Position + Geo.Unit(c.CFrame.LookVector)))
					print("[Bot] unstuck", kart.Name, tostring(pos))
				end
			end
			st.DetourGoal = Targets.Roam(c, Nav.Nodes())
			st.DetourUntil = now + B.ReverseTime + B.DetourTime
			st.Path = { st.DetourGoal }
		end
	else
		st.StuckT = math.max(0, st.StuckT - dt * 0.5)
	end
	KartService.SetBotInput(kart, throttle, s, false)
end

return Drive
