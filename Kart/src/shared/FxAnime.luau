--!nonstrict
-- FxAnime (owner: vfx Spirit Wave / Rubber Fist, anime v2 05.11) — short LOCAL screen/world accents for anime
-- culminations. Contract "camera & shake": no camera movement, every accent <= 0.5 s, the world is restored exactly
-- (own ColorCorrectionEffect per call, destroyed at the end; nothing else in Lighting is touched).
--   M.near(pos, radius) -> bool          the local camera is within radius of pos (only participants nearby get accents)
--   M.impactFrame(colour?)               anime impact frame: 1 white frame -> 1 high-contrast desaturated frame -> fade (0.16 s)
--   M.dim(seconds, opts?)                world darkens/tints: opts { tint, brightness, saturation, contrast, fadeIn, fadeOut }
--   M.speedLines(seconds, opts?)         radial speed lines on the screen edges: opts { colour, count, inner (0..1), dark (bool) }
--   M.edge(seconds, colour?)             chromatic edge glow (cyan + magenta offset outlines)
--   M.rock(tpl, pos, size, vel, life?)   flying debris chunk: clone of a rock part, ballistic (gravity), spins, shrinks away.
--                                        Works in Play and in the Edit preview (anchored local parts, one shared Heartbeat).
--   M.rockCount()                        rocks alive (budget: callers keep it <= 40)
-- Client only (Play). In Edit it works only while workspace attribute FxScreenPreview = true (draws into StarterGui
-- so screen_capture sees it) — the preview loop removes everything it made.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local M = {}
local IS_SERVER = RunService:IsServer() and RunService:IsRunning()

local function enabled(): boolean
	if IS_SERVER then return false end
	if RunService:IsRunning() then return true end
	return workspace:GetAttribute("FxScreenPreview") == true
end

local gui: ScreenGui? = nil
local function layer(): ScreenGui?
	if not enabled() then return nil end
	if gui and gui.Parent then return gui end
	local parent
	if RunService:IsRunning() then
		local lp = Players.LocalPlayer
		parent = lp and lp:FindFirstChildOfClass("PlayerGui")
	else
		parent = game:GetService("StarterGui")
	end
	if not parent then return nil end
	local g = Instance.new("ScreenGui")
	g.Name = "FxAnimeScreen"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = -5 -- under the HUD
	g.Archivable = false
	g.Parent = parent
	gui = g
	return g
end

function M.near(pos: Vector3?, radius: number): boolean
	if not enabled() or typeof(pos) ~= "Vector3" then return false end
	local cam = workspace.CurrentCamera
	if not cam then return false end
	return (cam.CFrame.Position - pos).Magnitude <= radius
end

local function tween(inst, t, props, style)
	local x = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local function cc(name: string): ColorCorrectionEffect
	local e = Instance.new("ColorCorrectionEffect")
	e.Name = name
	e.Archivable = false
	e.Parent = Lighting
	return e
end

-- 1 white frame, 1 "ink" frame (high contrast, no colour), then back. <= 0.16 s.
function M.impactFrame(colour: Color3?)
	local g = layer()
	if not g then return end
	local f = Instance.new("Frame")
	f.Name = "Impact"
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = colour or Color3.new(1, 1, 1)
	f.BackgroundTransparency = 0.1
	f.ZIndex = 50
	f.Parent = g
	local e = cc("FxAnimeImpact")
	e.Contrast, e.Saturation, e.Brightness = 0.9, -1, 0.05
	task.delay(0.045, function()
		f.BackgroundTransparency = 0.75
		f.BackgroundColor3 = Color3.fromRGB(20, 26, 60)
		tween(f, 0.11, { BackgroundTransparency = 1 })
		tween(e, 0.12, { Contrast = 0, Saturation = 0, Brightness = 0 })
	end)
	task.delay(0.2, function() f:Destroy(); e:Destroy() end)
end

-- the world darkens / tints, then returns exactly (own effect, destroyed)
function M.dim(seconds: number, opts)
	if not enabled() then return end
	opts = opts or {}
	seconds = math.clamp(seconds or 0.4, 0.05, 2)
	local e = cc("FxAnimeDim")
	local fin, fout = opts.fadeIn or 0.06, opts.fadeOut or 0.35
	tween(e, fin, {
		TintColor = opts.tint or Color3.fromRGB(170, 195, 255),
		Brightness = opts.brightness or -0.18,
		Saturation = opts.saturation or -0.35,
		Contrast = opts.contrast or 0.25,
	})
	task.delay(fin + seconds, function()
		if e.Parent then tween(e, fout, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Saturation = 0, Contrast = 0 }) end
	end)
	task.delay(fin + seconds + fout + 0.05, function() e:Destroy() end)
	return e
end

-- radial speed lines (thin wedges pointing at the screen centre, only on the outer part of the screen)
function M.speedLines(seconds: number, opts)
	local g = layer()
	if not g then return end
	opts = opts or {}
	seconds = math.clamp(seconds or 0.3, 0.05, 0.5)
	local holder = Instance.new("Frame")
	holder.Name = "SpeedLines"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = 40
	holder.Parent = g
	local n = opts.count or 44
	local inner = opts.inner or 0.42
	local col = opts.colour or Color3.new(1, 1, 1)
	local lines = {}
	for i = 1, n do
		local a = (i + math.random() * 0.6) / n * math.pi * 2
		local l = Instance.new("Frame")
		l.BorderSizePixel = 0
		l.AnchorPoint = Vector2.new(0, 0.5)
		local dark = opts.dark and (i % 3 == 0)
		l.BackgroundColor3 = dark and Color3.fromRGB(15, 18, 35) or col
		l.BackgroundTransparency = 0.05 + math.random() * 0.35
		local len = 0.45 + math.random() * 0.4
		local r0 = inner + math.random() * 0.12
		-- start on an ellipse around the centre (screen aspect), point outward
		l.Position = UDim2.fromScale(0.5 + math.cos(a) * r0 * 0.62, 0.5 + math.sin(a) * r0)
		l.Size = UDim2.new(len, 0, 0, math.random(2, 6))
		l.Rotation = math.deg(a)
		l.ZIndex = 40
		local gr = Instance.new("UIGradient")
		gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0), NumberSequenceKeypoint.new(1, 0) })
		gr.Parent = l
		l.Parent = holder
		table.insert(lines, { l = l, a = a, r0 = r0 })
	end
	local t0 = os.clock()
	local conn
	conn = (RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat):Connect(function()
		local t = os.clock() - t0
		if t > seconds or not holder.Parent then
			conn:Disconnect()
			holder:Destroy()
			return
		end
		local u = t / seconds
		for _, x in lines do
			-- lines rush outward and thin out
			local r = x.r0 + u * 0.12 + math.sin(t * 90 + x.a * 7) * 0.012
			x.l.Position = UDim2.fromScale(0.5 + math.cos(x.a) * r * 0.62, 0.5 + math.sin(x.a) * r)
			x.l.BackgroundTransparency = math.min(1, x.l.BackgroundTransparency + (u > 0.6 and 0.08 or 0))
		end
	end)
	return holder
end

-- chromatic edge: cyan + magenta outlines slightly offset
function M.edge(seconds: number, colour: Color3?)
	local g = layer()
	if not g then return end
	seconds = math.clamp(seconds or 0.3, 0.05, 0.5)
	for i, c in { colour or Color3.fromRGB(90, 220, 255), Color3.fromRGB(255, 70, 190) } do
		local f = Instance.new("Frame")
		f.Name = "Edge"
		f.BackgroundTransparency = 1
		f.Size = UDim2.new(1, -8, 1, -8)
		f.Position = UDim2.new(0, i == 1 and 2 or 6, 0, i == 1 and 2 or 6)
		f.ZIndex = 45
		local s = Instance.new("UIStroke")
		s.Color = c
		s.Thickness = 14
		s.Transparency = 0.25
		s.Parent = f
		f.Parent = g
		tween(s, seconds, { Transparency = 1, Thickness = 4 })
		task.delay(seconds + 0.05, function() f:Destroy() end)
	end
end


-- flying rocks (debris): one shared stepper, anchored local parts
local rocks = {}
local rockConn = nil
local G = Vector3.new(0, -70, 0)
function M.rockCount(): number return #rocks end
function M.rock(tpl: BasePart?, pos: Vector3, size: number, vel: Vector3, life: number?, parent: Instance?)
	if not (tpl and tpl:IsA("BasePart")) or #rocks >= 60 then return nil end
	local p = tpl:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local base = p.Size
	p.Size = base * size
	p.CFrame = CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
	p.Parent = parent or workspace
	local axis = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	axis = axis.Magnitude > 1e-3 and axis.Unit or Vector3.xAxis
	table.insert(rocks, { p = p, v = vel, axis = axis, spin = 4 + math.random() * 8, t = 0, life = life or 1.2, base = base * size })
	if not rockConn then
		local stepEv = RunService:IsRunning() and RunService.RenderStepped or RunService.Heartbeat
		rockConn = stepEv:Connect(function(dt)
			if workspace:GetAttribute("FxPause") then return end
			dt = math.min(dt, 1 / 20)
			for i = #rocks, 1, -1 do
				local r = rocks[i]
				r.t += dt
				if r.t >= r.life or not r.p.Parent then
					r.p:Destroy()
					table.remove(rocks, i)
				else
					r.v += G * dt
					local u = r.t / r.life
					r.p.Size = r.base * (u > 0.7 and (1 - (u - 0.7) / 0.3) or 1)
					r.p.CFrame = (r.p.CFrame + r.v * dt) * CFrame.fromAxisAngle(r.axis, r.spin * dt)
				end
			end
			if #rocks == 0 then rockConn:Disconnect(); rockConn = nil end
		end)
	end
	return p
end

-- preview helper: remove every accent (Edit loops call this when they stop)
function M.clear()
	if gui then gui:Destroy(); gui = nil end
	for _, e in Lighting:GetChildren() do
		if e.Name == "FxAnimeDim" or e.Name == "FxAnimeImpact" then e:Destroy() end
	end
	local sg = game:GetService("StarterGui"):FindFirstChild("FxAnimeScreen")
	if sg then sg:Destroy() end
	for _, r in rocks do r.p:Destroy() end
	table.clear(rocks)
end

return M
