--!strict
-- Loading.Flyover (cutscene 18.11): the camera side of MODE = "Cutscene".
--   WaitLobby()  — streams the lobby in (RequestStreamAroundAsync + part count settles + ground under the orbit);
--   Start()      — Scriptable camera circles the lobby (Config.Cut / workspace.Lobby.CutscenePoints), own character hidden;
--   Approach()   — yields Cut.Approach s: flies from the orbit down behind the character (matching the Custom camera),
--                  character fades in with a snow puff (Shared.Fx.Land) at Cut.Reveal; then holds that pose;
--   Finish()     — CameraType Custom on the humanoid, character visible, everything unbound. Abort() = Finish (errors).
-- Camera is written in a RenderStep bound after the camera scripts, every pose is a pure function of os.clock(),
-- so phases never depend on rendering (a minimised Studio window renders 0 fps). No parts, no effects: camera only.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(script.Parent.Config)
local Cut = Config.Cut

local Flyover = {}

local player = Players.LocalPlayer
local BIND = "SnowLoadingFlyover"
local center: Vector3 = Cut.Center
local radius, height, angle0, period = Cut.Radius, Cut.Height, math.rad(Cut.StartAngle), Cut.Period
local t0 = 0
local phase = "off" -- off · orbit · approach · hold
local apStart, apFrom, apVel, apLook0, apRoll0 = 0, Vector3.zero, Vector3.zero, Vector3.zero, 0
local savedFov = 70
local frozenU: number? = nil -- Studio preview: Flyover.Preview(u) holds the approach at u (frames / tuning)
local hideK = 0 -- 1 = own character invisible (LocalTransparencyModifier)
local hidden: { Instance } = {}
local charConns: { RBXScriptConnection } = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- points in the place override the config (Daniil can drag them in Studio)
local function readPoints()
	local lobby = workspace:FindFirstChild("Lobby")
	local pts = lobby and lobby:FindFirstChild("CutscenePoints")
	local c = pts and pts:FindFirstChild("Center")
	if c and c:IsA("BasePart") then
		center = c.Position
		period = tonumber(c:GetAttribute("Period")) or period
		local o = pts:FindFirstChild("Orbit")
		if o and o:IsA("BasePart") then
			local d = o.Position - center
			local flat = Vector3.new(d.X, 0, d.Z)
			if flat.Magnitude > 10 then
				radius, height, angle0 = flat.Magnitude, d.Y, math.atan2(d.Z, d.X)
			end
		end
	end
end

-- orbit pose at time t (s since Start): position, look point, roll (rad)
local function orbit(t: number): (Vector3, Vector3, number)
	local a = angle0 + Cut.Direction * 2 * math.pi * t / period
	local r = radius + Cut.Breath * math.sin(2 * math.pi * t / Cut.BreathPeriod)
	local y = height + Cut.Bob * math.sin(2 * math.pi * t / Cut.BobPeriod)
	local pos = center + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
	local look = center + Vector3.new(math.sin(t * 0.21) * Cut.LookDrift, 0, math.cos(t * 0.17) * Cut.LookDrift)
	return pos, look, math.rad(Cut.Roll) * math.sin(2 * math.pi * t / Cut.RollPeriod)
end

local function rootOf(): (BasePart?, Humanoid?)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and hum then
		return root, hum
	end
	return nil, nil
end
Flyover.Character = rootOf

-- where the Custom camera will sit: behind the character, ArrivalDist from the head, ArrivalPitch down
local function arrival(): (Vector3, Vector3)
	local root = rootOf()
	if not root then
		return center + Vector3.new(0, height, radius), center
	end
	local focus = root.Position + Vector3.new(0, 1.5, 0)
	local fwd = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.new(0, 0, -1)
	local p = math.rad(Cut.ArrivalPitch)
	return focus - fwd * math.cos(p) * Cut.ArrivalDist + Vector3.yAxis * math.sin(p) * Cut.ArrivalDist, focus
end

local function setHidden(k: number)
	for _, d in hidden do
		if d.Parent then
			(d :: any).LocalTransparencyModifier = k
		end
	end
end

local function track(char: Model)
	for _, c in charConns do
		c:Disconnect()
	end
	table.clear(charConns)
	table.clear(hidden)
	local function add(d: Instance)
		if d:IsA("BasePart") or d:IsA("Decal") then
			table.insert(hidden, d)
		end
	end
	for _, d in char:GetDescendants() do
		add(d)
	end
	table.insert(charConns, char.DescendantAdded:Connect(add))
end

local function render()
	local cam = workspace.CurrentCamera
	if not cam or phase == "off" then
		return
	end
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable -- character spawn may reset it
	end
	local now = os.clock()
	if phase == "orbit" then
		local pos, look, roll = orbit(now - t0)
		cam.CFrame = CFrame.lookAt(pos, look) * CFrame.Angles(0, 0, roll)
		cam.FieldOfView = Cut.FOV
	else
		-- cubic Bezier from the orbit (leaving with the orbit velocity) to the arrival pose, coming in from above-behind;
		-- s(u) = −u³ + u² + u: starts at orbit speed (s'(0) = 1 with P1 = P0 + v·T/3), stops softly (s'(1) = 0)
		local T = Cut.Approach
		local u = if phase == "hold" then 1 else math.clamp(frozenU or (now - apStart) / T, 0, 1)
		local s = -u * u * u + u * u + u
		local p3, focus = arrival()
		local p1 = apFrom + apVel * T / 3 + Vector3.yAxis * Cut.ApproachLift
		local back = (p3 - focus)
		local p2 = p3 + Vector3.new(back.X, 0, back.Z).Unit * Cut.ApproachBack + Vector3.yAxis * Cut.ApproachHigh
		local w = 1 - s
		local pos = apFrom * w * w * w + p1 * 3 * w * w * s + p2 * 3 * w * s * s + p3 * s * s * s
		local k = smooth(u)
		local look = apLook0:Lerp(focus, k)
		cam.CFrame = CFrame.lookAt(pos, look) * CFrame.Angles(0, 0, apRoll0 * (1 - k))
		cam.FieldOfView = Cut.FOV + (savedFov - Cut.FOV) * k
	end
	setHidden(hideK) -- after the camera scripts (their transparency controller may write 0)
end

-- true when the lobby is on the client (else the caller keeps the 2D screen)
function Flyover.WaitLobby(): boolean
	local start = os.clock()
	local streamed = false
	task.spawn(function() -- does not block the checks below (at join the request may take seconds)
		pcall(function()
			player:RequestStreamAroundAsync(Cut.Center, Cut.LobbyWait)
		end)
		streamed = true
	end)
	local lobby = workspace:WaitForChild("Lobby", Cut.LobbyWait)
	if not lobby then
		warn("[Loading] no workspace.Lobby — 2D screen stays")
		return false
	end
	local last, stableAt, n, ground = -1, os.clock(), 0, 0
	while os.clock() - start < Cut.LobbyWait do
		n = 0
		for _, d in lobby:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		if n ~= last then
			last, stableAt = n, os.clock()
		end
		-- ground under the orbit is streamed too (no holes in the shot)
		readPoints()
		ground = 0
		for i = 0, 3 do
			local a = i * math.pi / 2
			local p = center + Vector3.new(math.cos(a) * radius, 200, math.sin(a) * radius)
			if workspace:Raycast(p, Vector3.new(0, -600, 0), rayParams) then
				ground += 1
			end
		end
		local settled = n >= Cut.MinParts and os.clock() - stableAt >= Cut.Settle
		if ground == 4 and settled and (streamed or n >= Cut.MinParts * 2) then
			print(string.format("[Loading] lobby streamed in %.1f s (%d parts)", os.clock() - start, n))
			return true
		end
		task.wait(0.2)
	end
	warn(string.format("[Loading] lobby not streamed in %.0f s (parts %d, ground %d/4, request done %s) — 2D screen stays", Cut.LobbyWait, n, ground, tostring(streamed)))
	return false
end

function Flyover.Start()
	readPoints()
	local cam = workspace.CurrentCamera
	savedFov = if cam then cam.FieldOfView else 70
	if savedFov < 20 then
		savedFov = 70
	end
	t0 = os.clock()
	phase = "orbit"
	hideK = 1
	if player.Character then
		track(player.Character)
	end
	table.insert(charConns, player.CharacterAdded:Connect(track))
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 1, render)
	render()
end

function Flyover.Elapsed(): number
	return if phase == "off" then 0 else os.clock() - t0
end

-- yields Cut.Approach seconds (time-based); camera ends behind the character and stays there ("hold")
function Flyover.Approach()
	local now = os.clock()
	local t = now - t0
	local pos, look, roll = orbit(t)
	local pos2 = orbit(t + 0.05)
	apFrom, apVel, apLook0, apRoll0 = pos, (pos2 - pos) / 0.05, look, roll
	apStart = now
	phase = "approach"
	local revealed = false
	while os.clock() - apStart < Cut.Approach do
		local u = (os.clock() - apStart) / Cut.Approach
		if not revealed and u >= Cut.Reveal then
			revealed = true
			Flyover.Reveal()
		end
		RunService.Heartbeat:Wait()
	end
	if not revealed then
		Flyover.Reveal()
	end
	phase = "hold"
	render()
end

-- Studio tuning (command bar / execute in a Play client, separate require): Start(), then Preview(u) freezes the flight
-- at u ∈ [0, 1] from the current orbit pose; Preview(nil) lets it run on.
function Flyover.Preview(u: number?)
	if u and phase == "orbit" then
		local t = os.clock() - t0
		local pos, look, roll = orbit(t)
		apFrom, apVel, apLook0, apRoll0 = pos, (orbit(t + 0.05) - pos) / 0.05, look, roll
		apStart = os.clock()
		phase = "approach"
	end
	frozenU = u
	if u then
		hideK = if u >= Cut.Reveal then 0 else 1
	end
end

-- character fades in with the project's landing snow puff
function Flyover.Reveal()
	local t = os.clock()
	task.spawn(function()
		while hideK > 0 do
			hideK = math.max(0, 1 - (os.clock() - t) / Cut.RevealTime)
			RunService.Heartbeat:Wait()
		end
	end)
	local char = player.Character
	if char then
		task.spawn(function()
			pcall(function()
				local shared = ReplicatedStorage:WaitForChild("Shared", 2)
				local fx = shared and shared:FindFirstChild("Fx")
				if fx then
					(require(fx :: ModuleScript) :: any).Land(char, Cut.PuffImpact)
				end
			end)
		end)
	end
end

-- hand the camera to the game (Custom on the humanoid); safe to call more than once / on errors
function Flyover.Finish()
	if phase == "off" then
		return
	end
	phase = "off"
	pcall(function()
		RunService:UnbindFromRenderStep(BIND)
	end)
	hideK = 0
	setHidden(0)
	for _, c in charConns do
		c:Disconnect()
	end
	table.clear(charConns)
	table.clear(hidden)
	local cam = workspace.CurrentCamera
	if cam then
		local _, hum = rootOf()
		if hum then
			cam.CameraSubject = hum
		end
		cam.FieldOfView = savedFov
		cam.CameraType = Enum.CameraType.Custom
	end
end
Flyover.Abort = Flyover.Finish

return Flyover
