-- MeteorRain preview harness (Edit): fake clock / tweens / heartbeat / Debris so frames can be frozen for screenshots.
local RS = game.ReplicatedStorage
local TweenService = game:GetService("TweenService")
local st = workspace._VfxStage_MeteorRain
local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local MR = {}
_G.MR = MR
MR.T = 0
MR.clock = function() return MR.T end
local delays = {}
MR.delay = function(t, fn, ...)
	table.insert(delays, { At = MR.T + (t or 0), Fn = fn, Args = table.pack(...) })
end
local tweens = {}
local function lerp(a, b, k)
	if type(a) == "number" then return a + (b - a) * k end
	if typeof(a) == "CFrame" or typeof(a) == "Vector3" or typeof(a) == "Color3" or typeof(a) == "UDim2" or typeof(a) == "Vector2" then return a:Lerp(b, k) end
	return k >= 1 and b or a
end
MR.TS = {
	Create = function(_, obj, info, goals)
		local tw = {}
		function tw:Play()
			local start = {}
			for k in goals do start[k] = obj[k] end
			-- one active tween per (obj, prop): newest wins
			for _, o in tweens do
				if o.Obj == obj then for k in goals do o.Goals[k] = nil end end
			end
			table.insert(tweens, { Obj = obj, Info = info, Goals = table.clone(goals), Start = start, T0 = MR.T })
		end
		function tw:Cancel() end
		return tw
	end,
	GetValue = function(_, ...) return TweenService:GetValue(...) end,
}
local beats = {}
MR.RS = {
	Heartbeat = {
		Connect = function(_, fn)
			local c = { Fn = fn, On = true }
			function c:Disconnect() c.On = false end
			table.insert(beats, c)
			return c
		end,
	},
	IsClient = function() return true end,
}
MR.Debris = { AddItem = function(_, o, t) MR.delay(t or 10, function() if o and o.Parent then o:Destroy() end end) end }
local emits = {}
MR.onEmit = function(e) e.TimeScale = 0 table.insert(emits, { E = e, T = MR.T }) end

local function step(dt)
	MR.T += dt
	for i = #delays, 1, -1 do
		local d = delays[i]
		if d.At <= MR.T then
			table.remove(delays, i)
			pcall(d.Fn, table.unpack(d.Args, 1, d.Args.n))
		end
	end
	for i = #tweens, 1, -1 do
		local o = tweens[i]
		local k = math.clamp((MR.T - o.T0) / math.max(o.Info.Time, 1e-3), 0, 1)
		local a = TweenService:GetValue(k, o.Info.EasingStyle, o.Info.EasingDirection)
		if o.Obj.Parent or o.Obj == game.Lighting then
			for prop, goal in o.Goals do pcall(function() o.Obj[prop] = lerp(o.Start[prop], goal, a) end) end
		end
		if k >= 1 then table.remove(tweens, i) end
	end
	for i = #beats, 1, -1 do
		local c = beats[i]
		if c.On then pcall(c.Fn, dt) else table.remove(beats, i) end
	end
end
-- advance sim time; realFrames = yield a frame per step (trails record motion)
MR.advance = function(total, realFrames)
	local dt = 1 / 60
	local n = math.max(1, math.floor(total / dt + 0.5))
	for _ = 1, n do
		step(dt)
		if realFrames then task.wait() end
	end
end
-- release frozen bursts for their real age, then freeze everything again
MR.settleParticles = function(maxAge)
	local age = 0
	for _, r in emits do
		if r.E.Parent then age = math.max(age, MR.T - r.T) r.E.TimeScale = 1 end
	end
	task.wait(math.min(age, maxAge or 0.5))
	for _, r in emits do if r.E.Parent then r.E.TimeScale = 0 end end
end
MR.freezeAll = function(on)
	for _, d in st:GetDescendants() do if d:IsA("ParticleEmitter") then d.TimeScale = on and 0 or 1 end end
end
MR.reset = function()
	table.clear(delays) table.clear(tweens) table.clear(beats) table.clear(emits)
	MR.T = 0
	local f = st:FindFirstChild("Runtime")
	if f then f:Destroy() end
	if MR.SavedLighting then
		local L = game.Lighting
		L.OutdoorAmbient, L.ExposureCompensation = MR.SavedLighting.OA, MR.SavedLighting.EC
		local atm = L:FindFirstChildOfClass("Atmosphere")
		for k, v in MR.SavedLighting.Atm do atm[k] = v end
	end
	local cc = game.Lighting:FindFirstChild("FxMeteorSky")
	if cc then cc:Destroy() end
end
do
	local L = game.Lighting
	local atm = L:FindFirstChildOfClass("Atmosphere")
	MR.SavedLighting = MR.SavedLighting or _G.MR_SAVED or { OA = L.OutdoorAmbient, EC = L.ExposureCompensation,
		Atm = { Color = atm.Color, Decay = atm.Decay, Haze = atm.Haze, Glare = atm.Glare, Density = atm.Density } }
	_G.MR_SAVED = MR.SavedLighting
end

local function rt()
	local f = st:FindFirstChild("Runtime")
	if not f then f = Instance.new("Folder") f.Name = "Runtime" f.Parent = st end
	return f
end
local function ta(cf, name)
	local host = rt():FindFirstChild("AttHost")
	if not host then
		host = Instance.new("Part") host.Name = "AttHost" host.Anchored = true host.Transparency = 1
		host.CanQuery, host.CanCollide = false, false host.Size = Vector3.one host.CFrame = CFrame.new() host.Parent = rt()
	end
	local a = Instance.new("Attachment") a.Name = name or "A" a.Parent = host a.WorldCFrame = cf
	return a
end
local function flashLight(parent, colour, range, brightness, dur)
	local l = Instance.new("PointLight") l.Color = colour l.Range = range l.Brightness = brightness l.Shadows = false l.Parent = parent
	MR.TS:Create(l, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	MR.Debris:AddItem(l, dur + 0.05)
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local Vfx = RS.Assets.Vfx
local kit = {
	Vfx = Vfx, CardModels = RS.Assets.Cards, rgb = rgb, WHITE = WHITE,
	CARD_COL = { MeteorRain = rgb(255, 125, 25) }, TEX_STAR = Vfx:GetAttribute("TexStar"),
	sfx = function() return nil end, shake = function() end, screenFlash = function() end, screenHit = function() end,
	chassisOf = function(k) if typeof(k) ~= "Instance" then return nil end return k:FindFirstChild("Chassis") or k.PrimaryPart end,
	kartScale = function() return 1 end, isLocal = function() return false end, localKart = function() return nil end,
	runtimeFolder = rt, terrainAttachment = ta, flashLight = flashLight, popWord = function() end, floatText = function() end,
	floorAt = function(pos)
		rp.FilterDescendantsInstances = { st.Floor }
		local h = workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0), rp)
		return h and h.Position or pos
	end,
	localModel = function(id)
		local m = RS.Assets.Cards[id]:Clone()
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then d.Anchored = true d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			elseif d:IsA("WeldConstraint") then d:Destroy() end
		end
		m.Parent = rt()
		return m
	end,
	fadeModel = function(m, dur) MR.Debris:AddItem(m, dur) end,
	impl = { CardCast = function() end, CardHit = function() end },
}
local mod = RS.Shared.FxCards.MeteorRain:Clone()
local s = mod.Source
s = s:gsub('game:GetService%("TweenService"%)', "_G.MR.TS")
s = s:gsub('game:GetService%("RunService"%)', "_G.MR.RS")
s = s:gsub('game:GetService%("Debris"%)', "_G.MR.Debris")
s = s:gsub("os%.clock%(%)", "_G.MR.clock()")
s = s:gsub("task%.delay%(", "_G.MR.delay(")
s = s:gsub("e:Emit%(n%)", "e:Emit(n) _G.MR.onEmit(e)")
mod.Source = s
mod.Parent = st
local fns = require(mod)(kit)
mod:Destroy()
MR.fns = fns
return MR
