--!nonstrict
-- Vfx/Ambient (owner: vfx) — persistent client effects driven by attributes (contracts: Speed / Tuck on character):
--   * speed lines at the screen edges at high speed (artist «anime speed lines» image, clear centre)
--   * frost at the screen edges while tucking (artist «snow screen effect» image, masked to the sides)
--   * light snowfall around the camera; sun glints + dust over the lobby (only when the camera is near it)
--   * v3: snow fan while braking / sliding sideways — character attribute Skid (0..1) × Speed → the rider's «Carve» template
--     (Fan + Chunks) as a second, local emitter on the board, thrown forward-up along the travel direction (hockey stop)
--   * landing poof: Ride.Event "Land" → Fx.Land; other riders' spray from replicated velocity (5 Hz, near only)
--   * Fx.Prewarm (pools + texture preload), Fx.Sweep (stops rigs nobody updates)
-- Templates: ReplicatedStorage.Assets.Vfx.Camera (tools/build_vfx.luau). Nothing here touches gameplay.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local Fx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fx"))
local Assets = ReplicatedStorage:WaitForChild("Assets", 15)
local Vfx = Assets and Assets:WaitForChild("Vfx", 15)
if not Vfx then
	warn("[Vfx] ReplicatedStorage.Assets.Vfx missing — ambient effects off")
	return
end
local CamTpl = Vfx:WaitForChild("Camera", 5) -- SKI каркас: шаблон экранных эффектов от vfx; нет → эффекты выключены, без вечного ожидания
if not CamTpl then
	print("[Vfx] Assets.Vfx.Camera missing — ambient effects off (VFX will be made anew)")
	return
end

-- vfx-ski-v1: thresholds / tint live on the template (Camera attrs LinesFrom, LinesFull, LinesAlpha, LinesColor)
local SPEED_LINES_FROM = tonumber(CamTpl:GetAttribute("LinesFrom")) or 72 -- studs/s
local SPEED_LINES_FULL = tonumber(CamTpl:GetAttribute("LinesFull")) or 125
local LINES_MAX_ALPHA = tonumber(CamTpl:GetAttribute("LinesAlpha")) or 0.5 -- most opaque the lines get (1 - Transparency)
local FROST_MAX_ALPHA = 0.55
local LOBBY_RADIUS = 320
local SKID_SPEED_FULL = 100 -- studs/s at which Skid = 1 gives the full fan
local SKID_MIN = 0.05 -- Skid below this: emitters off

pcall(Fx.Prewarm)
local lastState: { [Player]: any } = setmetatable({}, { __mode = "k" }) :: any

-- ── screen overlays ─────────────────────────────────────────────────────────────────────────────────────────
local gui = Instance.new("ScreenGui")
gui.Name = "FxScreen"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = -5 -- under the HUD
gui.Parent = player:WaitForChild("PlayerGui")

local lines = Instance.new("ImageLabel")
lines.Name = "SpeedLines"
lines.BackgroundTransparency = 1
lines.Image = CamTpl:GetAttribute("LinesImage") or ""
lines.ImageTransparency = 1
lines.ScaleType = Enum.ScaleType.Stretch
lines.AnchorPoint = Vector2.new(0.5, 0.5)
lines.Position = UDim2.fromScale(0.5, 0.5)
lines.Size = UDim2.fromScale(1.15, 1.15)
lines.Visible = false
local lc = CamTpl:GetAttribute("LinesColor")
if typeof(lc) == "Color3" then
	lines.ImageColor3 = lc
end
lines.Parent = gui

local frost = Instance.new("ImageLabel")
frost.Name = "Frost"
frost.BackgroundTransparency = 1
frost.Image = CamTpl:GetAttribute("FrostImage") or ""
frost.ImageTransparency = 1
frost.ImageColor3 = Color3.fromRGB(225, 240, 255)
frost.ScaleType = Enum.ScaleType.Crop
frost.Size = UDim2.fromScale(1, 1)
frost.Visible = false
frost.Parent = gui
local mask = Instance.new("UIGradient") -- edges visible, centre clear (never covers the track)
mask.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.16, 0.55),
	NumberSequenceKeypoint.new(0.3, 1),
	NumberSequenceKeypoint.new(0.7, 1),
	NumberSequenceKeypoint.new(0.84, 0.55),
	NumberSequenceKeypoint.new(1, 0),
})
mask.Parent = frost

-- ── world ambience (local copies, never replicated) ─────────────────────────────────────────────────────────
local folder = Instance.new("Folder")
folder.Name = "FxAmbient"
folder.Parent = workspace
local snow = CamTpl:WaitForChild("SnowBox"):Clone()
snow.Parent = folder
local sparkle = CamTpl:WaitForChild("LobbySparkle"):Clone()
sparkle.Parent = folder
local function setEmit(p: BasePart, on: boolean)
	for _, e in p:GetChildren() do
		if e:IsA("ParticleEmitter") and e.Enabled ~= on then
			e.Enabled = on
		end
	end
end
setEmit(snow, true)
setEmit(sparkle, false)

-- vfx-ski-v1: 3D wind streaks around the camera (template Camera.Wind: parts with attr Offset = CFrame in camera space;
-- emitters LockedToPart, MaxRate) — rate ∝ speed between WindFrom and WindFull. Clear centre (slabs at the sides / top).
local windTpl = CamTpl:FindFirstChild("Wind")
local wind = windTpl and windTpl:Clone()
local windMax: { [ParticleEmitter]: number } = {}
local WIND_FROM = tonumber(windTpl and windTpl:GetAttribute("WindFrom")) or 110
local WIND_FULL = tonumber(windTpl and windTpl:GetAttribute("WindFull")) or 210
if wind then
	for _, e in wind:GetDescendants() do
		if e:IsA("ParticleEmitter") then
			windMax[e] = e:GetAttribute("MaxRate") or e.Rate
			e.Rate = 0
			e.Enabled = false
		end
	end
	wind.Parent = folder
end
local windK = 0

-- ── skid fan (Skid 0..1 from Ride × Speed): a local copy of the Carve emitters on the board ────────────────────────────────
local skidAtt: Attachment? = nil
local skidMax: { [ParticleEmitter]: number } = {}
local function skidRig(char: Model): Attachment?
	local board = char:FindFirstChild("Board")
	local part = board and (board :: any).PrimaryPart or (board and board:FindFirstChildWhichIsA("BasePart", true))
	if not part then
		return nil
	end
	if skidAtt and skidAtt.Parent == part then
		return skidAtt
	end
	if skidAtt then
		skidAtt:Destroy()
		skidAtt = nil
	end
	local rider = Vfx:FindFirstChild("Rider")
	local tpl = rider and rider:FindFirstChild("Carve")
	if not (tpl and tpl:IsA("Attachment")) then
		return nil
	end
	local a = tpl:Clone()
	a.Name = "SkidFan"
	skidMax = {}
	for _, em in a:GetChildren() do
		if em:IsA("ParticleEmitter") then
			skidMax[em] = em:GetAttribute("MaxRate") or em.Rate
			em.Rate = 0
			em.Enabled = false
		end
	end
	a.Parent = part
	skidAtt = a
	return a
end

local skidAcc = 0
local function setSkid(char: Model?, skid: number, speed: number)
	-- SKI: two-ski fan through Fx.BrakeSpray (10 Hz; it stops by itself after 0.25 s)
	if char and (char :: Model):FindFirstChild("Skis") then
		skidAcc += 1
		if skid > SKID_MIN and skidAcc >= 6 then
			skidAcc = 0
			pcall(Fx.BrakeSpray, char, speed * math.clamp(skid, 0, 1))
		end
		return
	end
	local a = char and skid > SKID_MIN and skidRig(char :: Model) or skidAtt
	if not a or not a.Parent then
		return
	end
	local k = if char and skid > SKID_MIN then math.clamp(skid, 0, 1) * math.clamp(speed / SKID_SPEED_FULL, 0, 1) else 0
	if k > 0 and char then
		local root = (char :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
		local vel = root and root.AssemblyLinearVelocity or Vector3.zero
		local flat = Vector3.new(vel.X, 0, vel.Z)
		flat = if flat.Magnitude > 1 then flat.Unit else Vector3.zero
		local dir = (flat * 0.7 + Vector3.yAxis * 0.75).Unit -- forward and up
		local x = dir:Cross(Vector3.yAxis)
		x = if x.Magnitude > 0.01 then x.Unit else dir:Cross(Vector3.xAxis).Unit
		local part = a.Parent :: BasePart
		a.WorldCFrame = CFrame.fromMatrix(part.Position - part.CFrame.UpVector * 0.2, x, dir)
	end
	for em, max in skidMax do
		local rate = max * k
		em.Rate = rate
		em.Enabled = rate > 0.5
	end
end

local linesA, frostA, flick = 0, 0, 0
local lobbyPos: Vector3? = nil

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local char = player.Character
	local speed = char and tonumber(char:GetAttribute("Speed")) or 0
	local active = char and char:GetAttribute("RideActive") == true
	local tuck = active and char:GetAttribute("Tuck") == true
	setSkid(if active then char else nil, active and tonumber(char:GetAttribute("Skid")) or 0, speed)
	-- speed lines: ease toward target, flicker by swapping orientation (anime-style streak shimmer)
	local target = active and math.clamp((speed - SPEED_LINES_FROM) / (SPEED_LINES_FULL - SPEED_LINES_FROM), 0, 1) or 0
	linesA += (target - linesA) * math.min(1, dt * 6)
	lines.Visible = linesA > 0.02
	if lines.Visible then
		flick += dt
		if flick > 0.06 then
			flick = 0
			lines.Rotation = (lines.Rotation == 0) and 180 or 0
			local s = 1.12 + math.random() * 0.06
			lines.Size = UDim2.fromScale(s, s)
		end
		lines.ImageTransparency = 1 - linesA * LINES_MAX_ALPHA * (0.85 + math.random() * 0.15)
	end
	-- wind streaks (3D, locked to slabs that follow the camera)
	if wind then
		local wt = if active then math.clamp((speed - WIND_FROM) / (WIND_FULL - WIND_FROM), 0, 1) else 0
		windK += (wt - windK) * math.min(1, dt * 5)
		local on = windK > 0.02
		for _, p in wind:GetChildren() do
			if p:IsA("BasePart") then
				local off = p:GetAttribute("Offset")
				p.CFrame = cam.CFrame * (if typeof(off) == "CFrame" then off else CFrame.new())
			end
		end
		for e, max in windMax do
			local rate = max * windK
			if math.abs(e.Rate - rate) > 0.5 or e.Enabled ~= on then
				e.Rate = rate
				e.Enabled = on
			end
		end
	end
	-- frost: slow in (0.6 s), faster out
	local ft = tuck and 1 or 0
	frostA += (ft - frostA) * math.min(1, dt * (ft > frostA and 1.8 or 3.5))
	frost.Visible = frostA > 0.02
	if frost.Visible then
		frost.ImageTransparency = 1 - frostA * FROST_MAX_ALPHA
	end
	-- snowfall box above + a bit ahead of the camera (ahead more at speed so flakes meet the rider)
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.zAxis
	local ahead = math.clamp(18 + speed * 0.35, 18, 60)
	snow.CFrame = CFrame.new(cam.CFrame.Position + flat * ahead + Vector3.new(0, 28, 0))
end)

-- slow loop (5 Hz): lobby sparkle LOD, other riders' spray, rig sweep
local others: { [Model]: boolean } = {}
task.spawn(function()
	while true do
		task.wait(0.2)
		local cam = workspace.CurrentCamera
		local lobby = workspace:FindFirstChild("Lobby")
		if lobby and not lobbyPos then
			lobbyPos = lobby:GetPivot().Position
		end
		if cam and lobbyPos then
			local nearLobby = (cam.CFrame.Position - lobbyPos).Magnitude < LOBBY_RADIUS
			setEmit(sparkle, nearLobby)
			if nearLobby then
				sparkle.CFrame = CFrame.new(lobbyPos + Vector3.new(0, 12, 0))
			end
		end
		for _, plr in Players:GetPlayers() do
			local c = plr.Character
			-- cosmetics: other riders' crash (server sets RideState = "Crashed") → snow blast + their CrashFinisher
			local st = plr:GetAttribute("RideState")
			if plr ~= player and c and st == "Crashed" and lastState[plr] ~= "Crashed" then
				local root = c:FindFirstChild("HumanoidRootPart")
				if root then
					pcall(Fx.Crash, c, root.AssemblyLinearVelocity.Magnitude)
				end
			end
			lastState[plr] = st
			if plr ~= player and c then
				local root = c:FindFirstChild("HumanoidRootPart")
				local riding = plr:GetAttribute("RideState") == "Riding"
				if root and riding then
					others[c] = true
					local ok = pcall(Fx.RiderOther, c, root.AssemblyLinearVelocity.Magnitude)
					if not ok then
						others[c] = nil
					end
				elseif others[c] then
					others[c] = nil
					pcall(Fx.StopRider, c)
				end
			end
		end
		pcall(Fx.Sweep)
	end
end)

-- landing poof (Ride emits "Land" with impact). Ride is a sibling module (same instance RunClient uses).
task.spawn(function()
	local client = script.Parent.Parent
	local rideMod = client:WaitForChild("Ride", 15)
	if not rideMod then
		return
	end
	local ok, Ride = pcall(require, rideMod)
	if not ok or type(Ride) ~= "table" or not Ride.Event then
		return
	end
	Ride.Event:Connect(function(kind, value)
		if kind == "Land" then
			local c = player.Character
			if c then
				pcall(Fx.Land, c, value)
			end
		end
	end)
end)

local nV5 = 0
for _, n in Fx.V5 or {} do
	if type(Fx[n]) == "function" then
		nV5 += 1
	end
end
-- cosmetics: Ids of effect slots in CosmeticConfig that have a template
local nCos, nCosAll = 0, 0
pcall(function()
	local Cfg = require(ReplicatedStorage.Shared.CosmeticConfig)
	for _, it in Cfg.List do
		if Cfg.SlotKind(it.Slot) == "Fx" then
			nCosAll += 1
			if Fx.CosTemplate and Fx.CosTemplate(it.Slot, it.Id) then
				nCos += 1
			end
		end
	end
end)
print("[Vfx] ready", "v5 hooks " .. nV5 .. "/" .. #(Fx.V5 or {}), "cosmetic " .. nCos .. "/" .. nCosAll)
