--!nonstrict
-- RespawnFx (client, coder 05.11): respawn transition ~0.6 s — a curtain of stud tiles collapses to the centre
-- (outer tiles first), holds while the camera returns to my kart, then opens from the centre with a flash ring;
-- my kart flashes white and fades in (local Highlight). Daniil: «надо сделать поинтереснее переход».
-- The look lives in the place: StarterGui.KartRespawnFx { Curtain{Tile_Template}, Ring, Flash } — Daniil edits
-- colours / stud image / stroke by hand; timings are attributes on the ScreenGui (read every play, defaults below).
-- Code only clones Tile_Template into a grid and animates UIScale / Rotation / transparency.
-- Triggers: KartDeath calls Close() on RESPAWN / REVENGE; auto-respawn is pre-closed from RespawnAt; any respawn
-- of my kart (Dead true → false) opens it (if it was not closed — e.g. a purchase grant — it opens from closed).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig"))

-- 05.11 v2: Daniil did not like the stud-tile curtain → Mode "Fly" (default): no screen cover; on respawn the
-- camera swoops from above down to my kart (KartCamera.FlyIn) + my kart's white flash. Mode "Tiles" = the old
-- curtain (kept, set the ScreenGui attribute Mode = "Tiles" to compare). Fly timings: FlyTime / FlyHeight /
-- FlyBack / FlyFov attributes on StarterGui.KartRespawnFx.
local KartCamera = require(script.Parent:WaitForChild("KartCamera"))

local RespawnFx = {}
local player = Players.LocalPlayer

local DEFAULTS = {
	Mode = "Fly",
	FlyTime = 0.75, -- s: camera from above → chase position
	FlyHeight = 55, -- studs above the kart at the start (× kart scale)
	FlyBack = 18, -- studs behind the kart at the start
	FlyFov = 80, -- FOV at the start (eases to the normal one)
	CloseTime = 0.22, -- s: tiles fly in (outer → centre)
	HoldTime = 0.08, -- s fully closed after my kart is back (camera settles under it)
	OpenTime = 0.32, -- s: tiles fly out (centre → outer)
	Wave = 0.55, -- 0..1 share of a phase used to stagger tiles by distance (0 = all at once)
	Rows = 8, -- tile rows on screen (columns follow the aspect)
	Overshoot = 1.6, -- back-ease strength of a tile popping in (0 = none)
	SpinDeg = 90, -- tile rotation while it shrinks away
	RingTime = 0.38, -- s: flash ring grows from the centre when opening
	RingMaxSize = 1.5, -- ring diameter at the end, in screen heights
	FlashAlpha = 0.55, -- white flash transparency at its peak (1 = off)
	FlashTime = 0.12,
	CarFlashTime = 0.4, -- s: my kart goes white → normal
	MaxClosed = 1.5, -- s closed without a respawn → open anyway (never stuck behind the curtain)
	PreClose = true, -- close by itself just before the server auto-respawn
}

local gui: ScreenGui? = nil
local curtain, tileTpl, ring, ringStroke, flash
local tiles = {} -- { { F: Frame, S: UIScale, D: number (0 centre .. 1 corner) } }
local builtFor = Vector2.zero
local builtRows = 0
local missingWarned = false
local onClosed: { () -> () } = {} -- callbacks run once the curtain is fully closed (KartDeath: send RespawnRequest)
local state = "idle" -- idle | closing | closed | opening
local stateT = 0
local closedAt = 0
local respawned = false -- my kart came back while closing / closed
local watchKart: Model? = nil
local wasDead = false
local autoClosedFor: number? = nil

local function attr(key: string): any
	local v = gui and gui:GetAttribute(key)
	if v == nil then
		return DEFAULTS[key]
	end
	return v
end

local function backOut(u: number, s: number): number
	u -= 1
	return 1 + u * u * ((s + 1) * u + s)
end

local function ensureGui(): boolean
	if gui and gui.Parent then
		return true
	end
	local pg = player:FindFirstChild("PlayerGui")
	gui = pg and pg:FindFirstChild("KartRespawnFx")
	if not gui then
		local src = game:GetService("StarterGui"):FindFirstChild("KartRespawnFx")
		if not (src and pg) then
			if not missingWarned then
				missingWarned = true
				warn("[RespawnFx] StarterGui.KartRespawnFx is missing (rebuild: tools/respawn_fx_build.luau)")
			end
			return false
		end
		gui = src:Clone()
		gui.Parent = pg
	end
	curtain = gui:FindFirstChild("Curtain")
	tileTpl = curtain and curtain:FindFirstChild("Tile_Template")
	ring = gui:FindFirstChild("Ring")
	ringStroke = ring and ring:FindFirstChildWhichIsA("UIStroke")
	flash = gui:FindFirstChild("Flash")
	if not (curtain and tileTpl) then
		if not missingWarned then
			missingWarned = true
			warn("[RespawnFx] StarterGui.KartRespawnFx needs Curtain.Tile_Template (rebuild: tools/respawn_fx_build.luau)")
		end
		gui = nil
		return false
	end
	tileTpl.Visible = false
	curtain.Visible = false
	if ring then
		ring.Visible = false
	end
	if flash then
		flash.Visible = false
	end
	table.clear(tiles)
	builtFor = Vector2.zero
	return true
end

-- grid of tiles covering the screen, centred; rebuilt when the screen size or Rows changes
local function build()
	local size = gui.AbsoluteSize
	local rows = math.max(2, math.floor(attr("Rows")))
	if size == builtFor and #tiles > 0 and builtRows == rows then
		return
	end
	for _, t in tiles do
		t.F:Destroy()
	end
	table.clear(tiles)
	local cell = size.Y / rows
	local cols = math.ceil(size.X / cell)
	if (cols - rows) % 2 == 1 then
		cols += 1 -- same parity as rows: a tile sits exactly in the centre
	end
	local c0 = Vector2.new((size.X - cols * cell) * 0.5, 0)
	local mid = size * 0.5
	local dmax = mid.Magnitude
	local alt = tileTpl:GetAttribute("AltColor")
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local f = tileTpl:Clone()
			f.Name = "Tile"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			local p = c0 + Vector2.new((c + 0.5) * cell, (r + 0.5) * cell)
			f.Position = UDim2.fromOffset(p.X, p.Y)
			f.Size = UDim2.fromOffset(cell + 1, cell + 1) -- +1 px: no hairline seams when closed
			if typeof(alt) == "Color3" and (r + c) % 2 == 1 then
				f.BackgroundColor3 = alt
			end
			local s = f:FindFirstChildWhichIsA("UIScale") or Instance.new("UIScale")
			s.Scale = 0
			s.Parent = f
			f.Visible = true
			f.Parent = curtain
			table.insert(tiles, { F = f, S = s, D = math.clamp((p - mid).Magnitude / dmax, 0, 1), J = math.random() })
		end
	end
	builtRows = rows
	builtFor = size
end

local function setState(s: string)
	state, stateT = s, os.clock()
	if s == "closed" then
		local list = table.clone(onClosed)
		table.clear(onClosed)
		for _, f in list do
			task.spawn(f)
		end
	end
end

-- per tile: start delay by distance; close = outer first, open = centre first
local function drawClose(t: number)
	local dur, wave, os_ = attr("CloseTime"), attr("Wave"), attr("Overshoot")
	local tileDur = math.max(dur * (1 - wave), 1e-3)
	for _, tile in tiles do
		local u = math.clamp((t - (1 - tile.D) * wave * dur) / tileDur, 0, 1)
		tile.S.Scale = u >= 1 and 1 or backOut(u, os_)
		tile.F.Rotation = 0
	end
	return t >= dur
end

local function drawOpen(t: number)
	local dur, wave, spin = attr("OpenTime"), attr("Wave"), attr("SpinDeg")
	local tileDur = math.max(dur * (1 - wave), 1e-3)
	for _, tile in tiles do
		local u = math.clamp((t - tile.D * wave * dur) / tileDur, 0, 1)
		local e = u * u
		tile.S.Scale = 1 - e
		tile.F.Rotation = spin * e * (tile.J > 0.5 and 1 or -1)
	end
	if ring then
		local rt = attr("RingTime")
		local u = math.clamp(t / rt, 0, 1)
		local e = 1 - (1 - u) ^ 3
		local d = gui.AbsoluteSize.Y * attr("RingMaxSize") * e
		ring.Visible = u < 1
		ring.Size = UDim2.fromOffset(d, d)
		if ringStroke then
			ringStroke.Transparency = u
		end
	end
	if flash then
		local u = math.clamp(t / attr("FlashTime"), 0, 1)
		flash.Visible = u < 1
		flash.BackgroundTransparency = attr("FlashAlpha") + (1 - attr("FlashAlpha")) * u
	end
	return t >= dur and t >= (ring and attr("RingTime") or 0)
end

local function myKart(): Model?
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(tostring(player.UserId))
end

-- my kart: white Highlight that fades out (appearance tween; local only, touches no kart parts)
local function carFlash()
	local kart = myKart()
	if not kart then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "RespawnFlash"
	h.FillColor = Color3.new(1, 1, 1)
	h.OutlineColor = Color3.new(1, 1, 1)
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = kart
	h.Parent = kart
	local t0, dur = os.clock(), attr("CarFlashTime")
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = math.clamp((os.clock() - t0) / dur, 0, 1)
		h.FillTransparency = 0.05 + 0.95 * u * u
		h.OutlineTransparency = u
		if u >= 1 or not h.Parent then
			conn:Disconnect()
			h:Destroy()
		end
	end)
end

local function startOpen()
	setState("opening")
	if ring then
		ring.Size = UDim2.fromOffset(0, 0)
	end
	carFlash()
end

-- public: start closing now (idempotent); then() runs once fully closed (at once if already closed or if the
-- template is missing — the game never waits on a missing transition).
function RespawnFx.Close(andThen: (() -> ())?)
	ensureGui()
	if attr("Mode") ~= "Tiles" then
		if andThen then
			task.spawn(andThen)
		end
		return
	end
	if state == "closed" or not ensureGui() then
		if andThen then
			task.spawn(andThen)
		end
		return
	end
	if andThen then
		table.insert(onClosed, andThen)
	end
	if state == "closing" then
		return
	end
	build()
	curtain.Visible = true
	respawned = false
	setState("closing")
end

-- jump straight to closed (respawn came without a Close, e.g. the purchase grant)
local function snapClosed()
	if not ensureGui() then
		return false
	end
	build()
	curtain.Visible = true
	for _, tile in tiles do
		tile.S.Scale, tile.F.Rotation = 1, 0
	end
	setState("closed")
	closedAt = os.clock()
	return true
end

local function onRespawned()
	if attr("Mode") ~= "Tiles" then
		KartCamera.FlyIn(attr("FlyTime"), attr("FlyHeight"), attr("FlyBack"), attr("FlyFov"))
		carFlash()
		return
	end
	if state == "idle" or state == "opening" then
		if snapClosed() then
			respawned = true
		end
	else
		respawned = true
		closedAt = state == "closed" and os.clock() or closedAt
	end
end

local function step()
	-- watch my kart: Dead true → false on the same kart during Play = respawn
	local kart = myKart()
	local dead = kart ~= nil and kart:GetAttribute("Dead") == true
	if kart ~= watchKart then
		watchKart, wasDead, autoClosedFor = kart, dead, nil
	elseif wasDead and not dead then
		wasDead = false
		if workspace:GetAttribute("MatchPhase") == "Play" then
			onRespawned()
		end
	elseif dead and not wasDead then
		wasDead, autoClosedFor = true, nil
	end
	-- pre-close for the server auto-respawn (players: RespawnAt − RespawnTime + max(RespawnTime, AutoRespawn))
	if dead and state == "idle" and attr("PreClose") and attr("Mode") == "Tiles" then
		local at = kart:GetAttribute("RespawnAt") or 0
		local H = ItemConfig.Health
		local auto = at + math.max(0, (H.AutoRespawn or 0) - (H.RespawnTime or 0))
		if autoClosedFor ~= at and workspace:GetServerTimeNow() >= auto - attr("CloseTime") - 0.05 then
			autoClosedFor = at
			RespawnFx.Close()
		end
	end

	if state == "idle" then
		return
	end
	local t = os.clock() - stateT
	if state == "closing" then
		if drawClose(t) then
			setState("closed")
			closedAt = os.clock()
		end
	elseif state == "closed" then
		local since = os.clock() - closedAt
		if (respawned and since >= attr("HoldTime")) or since >= attr("MaxClosed") then
			startOpen()
		end
	elseif state == "opening" then
		if drawOpen(t) then
			curtain.Visible = false
			setState("idle")
		end
	end
end

RunService.RenderStepped:Connect(step)

return RespawnFx
