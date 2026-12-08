--!nonstrict
-- Vfx/Ambient (owner: vfx) — persistent client effects driven by attributes (contracts: Speed / Tuck on character):
--   * speed lines at the screen edges at high speed (artist «anime speed lines» image, clear centre)
--   * frost at the screen edges while tucking (artist «snow screen effect» image, masked to the sides)
--   * light snowfall around the camera; sun glints + dust over the lobby (only when the camera is near it)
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
local CamTpl = Vfx:WaitForChild("Camera")

local SPEED_LINES_FROM, SPEED_LINES_FULL = 72, 125 -- studs/s
local LINES_MAX_ALPHA = 0.5 -- most opaque the lines get (1 - Transparency)
local FROST_MAX_ALPHA = 0.55
local LOBBY_RADIUS = 320

pcall(Fx.Prewarm)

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
