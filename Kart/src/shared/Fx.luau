--!nonstrict
-- Fx: single entry point for kart/combat visual effects + their sounds (contract: docs/contracts.md "События для VFX/звука").
-- Owner: vfx. Signatures are the contract — do not change them.
-- Runs on CLIENTS. If called on the server, the call is relayed to every client (Zap FxRelay / FxRelayFast), so coder-combat
-- may call Fx from server code too. Never errors (each call is pcall-wrapped) and never yields.
-- Templates: ReplicatedStorage.Assets.Vfx (built by tools/build_vfx.luau), sounds: ReplicatedStorage.Assets.Sfx.
-- Everything spawned here is parented to Terrain attachments / the target instance and removed via Debris.
-- Extra (non-contract) helpers: Fx.ItemRoll(itemName) for the HUD roulette sound, Fx.ShakeHook for camera trauma.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fx = {}

-- coder-kart placeholders off: real effects + sounds for Land/WallHit/Bump/Boost/Drift live here now.
Fx.UsePlaceholders = false
-- Optional: coder sets Fx.ShakeHook = function(amount: number, pos: Vector3?) ... end (camera trauma 0..1).
Fx.ShakeHook = nil :: ((number, Vector3?) -> ())?
-- Optional (client): Fx.RelayFilter = function(name, ...) -> boolean; true = this server event was handled already
-- (own shot predicted locally, ItemClient/ShotPredict). Fx.HitConfirmSound = false mutes the HitConfirm ping.
Fx.RelayFilter = nil :: ((string, ...any) -> boolean)?
Fx.HitConfirmSound = true

local IS_SERVER = RunService:IsServer() and not RunService:IsClient()
local Assets = ReplicatedStorage:WaitForChild("Assets", 10)
local Vfx = Assets and Assets:WaitForChild("Vfx", 10)
local Sfx = Assets and Assets:WaitForChild("Sfx", 10)
-- relay (stack stage 2, coder 05.11): Zap events FxRelay (Reliable) / FxRelayFast (Unreliable), net.zap.
-- Shared module: the server takes ServerScriptService.Server.net.NetServer, a client PlayerScripts.Client.net.NetClient.
-- Edit mode (tools, command bar): no net, effects just play locally.
local Relay = nil
if RunService:IsRunning() then
	local okN, errN = pcall(function()
		local holder
		if IS_SERVER then
			holder = game:GetService("ServerScriptService"):WaitForChild("Server", 10)
		else
			local ps = Players.LocalPlayer and Players.LocalPlayer:WaitForChild("PlayerScripts", 10)
			holder = ps and ps:WaitForChild("Client", 10)
		end
		local net = holder and holder:WaitForChild("net", 10)
		local m = net and net:WaitForChild(IS_SERVER and "NetServer" or "NetClient", 10)
		if m then
			Relay = require(m)
		end
	end)
	if not okN then warn("[Fx] net: " .. tostring(errN)) end
end
-- Frequent cosmetic calls without stream carriers go Unreliable (a lost packet = one missing spark, never a stuck effect)
Fx.FAST_RELAY = { MachineGunShot = true, CardHit = true, Damage = true, HitConfirm = true, ShotgunHit = true, FrostHit = true }
local RELAY_MAX_ARGS = 6 -- net.zap FxRelay a1..a6
local Shared = ReplicatedStorage:WaitForChild("Shared")
local okCfg, Config = pcall(require, Shared:WaitForChild("KartConfig", 5))
if not okCfg then Config = nil end

local rgb = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local TEX_STAR = Vfx and Vfx:GetAttribute("TexStar") or "rbxasset://textures/particles/sparkles_main.dds"

-- Level colours (Mario Kart: blue → orange → purple). Taken from KartConfig so HUD/audio agree.
local SPARK_COLORS = (Config and Config.SparkColors) or { rgb(70, 170, 255), rgb(255, 150, 40), rgb(200, 80, 255) }
local BOOST_ITEM_COLOR = rgb(120, 230, 255)

---------------------------------------------------------------------------------------------------
-- Sound mix. { volume, pitch, rollMin, rollMax }. Event peaks stay within ~3x of each other (tiered);
-- ambient sits far under. Random pitch ±7% on every one-shot.
---------------------------------------------------------------------------------------------------
local MIX = {
	-- volumes calibrated in Play from measured PlaybackLoudness at Volume 1 (peak / avg):
	-- big events ≈300 peak, medium ≈180, small ≈110, rocket loop ≈70 avg, ambient ≈7 avg.
	BalloonPop = { 0.7, 1.0, 14, 260 }, -- 482 peak → big
	DartThrow = { 1.9, 1.15, 10, 200 }, -- 58 → small
	DartHit = { 1.0, 1.2, 10, 200 }, -- 178 → medium
	RocketLoop = { 0.25, 1.0, 10, 220 }, -- 277 avg (continuous)
	RocketBeep = { 1.8, 1.25, 8, 160 }, -- 62 → small
	Explosion = { 0.95, 1.0, 20, 320 }, -- 321 → big
	Spin = { 1.9, 1.0, 10, 200 }, -- 84 → medium-small
	Debris = { 0.28, 1.3, 8, 160 }, -- 386 → small tail layer
	WallHit = { 4.5, 1.0, 10, 200 }, -- 38 → medium
	Land = { 0.75, 0.9, 10, 180 }, -- 232 → medium
	Boost = { 0.6, 1.1, 10, 200 }, -- 127 avg → medium
	ItemBox = { 0.4, 1.35, 10, 180 }, -- 447 → medium
	RouletteTick = { 1.7, 1.0, 0, 0 }, -- 53 → small (UI)
	CountBeep = { 2.4, 1.0, 0, 0 }, -- 62 → ~150 (UI, must cut through)
	Fanfare = { 0.6, 1.0, 0, 0 }, -- 182 avg → big
	CrowdCheer = { 0.5, 1.0, 0, 0 }, -- 81 avg → ~40 avg under events
	CrowdAmbient = { 0.35, 1.0, 0, 0 }, -- 21 avg → ~7 avg, bed only
	Fireworks = { 0.6, 1.0, 30, 400 }, -- 91 avg
	KartBreak = { 0.55, 1.0, 16, 280 }, -- 553 → big
	KartBump = { 0.25, 1.1, 10, 200 }, -- 725 → medium
	-- v2 cards (measured 03.11, peak / avg at Volume 1)
	MGShot = { 1.1, 1.0, 10, 200 }, -- 91 → small (8 in a row)
	ChainRattle = { 0.5, 1.0, 10, 180 }, -- 217 → small layer
	HookHit = { 0.37, 1.0, 10, 200 }, -- 489 → medium
	Whoosh = { 0.6, 1.0, 10, 180 }, -- 246 → medium-small
	Boing = { 1.0, 1.0, 14, 240 }, -- 237 → medium-big
	BowlingRoll = { 1.8, 1.0, 10, 180 }, -- 29 avg loop → ~50 avg
	BowlingStrike = { 0.72, 1.0, 20, 320 }, -- 414 → big
	FallWhistle = { 0.35, 1.0, 14, 260 }, -- 474 / 197 avg (sustained) → medium
	HammerSlam = { 0.46, 1.0, 20, 320 }, -- 692 → big
	Charge = { 0.7, 1.0, 14, 260 }, -- 299 / 151 avg → medium-big build-up
	BeamBlast = { 0.72, 1.0, 20, 360 }, -- 420 → big
	BeamRumble = { 1.6, 1.0, 14, 260 }, -- 227 / 29 avg → ~45 avg body
	Thunder = { 0.95, 1.0, 0, 0 }, -- 266 → big (2D)
	CoinsDrop = { 2.5, 1.0, 10, 180 }, -- 65 → medium
	CoinPickup = { 0.53, 1.0, 10, 160 }, -- 207 → small
	Grow = { 0.76, 1.0, 14, 240 }, -- 236 → medium
	HitConfirm = { 2.4, 1.0, 0, 0 }, -- 61 → ~150 (UI ping, must cut through)
}

local function group(name: string, vol: number): SoundGroup
	local g = SoundService:FindFirstChild(name)
	if not g then
		g = Instance.new("SoundGroup")
		g.Name = name
		g.Volume = vol
		g.Parent = SoundService
	end
	return g
end

-- one runtime folder for Fx + FxTemplate + FxCards (vfx-integrator 04.11): in Play a live "FxRuntime" (stale copies of
-- the Edit preview folder saved into the place are removed), in Edit "_VfxPreviewRuntime". See Shared.FxTemplate.
local FxT = require(Shared:WaitForChild("FxTemplate"))
local runtimeFolder: () -> Folder = FxT.runtimeFolder
FxT.cleanStale()

local function terrainAttachment(cf: CFrame, name: string?): Attachment
	local a = Instance.new("Attachment")
	a.Name = name or "FxPoint"
	a.Parent = workspace.Terrain
	a.WorldCFrame = cf
	return a
end

-- where: Vector3 (3D at point), Instance (3D on it, follows), nil (2D). opts: vol, pitch, maxLen, looped
local function sfx(name: string, where: any, opts: { [string]: any }?): Sound?
	local src = Sfx and Sfx:FindFirstChild(name)
	if not src then return nil end
	local m = MIX[name] or { 0.5, 1, 10, 200 }
	opts = opts or {}
	local s = src:Clone()
	s.Volume = m[1] * (opts.vol or 1)
	local jitter = opts.noJitter and 1 or (0.93 + math.random() * 0.14)
	s.PlaybackSpeed = m[2] * (opts.pitch or 1) * jitter
	s.Looped = opts.looped == true
	s.SoundGroup = group(name == "CrowdAmbient" and "Ambient" or "SFX", name == "CrowdAmbient" and 1 or 1)
	if m[4] > 0 then
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = m[3]
		s.RollOffMaxDistance = m[4]
	end
	local holder: Instance
	if typeof(where) == "Vector3" then
		holder = terrainAttachment(CFrame.new(where), "FxSound")
	elseif typeof(where) == "Instance" then
		holder = where
	else
		holder = SoundService
	end
	s.Parent = holder
	s:Play()
	local life = opts.maxLen or ((s.TimeLength > 0 and s.TimeLength / s.PlaybackSpeed) or 6) + 0.2
	if opts.maxLen then
		-- trim long files with a short fade instead of a hard cut
		task.delay(math.max(opts.maxLen - 0.3, 0), function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(0.3), { Volume = 0 }):Play()
			end
		end)
	end
	if not s.Looped then
		Debris:AddItem(s, life)
		if typeof(where) == "Vector3" then Debris:AddItem(holder, life) end
	end
	return s
end

---------------------------------------------------------------------------------------------------
-- Particle helpers
---------------------------------------------------------------------------------------------------
local function scaleSeq(seq: NumberSequence, k: number): NumberSequence
	local out = {}
	for _, kp in seq.Keypoints do
		table.insert(out, NumberSequenceKeypoint.new(kp.Time, kp.Value * k, kp.Envelope * k))
	end
	return NumberSequence.new(out)
end

local function colourise(e: ParticleEmitter, c: Color3)
	local h, s, v = c:ToHSV()
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE:Lerp(c, 0.35)),
		ColorSequenceKeypoint.new(0.25, c),
		ColorSequenceKeypoint.new(1, Color3.fromHSV(h, math.min(s * 1.1, 1), v * 0.75)),
	})
end

-- Clone a template onto Terrain at cf, burst every emitter by its Emit attribute, auto-clean.
-- scale: size+speed multiplier; density: count multiplier; tint: fn(emitter) for per-call colours.
local function burstFrom(t: Instance, cf: CFrame, scale: number?, density: number?, tint: ((ParticleEmitter) -> ())?): Attachment?
	local k = scale or 1
	local d = density or 1
	local a = t:Clone()
	a.Parent = workspace.Terrain
	a.WorldCFrame = cf
	local maxLife = 0
	for _, e in a:GetChildren() do
		if e:IsA("ParticleEmitter") then
			if k ~= 1 then
				e.Size = scaleSeq(e.Size, k)
				e.Speed = NumberRange.new(e.Speed.Min * k, e.Speed.Max * k)
			end
			if tint then tint(e) end
			local n = e:GetAttribute("Emit") or 0
			if n > 0 then e:Emit(math.max(1, math.round(n * d))) end
			maxLife = math.max(maxLife, e.Lifetime.Max)
		end
	end
	Debris:AddItem(a, maxLife + 0.3)
	return a
end
local function burst(name: string, cf: CFrame, scale: number?, density: number?, tint: ((ParticleEmitter) -> ())?): Attachment?
	local t = Vfx and Vfx:FindFirstChild(name)
	if not t then return nil end
	return burstFrom(t, cf, scale, density, tint)
end

local function flashLight(parent: Instance, colour: Color3, range: number, brightness: number, dur: number)
	local l = Instance.new("PointLight")
	l.Color = colour
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
	TweenService:Create(l, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	Debris:AddItem(l, dur + 0.05)
end

local cameraModule: any = nil
local function shake(amount: number, pos: Vector3?)
	local hook = Fx.ShakeHook
	if not hook then
		-- fallback: reuse coder-kart's KartCamera trauma if it is loaded (same module table, no new state)
		if cameraModule == nil then
			cameraModule = false
			local lp = Players.LocalPlayer
			local ps = lp and lp:FindFirstChild("PlayerScripts")
			local m = ps and ps:FindFirstChild("KartCamera", true)
			if m and m:IsA("ModuleScript") then
				local ok, mod = pcall(require, m)
				if ok and type(mod) == "table" and type(mod.AddTrauma) == "function" then cameraModule = mod end
			end
		end
		if cameraModule then hook = function(x) cameraModule.AddTrauma(x) end else return end
	end
	if pos then
		local cam = workspace.CurrentCamera
		local dist = cam and (cam.CFrame.Position - pos).Magnitude or 0
		amount *= math.clamp(1 - (dist - 20) / 120, 0, 1)
	end
	if amount > 0.01 then pcall(hook, amount, pos) end
end

local function chassisOf(kart: Model?): BasePart?
	if typeof(kart) ~= "Instance" then return nil end
	local c = kart:FindFirstChild("Chassis")
	if c and c:IsA("BasePart") then return c end
	return kart.PrimaryPart
end

local function partOf(inst: Instance?): BasePart?
	if typeof(inst) ~= "Instance" then return nil end
	if inst:IsA("BasePart") then return inst end
	if inst:IsA("Model") and inst.PrimaryPart then return inst.PrimaryPart end
	return inst:FindFirstChildWhichIsA("BasePart", true)
end

local function localKart(): Model?
	local lp = Players.LocalPlayer
	local folder = workspace:FindFirstChild("Karts")
	return lp and folder and folder:FindFirstChild(tostring(lp.UserId))
end

-- chassis-space points (mirror KartVisual layout so effects sit at the rear wheels)
-- karts can be bigger (heavy cars, leader growth): attribute Scale on the kart model (coder-kart SetScale)
local function kartScale(kart: Instance?): number
	local s = typeof(kart) == "Instance" and kart:GetAttribute("Scale")
	return type(s) == "number" and s > 0 and s or 1
end
local function rearPoints0(): (Vector3, Vector3, Vector3)
	local cs = Config and Config.ChassisSize or Vector3.new(5.6, 1.6, 8.6)
	local hover = Config and Config.VisualHover or 1.2
	local inset = Config and Config.CornerInset or Vector3.new(2.4, 0, 3.4)
	local hy = -cs.Y * 0.5 - hover + 0.3
	local rz = inset.Z + 0.6
	return Vector3.new(inset.X, hy, rz), Vector3.new(-inset.X, hy, rz), Vector3.new(0, hy + 1.2, rz + 0.4)
end
local function rearPoints(s: number?): (Vector3, Vector3, Vector3)
	s = s or 1
	local l, r, b = rearPoints0()
	return l * s, r * s, b * s
end

local function groundY(c: BasePart): number
	local cs = Config and Config.ChassisSize or Vector3.new(5.6, 1.6, 8.6)
	local hover = Config and Config.VisualHover or 1.2
	return c.Position.Y - (cs.Y * 0.5 + hover) * kartScale(c.Parent)
end

-- Cartoon word that pops above an event ("POP!", "OOPS!", "GO!")
local function popWord(pos: Vector3, text: string, colour: Color3, size: number)
	local a = terrainAttachment(CFrame.new(pos), "FxWord")
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(size * 2, size)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 160
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(0.2, 0.2)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = colour
	t.Rotation = math.random(-12, 12)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = rgb(30, 20, 40)
	stroke.Parent = t
	t.Parent = bb
	TweenService:Create(t, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
	TweenService:Create(bb, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0) }):Play()
	task.delay(0.45, function()
		TweenService:Create(t, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.25), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(a, 0.8)
end

---------------------------------------------------------------------------------------------------
-- Effects
---------------------------------------------------------------------------------------------------
local impl = {}
local restoreHidden: (Model) -> ()

-- Drift sparks: persistent per kart while drifting; level 0 = stop.
-- Readability (03.11): halo + sparks carry the saturated level colour, a coloured ground light under the
-- rear axle, and every level-up = hard flash + ring + stars (+ light pop). Budget ≈60 live particles/kart.
local drift = setmetatable({}, { __mode = "k" })
local function rearAnchor(c: BasePart, name: string, i: number, fallback: Vector3): Vector3
	-- prefer the contract points on Chassis (SparkPoint×2 / BoostPoint) when coder-kart creates them
	local n = 0
	for _, ch in c:GetChildren() do
		if ch:IsA("Attachment") and ch.Name == name then
			n += 1
			if n == i then return ch.Position end
		end
	end
	return fallback
end
function impl.DriftSparks(kart: Model, level: number)
	local c = chassisOf(kart)
	if not c then return end
	local st = drift[kart]
	level = math.clamp(math.floor(level or 0), 0, 3)
	if level == 0 then
		if st then
			for _, a in st.Atts do
				for _, e in a:GetChildren() do
					if e:IsA("ParticleEmitter") then e.Enabled = false end
				end
				Debris:AddItem(a, 0.5)
			end
			if st.Light then
				TweenService:Create(st.Light, TweenInfo.new(0.2), { Brightness = 0 }):Play()
				Debris:AddItem(st.Light, 0.25)
			end
			drift[kart] = nil
		end
		return
	end
	if not st or not st.Atts[1].Parent then
		local l, r = rearPoints(kartScale(kart))
		st = { Atts = {}, Level = 0 }
		for i, p in { l, r } do
			local a = Vfx.DriftSpark:Clone()
			-- outside + behind the rear tyre (at the contact point the tyre itself hid the effect)
			local base = rearAnchor(c, "SparkPoint", i, p)
			a.Position = base + Vector3.new(base.X >= 0 and 0.7 or -0.7, 0.4, 0.6)
			a.Parent = c
			table.insert(st.Atts, a)
		end
		local lt = Instance.new("PointLight")
		lt.Name = "FxDriftLight"
		lt.Range = 9
		lt.Brightness = 0
		lt.Shadows = false
		lt.Parent = st.Atts[1]
		st.Light = lt
		drift[kart] = st
	end
	local col = SPARK_COLORS[level] or WHITE
	local k = (0.9 + level * 0.12) * kartScale(kart)
	for _, a in st.Atts do
		local sp, gl, fl = a.Sparks, a.Glow, a.Flare
		sp.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, WHITE:Lerp(col, 0.7)),
			ColorSequenceKeypoint.new(0.2, col),
			ColorSequenceKeypoint.new(1, col),
		})
		gl.Color = ColorSequence.new(col)
		fl.Color = ColorSequence.new(WHITE:Lerp(col, 0.5), col)
		a.LevelFlash.Color = ColorSequence.new(WHITE:Lerp(col, 0.4), col)
		a.LevelRing.Color = ColorSequence.new(col)
		a.LevelBurst.Color = ColorSequence.new(WHITE, col)
		sp.Rate = 40 + level * 10
		fl.Rate = 4 + level * 3
		sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.3 * k), NumberSequenceKeypoint.new(0.6, 0.9 * k), NumberSequenceKeypoint.new(1, 0) })
		gl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.2 * k), NumberSequenceKeypoint.new(0.4, 4.4 * k), NumberSequenceKeypoint.new(1, 2.2 * k) })
		sp.Enabled, gl.Enabled, fl.Enabled, a.Core.Enabled = true, true, true, true
		if level > st.Level then
			a.LevelFlash:Emit(1)
			a.LevelRing:Emit(1)
			a.LevelBurst:Emit(6 + level * 3)
		end
	end
	if st.Light then
		st.Light.Color = col
		if level > st.Level then
			-- light pop on level-up, settles to a steady coloured pool on the floor
			st.Light.Brightness = 6
			TweenService:Create(st.Light, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 1.6 + level * 0.4 }):Play()
		end
	end
	st.Level = level
end

-- Boost / mini-turbo: flash ring + blue/orange/purple flame + twin light trails for `seconds`.
local function boostColour(seconds: number): Color3
	-- mini-turbo lengths from GDD: 0.5 / 0.9 / 1.3 s → spark colour of that tier; anything else = item/start boost
	if math.abs(seconds - 0.5) < 0.12 then return SPARK_COLORS[1] end
	if math.abs(seconds - 0.9) < 0.12 then return SPARK_COLORS[2] end
	if math.abs(seconds - 1.3) < 0.12 then return SPARK_COLORS[3] end
	return BOOST_ITEM_COLOR
end
-- exhaust tip of the kart's visual model (chassis space, nudged out of the pipe); nil if the model has none
local function exhaustPoint(kart: Model, c: BasePart): Vector3?
	local tip = kart:FindFirstChild("ExhaustTip", true)
	if tip and tip:IsA("BasePart") then
		return c.CFrame:PointToObjectSpace(tip.Position) + Vector3.new(0, 0.1, 0.4)
	end
	return nil
end
function impl.Boost(kart: Model, seconds: number)
	local c = chassisOf(kart)
	if not c then return end
	seconds = math.clamp(tonumber(seconds) or 1, 0.1, 6)
	local col = boostColour(seconds)
	local ks = kartScale(kart)
	local l, r, back = rearPoints(ks)
	local a = Vfx.Boost:Clone()
	a.Position = exhaustPoint(kart, c) or rearAnchor(c, "BoostPoint", 1, back)
	a.Parent = c
	for _, e in a:GetChildren() do
		if e.Name ~= "Flame" and e.Name ~= "FlameCore" and e.Name ~= "Plume" then
			e.Color = ColorSequence.new(WHITE:Lerp(col, 0.6))
			e:Emit(e:GetAttribute("Emit") or 1)
		end
	end
	a.Flame.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE),
		ColorSequenceKeypoint.new(0.2, rgb(255, 230, 150)),
		ColorSequenceKeypoint.new(0.45, col),
		ColorSequenceKeypoint.new(1, col),
	})
	a.Plume.Color = ColorSequence.new(WHITE:Lerp(col, 0.5), col)
	a.Flame.Enabled, a.FlameCore.Enabled, a.Plume.Enabled = true, true, true
	task.delay(seconds, function()
		if a.Parent then a.Flame.Enabled, a.FlameCore.Enabled, a.Plume.Enabled = false, false, false end
	end)
	-- speed lines streaming past the local kart (camera is 11.5 back — lines start ahead and pass the camera)
	if kart == localKart() and Vfx:FindFirstChild("SpeedLines") then
		for _, off in { Vector3.new(4.5, 1.5, -6), Vector3.new(-4.5, 1.5, -6), Vector3.new(3, 4, -6), Vector3.new(-3, 4, -6) } do
			local sl = Vfx.SpeedLines:Clone()
			sl.Position = off
			sl.Parent = c
			sl.Lines.Enabled = true
			task.delay(seconds, function()
				if sl.Parent then sl.Lines.Enabled = false end
			end)
			Debris:AddItem(sl, seconds + 0.3)
		end
	end
	Debris:AddItem(a, seconds + 0.6)
	flashLight(a, col, 14, 3, 0.35)
	-- twin speed trails from the rear wheels (Rocket League boost streak)
	for _, p in { l, r } do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = p + Vector3.new(0, 0.1, 0), p + Vector3.new(0, 0.9, 0)
		a0.Parent, a1.Parent = c, c
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.3
		tr.LightEmission = 1
		tr.LightInfluence = 0
		tr.FaceCamera = true
		tr.Color = ColorSequence.new(WHITE, col)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
		tr.Parent = c
		task.delay(seconds, function()
			if tr.Parent then tr.Enabled = false end
		end)
		Debris:AddItem(tr, seconds + 0.5)
		Debris:AddItem(a0, seconds + 0.5)
		Debris:AddItem(a1, seconds + 0.5)
	end
	-- clean jet (03.11 v2): a short solid exhaust cone of tier colour + white-hot core, so the boost reads as a bright
	-- jet instead of a smoky fire puff (fire_main is additive now and only a small lick on top)
	do
		local j0, j1 = Instance.new("Attachment"), Instance.new("Attachment")
		j0.Name, j1.Name = "FxJet0", "FxJet1"
		j0.Position = a.Position
		j1.Position = a.Position + Vector3.new(0, 0, 3.6 * ks)
		j0.Parent, j1.Parent = c, c
		for i, spec in { { col, 1.7, 0.3, 0 }, { WHITE, 0.8, 0.1, 1 } } do
			local b = Instance.new("Beam")
			b.Name = i == 1 and "FxJet" or "FxJetCore"
			b.Attachment0, b.Attachment1 = j0, j1
			b.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			b.TextureMode = Enum.TextureMode.Stretch
			b.TextureSpeed = 4
			b.Width0, b.Width1 = spec[2] * ks, spec[3] * ks
			b.Color = ColorSequence.new(spec[1])
			b.LightEmission = spec[4]
			b.LightInfluence = 0
			b.Brightness = i == 1 and 1.2 or 2
			b.FaceCamera = true
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.6) })
			b.Parent = j0
			task.spawn(function()
				local t0 = os.clock()
				while b.Parent and os.clock() - t0 < seconds do
					b.Width0 = spec[2] * ks * (1 + 0.12 * math.sin((os.clock() - t0) * 50))
					task.wait()
				end
				if b.Parent then TweenService:Create(b, TweenInfo.new(0.15), { Width0 = 0, Width1 = 0 }):Play() end
			end)
		end
		Debris:AddItem(j0, seconds + 0.3)
		Debris:AddItem(j1, seconds + 0.3)
	end
	sfx("Boost", c, { pitch = seconds < 1.5 and 1.1 or 0.95, maxLen = math.min(seconds + 0.5, 2.2) })
	if kart == localKart() then shake(0.12) end
end

-- Landing: dust ring + pebbles scaled by impact (downward speed, studs/s)
function impl.Land(kart: Model, impact: number)
	local c = chassisOf(kart)
	if not c then return end
	impact = tonumber(impact) or 0
	if impact < 12 then return end
	local k = math.clamp(impact / 55, 0.35, 1.3)
	local pos = Vector3.new(c.Position.X, groundY(c) + 0.2, c.Position.Z)
	burst("LandDust", CFrame.new(pos), (0.7 + 0.4 * k) * kartScale(kart), 0.5 + 0.6 * k)
	sfx("Land", pos, { vol = math.clamp(k, 0.4, 1.1), pitch = 1.15 - 0.2 * k })
end

-- Wall hit: directional sparks off the wall + dust; normal points out of the wall
function impl.WallHit(pos: Vector3, normal: Vector3, impact: number)
	if typeof(pos) ~= "Vector3" then return end
	impact = tonumber(impact) or 30
	if impact < 6 then return end
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.01) and normal.Unit or Vector3.yAxis
	local k = math.clamp(impact / 50, 0.4, 1.3)
	local right = math.abs(n.Y) > 0.9 and Vector3.xAxis or n:Cross(Vector3.yAxis).Unit
	local cf = CFrame.fromMatrix(pos, right, n)
	burst("WallHit", cf, 0.75 + 0.35 * k, 0.5 + 0.6 * k)
	sfx("WallHit", pos, { vol = math.clamp(k, 0.45, 1.1), pitch = 1.1 - 0.15 * k })
end

-- Kart vs kart: cartoon "pow" stars
function impl.KartBump(pos: Vector3, impact: number)
	if typeof(pos) ~= "Vector3" then return end
	impact = tonumber(impact) or 30
	if impact < 6 then return end
	local k = math.clamp(impact / 50, 0.4, 1.3)
	burst("Bump", CFrame.new(pos + Vector3.new(0, 1.5, 0)), 0.7 + 0.35 * k, 0.6 + 0.5 * k)
	sfx("KartBump", pos, { vol = math.clamp(k, 0.45, 1.1), pitch = 1.2 - 0.2 * k })
end

-- Balloon pop: the money shot. Flash + rubber shreds in balloon colour + 4-colour confetti + ring + word.
local lastCheer = 0
function impl.BalloonPop(balloonPart: BasePart, colour: Color3)
	if typeof(balloonPart) ~= "Instance" or not balloonPart:IsA("BasePart") then return end
	local pos = balloonPart.Position
	local col = typeof(colour) == "Color3" and colour or balloonPart.Color
	local a = burst("BalloonPop", CFrame.new(pos), 1, 1, function(e)
		if e.Name == "Shreds" then
			colourise(e, col)
		elseif e.Name == "Flash" or e.Name == "Ring" then
			e.Color = ColorSequence.new(WHITE:Lerp(col, 0.25))
		end
	end)
	if a then flashLight(a, col, 16, 3, 0.3) end
	sfx("BalloonPop", pos, { vol = 1 })
	sfx("Debris", pos, { vol = 0.35, pitch = 1.5 }) -- rubber flutter tail
	local node: Instance? = balloonPart
	while node and node.Parent and node.Parent.Name ~= "Karts" do
		node = node.Parent
	end
	local mine = node ~= nil and node.Parent ~= nil and node == localKart()
	popWord(pos + Vector3.new(0, 2, 0), mine and "OOPS!" or "POP!", mine and rgb(255, 90, 90) or rgb(255, 230, 60), 4)
	shake(mine and 0.5 or 0.2, pos)
	-- the crowd reacts (rate-limited so a multi-hit doesn't stack cheers)
	if os.clock() - lastCheer > 2.5 then
		lastCheer = os.clock()
		sfx("CrowdCheer", nil, { vol = 0.8, maxLen = 2.2 })
	end
end

-- Dart flight: white/yellow trail + whoosh that travels with the dart
function impl.DartFly(projectile: Instance)
	local p = partOf(projectile)
	if not p then return end
	local half = math.max(p.Size.X, p.Size.Y) * 0.5 + 0.15
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Name, a1.Name = "FxTrail0", "FxTrail1"
	a0.Position, a1.Position = Vector3.new(0, half, 0), Vector3.new(0, -half, 0)
	a0.Parent, a1.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Name = "FxTrail"
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = 0.22
	tr.FaceCamera = true
	tr.LightEmission = 0.8
	tr.LightInfluence = 0
	tr.MinLength = 0.05
	tr.Color = ColorSequence.new(WHITE, rgb(255, 220, 90))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	tr.Parent = p
	sfx("DartThrow", p, { maxLen = 1.6 })
end

function impl.DartHit(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	burst("DartHit", CFrame.new(pos))
	sfx("DartHit", pos)
end

-- Rocket flight: fire + smoke + glow + smoke ribbon, engine loop, homing beeps that speed up.
-- If the projectile has attribute Target (Model or its Name) = local kart, the beep is louder and 2D-ish.
function impl.RocketFly(projectile: Instance)
	local p = partOf(projectile)
	if not p then return end
	local a = Vfx.RocketFly:Clone()
	a.Position = Vector3.new(0, 0, p.Size.Z * 0.5)
	a.Parent = p
	for _, e in a:GetChildren() do
		if e:IsA("ParticleEmitter") then e.Enabled = true end
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = rgb(255, 120, 50), 12, 1.5, false
	glow.Parent = a
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0.45, 0, p.Size.Z * 0.5), Vector3.new(-0.45, 0, p.Size.Z * 0.5)
	a0.Parent, a1.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = 0.8
	tr.FaceCamera = true
	tr.LightInfluence = 0.6
	tr.Color = ColorSequence.new(rgb(255, 200, 120), rgb(200, 195, 190))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
	tr.Parent = p
	sfx("RocketLoop", p, { looped = true, noJitter = true })
	task.spawn(function()
		local t0 = os.clock()
		while p.Parent and os.clock() - t0 < 8 do
			local age = os.clock() - t0
			local target = projectile:GetAttribute("Target")
			local lk = localKart()
			local mine = lk ~= nil and (target == lk.Name or (typeof(target) == "Instance" and target == lk))
			local dist = lk and lk:FindFirstChild("Chassis") and (lk.Chassis.Position - p.Position).Magnitude or 999
			local urgency = mine and math.clamp(1 - dist / 120, 0, 1) or math.clamp(age / 6, 0, 1)
			local where: Instance? = p
			if mine then where = nil end -- target hears it in the head (2D), everyone else hears it on the rocket
			sfx("RocketBeep", where, { vol = mine and 1.3 or 0.8, pitch = 1 + urgency * 0.4, maxLen = 0.25, noJitter = true })
			task.wait(0.5 - 0.38 * urgency)
		end
	end)
end

-- Rocket explosion: flash → fireball → smoke + ground shockwave + sparks + light + boom
function impl.RocketExplode(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	local a = burst("Explosion", CFrame.new(pos))
	if a then flashLight(a, rgb(255, 170, 80), 30, 6, 0.5) end
	sfx("Explosion", pos)
	shake(0.7, pos)
end

-- Banana drop: little landing puff + sparkle + rubbery "shlep"
function impl.BananaDrop(banana: Instance)
	local p = partOf(banana)
	if not p then return end
	burst("BananaDrop", CFrame.new(p.Position - Vector3.new(0, p.Size.Y * 0.4, 0)))
	sfx("Debris", p.Position, { vol = 0.6, pitch = 1.7 })
end

-- Banana spin-out (1.2 s): orbiting dizzy stars over the driver + slide whistle + splat
function impl.BananaSpin(kart: Model)
	local c = chassisOf(kart)
	if not c then return end
	burst("Bump", CFrame.new(c.Position + Vector3.new(0, 1, 0)), 0.8, 0.8)
	sfx("Debris", c.Position, { vol = 0.8, pitch = 1.4 })
	sfx("Spin", c, { vol = 1 })
	local stars = {}
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Name = "FxDizzy"
		a.Parent = c
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(1.6, 1.6)
		bb.LightInfluence = 0
		bb.Parent = a
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = TEX_STAR
		img.ImageColor3 = i % 2 == 0 and rgb(255, 235, 70) or rgb(255, 255, 200)
		img.Parent = bb
		stars[i] = { A = a, Img = img }
		Debris:AddItem(a, 1.45)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 1.4 or not c.Parent then
			conn:Disconnect()
			return
		end
		for i, s in stars do
			local ang = t * 7 + i * math.pi / 2
			s.A.Position = Vector3.new(math.cos(ang) * 2.4, 4.2 + math.sin(t * 9 + i) * 0.25, math.sin(ang) * 2.4)
			s.Img.Rotation = t * 400 + i * 45
			s.Img.ImageTransparency = t > 1.15 and (t - 1.15) / 0.25 or 0
		end
	end)
end

-- Item box break: white flash + rainbow shards + sparkle + bright crack
function impl.ItemBoxBreak(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	local a = burst("ItemBox", CFrame.new(pos))
	if a then flashLight(a, WHITE, 14, 2.5, 0.25) end
	sfx("ItemBox", pos)
end

-- Elimination: big explosion, the kart's parts fly apart (client-side debris), smoke column.
local hidden = setmetatable({}, { __mode = "k" })
restoreHidden = function(kart: Model)
	for _, d in hidden[kart] or {} do
		d.LocalTransparencyModifier = 0
	end
	hidden[kart] = nil
end
-- hide the real kart locally until it is alive again (server owns the actual despawn/respawn); Respawn restores it
local function hideKart(kart: Model)
	local visual = kart:FindFirstChild("Visual")
	if not visual or hidden[kart] then return end
	local list = {}
	for _, d in visual:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
			table.insert(list, d)
		end
	end
	hidden[kart] = list
	local conn
	conn = kart.AttributeChanged:Connect(function(attr)
		if (attr == "Alive" and kart:GetAttribute("Alive")) or (attr == "Dead" and kart:GetAttribute("Dead") == false) then
			conn:Disconnect()
			restoreHidden(kart)
		end
	end)
end
function impl.KartEliminated(kart: Model)
	local c = chassisOf(kart)
	if not c then return end
	local center = c.Position
	local a = burst("Explosion", CFrame.new(center + Vector3.new(0, 1, 0)), 1.35 * kartScale(kart), 1.3)
	if a then flashLight(a, rgb(255, 160, 70), 40, 7, 0.7) end
	local w = Vfx.Wreck:Clone()
	w.Parent = workspace.Terrain
	w.WorldCFrame = CFrame.new(Vector3.new(center.X, groundY(c), center.Z))
	do
		for _, e in w:GetChildren() do
			if e:IsA("ParticleEmitter") then e.Enabled = true end
		end
		task.delay(2.2, function()
			for _, e in w:GetChildren() do
				if e:IsA("ParticleEmitter") then e.Enabled = false end
			end
		end)
		Debris:AddItem(w, 4.6)
	end
	sfx("Explosion", center, { vol = 1.1, pitch = 0.9 })
	sfx("KartBreak", center)
	shake(0.9, center)
	-- debris: Debris_* parts (roster models are authored with them) or the 8 largest visual parts
	local visual = kart:FindFirstChild("Visual")
	if not visual then return end
	local parts, named = {}, {}
	for _, d in visual:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
			if d.Name:sub(1, 7) == "Debris_" then table.insert(named, d) end
		end
	end
	local pick = named
	if #pick < 4 then
		table.sort(parts, function(x, y)
			return x.Size.X * x.Size.Y * x.Size.Z > y.Size.X * y.Size.Y * y.Size.Z
		end)
		pick = { table.unpack(parts, 1, math.min(8, #parts)) }
	end
	local folder = runtimeFolder()
	for i = 1, math.min(#pick, 10) do
		local src = pick[i]
		local d = src:Clone()
		for _, ch in d:GetChildren() do
			if not (ch:IsA("Decal") or ch:IsA("Texture") or ch:IsA("SpecialMesh") or ch:IsA("SurfaceAppearance")) then
				ch:Destroy()
			end
		end
		d.Anchored = false
		d.CanCollide, d.CanQuery, d.CanTouch = true, false, false
		d.CollisionGroup = "Default"
		-- near-weightless so flying wreckage can never shove a live kart on this client
		d.CustomPhysicalProperties = PhysicalProperties.new(0.02, 0.4, 0.5)
		d.CFrame = src.CFrame
		d.Parent = folder
		local out = (src.Position - center) * Vector3.new(1, 0, 1)
		out = out.Magnitude > 0.1 and out.Unit or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		d.AssemblyLinearVelocity = out * (22 + math.random() * 22) + Vector3.new(0, 34 + math.random() * 22, 0)
		d.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 24
		task.delay(2.4, function()
			if d.Parent then
				TweenService:Create(d, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(d, 3.1)
	end
	hideKart(kart)
end

-- Victory: fireworks over the winner, stand confetti cannons, fanfare + crowd
local FIREWORK_COLORS = { rgb(255, 70, 90), rgb(255, 210, 40), rgb(60, 200, 255), rgb(120, 235, 90), rgb(200, 110, 255) }
function impl.Victory(kart: Model)
	local c = chassisOf(kart)
	local center = c and c.Position or Vector3.new(0, 10, 0)
	sfx("Fanfare", nil)
	sfx("CrowdCheer", nil, { vol = 1.2, maxLen = 5 })
	sfx("Fireworks", center + Vector3.new(0, 30, 0), { maxLen = 4.5 })
	for i = 1, 7 do
		task.delay((i - 1) * 0.42, function()
			local col = FIREWORK_COLORS[(i - 1) % #FIREWORK_COLORS + 1]
			local off = Vector3.new(math.random(-26, 26), 24 + math.random(0, 14), math.random(-26, 26))
			local a = burst("Firework", CFrame.new(center + off), 1, 1, function(e)
				e.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, WHITE),
					ColorSequenceKeypoint.new(0.2, col),
					ColorSequenceKeypoint.new(1, col),
				})
			end)
			if a then flashLight(a, col, 40, 3, 0.6) end
		end)
	end
	if c then
		burst("VictoryConfetti", CFrame.new(center + Vector3.new(0, 2, 0)), 0.7, 0.6)
	end
	local life = workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("FxLife")
	local cannons = life and life:FindFirstChild("ConfettiCannons")
	if cannons then
		for _, m in cannons:GetChildren() do
			local muzzle = m:FindFirstChild("Muzzle", true)
			if muzzle then
				for shot = 0, 2 do
					task.delay(shot * 0.7 + math.random() * 0.2, function()
						for _, e in muzzle:GetChildren() do
							if e:IsA("ParticleEmitter") then e:Emit(e:GetAttribute("Emit") or 10) end
						end
						sfx("BalloonPop", muzzle.WorldPosition, { vol = 0.7, pitch = 0.6 })
					end)
				end
			end
		end
	end
end

-- Countdown: n = 3,2,1 beeps; n <= 0 = GO (higher beep + crowd + flash ring on every kart)
function impl.StartCountdown(n: number)
	n = tonumber(n) or 0
	if n > 0 then
		sfx("CountBeep", nil, { pitch = 1, noJitter = true })
		return
	end
	sfx("CountBeep", nil, { pitch = 1.5, vol = 1.2, noJitter = true })
	sfx("CrowdCheer", nil, { vol = 0.7, maxLen = 2 })
	local karts = workspace:FindFirstChild("Karts")
	if karts then
		for _, k in karts:GetChildren() do
			local c = chassisOf(k)
			if c then burst("Bump", CFrame.new(c.Position + Vector3.new(0, 2, 0)), 0.6, 0.4) end
		end
	end
end

-- HUD helper (not in contract): roulette ticks for ~0.8 s, then a bright "ding" on the result.
function impl.ItemRoll(_itemName: string?)
	for i = 0, 7 do
		task.delay(i * 0.1, function()
			sfx("RouletteTick", nil, { pitch = 1 + i * 0.03, noJitter = true })
		end)
	end
	task.delay(0.82, function()
		sfx("ItemBox", nil, { vol = 0.6, pitch = 1.6 })
	end)
end

---------------------------------------------------------------------------------------------------
-- v2 (03.11): 7 card abilities, damage / explode / respawn, coins, growing leader (contract "Fx v2").
-- Every card owns one hue + one silhouette (CARD_COL below = Assets.Cards attributes). Phases: warn/charge → act → impact.
-- Projectiles: the server moves workspace.Projectiles.* (template clone or stub part); each client draws a LOCAL copy of
-- Assets.Cards.<id> on top (oriented along flight, spun, smoothed) and hides the server visual, so stub and template look
-- the same and the bowling ball can roll. Budgets: one effect ≤ ~200 particles, meteor rain ≤ ~400 total.
---------------------------------------------------------------------------------------------------
local CardModels = Assets and Assets:WaitForChild("Cards", 10)
local CardFx = Vfx and Vfx:WaitForChild("Cards", 10)
local CARD_COL = {
	MachineGun = rgb(255, 205, 40),
	Harpoon = rgb(30, 225, 200),
	TrampolineMine = rgb(255, 70, 185),
	BowlingBall = rgb(135, 70, 255),
	SkyHammer = rgb(255, 60, 45),
	EnergyWave = rgb(70, 205, 255),
	HomingRockets = rgb(255, 140, 40),
	Turret = rgb(70, 160, 255),
	BlackHole = rgb(130, 50, 255),
	MeteorRain = rgb(255, 125, 25),
	SpiritWave = rgb(90, 190, 255), -- v8 (coder-combat): CardHit colours of the batch 4 cards
	RubberFist = rgb(255, 80, 60),
	SwordRain = rgb(255, 205, 40),
	LaserRifle = rgb(255, 60, 50), -- v9 (coder-combat): CardCast ring colours of the batch 5 cards
	SawBoomerang = rgb(255, 200, 40),
	ChainLightning = rgb(130, 215, 255),
	ShadowClones = rgb(73, 150, 255),
	Shotgun = rgb(255, 150, 50), -- v10 (coder-combat): CardCast ring colours of the batch 6 cards
	Rocket = rgb(255, 120, 30),
	SeekerMissile = rgb(255, 60, 60),
	TeslaCoil = rgb(110, 220, 255),
	BarrelBomb = rgb(255, 58, 32), -- v12 (coder-combat): CardCast ring colours of the batch 7 cards
	SpikeTrap = rgb(200, 204, 212),
	Firework = rgb(255, 70, 185),
	LightningStorm = rgb(143, 220, 255),
}
local GOLD = rgb(255, 205, 40)
local HIT_RED = rgb(255, 55, 50)

local function cburst(name: string, cf: CFrame, scale: number?, density: number?, col: Color3?): Attachment?
	local t = CardFx and CardFx:FindFirstChild(name)
	if not t then return nil end
	return burstFrom(t, cf, scale, density, col and function(e: ParticleEmitter)
		-- white flashes stay white, dust/rocks keep their natural colour; everything else takes the card hue
		local n = e.Name
		if n == "Flash" or n == "Dust" or n == "Rocks" or n == "Smoke" then return end
		colourise(e, col)
	end or nil)
end

local function kartByName(name: any): Model?
	if type(name) ~= "string" and type(name) ~= "number" then return nil end
	local f = workspace:FindFirstChild("Karts")
	local k = f and f:FindFirstChild(tostring(name))
	if k then return k end
	local p = Players:FindFirstChild(tostring(name))
	return p and f and f:FindFirstChild(tostring(p.UserId)) or nil
end

local function isLocal(kart: Model?): boolean
	return kart ~= nil and kart == localKart()
end

-- floor height under a point (arena only; ignores karts, projectiles and our own fx)
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function floorAt(pos: Vector3): Vector3
	local ignore = { runtimeFolder() }
	for _, n in { "Karts", "Projectiles", "ItemBoxes" } do
		local f = workspace:FindFirstChild(n)
		if f then table.insert(ignore, f) end
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 12, 0), Vector3.new(0, -60, 0), rayParams)
	return hit and hit.Position or pos
end

local function chassisFront(c: BasePart, extra: number): Vector3
	local cs = Config and Config.ChassisSize or Vector3.new(5.6, 1.6, 8.6)
	return Vector3.new(0, 0.6, -(cs.Z * 0.5 + extra))
end

-- local, anchored copy of a card model (no welds), parented to FxRuntime
local function localModel(cardId: string): Model?
	local t = CardModels and CardModels:FindFirstChild(cardId)
	if not t then return nil end
	local m = t:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		elseif d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	m.Parent = runtimeFolder()
	return m
end

local function fadeModel(m: Model, dur: number)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			TweenService:Create(d, TweenInfo.new(dur), { Transparency = 1 }):Play()
		elseif d:IsA("Trail") or d:IsA("Beam") or d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	Debris:AddItem(m, dur + 0.4)
end

-- Projectile follower: one RenderStepped loop for every live projectile copy.
-- opts: face (orient along velocity), spin = radius (roll on the ground), onBounce(pos, normal), onStep(f, dt), onEnd(f)
local followers = {}
local followConn: RBXScriptConnection? = nil
local function followStep(dt: number)
	for proj, f in followers do
		local root = f.Root
		if not root.Parent or not proj.Parent then
			followers[proj] = nil
			if f.OnEnd then pcall(f.OnEnd, f) end
			fadeModel(f.Model, 0.15)
		else
			local cf = root.CFrame
			local pos = cf.Position
			local vel = (pos - f.Last) / math.max(dt, 1 / 240)
			f.Last = pos
			f.Age += dt
			local speed = vel.Magnitude
			local rot = cf.Rotation
			if speed > 2 then
				local dirN = vel / speed
				if f.Dir and f.OnBounce and speed > 15 and f.Dir:Dot(dirN) < 0.3 and f.Age > 0.15 then
					pcall(f.OnBounce, pos, (dirN - f.Dir).Unit)
				end
				f.Dir = f.Dir and f.Dir:Lerp(dirN, math.min(dt * 25, 1)).Unit or dirN
				if f.Face then rot = CFrame.lookAt(Vector3.zero, f.Dir).Rotation end
				if f.Spin then
					local flat = Vector3.new(vel.X, 0, vel.Z)
					if flat.Magnitude > 1 then
						local axis = Vector3.yAxis:Cross(flat.Unit)
						f.SpinRot = CFrame.fromAxisAngle(axis, -flat.Magnitude * dt / f.Spin) * f.SpinRot
					end
					rot = f.SpinRot
				end
			end
			f.Model:PivotTo(CFrame.new(pos) * rot)
			if f.OnStep then pcall(f.OnStep, f, dt, vel) end
		end
	end
	if next(followers) == nil and followConn then
		followConn:Disconnect()
		followConn = nil
	end
end
local function follow(proj: Instance, cardId: string, opts: { [string]: any }?)
	local root = partOf(proj)
	if not root or followers[proj] then return nil end
	local m = localModel(cardId)
	if not m then return nil end
	-- hide the server copy (template clone or stub) on this client; its trails/beams too
	local list = proj:IsA("BasePart") and { proj } or {}
	for _, d in proj:GetDescendants() do
		if d:IsA("BasePart") then table.insert(list, d)
		elseif d:IsA("Trail") or d:IsA("Beam") or d:IsA("ParticleEmitter") then d.Enabled = false end
	end
	for _, p in list do p.LocalTransparencyModifier = 1 end
	opts = opts or {}
	local f = {
		Model = m, Root = root, Last = root.Position, Age = 0, Face = opts.face, Spin = opts.spin,
		SpinRot = root.CFrame.Rotation, OnBounce = opts.onBounce, OnStep = opts.onStep, OnEnd = opts.onEnd, Data = {},
	}
	m:PivotTo(root.CFrame)
	followers[proj] = f
	if not followConn then followConn = RunService.RenderStepped:Connect(followStep) end
	return f
end

-- Screen layer (client): red damage vignette + white anime flash. Built once, lives in PlayerGui.
local screen: ScreenGui? = nil
local function screenLayer(): ScreenGui?
	if screen and screen.Parent then return screen end
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	if not pg then return nil end
	local g = Instance.new("ScreenGui")
	g.Name = "FxScreen"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 5
	g.Parent = pg
	local vig = Instance.new("Frame")
	vig.Name = "Vignette"
	vig.BackgroundTransparency = 1
	vig.Size = UDim2.fromScale(1, 1)
	vig.Parent = g
	-- 4 edge strips, each a gradient from opaque edge to clear centre
	for i, spec in { { UDim2.fromScale(1, 0.32), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.32), UDim2.fromScale(0, 0.68), -90 },
		{ UDim2.fromScale(0.25, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.25, 1), UDim2.fromScale(0.75, 0), 180 } } do
		local e = Instance.new("Frame")
		e.Name = "Edge" .. i
		e.BorderSizePixel = 0
		e.BackgroundColor3 = HIT_RED
		e.Size, e.Position = spec[1], spec[2]
		e.BackgroundTransparency = 0
		local gr = Instance.new("UIGradient")
		gr.Rotation = spec[3]
		gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 1) })
		gr.Parent = e
		e.Parent = vig
	end
	vig.Visible = false
	local fl = Instance.new("Frame")
	fl.Name = "Flash"
	fl.BorderSizePixel = 0
	fl.BackgroundColor3 = WHITE
	fl.BackgroundTransparency = 1
	fl.Size = UDim2.fromScale(1, 1)
	fl.Parent = g
	screen = g
	return g
end
local vigToken = 0
local function screenHit(strength: number)
	local g = screenLayer()
	if not g then return end
	local vig = g:FindFirstChild("Vignette") :: Frame
	vigToken += 1
	local my = vigToken
	vig.Visible = true
	local a = math.clamp(strength, 0.25, 1)
	for _, e in vig:GetChildren() do
		if e:IsA("Frame") then
			e.BackgroundTransparency = 1 - a
			TweenService:Create(e, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		end
	end
	task.delay(0.5, function()
		if my == vigToken then vig.Visible = false end
	end)
end
local function screenFlash(colour: Color3, alpha: number, dur: number)
	local g = screenLayer()
	if not g then return end
	local fl = g:FindFirstChild("Flash") :: Frame
	fl.BackgroundColor3 = colour
	fl.BackgroundTransparency = 1 - alpha
	TweenService:Create(fl, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

-- flat disc on the floor (warning shadows, scorch marks)
local function disc(pos: Vector3, diameter: number, colour: Color3, material: Enum.Material, transparency: number, lift: number): Part
	local p = Instance.new("Part")
	p.Name = "FxDisc"
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.12, diameter, diameter)
	p.CFrame = CFrame.new(pos + Vector3.new(0, lift, 0)) * CFrame.Angles(0, 0, math.rad(90))
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Material = material
	p.Color = colour
	p.Transparency = transparency
	p.Parent = runtimeFolder()
	return p
end

local function dizzy(kart: Model, seconds: number, colour: Color3)
	local c = chassisOf(kart)
	if not c then return end
	local stars = {}
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Name = "FxDizzy"
		a.Parent = c
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromScale(1.6, 1.6)
		bb.LightInfluence = 0
		bb.Parent = a
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = TEX_STAR
		img.ImageColor3 = i % 2 == 0 and colour or rgb(255, 245, 160)
		img.Parent = bb
		stars[i] = { A = a, Img = img }
		Debris:AddItem(a, seconds + 0.1)
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > seconds or not c.Parent then
			conn:Disconnect()
			return
		end
		for i, s in stars do
			local ang = t * 6 + i * math.pi / 2
			s.A.Position = Vector3.new(math.cos(ang) * 2.6, 4 + math.sin(t * 8 + i) * 0.25, math.sin(ang) * 2.6)
			s.Img.Rotation = t * 360 + i * 45
			s.Img.ImageTransparency = t > seconds - 0.25 and (t - seconds + 0.25) / 0.25 or 0
		end
	end)
end

-- floating number / word above a kart ("-20", "+25", "HIT!")
local function floatText(pos: Vector3, text: string, colour: Color3, size: number, stroke: Color3?)
	local a = terrainAttachment(CFrame.new(pos), "FxText")
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(size * 2.4, size)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 140
	bb.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(0.3, 0.3)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = colour
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = stroke or rgb(30, 20, 40)
	st.Parent = t
	t.Parent = bb
	TweenService:Create(t, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
	TweenService:Create(bb, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new((math.random() - 0.5) * 2, 3.5, 0) }):Play()
	task.delay(0.6, function()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(a, 1)
end

---------------------------------------------------------------------------------------------------
-- General v2 events
---------------------------------------------------------------------------------------------------
-- Cast flourish: small coloured ring + stars + whoosh (big cards add their own charge/warn on top)
-- Cards with V5 templates (FxCards modules) show their own cast / hit looks; the generic v1 Cast / Impact bursts +
-- light below must NOT stack on top of them (in Play they did, the Edit stage never shows them). vfx-integrator 04.11.
local V5_ALIAS = { SeekerMissile = "Seeker", LightningStorm = "Storm" }
local function hasV5(cardId: any): boolean
	local v5 = Vfx and Vfx:FindFirstChild("V5")
	return type(cardId) == "string" and v5 ~= nil and v5:FindFirstChild(V5_ALIAS[cardId] or cardId) ~= nil
end
function impl.CardCast(kart: Model, cardId: string)
	if hasV5(cardId) then return end
	local c = chassisOf(kart)
	if not c then return end
	local col = CARD_COL[cardId] or WHITE
	cburst("Cast", CFrame.new(Vector3.new(c.Position.X, groundY(c) + 0.3, c.Position.Z)), 1, 1, col)
	flashLight(c, col, 12, 2, 0.3)
	sfx("Whoosh", c, { vol = 0.7, pitch = cardId == "BowlingBall" and 0.8 or 1.15 })
end

-- Impact of a card on a kart (or the floor when victimKart is nil). Victim-side feedback is Fx.Damage.
local PIN_COUNT = { BowlingBall = 3 }
local function flyPins(pos: Vector3, n: number, force: number)
	local t = CardModels and CardModels:FindFirstChild("Pin")
	if not t then return end
	for _ = 1, n do
		local m = t:Clone()
		local root = m.PrimaryPart
		root.CanCollide = true
		root.CanQuery, root.CanTouch = false, false
		root.CustomPhysicalProperties = PhysicalProperties.new(0.05, 0.4, 0.5)
		m:PivotTo(CFrame.new(pos + Vector3.new(math.random(-2, 2), 2, math.random(-2, 2))) * CFrame.Angles(math.random() * 6, math.random() * 6, 0))
		m.Parent = runtimeFolder()
		local out = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		root.AssemblyLinearVelocity = out * force * (0.6 + math.random() * 0.6) + Vector3.new(0, force * (0.8 + math.random() * 0.5), 0)
		root.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
		task.delay(1.6, function()
			if m.Parent then fadeModel(m, 0.4) end
		end)
		Debris:AddItem(m, 2.2)
	end
end
function impl.CardHit(cardId: string, pos: Vector3, victimKart: Model?)
	if typeof(pos) ~= "Vector3" then
		local c = chassisOf(victimKart)
		if not c then return end
		pos = c.Position
	end
	local col = CARD_COL[cardId] or WHITE
	if not hasV5(cardId) then -- V5 cards: the hit look is the card's own template event (see hasV5)
		local scale = ({ MachineGun = 0.45, Harpoon = 0.8, TrampolineMine = 0.8, BowlingBall = 1.1, SkyHammer = 1, EnergyWave = 1.1, HomingRockets = 0.6, BlackHole = 1.4, MeteorRain = 0.9 })[cardId] or 0.8
		local a = cburst("Impact", CFrame.new(pos), scale, cardId == "MachineGun" and 0.5 or 1, col)
		if a then flashLight(a, col, 10 + scale * 8, 2.5, 0.25) end
	end
	if cardId == "MachineGun" then
		sfx("DartHit", pos, { vol = 0.55, pitch = 1.45 })
	elseif cardId == "Harpoon" then
		sfx("HookHit", pos, { vol = 1 })
	elseif cardId == "BowlingBall" then
		sfx("KartBump", pos, { vol = 1.3, pitch = 0.75 })
		if not hasV5(cardId) then flyPins(pos, PIN_COUNT.BowlingBall, 22) end -- V5: pins come from FxCards.BowlingBall Strike
	elseif cardId == "SkyHammer" then
		if victimKart then dizzy(victimKart, 2, col) end
	elseif cardId == "EnergyWave" then
		sfx("BeamBlast", pos, { vol = 0.45, pitch = 1.5, maxLen = 0.7 })
	elseif cardId == "TrampolineMine" then
		sfx("DartHit", pos, { vol = 0.7, pitch = 0.9 })
	end
end

-- NEW (not in contract v2, additive): attacker-side hit confirm. Shows "HIT!" over the victim + ping to the shooter only.
function impl.HitConfirm(attackerKart: Model?, victimKart: Model?, amount: number?)
	if not isLocal(attackerKart) then return end
	local c = chassisOf(victimKart)
	if not c then return end
	floatText(c.Position + Vector3.new(0, 5.5, 0), "HIT!", rgb(255, 230, 60), 2.4)
	if Fx.HitConfirmSound ~= false then -- ItemClient plays its own layered hit / kill sounds (game feel 04.11)
		sfx("HitConfirm", nil, { pitch = 2, noJitter = true, vol = math.clamp((tonumber(amount) or 20) / 30, 0.7, 1.2) })
	end
end

-- Damage taken: red flash on the kart, damage number; local victim also gets the red vignette + shake + thump
function impl.Damage(kart: Model, amount: number)
	local c = chassisOf(kart)
	if not c then return end
	amount = tonumber(amount) or 10
	local hl = Instance.new("Highlight")
	hl.Name = "FxHurt"
	hl.FillColor = HIT_RED
	hl.OutlineColor = WHITE
	hl.FillTransparency = 0.25
	hl.OutlineTransparency = 0.3
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = kart:FindFirstChild("Visual") or kart
	hl.Parent = c
	TweenService:Create(hl, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(hl, 0.35)
	cburst("Damage", CFrame.new(c.Position + Vector3.new(0, 1.5, 0)), 1, math.clamp(amount / 25, 0.5, 1.5))
	floatText(c.Position + Vector3.new(0, 4, 0), "-" .. math.floor(amount + 0.5), WHITE, math.clamp(1.4 + amount / 40, 1.4, 2.8), rgb(200, 20, 30))
	if isLocal(kart) then
		screenHit(0.35 + amount / 80)
		shake(math.clamp(0.2 + amount / 100, 0.2, 0.8))
		sfx("KartBump", nil, { vol = 0.8, pitch = 0.7 })
	end
end

-- Knock-out: the v1 elimination explosion (wreck, debris, hidden until respawn)
function impl.KartExplode(kart: Model)
	impl.KartEliminated(kart)
end

-- Respawn: light column from the sky + landing ring + sparkles; 2 s blink while Invulnerable
function impl.Respawn(kart: Model)
	local c = chassisOf(kart)
	if not c then return end
	restoreHidden(kart)
	local g = Vector3.new(c.Position.X, groundY(c), c.Position.Z)
	cburst("Respawn", CFrame.new(g + Vector3.new(0, 0.3, 0)))
	local col = rgb(140, 240, 255)
	local pillar = Instance.new("Part")
	pillar.Name = "FxRespawnPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(60, 7, 7)
	pillar.CFrame = CFrame.new(g + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90))
	pillar.Anchored = true
	pillar.CanCollide, pillar.CanQuery, pillar.CanTouch = false, false, false
	pillar.CastShadow = false
	pillar.Material = Enum.Material.Neon
	pillar.Color = col
	pillar.Transparency = 0.35
	pillar.Parent = runtimeFolder()
	TweenService:Create(pillar, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(60, 0.2, 0.2), Transparency = 1 }):Play()
	Debris:AddItem(pillar, 0.6)
	flashLight(c, col, 18, 4, 0.5)
	sfx("Boost", c, { vol = 0.8, pitch = 1.4, maxLen = 1 })
	sfx("ItemBox", c, { vol = 0.4, pitch = 1.8 })
	-- blink (local only): Visual parts flicker until Invulnerable clears or 2 s pass
	local visual = kart:FindFirstChild("Visual")
	if not visual then return end
	local parts = {}
	for _, d in visual:GetDescendants() do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	local t0 = os.clock()
	task.spawn(function()
		local on = false
		while kart.Parent and os.clock() - t0 < 2.2 do
			if os.clock() - t0 > 0.3 and kart:GetAttribute("Invulnerable") == false then break end
			on = not on
			for _, p in parts do p.LocalTransparencyModifier = on and 0.65 or 0 end
			task.wait(0.09)
		end
		for _, p in parts do p.LocalTransparencyModifier = 0 end
	end)
end

-- Coins burst out of a kart (50% on board) / boss: real little gold discs fountain out, bounce, fade
local function coinFountain(pos: Vector3, n: number, force: number)
	local t = CardModels and CardModels:FindFirstChild("Coin")
	if not t then return end
	for _ = 1, n do
		local m = t:Clone()
		local root = m.PrimaryPart
		root.CanCollide = true
		root.CanQuery, root.CanTouch = false, false
		root.CustomPhysicalProperties = PhysicalProperties.new(0.05, 0.3, 0.6)
		m:PivotTo(CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6))
		m.Parent = runtimeFolder()
		local out = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		root.AssemblyLinearVelocity = out * force * (0.4 + math.random() * 0.7) + Vector3.new(0, force * (1 + math.random() * 0.6), 0)
		root.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 30
		task.delay(1.3 + math.random() * 0.3, function()
			if m.Parent then fadeModel(m, 0.35) end
		end)
		Debris:AddItem(m, 2.1)
	end
end
function impl.CoinsDrop(pos: Vector3, amount: number)
	if typeof(pos) ~= "Vector3" then return end
	amount = tonumber(amount) or 10
	coinFountain(pos, math.clamp(math.round(amount / 5), 4, 16), 18 + math.min(amount, 200) / 20)
	cburst("CoinSparkle", CFrame.new(pos + Vector3.new(0, 2, 0)), 1.2, 1.5)
	sfx("CoinsDrop", pos, { vol = math.clamp(0.6 + amount / 200, 0.6, 1.2), maxLen = 1.4 })
end

local pickupCombo = setmetatable({}, { __mode = "k" })
function impl.CoinPickup(kart: Model, amount: number)
	local c = chassisOf(kart)
	if not c then return end
	amount = tonumber(amount) or 1
	local now = os.clock()
	local st = pickupCombo[kart]
	if not st or now - st.T > 0.8 then st = { T = now, N = 0 } end
	st.N = math.min(st.N + 1, 8)
	st.T = now
	pickupCombo[kart] = st
	cburst("CoinSparkle", CFrame.new(c.Position + Vector3.new(0, 2.5, 0)))
	floatText(c.Position + Vector3.new(0, 4.5, 0), "+" .. math.floor(amount + 0.5), GOLD, 1.5 + math.min(amount, 100) / 100)
	sfx("CoinPickup", isLocal(kart) and nil or c, { pitch = 1 + (st.N - 1) * 0.06, vol = isLocal(kart) and 0.9 or 0.6, noJitter = true })
end

-- Growing leader: gold burst + rising stars + stretch sound; level 3 = BOSS (flame aura while GrowthLevel ≥ 3)
local bossAura = setmetatable({}, { __mode = "k" })
local function clearAura(kart: Model)
	local a = bossAura[kart]
	if a then
		for _, e in a:GetChildren() do
			if e:IsA("ParticleEmitter") then e.Enabled = false end
		end
		Debris:AddItem(a, 0.8)
		bossAura[kart] = nil
	end
end
function impl.GrowthUp(kart: Model, level: number)
	local c = chassisOf(kart)
	if not c then return end
	level = math.clamp(math.floor(tonumber(level) or 0), 0, 3)
	if level == 0 then
		clearAura(kart)
		return
	end
	local g = Vector3.new(c.Position.X, groundY(c) + 0.3, c.Position.Z)
	cburst("Growth", CFrame.new(g), 1 + level * 0.2, 0.8 + level * 0.25)
	flashLight(c, rgb(255, 200, 80), 20, 4, 0.5)
	sfx("Grow", c, { pitch = 1.15 - level * 0.08, vol = 0.9 })
	if level >= 3 then
		floatText(c.Position + Vector3.new(0, 7, 0), "KING!", rgb(255, 80, 60), 3.6, rgb(255, 220, 80))
		sfx("Fanfare", isLocal(kart) and nil or c, { maxLen = 2.4, vol = 0.8 })
		if not bossAura[kart] then
			local a = Instance.new("Attachment")
			a.Name = "FxBossAura"
			a.Position = Vector3.new(0, -0.6, 0)
			for _, e in CardFx.BossAura:GetChildren() do
				local ce = e:Clone()
				ce.Enabled = true
				ce.Parent = a
			end
			a.Parent = c
			bossAura[kart] = a
			local conn
			conn = kart.AttributeChanged:Connect(function(attr)
				if attr == "GrowthLevel" or attr == "Dead" then
					local lvl = kart:GetAttribute("GrowthLevel")
					if kart:GetAttribute("Dead") == true or (type(lvl) == "number" and lvl < 3) then
						conn:Disconnect()
						clearAura(kart)
					end
				end
			end)
		end
	else
		floatText(c.Position + Vector3.new(0, 6, 0), level == 1 and "LEVEL UP!" or "LEVEL UP x2!", rgb(255, 215, 70), 2.4)
	end
	if isLocal(kart) then shake(0.3) end
end

function impl.BossKilled(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	local a = burst("Explosion", CFrame.new(pos + Vector3.new(0, 1, 0)), 1.2, 1, function(e)
		if e.Name == "Fireball" or e.Name == "Sparks" or e.Name == "Shock" then colourise(e, rgb(255, 200, 60)) end
	end)
	if a then flashLight(a, rgb(255, 210, 90), 45, 6, 0.8) end
	cburst("Growth", CFrame.new(pos), 1.6, 1.5)
	-- vfx batch 4 (04.11): no coin fountain / CoinsDrop sound any more (no coins in a match); crown burst + KING DOWN! stay
	floatText(pos + Vector3.new(0, 8, 0), "KING DOWN!", rgb(255, 220, 70), 3.6, rgb(150, 20, 30))
	sfx("Fanfare", nil, { maxLen = 3, vol = 0.9 })
	sfx("CrowdCheer", nil, { vol = 1, maxLen = 3 })
	shake(0.7, pos)
end

-- Podium: fireworks over #1 (Victory), confetti over #2/#3
function impl.Podium(karts: { Model })
	if type(karts) ~= "table" then return end
	if karts[1] then impl.Victory(karts[1]) end
	for i = 2, 3 do
		local c = chassisOf(karts[i])
		if c then burst("VictoryConfetti", CFrame.new(c.Position + Vector3.new(0, 2, 0)), 0.5, 0.4) end
	end
end

---------------------------------------------------------------------------------------------------
-- Cards
---------------------------------------------------------------------------------------------------
-- Machine gun: one call per bullet. Muzzle star + local tracer bolt flying at 220 st/s (stops at walls with a spark).
local MG_SPEED, MG_RANGE = 220, 200
function impl.MachineGunShot(kart: Model, from: Vector3, dir: Vector3)
	if typeof(from) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 1e-3 then return end
	dir = dir.Unit
	local col = CARD_COL.MachineGun
	local a = cburst("Muzzle", CFrame.lookAt(from, from + dir), 1, 1, col)
	if a then flashLight(a, col, 10, 2.5, 0.08) end
	sfx("MGShot", from, { vol = 1, pitch = 1 + math.random() * 0.1 })
	if isLocal(kart) then shake(0.04) end
	local m = localModel("MachineGun")
	if not m then return end
	local ignore = { runtimeFolder() }
	if kart then table.insert(ignore, kart) end
	local pf = workspace:FindFirstChild("Projectiles")
	if pf then table.insert(ignore, pf) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local pos, travelled = from, 0
	m:PivotTo(CFrame.lookAt(pos, pos + dir))
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local step = math.min(MG_SPEED * dt, MG_RANGE - travelled)
		local hit = workspace:Raycast(pos, dir * step, params)
		if hit then
			conn:Disconnect()
			m:PivotTo(CFrame.lookAt(hit.Position, hit.Position + dir))
			-- karts get the real CardHit from the server; walls/floor get a small spark here
			if not (hit.Instance and hit.Instance:FindFirstAncestor("Karts")) then
				cburst("Impact", CFrame.lookAt(hit.Position, hit.Position + hit.Normal) * CFrame.Angles(math.rad(-90), 0, 0), 0.3, 0.35, col)
			end
			fadeModel(m, 0.08)
			return
		end
		pos += dir * step
		travelled += step
		m:PivotTo(CFrame.lookAt(pos, pos + dir))
		if travelled >= MG_RANGE then
			conn:Disconnect()
			fadeModel(m, 0.1)
		end
	end)
	task.delay(MG_RANGE / MG_SPEED + 0.5, function()
		if conn.Connected then conn:Disconnect() end
		if m.Parent then m:Destroy() end
	end)
end

-- Harpoon in flight: local hook oriented along flight, chain Beam from the shooter's bumper, rattle loop.
local function chainStart(kart: Model?): Attachment?
	local c = chassisOf(kart)
	if not c then return nil end
	local a = Instance.new("Attachment")
	a.Name = "FxChainStart"
	a.Position = chassisFront(c, 0.3)
	a.Parent = c
	return a
end
function impl.HarpoonFly(projectile: Instance)
	local owner = kartByName(projectile:GetAttribute("Owner"))
	local start = chainStart(owner)
	local f = follow(projectile, "Harpoon", {
		face = true,
		onEnd = function(f)
			local st = f.Data.Start
			if st then Debris:AddItem(st, 0.05) end
		end,
	})
	if not f then
		if start then start:Destroy() end
		return
	end
	f.Data.Start = start
	f.Model:ScaleTo(1.8)
	local root = f.Model.PrimaryPart
	for _, b in root:GetChildren() do
		if b:IsA("Beam") then
			if start then b.Attachment0 = start else b.Enabled = false end
			b.CurveSize0, b.CurveSize1 = 1.5, -1.5 -- slack while flying
		end
	end
	sfx("Whoosh", root, { vol = 0.9, pitch = 0.9 })
	local loop = sfx("ChainRattle", root, { looped = true, vol = 0.8, pitch = 1.3 })
	if loop then loop.Looped = true end
	local target = kartByName(projectile:GetAttribute("Target"))
	if target and isLocal(target) then
		for i = 0, 2 do
			task.delay(i * 0.12, function() sfx("RocketBeep", nil, { pitch = 1.6, noJitter = true }) end)
		end
	end
end

-- Harpoon caught a kart: chain snaps taut kart→target, hook sticks in the target, coin stream flows back to the shooter.
function impl.HarpoonPull(kart: Model, target: Model, seconds: number)
	local c, tc = chassisOf(kart), chassisOf(target)
	if not c or not tc then return end
	seconds = math.clamp(tonumber(seconds) or 0.6, 0.1, 3)
	local col = CARD_COL.Harpoon
	local a0 = chainStart(kart)
	local a1 = Instance.new("Attachment")
	a1.Name = "FxHookPoint"
	a1.Position = Vector3.new(0, 0.8, 0)
	a1.Parent = tc
	local tplRoot = CardModels and CardModels:FindFirstChild("Harpoon") and CardModels.Harpoon.PrimaryPart
	local beams = {}
	if tplRoot then
		for _, b in tplRoot:GetChildren() do
			if b:IsA("Beam") then
				local nb = b:Clone()
				nb.Attachment0, nb.Attachment1 = a0, a1
				nb.CurveSize0, nb.CurveSize1 = 3, -3
				nb.Parent = a0
				table.insert(beams, nb)
				TweenService:Create(nb, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CurveSize0 = 0, CurveSize1 = 0 }):Play()
			end
		end
	end
	-- coin stream (stolen coins) flows target → shooter along the chain
	local stream = Instance.new("Beam")
	stream.Name = "FxCoinStream"
	stream.Attachment0, stream.Attachment1 = a1, a0
	stream.Texture = TEX_STAR
	stream.TextureMode = Enum.TextureMode.Static
	stream.TextureLength = 2.2
	stream.TextureSpeed = 3
	stream.Width0, stream.Width1 = 1.6, 1.6
	stream.Color = ColorSequence.new(GOLD)
	stream.LightEmission = 0.4
	stream.LightInfluence = 0
	stream.FaceCamera = true
	stream.Parent = a1
	-- hook stuck in the target, pointing from the shooter
	local hook = localModel("Harpoon")
	if hook then
		hook:ScaleTo(1.8)
		for _, b in hook.PrimaryPart:GetChildren() do
			if b:IsA("Beam") or b:IsA("Trail") then b.Enabled = false end
		end
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if os.clock() - t0 > seconds or not c.Parent or not tc.Parent then
			conn:Disconnect()
			return
		end
		if hook then
			local p = a1.WorldPosition
			local back = (a0.WorldPosition - p)
			if back.Magnitude > 0.1 then hook:PivotTo(CFrame.lookAt(p + back.Unit * 1.2, p - back.Unit)) end
		end
	end)
	cburst("Impact", CFrame.new(a1.WorldPosition), 0.9, 1, col)
	flashLight(a1, col, 14, 3, 0.3)
	sfx("HookHit", tc, { vol = 1.1 })
	sfx("ChainRattle", c, { vol = 1, pitch = 1.6, maxLen = seconds + 0.2 })
	if isLocal(target) then shake(0.45) end
	if isLocal(kart) then shake(0.15) end
	task.delay(seconds, function()
		for _, b in beams do
			TweenService:Create(b, TweenInfo.new(0.15), { Width0 = 0, Width1 = 0 }):Play()
		end
		stream.Enabled = false
		if hook then fadeModel(hook, 0.15) end
		Debris:AddItem(a0, 0.2)
		Debris:AddItem(a1, 0.2)
	end)
end

-- Trampoline mine placed: pops in with a spring bounce, blinking light + ground danger ping while it lives.
function impl.TrampolineMine(mine: Instance)
	local f = follow(mine, "TrampolineMine", {
		onStep = function(f, dt)
			local t = f.Age
			local blink = f.Data.Blink
			if blink then
				local on = math.sin(t * 7) > 0
				blink.Transparency = on and 0 or 0.6
				if f.Data.Light then f.Data.Light.Brightness = on and 2.2 or 0.3 end
			end
			if t < 0.35 and f.Data.Scale ~= false then
				local k = t / 0.35
				local s = 1 + math.sin(k * math.pi * 2.2) * (1 - k) * 0.35
				f.Model:ScaleTo(math.max(s * math.min(k * 3, 1), 0.05))
			elseif f.Data.Scale ~= false then
				f.Model:ScaleTo(1)
				f.Data.Scale = false
			end
		end,
	})
	if not f then return end
	local m = f.Model
	f.Data.Blink = m:FindFirstChild("Blink")
	local root = m.PrimaryPart
	local ground = root:FindFirstChild("Ground")
	if ground and CardFx then
		for _, e in CardFx.MineIdle:GetChildren() do
			local ce = e:Clone()
			ce.Enabled = true
			ce.Parent = ground
		end
	end
	if f.Data.Blink then
		local l = Instance.new("PointLight")
		l.Color = CARD_COL.TrampolineMine
		l.Range = 9
		l.Shadows = false
		l.Parent = f.Data.Blink
		f.Data.Light = l
	end
	m:ScaleTo(0.05)
	sfx("Land", root, { vol = 0.8, pitch = 1.5 })
	sfx("Boing", root, { vol = 0.35, pitch = 1.6 })
end

-- Someone hit the trampoline: BOING! pink double ring, star fountain, dust, pink air trail for 1.2 s.
function impl.TrampolineLaunch(kart: Model)
	local c = chassisOf(kart)
	if not c then return end
	local col = CARD_COL.TrampolineMine
	local g = Vector3.new(c.Position.X, groundY(c) + 0.3, c.Position.Z)
	cburst("Boing", CFrame.new(g))
	flashLight(c, col, 16, 3, 0.35)
	popWord(c.Position + Vector3.new(0, 4, 0), "BOING!", col, 3)
	sfx("Boing", c, { vol = 1 })
	if isLocal(kart) then shake(0.35) end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, -0.5, 1), Vector3.new(0, 1.5, 1)
	a0.Parent, a1.Parent = c, c
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = 0.35
	tr.LightEmission = 0.3
	tr.LightInfluence = 0
	tr.FaceCamera = true
	tr.Color = ColorSequence.new(WHITE:Lerp(col, 0.5), col)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	tr.Parent = c
	task.delay(1.2, function() tr.Enabled = false end)
	Debris:AddItem(tr, 1.6)
	Debris:AddItem(a0, 1.6)
	Debris:AddItem(a1, 1.6)
end

-- Bowling ball rolling: local copy really rolls (spin from travel), violet ground streak, grinding sparks, rumble;
-- every wall bounce = spark spray + clonk (detected from the direction change).
function impl.BowlingRoll(ball: Instance)
	local col = CARD_COL.BowlingBall
	local ga, gb, gc
	local f = follow(ball, "BowlingBall", {
		spin = 2,
		onBounce = function(pos, _normal)
			-- coder-combat already fires Fx.WallHit on the bounce; we add the violet card colour + a thump
			cburst("Impact", CFrame.new(pos), 0.8, 0.8, col)
			shake(0.25, pos)
		end,
		onStep = function(f, dt)
			local p = f.Model.PrimaryPart.Position
			local fl = Vector3.new(p.X, p.Y - 1.9, p.Z)
			ga.WorldPosition = fl
			gb.WorldPosition = fl + Vector3.new(0, 0.2, 0)
			gc.WorldPosition = fl + Vector3.new(0, 2.6, 0)
		end,
		onEnd = function()
			for _, x in { ga, gb, gc } do
				for _, e in x:GetChildren() do
					if e:IsA("ParticleEmitter") or e:IsA("Trail") then e.Enabled = false end
				end
				Debris:AddItem(x, 0.6)
			end
		end,
	})
	if not f then return end
	local p0 = f.Model.PrimaryPart.Position - Vector3.new(0, 1.9, 0)
	ga = terrainAttachment(CFrame.new(p0), "FxBowlGround")
	gb = terrainAttachment(CFrame.new(p0), "FxBowlTrailA")
	gc = terrainAttachment(CFrame.new(p0), "FxBowlTrailB")
	for _, e in CardFx.BowlingRoll:GetChildren() do
		local ce = e:Clone()
		ce.Enabled = true
		ce.Parent = ga
	end
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = gb, gc
	tr.Lifetime = 0.35
	tr.LightEmission = 0.5
	tr.LightInfluence = 0
	tr.FaceCamera = true
	tr.Color = ColorSequence.new(WHITE:Lerp(col, 0.4), col)
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
	tr.Parent = ga
	local l = Instance.new("PointLight")
	l.Color = col
	l.Range = 10
	l.Brightness = 1.5
	l.Shadows = false
	l.Parent = f.Model.PrimaryPart
	sfx("BowlingRoll", f.Model.PrimaryPart, { looped = true, vol = 1, pitch = 0.55, noJitter = true })
end

-- STRIKE (3 karts in one throw): big gold/violet burst, flying pins, crowd, word.
function impl.BowlingStrike(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	local a = cburst("Strike", CFrame.new(pos))
	if a then flashLight(a, rgb(255, 215, 80), 30, 5, 0.6) end
	flyPins(pos, 8, 30)
	popWord(pos + Vector3.new(0, 6, 0), "STRIKE!", rgb(255, 220, 60), 5)
	sfx("BowlingStrike", pos, { vol = 1 })
	sfx("CrowdCheer", nil, { vol = 1, maxLen = 2.5 })
	shake(0.5, pos)
end

-- Sky hammer: red-rimmed shadow grows for `seconds` while the giant mallet swings down from the sky (arrives on time).
local pendingHammer = {}
local function hammerPose(ground: Vector3, yaw: number, tilt: number, height: number): CFrame
	-- head axis (X) horizontal, handle up; tilt swings it around the head's long axis
	return CFrame.new(ground + Vector3.new(0, 4 + height, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, 0) * CFrame.new(0, 13, 0)
		* CFrame.Angles(tilt, 0, 0) * CFrame.new(0, -13, 0)
end
function impl.SkyHammerWarn(pos: Vector3, radius: number, seconds: number)
	if typeof(pos) ~= "Vector3" then return end
	radius = tonumber(radius) or 9
	seconds = math.clamp(tonumber(seconds) or 0.5, 0.15, 3)
	local col = CARD_COL.SkyHammer
	local g = floorAt(pos)
	local rim = disc(g, radius * 2 + 1, col, Enum.Material.Neon, 0.35, 0.06)
	local shadow = disc(g, radius * 0.8, rgb(20, 10, 20), Enum.Material.SmoothPlastic, 0.55, 0.1)
	TweenService:Create(shadow, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.12, radius * 2 - 0.4, radius * 2 - 0.4), Transparency = 0.15 }):Play()
	local key = {}
	local entry = { Pos = g, Rim = rim, Shadow = shadow, Hammer = nil :: Model?, Yaw = math.random() * math.pi * 2, Radius = radius }
	pendingHammer[key] = entry
	local hammer = localModel("SkyHammer")
	entry.Hammer = hammer
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = math.clamp(t / seconds, 0, 1)
		rim.Transparency = 0.2 + 0.4 * (0.5 + 0.5 * math.sin(t * (10 + 30 * k)))
		if hammer and hammer.Parent and not entry.Landed then
			local e = k * k
			hammer:PivotTo(hammerPose(g, entry.Yaw, math.rad(-70) * (1 - e), 55 * (1 - e)))
		end
		if k >= 1 or entry.Landed then conn:Disconnect() end
	end)
	sfx("FallWhistle", g, { vol = 0.9, pitch = math.clamp(7 / (seconds * 6), 1, 3), maxLen = seconds + 0.1 })
	task.delay(math.max(seconds - 0.3, 0), function()
		if hammer and hammer.Parent then sfx("Whoosh", hammer.PrimaryPart, { vol = 1, pitch = 0.6 }) end
	end)
	-- safety: if the slam never comes, clean up
	task.delay(seconds + 2, function()
		if pendingHammer[key] then
			pendingHammer[key] = nil
			rim:Destroy()
			shadow:Destroy()
			if hammer then fadeModel(hammer, 0.3) end
		end
	end)
end
function impl.SkyHammerSlam(pos: Vector3, radius: number)
	if typeof(pos) ~= "Vector3" then return end
	radius = tonumber(radius) or 9
	local col = CARD_COL.SkyHammer
	local best, bestKey, bd = nil, nil, 6
	for key, e in pendingHammer do
		local d = (Vector3.new(e.Pos.X, 0, e.Pos.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
		if d < bd then best, bestKey, bd = e, key, d end
	end
	local g = best and best.Pos or floorAt(pos)
	local hammer, yaw
	if best then
		pendingHammer[bestKey] = nil
		best.Landed = true
		best.Rim:Destroy()
		best.Shadow:Destroy()
		hammer, yaw = best.Hammer, best.Yaw
	else
		hammer, yaw = localModel("SkyHammer"), math.random() * math.pi * 2
	end
	if hammer then
		hammer:PivotTo(hammerPose(g, yaw, 0, 0))
		-- squash on contact, hold, then lift off and fade
		task.spawn(function()
			hammer:ScaleTo(1.12)
			task.wait(0.06)
			if hammer.Parent then hammer:ScaleTo(1) end
			task.wait(0.45)
			local t0 = os.clock()
			while hammer.Parent and os.clock() - t0 < 0.35 do
				local k = (os.clock() - t0) / 0.35
				hammer:PivotTo(hammerPose(g, yaw, math.rad(-30) * k, 30 * k * k))
				task.wait()
			end
			if hammer.Parent then fadeModel(hammer, 0.2) end
		end)
	end
	local k = radius / 9
	local a = cburst("HammerSlam", CFrame.new(g + Vector3.new(0, 0.4, 0)), k, 1)
	if a then flashLight(a, rgb(255, 230, 200), 30 * k, 6, 0.45) end
	-- cracks: dark radial slabs on the floor that fade
	for i = 1, 7 do
		local ang = (i / 7) * math.pi * 2 + math.random() * 0.4
		local len = radius * (0.6 + math.random() * 0.5)
		local cr = Instance.new("Part")
		cr.Name = "FxCrack"
		cr.Size = Vector3.new(0.5 + math.random() * 0.4, 0.1, len)
		cr.CFrame = CFrame.new(g + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -len * 0.5 - 1.5)
		cr.Anchored = true
		cr.CanCollide, cr.CanQuery, cr.CanTouch = false, false, false
		cr.CastShadow = false
		cr.Material = Enum.Material.SmoothPlastic
		cr.Color = rgb(40, 30, 35)
		cr.Transparency = 0.15
		cr.Parent = runtimeFolder()
		task.delay(1.6, function()
			if cr.Parent then TweenService:Create(cr, TweenInfo.new(0.8), { Transparency = 1 }):Play() end
		end)
		Debris:AddItem(cr, 2.5)
	end
	local scorch = disc(g, radius * 1.6, rgb(45, 35, 40), Enum.Material.SmoothPlastic, 0.4, 0.05)
	TweenService:Create(scorch, TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(scorch, 2.5)
	sfx("HammerSlam", g, { vol = 1.1 })
	sfx("Explosion", g, { vol = 0.6, pitch = 0.65 })
	shake(1, g)
	local lk = localKart()
	local lc = chassisOf(lk)
	if lc and (lc.Position - g).Magnitude < radius * 2.5 then screenFlash(WHITE, 0.25, 0.2) end
	local _ = col
end

-- Energy wave charge: energy converges into a growing orb at the bumper, cyan light ramps, charge whine rises.
local charging = setmetatable({}, { __mode = "k" })
function impl.EnergyWaveCharge(kart: Model, seconds: number)
	local c = chassisOf(kart)
	if not c then return end
	seconds = math.clamp(tonumber(seconds) or 0.6, 0.1, 3)
	local col = CARD_COL.EnergyWave
	local front = c.CFrame * CFrame.new(chassisFront(c, 2.2))
	local function ball(name, size, colour, transparency)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * size
		p.CFrame = front
		p.Material = Enum.Material.Neon
		p.Color = colour
		p.Transparency = transparency
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Massless = true
		p.Anchored = false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = c, p
		w.Parent = p
		p.Parent = runtimeFolder()
		return p
	end
	local shell = ball("FxChargeShell", 7, col, 1)
	for _, e in CardFx.Charge:GetChildren() do
		local ce = e:Clone()
		if ce.Name == "Converge" then
			ce.Shape = Enum.ParticleEmitterShape.Sphere
			ce.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
			ce.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		end
		ce.Enabled = true
		ce.Parent = shell
	end
	local orb = ball("FxChargeOrb", 0.4, col, 0.2)
	local core = ball("FxChargeCore", 0.2, WHITE, 0)
	TweenService:Create(orb, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * 3.8 }):Play()
	TweenService:Create(core, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * 2.2 }):Play()
	local l = Instance.new("PointLight")
	l.Color = col
	l.Range = 16
	l.Brightness = 0
	l.Shadows = false
	l.Parent = core
	TweenService:Create(l, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Brightness = 6, Range = 22 }):Play()
	local s = sfx("Charge", c, { vol = 1, pitch = 1, maxLen = seconds + 0.15, noJitter = true })
	if s then TweenService:Create(s, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { PlaybackSpeed = s.PlaybackSpeed * 1.35 }):Play() end
	charging[kart] = { shell, orb, core }
	if isLocal(kart) then
		for i = 1, 3 do
			task.delay(seconds * i / 4, function() shake(0.06 * i) end)
		end
	end
	task.delay(seconds, function()
		for _, p in { shell, orb, core } do
			if p.Parent then
				for _, e in p:GetChildren() do
					if e:IsA("ParticleEmitter") then e.Enabled = false end
				end
			end
		end
		TweenService:Create(orb, TweenInfo.new(0.08), { Size = Vector3.one * 6, Transparency = 1 }):Play()
		TweenService:Create(core, TweenInfo.new(0.08), { Size = Vector3.one * 4, Transparency = 1 }):Play()
		Debris:AddItem(shell, 0.4)
		Debris:AddItem(orb, 0.12)
		Debris:AddItem(core, 0.12)
		if charging[kart] then charging[kart] = nil end
	end)
end

-- Energy wave: white-hot core in a cyan shell from `from` to `to` (walls cut it), pulsing width; sparks across the
-- whole beam (emitter volume = beam box), muzzle blast + shock rings, splash where it ends; anime screen flash.
function impl.EnergyWaveBeam(from: Vector3, to: Vector3, width: number, seconds: number)
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then return end
	width = tonumber(width) or 6
	seconds = math.clamp(tonumber(seconds) or 0.8, 0.1, 4)
	local col = CARD_COL.EnergyWave
	local d = to - from
	local L = d.Magnitude
	if L < 1 then return end
	local dir = d / L
	local cfMid = CFrame.lookAt(from, to) * CFrame.new(0, 0, -L / 2)
	local m = localModel("EnergyWave")
	if not m then return end
	local core, shell, outer, bulb = m:FindFirstChild("Core"), m:FindFirstChild("Shell"), m:FindFirstChild("Outer"), m:FindFirstChild("Bulb")
	local ROT = CFrame.Angles(0, math.rad(90), 0)
	local W = { Core = 0.43, Shell = 0.77, Outer = 1.07 }
	local function setWidth(k: number)
		for name, part in { Core = core, Shell = shell, Outer = outer } do
			local w = math.max(width * W[name] * k, 0.05)
			part.Size = Vector3.new(L, w, w)
			part.CFrame = cfMid * ROT
		end
		bulb.Size = Vector3.one * math.max(width * 1.25 * k, 0.05)
		bulb.CFrame = CFrame.new(from)
	end
	setWidth(0.2)
	m.PrimaryPart.CFrame = cfMid
	-- volume emitters across the beam
	local vol = Instance.new("Part")
	vol.Name = "FxBeamVolume"
	vol.Size = Vector3.new(width, width, L)
	vol.CFrame = cfMid
	vol.Transparency = 1
	vol.Anchored = true
	vol.CanCollide, vol.CanQuery, vol.CanTouch = false, false, false
	vol.Parent = m
	for _, e in CardFx.BeamVolume:GetChildren() do
		local ce = e:Clone()
		ce.Shape = Enum.ParticleEmitterShape.Box
		ce.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		ce.Rate = math.min(ce.Rate, ce.Rate * L / 100)
		ce.Enabled = true
		ce.Parent = vol
	end
	local hitA = terrainAttachment(CFrame.lookAt(to, to - dir) * CFrame.Angles(math.rad(-90), 0, 0), "FxBeamHit")
	for _, e in CardFx.BeamHit:GetChildren() do
		local ce = e:Clone()
		ce.Enabled = true
		ce.Parent = hitA
	end
	local mz = cburst("BeamMuzzle", CFrame.lookAt(from, to))
	local lights = {}
	for i, p in { from, from:Lerp(to, 0.5), to } do
		local a = terrainAttachment(CFrame.new(p), "FxBeamLight")
		local l = Instance.new("PointLight")
		l.Color = col
		l.Range = i == 2 and 40 or 26
		l.Brightness = 5
		l.Shadows = false
		l.Parent = a
		table.insert(lights, a)
	end
	if mz then flashLight(mz, WHITE, 30, 8, 0.3) end
	sfx("BeamBlast", from, { vol = 1.1 })
	local rumble = sfx("BeamRumble", from:Lerp(to, 0.5), { vol = 1, pitch = 0.9, maxLen = seconds + 0.25 })
	shake(0.6, from)
	-- the local player near the line gets the anime white flash + extra shake
	local lc = chassisOf(localKart())
	if lc then
		local rel = lc.Position - from
		local along = math.clamp(rel:Dot(dir), 0, L)
		local dist = (rel - dir * along).Magnitude
		if dist < width * 3 then
			screenFlash(rgb(220, 245, 255), 0.35, 0.25)
			shake(0.5)
		end
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= seconds + 0.2 or not m.Parent then
			conn:Disconnect()
			return
		end
		local k
		if t < 0.08 then
			k = 0.2 + 0.8 * (t / 0.08) * 1.2 -- overshoot on the opening frame
		elseif t > seconds then
			k = math.max(1 - (t - seconds) / 0.2, 0) * 0.6
		else
			k = 1 + 0.08 * math.sin(t * 45) + 0.04 * math.sin(t * 17)
		end
		setWidth(k)
	end)
	task.delay(seconds, function()
		for _, e in vol:GetChildren() do
			if e:IsA("ParticleEmitter") then e.Enabled = false end
		end
		for _, e in hitA:GetChildren() do
			if e:IsA("ParticleEmitter") then e.Enabled = false end
		end
		for _, p in { core, shell, outer, bulb } do
			TweenService:Create(p, TweenInfo.new(0.2), { Transparency = 1 }):Play()
		end
		for _, a in lights do
			local l = a:FindFirstChildOfClass("PointLight")
			if l then TweenService:Create(l, TweenInfo.new(0.25), { Brightness = 0 }):Play() end
			Debris:AddItem(a, 0.3)
		end
		Debris:AddItem(m, 0.6)
		Debris:AddItem(hitA, 1)
	end)
	local _ = rumble
end

-- Meteor rain: the world tints to dusk orange for `seconds`, thunder rolls, the caster glows.
local meteorTint: ColorCorrectionEffect? = nil
local meteorUntil = 0
function impl.MeteorRainStart(kart: Model, seconds: number)
	seconds = math.clamp(tonumber(seconds) or 6, 0.5, 15)
	local Lighting = game:GetService("Lighting")
	meteorUntil = math.max(meteorUntil, os.clock() + seconds)
	if not meteorTint or not meteorTint.Parent then
		meteorTint = Instance.new("ColorCorrectionEffect")
		meteorTint.Name = "FxMeteorTint"
		meteorTint.Parent = Lighting
	end
	local cc = meteorTint
	TweenService:Create(cc, TweenInfo.new(0.5), { TintColor = rgb(255, 214, 185), Brightness = -0.04, Saturation = 0.15, Contrast = 0.08 }):Play()
	task.delay(seconds, function()
		if os.clock() >= meteorUntil - 0.05 and cc.Parent then
			TweenService:Create(cc, TweenInfo.new(0.8), { TintColor = WHITE, Brightness = 0, Saturation = 0, Contrast = 0 }):Play()
			Debris:AddItem(cc, 0.9)
		end
	end)
	sfx("Thunder", nil, { vol = 1 })
	task.delay(seconds * 0.5, function() sfx("Thunder", nil, { vol = 0.6, pitch = 0.8 }) end)
	local c = chassisOf(kart)
	if c then
		cburst("Growth", CFrame.new(Vector3.new(c.Position.X, groundY(c) + 0.3, c.Position.Z)), 1.2, 1, CARD_COL.MeteorRain)
		flashLight(c, CARD_COL.MeteorRain, 24, 5, 0.8)
	end
	screenFlash(rgb(255, 170, 90), 0.2, 0.4)
end

-- One meteor: orange danger ring + growing shadow, burning rock streaks down at an angle and lands on time.
local pendingMeteor = {}
-- warning ring = real damage radius (CardConfig, owner coder-combat); 7 per GDD if the module is missing
local METEOR_RADIUS = 7
do
	local m = Shared:FindFirstChild("CardConfig")
	local ok, cc = pcall(function() return m and require(m) end)
	local r = ok and type(cc) == "table" and cc.Cards and cc.Cards.MeteorRain and cc.Cards.MeteorRain.Radius
	if type(r) == "number" then METEOR_RADIUS = r end
end
local whistles = 0
function impl.MeteorWarn(pos: Vector3, seconds: number)
	if typeof(pos) ~= "Vector3" then return end
	seconds = math.clamp(tonumber(seconds) or 0.7, 0.15, 3)
	local col = CARD_COL.MeteorRain
	local g = floorAt(pos)
	local R = METEOR_RADIUS
	local rim = disc(g, R * 2 + 0.8, col, Enum.Material.Neon, 0.4, 0.06)
	local shadow = disc(g, R * 0.4, rgb(30, 15, 10), Enum.Material.SmoothPlastic, 0.75, 0.1)
	TweenService:Create(shadow, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Size = Vector3.new(0.12, R * 2 - 0.4, R * 2 - 0.4), Transparency = 0.3 }):Play()
	local yaw = math.random() * math.pi * 2
	local startOff = CFrame.Angles(0, yaw, 0) * Vector3.new(0, 95, 38)
	local rock = localModel("Meteor")
	local fire
	if rock then
		fire = rock.PrimaryPart:FindFirstChild("Fire")
		if fire then
			for _, e in CardFx.MeteorFire:GetChildren() do
				local ce = e:Clone()
				ce.Enabled = true
				ce.Parent = fire
			end
		end
		rock:ScaleTo(1.4 + math.random() * 0.5)
	end
	local entry = { Pos = g, Rim = rim, Shadow = shadow, Rock = rock }
	local key = {}
	pendingMeteor[key] = entry
	local spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = math.clamp(t / seconds, 0, 1)
		rim.Transparency = 0.25 + 0.35 * (0.5 + 0.5 * math.sin(t * (12 + 24 * k)))
		if rock and rock.Parent and not entry.Landed then
			local p = g + startOff * (1 - k ^ 1.4) + Vector3.new(0, 2, 0)
			rock:PivotTo(CFrame.new(p) * spin * CFrame.Angles(t * 5, t * 3, 0))
		end
		if k >= 1 or entry.Landed then conn:Disconnect() end
	end)
	if whistles < 2 then
		whistles += 1
		sfx("FallWhistle", rock and rock.PrimaryPart or g, { vol = 0.5, pitch = math.clamp(7 / (seconds * 6), 1, 3), maxLen = seconds + 0.1 })
		task.delay(seconds, function() whistles -= 1 end)
	end
	task.delay(seconds + 1.5, function()
		if pendingMeteor[key] then
			pendingMeteor[key] = nil
			rim:Destroy()
			shadow:Destroy()
			if rock then fadeModel(rock, 0.2) end
		end
	end)
end
function impl.MeteorImpact(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	local best, bestKey, bd = nil, nil, 6
	for key, e in pendingMeteor do
		local d = (Vector3.new(e.Pos.X, 0, e.Pos.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
		if d < bd then best, bestKey, bd = e, key, d end
	end
	local g = best and best.Pos or floorAt(pos)
	if best then
		pendingMeteor[bestKey] = nil
		best.Landed = true
		best.Rim:Destroy()
		best.Shadow:Destroy()
		if best.Rock then
			best.Rock:PivotTo(CFrame.new(g + Vector3.new(0, 1, 0)))
			fadeModel(best.Rock, 0.12)
		end
	end
	local a = cburst("MeteorImpact", CFrame.new(g + Vector3.new(0, 0.4, 0)))
	if a then flashLight(a, rgb(255, 150, 60), 24, 5, 0.4) end
	local scorch = disc(g, 8, rgb(40, 25, 20), Enum.Material.SmoothPlastic, 0.3, 0.05)
	local glow = disc(g, 4, rgb(255, 120, 30), Enum.Material.Neon, 0.3, 0.08)
	TweenService:Create(glow, TweenInfo.new(0.8), { Transparency = 1, Size = Vector3.new(0.12, 2, 2) }):Play()
	TweenService:Create(scorch, TweenInfo.new(2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	Debris:AddItem(glow, 0.9)
	Debris:AddItem(scorch, 2.1)
	sfx("Explosion", g, { vol = 0.65, pitch = 1.15 })
	sfx("HammerSlam", g, { vol = 0.45, pitch = 1.3 })
	shake(0.45, g)
end

-- Richest kart: golden light pillar (GDD §3), follows workspace.RichestKart (name). Client-side watcher.
local function startRichPillar()
	local beam, a0, a1
	local function clear()
		if beam then beam:Destroy() end
		if a0 then a0:Destroy() end
		if a1 then a1:Destroy() end
		beam, a0, a1 = nil, nil, nil
	end
	local function update()
		clear()
		local k = kartByName(workspace:GetAttribute("RichestKart"))
		local c = chassisOf(k)
		if not c then return end
		a0 = Instance.new("Attachment")
		a0.Name = "FxRichA"
		a0.Position = Vector3.new(0, 2, 0)
		a0.Parent = c
		a1 = Instance.new("Attachment")
		a1.Name = "FxRichB"
		a1.Position = Vector3.new(0, 70, 0)
		a1.Parent = c
		beam = Instance.new("Beam")
		beam.Name = "FxRichPillar"
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = 6
		beam.TextureSpeed = 1.5
		beam.Width0, beam.Width1 = 3.5, 6
		beam.Color = ColorSequence.new(rgb(255, 225, 110), GOLD)
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		beam.LightEmission = 0.8
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Parent = a0
	end
	workspace:GetAttributeChangedSignal("RichestKart"):Connect(update)
	update()
end

-- NEW (lead 03.11): tyre marks + tyre smoke while drifting. coder-kart calls Fx.SkidMarks(kart, on) where it toggles its
-- placeholder (on = Drifting and grounded) and sets KartConfig.SkidMarks = false. Follows the Scale attribute.
-- Marks: flat dark rubber ribbon (Trail between two side-by-side attachments, FaceCamera off), stays 4 s on the floor,
-- darkest at the fresh end. Smoke: light grey world-space puffs off each rear tyre (alpha, not glowing), ≤ ~35/kart.
local skids = setmetatable({}, { __mode = "k" })
local SKID_SMOKE = {
	Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 16, Lifetime = NumberRange.new(0.6, 0.9),
	Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(30, 30), Drag = 3, Acceleration = Vector3.new(0, 2.5, 0),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 4) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Color = ColorSequence.new(rgb(235, 232, 228)), LightInfluence = 0.8, LightEmission = 0,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), EmissionDirection = Enum.NormalId.Back,
}
local function placeSkids(st, kart: Model)
	local s = kartScale(kart)
	local cs = Config and Config.ChassisSize or Vector3.new(5.6, 1.6, 8.6)
	local hover = Config and Config.VisualHover or 1.2
	local inset = Config and Config.CornerInset or Vector3.new(2.4, 0, 3.4)
	local width = ((Config and Config.SkidWidth) or 0.7) * 1.25 * s
	local y = -(cs.Y * 0.5 + hover) * s + 0.07
	local z = inset.Z * s
	for i, w in st.Wheels do
		local x = inset.X * 0.9 * s * (i == 1 and 1 or -1)
		w.A0.Position = Vector3.new(x - width * 0.5, y, z)
		w.A1.Position = Vector3.new(x + width * 0.5, y, z)
		w.Smoke.Position = Vector3.new(x, y + 0.4 * s, z + 0.4 * s)
	end
	st.Scale = s
end
function impl.SkidMarks(kart: Model, on: boolean)
	local c = chassisOf(kart)
	if not c then return end
	local st = skids[kart]
	if not st or not st.Wheels[1].Trail.Parent then
		st = { Wheels = {}, On = false }
		for _ = 1, 2 do
			local a0, a1, sm = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment")
			a0.Name, a1.Name, sm.Name = "FxSkidA", "FxSkidB", "FxSkidSmoke"
			a0.Parent, a1.Parent, sm.Parent = c, c, c
			local tr = Instance.new("Trail")
			tr.Name = "FxSkidMark"
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.FaceCamera = false
			tr.Lifetime = 4
			tr.MinLength = 0.1
			tr.LightInfluence = 1
			tr.LightEmission = 0
			tr.Color = ColorSequence.new(rgb(22, 20, 24))
			tr.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.6, 0.45), NumberSequenceKeypoint.new(1, 1),
			})
			tr.Enabled = false
			tr.Parent = c
			local e = Instance.new("ParticleEmitter")
			e.Name = "TyreSmoke"
			for k, v in SKID_SMOKE do (e :: any)[k] = v end
			e.Enabled = false
			e.Parent = sm
			table.insert(st.Wheels, { A0 = a0, A1 = a1, Trail = tr, Smoke = sm, Emitter = e })
		end
		skids[kart] = st
		placeSkids(st, kart)
		kart:GetAttributeChangedSignal("Scale"):Connect(function()
			if skids[kart] == st then placeSkids(st, kart) end
		end)
	end
	on = on == true
	if on == st.On then return end
	st.On = on
	local s = st.Scale or 1
	for _, w in st.Wheels do
		w.Trail.Enabled = on
		w.Emitter.Enabled = on
		if on then w.Emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 * s), NumberSequenceKeypoint.new(1, 4 * s) }) end
	end
end

---------------------------------------------------------------------------------------------------
-- Living arena (client): waving flags over Arena.Stands flags, crowd ambience. Lava fx is static in FxLife.
---------------------------------------------------------------------------------------------------
local function startFlags()
	-- StreamingEnabled: stands may arrive late or stream out, so flags are adopted as they appear.
	local arena = workspace:WaitForChild("Arena", 30)
	local stands = arena and arena:WaitForChild("Stands", 30)
	local life = arena and arena:WaitForChild("FxLife", 30)
	local holder = life and life:WaitForChild("Flags", 10)
	if not (stands and holder) then return end
	if holder:GetAttribute("Running") then return end -- one animator per client even if Fx is required twice
	holder:SetAttribute("Running", true)
	local SEG = 4
	local flags = {}
	local function adopt(f: Instance)
		if f.Name ~= "Flag" or not f:IsA("BasePart") or flags[f] then return end
		local best, bd = nil, 6
		for _, p in stands:GetChildren() do
			if p.Name == "FlagPole" and p:IsA("BasePart") then
				local d = (p.Position - f.Position).Magnitude
				if d < bd then best, bd = p, d end
			end
		end
		local dir = 1 -- local +X = outward from the pole (builder layout); verified against the nearest pole if present
		if best then dir = f.CFrame:PointToObjectSpace(best.Position).X < 0 and 1 or -1 end
		local hinge = f.CFrame * CFrame.new(-dir * f.Size.X * 0.5, 0, 0)
		local segLen = f.Size.X / SEG
		local segs = {}
		for i = 1, SEG do
			local sg = f:Clone()
			for _, ch in sg:GetChildren() do ch:Destroy() end
			sg.Name = "FlagSeg"
			sg.Size = Vector3.new(segLen + 0.05, f.Size.Y, f.Size.Z)
			sg.CanCollide, sg.CanQuery, sg.CanTouch, sg.CastShadow = false, false, false, false
			sg.Anchored = true
			sg.Parent = holder
			segs[i] = sg
		end
		f.LocalTransparencyModifier = 1
		flags[f] = { Hinge = hinge, Dir = dir, Len = segLen, Segs = segs, Phase = math.random() * 6.28 }
		f.AncestryChanged:Connect(function()
			if not f:IsDescendantOf(workspace) and flags[f] then
				for _, sg in flags[f].Segs do sg:Destroy() end
				flags[f] = nil
			end
		end)
	end
	for _, f in stands:GetChildren() do adopt(f) end
	stands.ChildAdded:Connect(adopt)
	local parts, cfs = {}, {}
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 1 / 30 then return end -- 30 Hz is plenty for cloth sway
		acc = 0
		local t = os.clock()
		table.clear(parts)
		table.clear(cfs)
		for _, fl in flags do
			local cf = fl.Hinge
			for i, sg in fl.Segs do
				local yaw = math.sin(t * 3.2 - i * 0.9 + fl.Phase) * 0.22 * (i / #fl.Segs + 0.3)
				local roll = math.sin(t * 2.1 - i * 0.7 + fl.Phase) * 0.05
				cf = cf * CFrame.Angles(0, yaw * fl.Dir, roll)
				table.insert(parts, sg)
				table.insert(cfs, cf * CFrame.new(fl.Dir * fl.Len * 0.5, 0, 0))
				cf = cf * CFrame.new(fl.Dir * fl.Len, 0, 0)
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end)
end

local function startAmbience()
	if SoundService:FindFirstChild("FxCrowdAmbient") then return end
	local s = sfx("CrowdAmbient", nil, { looped = true, noJitter = true })
	if s then
		s.Name = "FxCrowdAmbient"
		s.TimePosition = math.random() * 40
	end
end

---------------------------------------------------------------------------------------------------
-- v5 cards (coder-combat 04.11): MINIMAL PLACEHOLDERS so the events exist; the server bodies are Neon parts.
-- vfx replaces them with templates via FxCards/<Name> (same names, sigs in docs/contracts.md v5).
--   RocketLaunch(kart, rockets: {BasePart})  RocketExplode(pos)
--   BlackHoleSpawn(kart, orb: BasePart)       BlackHoleExplode(pos, radius)   (no BlackHoleMove: follow the orb part)
---------------------------------------------------------------------------------------------------
function impl.RocketLaunch(kart: Model?, rockets: { BasePart }?)
	local c = chassisOf(kart)
	if c then sfx("Whoosh", c.Position, { vol = 0.7, pitch = 1.4 }) end
	if isLocal(kart) then shake(0.1) end
end
function impl.RocketExplode(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	local col = CARD_COL.HomingRockets
	local a = cburst("Impact", CFrame.new(pos), 0.6, 0.6, col)
	if a then flashLight(a, col, 12, 2, 0.2) end
	sfx("Explosion", pos, { vol = 0.35, pitch = 1.4, maxLen = 0.6 })
	shake(0.08, pos)
end
function impl.BlackHoleSpawn(kart: Model?, orb: BasePart?)
	local c = chassisOf(kart)
	if c then sfx("Charge", c.Position, { vol = 0.5, pitch = 0.7, maxLen = 0.8 }) end
end
function impl.BlackHoleExplode(pos: Vector3, radius: number?)
	if typeof(pos) ~= "Vector3" then return end
	local r = tonumber(radius) or 10
	local col = CARD_COL.BlackHole
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Anchored, ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.CastShadow = true, false, false, false, false
	ball.Material = Enum.Material.Neon
	ball.Color = col
	ball.Transparency = 0.3
	ball.Size = Vector3.one * 2
	ball.CFrame = CFrame.new(pos)
	ball.Parent = runtimeFolder()
	TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.one * r * 2, Transparency = 1 }):Play()
	Debris:AddItem(ball, 0.4)
	local a = cburst("Impact", CFrame.new(pos), 1.4, 1, col)
	if a then flashLight(a, col, r * 2.5, 3, 0.35) end
	sfx("Explosion", pos, { vol = 0.9, pitch = 0.7 })
	shake(0.3, pos)
end

-- v5b (coder-combat 04.11, Daniil 14:59): placeholders, vfx replaces via FxCards
--   FrostCharge(kart, seconds)  TurretSpawn(turret: BasePart)  TurretDestroyed(pos)
function impl.FrostCharge(kart: Model?, seconds: number?)
	local c = chassisOf(kart)
	if c then sfx("Charge", c, { vol = 0.4, pitch = 1.8, maxLen = tonumber(seconds) or 0.25 }) end
end
function impl.TurretSpawn(turret: BasePart?)
	if typeof(turret) ~= "Instance" then return end
	sfx("Land", turret.Position, { vol = 0.8, pitch = 1.3 })
	cburst("Impact", CFrame.new(turret.Position), 0.5, 0.5, CARD_COL.Turret)
end
function impl.TurretDestroyed(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	local a = cburst("Impact", CFrame.new(pos), 0.9, 0.8, CARD_COL.Turret)
	if a then flashLight(a, CARD_COL.Turret, 12, 2, 0.25) end
	sfx("Explosion", pos, { vol = 0.4, pitch = 1.2, maxLen = 0.7 })
end

-- v6 anime skills (vfx batch 4, 04.11, Daniil): placeholders so the events exist; the real looks are FxCards.SpiritWave /
-- RubberFist / SwordRain (templates V5.<Card>.*). Mechanics = coder-combat. Sigs (docs/reports/vfx_batch4.md):
--   SpiritWaveCharge(kart)                SpiritWaveBeam(kart, length, width)
--   RubberFistLaunch(kart, length)        RubberFistHit(pos)
--   SwordRainStart(kart)                  SwordPortal(pos, seconds?)            SwordStrike(pos)
--   (Hollow Void = the BlackHole card: BlackHoleSpawn / BlackHoleExplode unchanged)
function impl.SpiritWaveCharge(kart: Model?)
	local c = chassisOf(kart)
	if c then sfx("Charge", c, { vol = 0.8, maxLen = 0.6 }) end
end
function impl.SpiritWaveBeam(kart: Model?, length: number?, width: number?)
	local c = chassisOf(kart)
	if c then sfx("BeamBlast", c.Position, { vol = 1 }) end
end
function impl.RubberFistLaunch(kart: Model?, length: number?)
	local c = chassisOf(kart)
	if c then sfx("Whoosh", c.Position, { vol = 0.8, pitch = 0.8 }) end
end
function impl.RubberFistHit(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 1, 1, WHITE)
	sfx("HammerSlam", pos, { vol = 0.6, pitch = 1.3 })
end
function impl.SwordRainStart(kart: Model?)
	local c = chassisOf(kart)
	if c then sfx("Charge", c, { vol = 0.5, pitch = 1.6, maxLen = 0.6 }) end
end
function impl.SwordPortal(pos: Vector3, seconds: number?) end
function impl.SwordStrike(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 0.7, 0.7, GOLD)
	sfx("HookHit", pos, { vol = 0.6, pitch = 1.2 })
end

-- v7 skills (vfx batch 5, 04.11, Daniil): placeholders so the events exist; the real looks are FxCards.ShadowClones /
-- ChainLightning / LaserRifle / SawBoomerang (templates V5.<Card>.*). Mechanics = coder-combat. Sigs (docs/reports/vfx_batch5.md):
--   ShadowClonesSpawn(kart, clones: {BasePart})   ShadowCloneHit(pos)
--   ChainLightning(kart, targets: {Model | Vector3})   (ordered: caster -> 1 -> 2 -> 3)
--   LaserCharge(kart)                              LaserFire(kart, endPos, hits: {Model | Vector3}?)
--   SawThrow(kart, saw: BasePart)                  SawHit(pos)          SawBounce(pos, normal?)
function impl.ShadowClonesSpawn(kart: Model?, clones: { BasePart }?)
	local c = chassisOf(kart)
	if c then sfx("BalloonPop", c.Position, { vol = 0.7, pitch = 0.6 }) end
end
function impl.ShadowCloneHit(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 1, 1, WHITE)
	sfx("BalloonPop", pos, { vol = 0.8, pitch = 0.5 })
end
function impl.ChainLightning(kart: Model?, targets: { any }?)
	local c = chassisOf(kart)
	if c then sfx("Thunder", c.Position, { vol = 0.6, pitch = 1.2, maxLen = 0.8 }) end
end
function impl.LaserCharge(kart: Model?)
	local c = chassisOf(kart)
	if c then sfx("Charge", c, { vol = 0.5, pitch = 2.2, maxLen = 0.3 }) end
end
function impl.LaserFire(kart: Model?, endPos: Vector3?, hits: { any }?)
	local c = chassisOf(kart)
	if c then sfx("BeamBlast", c.Position, { vol = 0.7, pitch = 2, maxLen = 0.45 }) end
end
function impl.SawThrow(kart: Model?, saw: BasePart?)
	local c = chassisOf(kart)
	if c then sfx("Whoosh", c.Position, { vol = 0.8, pitch = 1.3 }) end
end
function impl.SawHit(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 0.8, 0.8, GOLD)
	sfx("HookHit", pos, { vol = 0.6, pitch = 1.3 })
end
function impl.SawBounce(pos: Vector3, normal: Vector3?)
	if typeof(pos) ~= "Vector3" then return end
	sfx("WallHit", pos, { vol = 0.6, pitch = 1.6 })
end

-- v8 weapons (vfx batch 6, 04.11, Daniil): placeholders so the events exist; the real looks are FxCards.Shotgun /
-- Rocket / SeekerMissile / TeslaCoil (templates V5.<Card>.*). Mechanics = coder-combat. Sigs (docs/reports/vfx_batch6.md):
--   ShotgunFire(kart, dirs: {Vector3}?, range: number?)   ShotgunHit(pos)
--   RocketFire(kart, rocket: BasePart)                     RocketBoom(pos, radius: number?)
--   SeekerLaunch(kart, missile: BasePart, target: Model | Vector3?)   SeekerBoom(pos)
--   TeslaSpawn(model: Model | BasePart)   TeslaZap(model, targetPos: Vector3 | Model)   TeslaEnd(model)
function impl.ShotgunFire(kart: Model?, dirs: { Vector3 }?, range: number?)
	local c = chassisOf(kart)
	if c then sfx("MGShot", c.Position, { vol = 1, pitch = 0.55 }) end
end
function impl.ShotgunHit(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 0.5, 0.5, GOLD)
end
function impl.RocketFire(kart: Model?, rocket: BasePart?)
	local c = chassisOf(kart)
	if c then sfx("Whoosh", c.Position, { vol = 0.9, pitch = 0.85 }) end
end
function impl.RocketBoom(pos: Vector3, radius: number?)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 1.2, 1, GOLD)
	sfx("Explosion", pos, { vol = 0.8 })
end
function impl.SeekerLaunch(kart: Model?, missile: BasePart?, target: any)
	local c = chassisOf(kart)
	if c then sfx("Whoosh", c.Position, { vol = 0.9, pitch = 0.7 }) end
end
function impl.SeekerBoom(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 1.5, 1.2, GOLD)
	sfx("Explosion", pos, { vol = 1, pitch = 0.85 })
end
function impl.TeslaSpawn(model: Instance?) end
function impl.TeslaZap(model: Instance?, targetPos: any)
	if typeof(targetPos) == "Vector3" then sfx("Thunder", targetPos, { vol = 0.6, pitch = 1.3, maxLen = 0.8 }) end
end
function impl.TeslaEnd(model: Instance?) end

-- v9 traps + arena cards (vfx batch 7, 04.11, Daniil): placeholders so the events exist; the real looks are
-- FxCards.BarrelBomb / SpikeTrap / Firework / LightningStorm (templates V5.<Card>.*). Mechanics = coder-combat.
-- Sigs (docs/reports/vfx_batch7.md):
--   BarrelSpawn(model)   BarrelBoom(pos, radius: number?)          SpikeSpawn(model)   SpikeHit(model, pos: Vector3?)
--   FireworkStart(kart, shells: {Vector3}?)   FireworkShell(pos, hue: number?)   FireworkStrike(pos, fall: number?)
--   StormStart(kart, duration: number?)   StormWarn(pos, seconds: number?)   StormStrike(pos)
function impl.BarrelSpawn(model: Instance?) end
function impl.BarrelBoom(pos: Vector3, radius: number?)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 1.6, 1.2, GOLD)
	sfx("Explosion", pos, { vol = 1, pitch = 0.85 })
end
function impl.SpikeSpawn(model: Instance?) end
function impl.SpikeHit(model: Instance?, pos: Vector3?)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 0.7, 0.7, WHITE)
	sfx("HookHit", pos, { vol = 0.8, pitch = 0.8 })
end
function impl.FireworkStart(kart: Model?, shells: { Vector3 }?)
	local c = chassisOf(kart)
	if c then sfx("Whoosh", c.Position, { vol = 0.8, pitch = 1.6 }) end
end
function impl.FireworkShell(pos: Vector3, hue: number?)
	if typeof(pos) ~= "Vector3" then return end
	sfx("Fireworks", pos, { vol = 0.6 })
end
function impl.FireworkStrike(pos: Vector3, fall: number?)
	if typeof(pos) ~= "Vector3" then return end
	task.delay(tonumber(fall) or 0.6, function() cburst("Impact", CFrame.new(pos), 0.8, 0.8, GOLD) end)
end
function impl.StormStart(kart: Model?, duration: number?)
	local c = chassisOf(kart)
	if c then sfx("Thunder", c.Position, { vol = 0.5, pitch = 0.7 }) end
end
function impl.StormWarn(pos: Vector3, seconds: number?) end
function impl.StormStrike(pos: Vector3)
	if typeof(pos) ~= "Vector3" then return end
	cburst("Impact", CFrame.new(pos), 1, 1, rgb(140, 215, 255))
	sfx("Thunder", pos, { vol = 0.9 })
end

---------------------------------------------------------------------------------------------------
-- Per-effect modules (lead 03.11): Shared.FxCards.<Name> = ModuleScript returning function(kit) -> { [fnName] = fn }.
-- Each VFX agent owns one module; its functions REPLACE the same-named impl here. Sigs per contracts.md.
---------------------------------------------------------------------------------------------------
do
	local kit = {
		Assets = Assets, Vfx = Vfx, Sfx = Sfx, CardModels = CardModels, CardFx = CardFx, Config = Config,
		rgb = rgb, WHITE = WHITE, GOLD = GOLD, HIT_RED = HIT_RED, CARD_COL = CARD_COL, TEX_STAR = TEX_STAR,
		sfx = sfx, burst = burst, burstFrom = burstFrom, cburst = cburst, flashLight = flashLight, shake = shake,
		chassisOf = chassisOf, partOf = partOf, localKart = localKart, kartScale = kartScale, kartByName = kartByName,
		isLocal = isLocal, floorAt = floorAt, chassisFront = chassisFront, localModel = localModel, fadeModel = fadeModel,
		follow = follow, screenHit = screenHit, screenFlash = screenFlash, disc = disc, floatText = floatText,
		popWord = popWord, runtimeFolder = runtimeFolder, terrainAttachment = terrainAttachment, colourise = colourise,
		scaleSeq = scaleSeq, impl = impl, IS_SERVER = IS_SERVER, hideKart = hideKart, groundY = groundY,
	}
	-- removed cards (Daniil 04.11): their modules also override CardCast / CardHit, so they are not loaded at all.
	-- Load order is fixed (sorted by name) so the CardCast / CardHit pass-through chain is the same every run.
	local SKIP = { Harpoon = true, EnergyWave = true }
	local folder = Shared:FindFirstChild("FxCards")
	if folder then
		local list = folder:GetChildren()
		table.sort(list, function(a, b) return a.Name < b.Name end)
		for _, m in list do
			if m:IsA("ModuleScript") and not SKIP[m.Name] then
				local ok, res = pcall(require, m)
				if ok and type(res) == "function" then
					local ok2, fns = pcall(res, kit)
					if ok2 and type(fns) == "table" then
						for name, fn in fns do impl[name] = fn end
					else
						warn("[Fx] FxCards." .. m.Name .. " init: " .. tostring(fns))
					end
				else
					warn("[Fx] FxCards." .. m.Name .. ": " .. tostring(res))
				end
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Wiring: server relays, client runs (pcall so an effect can never break gameplay code)
---------------------------------------------------------------------------------------------------
-- StreamingEnabled (vfx-integrator 04.11): carriers under workspace.Projectiles travel with a stable id + meta
-- (Shared.FxStream); the client waits for a nil carrier by id, else plays on a ghost. Relay args: (name, meta, ...).
local FxStream = require(Shared:WaitForChild("FxStream"))
if IS_SERVER and Relay then
	FxStream.InitServer(function(id) Relay.FxRelay.FireAll({ name = FxStream.GONE, n = 1, a1 = id }) end)
end

local function relay(name: string, meta: any, ...)
	local n = select("#", ...)
	if n > RELAY_MAX_ARGS then
		warn(("[Fx] relay %s: %d args, only %d are sent (net.zap FxRelay)"):format(name, n, RELAY_MAX_ARGS))
		n = RELAY_MAX_ARGS
	end
	local a1, a2, a3, a4, a5, a6 = ...
	if meta == nil and Fx.FAST_RELAY[name] then
		Relay.FxRelayFast.FireAll({ name = name, n = n, a1 = a1, a2 = a2, a3 = a3, a4 = a4, a5 = a5, a6 = a6 })
	else
		Relay.FxRelay.FireAll({ name = name, meta = meta, n = n, a1 = a1, a2 = a2, a3 = a3, a4 = a4, a5 = a5, a6 = a6 })
	end
end

for name, fn in impl do
	Fx[name] = function(...)
		if IS_SERVER then
			if Relay then
				local okM, meta = pcall(FxStream.Pack, ...)
				if not okM then warn("[Fx] stream pack " .. name .. ": " .. tostring(meta)); meta = nil end
				local okR, errR = pcall(relay, name, meta, ...)
				if not okR then warn("[Fx] relay " .. name .. ": " .. tostring(errR)) end
			end
			return
		end
		local ok, err = pcall(fn, ...)
		if not ok then warn("[Fx] " .. name .. ": " .. tostring(err)) end
	end
end

if not IS_SERVER then
	if Relay then
		local function dispatch(name, ...)
			-- game feel (coder 04.11): ItemClient/ShotPredict already played the local player's own shot this
			-- frame of the key press; it eats the late server copy (or re-binds its ghost carrier to the real one)
			local flt = Fx.RelayFilter
			if flt then
				local okF, eaten = pcall(flt, name, ...)
				if not okF then warn("[Fx] RelayFilter: " .. tostring(eaten)) elseif eaten then return end
			end
			Fx[name](...)
		end
		FxStream.InitClient(runtimeFolder)
		local function receive(name, meta, ...)
			if name == FxStream.GONE then
				FxStream.Gone(...)
			elseif type(name) == "string" and impl[name] then
				local okD, errD = pcall(FxStream.Deliver, name, meta, dispatch, ...)
				if not okD then warn("[Fx] stream " .. name .. ": " .. tostring(errD)); dispatch(name, ...) end
			end
		end
		Relay.FxRelay.On(function(v)
			receive(v.name, v.meta, table.unpack({ v.a1, v.a2, v.a3, v.a4, v.a5, v.a6 }, 1, v.n))
		end)
		Relay.FxRelayFast.On(function(v)
			receive(v.name, nil, table.unpack({ v.a1, v.a2, v.a3, v.a4, v.a5, v.a6 }, 1, v.n))
		end)
	end
	task.spawn(function()
		pcall(startAmbience)
		local okR, errR = pcall(startRichPillar)
		if not okR then warn("[Fx] rich pillar: " .. tostring(errR)) end
		local ok, err = pcall(startFlags)
		if not ok then warn("[Fx] flags: " .. tostring(err)) end
	end)
end

return Fx
