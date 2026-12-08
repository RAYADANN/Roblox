--!strict
-- Sfx (sound v2): проигрыватель звуков из SfxConfig (2D для своего игрока: вариации Variants + случайный pitch,
-- петли с плавной громкостью) и подключение к событиям игры. Чужие файлы не трогаем — только их сигналы/атрибуты:
--   Ride.Event: Pop (ollie) · Grab · UberStart · Landed{quality} · GrindStart/GrindEnd · RailBounce · BoostToggle
--   Ride.Trick{kind="Bonus"} (NEAR MISS / прочие бонусы) · Ride.HypeChanged{uberReady} (если есть) · атрибуты
--   персонажа Airborne (свист по высоте) и Trick (whoosh на каждом приросте вращения) · Ride.Crashed
--   RunClient: BoneBroken · ComboBanked · ComboLost · PickupTaken · Store.ShopReply · PhaseChanged (удары тела в крахе)
--   UI: любой GuiButton.Activated в PlayerGui → клик (ui-файлы не трогаем).
-- v5 trick-presentation (10.11): Ride.Event SpinRing → «вжух» на каждые 180° (pitch растёт с полуоборотами одного
--   полёта; старый whoosh по атрибуту Trick — только пока SpinRing не приходил), Grab → шлепок + шорох куртки,
--   атрибут Tweak ≥ 0.8 → нарастание Tweak (раз за грэб), Ride.Trick kind "Air" → стингер восклицания по очкам
--   (пороги = ui/hud/TrickLook.Exclaims: NICE / HUGE / MASSIVE / INSANE), Uber — + Boost-рывок поверх хита.
-- Удары тела о снег/дерево/камень в рэгдолле считаем сами: скачок скорости торса ≥ ImpactDv → луч → материал.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local Cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SfxConfig"))
local Groups = require(script.Parent.Groups)
local Music = require(script.Parent.Music)

local Sfx = {}
Sfx.ImpactDv = 26 -- studs/s: скачок скорости торса = удар
Sfx.ImpactCooldown = 0.14
Sfx.AirRushMaxHeight = 45 -- studs: на этой высоте свист в полную силу
local MUSIC_KEYS = { MusicHit = true, ComboBanked = true, ComboLost = true, Scratch = true,
	ExclaimHuge = true, ExclaimMassive = true, ExclaimInsane = true }

-- пороги восклицаний: из ui (TrickLook — один источник), запасные — те же числа
local EXCLAIM = { { 2800, "ExclaimInsane" }, { 1500, "ExclaimMassive" }, { 700, "ExclaimHuge" }, { 250, "ExclaimNice" } }
do
	local ok, L = pcall(function()
		local ui = script.Parent.Parent:FindFirstChild("ui")
		local hud = ui and ui:FindFirstChild("hud")
		local m = hud and hud:FindFirstChild("TrickLook")
		return if m and m:IsA("ModuleScript") then (require :: any)(m) else nil
	end)
	if ok and type(L) == "table" and type(L.Exclaims) == "table" then
		local keys = { "ExclaimNice", "ExclaimHuge", "ExclaimMassive", "ExclaimInsane" }
		local t = {}
		for _, x in L.Exclaims do
			if type(x.min) == "number" and keys[x.tier] then
				table.insert(t, { x.min, keys[x.tier] })
			end
		end
		table.sort(t, function(a, b)
			return a[1] > b[1]
		end)
		if #t > 0 then
			EXCLAIM = t
		end
	end
end
function Sfx.ExclaimKey(points: number): string?
	for _, x in EXCLAIM do
		if points >= x[1] then
			return x[2]
		end
	end
	return nil
end

local player = Players.LocalPlayer
local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "Sfx"

export type Opts = { volume: number?, pitch: number? }

-- ── проигрыватель ────────────────────────────────────────────────────────────────────────────────────────
function Sfx.Play(key: string, opts: Opts?): Sound?
	local d = Cfg[key]
	if not d or d.Asset == "" then
		return nil
	end
	local o: Opts = opts or {}
	local s = Instance.new("Sound")
	local vars = d.Variants
	s.SoundId = if vars and #vars > 0 then vars[rng:NextInteger(1, #vars)] else d.Asset
	s.Volume = d.Volume * (o.volume or 1)
	local j = d.PitchJitter or 0
	s.PlaybackSpeed = (d.Pitch or 1) * (o.pitch or 1) * (1 + rng:NextNumber(-j, j))
	s.SoundGroup = if MUSIC_KEYS[key] then Groups.Music else Groups.Sfx
	s.Parent = folder
	if d.Start then
		s.TimePosition = d.Start
	end
	s:Play()
	if d.Dur then -- v4: короткое окно из длинной записи, хвост гасим за 0.05 с
		task.delay(math.max(d.Dur - 0.05, 0.02), function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(0.05), { Volume = 0 }):Play()
				task.delay(0.06, function()
					if s.Parent then
						s:Destroy()
					end
				end)
			end
		end)
	end
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(12, function() -- страховка, если Ended не пришёл
		if s.Parent then
			s:Destroy()
		end
	end)
	return s
end

-- ── CLAIM (fix-1119 19.11) ───────────────────────────────────────────────────────────────────────────────
-- UI calls Sfx.Claim(kind) on the press of an active CLAIM (ui/util/ClaimSfx) → «ding» at once. The server reply
-- (ShopReply / PlaytimeChanged) only plays it when no press was heard within CLAIM_WINDOW s (other paths, old UI).
local CLAIM_WINDOW = 6 -- s
local CLAIM_DEBOUNCE = 0.5 -- s: double tap = one «ding»
local claimAt: { [string]: number } = {}
function Sfx.Claim(kind: string)
	local now = os.clock()
	local last = claimAt[kind]
	claimAt[kind] = now
	if last and now - last < CLAIM_DEBOUNCE then
		return
	end
	Sfx.Play("RewardClaim")
end
local function claimFallback(kind: string)
	local last = claimAt[kind]
	if last and os.clock() - last < CLAIM_WINDOW then
		claimAt[kind] = nil -- the press was heard: the reply is silent
		return
	end
	Sfx.Play("RewardClaim")
end

-- preload every SfxConfig sound once (also with SkipLoading / before the loading screen got to the sounds) → the first
-- CLAIM / roulette sound has no download delay
local function preloadAll()
	local list: { Instance } = {}
	local seen: { [string]: boolean } = {}
	local function add(sid: any)
		if type(sid) == "string" and sid ~= "" and not seen[sid] then
			seen[sid] = true
			local s = Instance.new("Sound")
			s.SoundId = sid
			table.insert(list, s)
		end
	end
	for _, d in Cfg :: any do
		if type(d) == "table" then
			add(d.Asset)
			if type(d.Variants) == "table" then
				for _, v in d.Variants do
					add(v)
				end
			end
		end
	end
	-- the UI sounds first (they must be instant), the rest after
	table.sort(list, function(a, b)
		local ka = string.find((a :: Sound).SoundId, "74417157313184", 1, true) ~= nil
		local kb = string.find((b :: Sound).SoundId, "74417157313184", 1, true) ~= nil
		return ka and not kb
	end)
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
	for _, s in list do
		s:Destroy()
	end
end

-- ── толпа (v6 crowd, GDD «Правки 10.11 18:24» п.3) ──────────────────────────────────────────────────────
-- Уровень по множителю банка: ×2–3 → 1 (гул), ×4–6 → 2 (аплодисменты), ×7–9 → 3 (овация + свист), ×10+ или Uber в серии → 4.
-- Не чаще раза в CrowdCooldown с; музыка приглушается на ~0.5 с (Music.Duck). Хвост длинных записей режется по Max.
Sfx.CrowdCooldown = 2.0
Sfx.CrowdDelay = 0.25 -- после стомпа/BANKED-стингера, чтобы не слипалось
local CROWD_DUCK = { 0.78, 0.72, 0.64, 0.55 }
local lastCrowd = -10

function Sfx.CrowdTier(mult: number, uber: boolean): number
	if uber or mult >= 10 then
		return 4
	elseif mult >= 7 then
		return 3
	elseif mult >= 4 then
		return 2
	elseif mult >= 2 then
		return 1
	end
	return 0
end

local function playCrowdKey(key: string, volume: number?)
	local s = Sfx.Play(key, { volume = volume })
	local max = Cfg[key] and Cfg[key].Max
	if s and max then
		task.delay(max, function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
				task.delay(0.85, function()
					if s.Parent then
						s:Stop()
						s:Destroy()
					end
				end)
			end
		end)
	end
end

-- tier 1..4; returns true если сыграли
function Sfx.Crowd(tier: number): boolean
	local now = os.clock()
	if tier < 1 or now - lastCrowd < Sfx.CrowdCooldown then
		return false
	end
	lastCrowd = now
	Music.Duck(CROWD_DUCK[math.min(tier, 4)], 0.2)
	task.delay(Sfx.CrowdDelay, function()
		playCrowdKey("Crowd" .. tostring(tier))
		if tier >= 3 then
			playCrowdKey("CrowdWhistle", if tier == 4 then 1 else 0.8)
		end
	end)
	return true
end

-- «ооох» на эффектный крах: тихо, тот же общий кулдаун
function Sfx.CrowdOoh(): boolean
	local now = os.clock()
	if now - lastCrowd < Sfx.CrowdCooldown then
		return false
	end
	lastCrowd = now
	task.delay(0.35, function()
		playCrowdKey("CrowdOoh")
	end)
	return true
end

export type Loop = { Sound: Sound, Base: number, Level: number, Target: number }
local loops: { [string]: Loop } = {}

-- Петля: громкость плавно идёт к level (0..1+), при 0 звук на паузе.
function Sfx.SetLoop(key: string, level: number)
	local l = loops[key]
	if not l then
		local d = Cfg[key]
		if not d or d.Asset == "" then
			return
		end
		local s = Instance.new("Sound")
		s.SoundId = d.Asset
		s.Looped = true
		s.Volume = 0
		s.PlaybackSpeed = d.Pitch or 1
		s.SoundGroup = Groups.Sfx
		s.Parent = folder
		l = { Sound = s, Base = d.Volume, Level = 0, Target = 0 }
		loops[key] = l
	end
	(l :: Loop).Target = level
end

local function stepLoops(dt: number)
	for _, l in loops do
		l.Level += math.clamp(l.Target - l.Level, -6 * dt, 4 * dt)
		l.Sound.Volume = l.Base * l.Level
		if l.Level > 0.005 and not l.Sound.IsPlaying then
			l.Sound:Play()
		elseif l.Level <= 0.005 and l.Target == 0 and l.Sound.IsPlaying then
			l.Sound:Pause()
		end
	end
end

-- ── подключение ─────────────────────────────────────────────────────────────────────────────────────────
local function on(sig: any, fn: (...any) -> ())
	if type(sig) == "table" and sig.Connect then
		sig:Connect(fn)
	end
end

local Probe = require(script.Parent.Probe)
local boneKey, surfaceKey, heightOf = Probe.BoneKey, Probe.SurfaceKey, Probe.HeightOf

function Sfx.Start(Ride: any, Run: any)
	task.spawn(preloadAll)
	folder.Parent = SoundService
	local char: Model? = nil
	local airborne, airT, hAcc, lastTrickWhoosh = false, 0, 0, 0
	local ringSeen, ringsThisAir, tweakDone = false, 0, false
	local crashing, crashT, impactCd = false, 0, 0
	local lastVel: Vector3? = nil
	local uberInChain = false -- Uber был в текущей серии → банк = овация максимального уровня

	local function bindChar(c: Model)
		char = c
		c:GetAttributeChangedSignal("Trick"):Connect(function()
			local t = c:GetAttribute("Trick")
			if not ringSeen and airborne and type(t) == "string" and t ~= "" and os.clock() - lastTrickWhoosh > 0.12 then
				lastTrickWhoosh = os.clock()
				Sfx.Play("Spin")
			end
		end)
		c:GetAttributeChangedSignal("Tweak"):Connect(function()
			local k = c:GetAttribute("Tweak")
			if type(k) ~= "number" or k <= 0.05 then
				tweakDone = false
			elseif k >= 0.8 and not tweakDone then
				tweakDone = true
				Sfx.Play("Tweak")
			end
		end)
	end
	if player.Character then
		bindChar(player.Character)
	end
	player.CharacterAdded:Connect(bindChar)

	on(Ride and Ride.Event, function(kind: string, value: any)
		if kind == "Pop" then
			local charge = if type(value) == "number" then math.clamp(value, 0, 1) else 0.5
			Sfx.Play("Ollie", { volume = 0.7 + 0.3 * charge, pitch = 1.05 - 0.1 * charge })
		elseif kind == "Grab" then
			Sfx.Play("Grab")
			Sfx.Play("GrabRustle")
		elseif kind == "SpinRing" then -- v5: каждые 180°
			ringSeen = true
			ringsThisAir += 1
			Sfx.Play("Spin", { pitch = 1 + math.min(ringsThisAir - 1, 6) * 0.05, volume = 0.85 })
		elseif kind == "UberStart" then
			uberInChain = true
			Sfx.Play("Uber")
			Sfx.Play("Boost", { volume = 0.6, pitch = 1.1 })
			Sfx.Play("MusicHit", { volume = 0.8, pitch = 0.9 })
			Music.Uber()
		elseif kind == "Landed" then
			local q = if type(value) == "table" then value.quality else value
			if q == "Clean" then
				Sfx.Play("LandClean")
				Sfx.Play("MusicHit")
			else
				Sfx.Play("LandSloppy")
			end
			Music.Landed(if q == "Clean" then "Clean" else "Sloppy")
		elseif kind == "GrindStart" then
			Sfx.Play("GrindStart")
			Sfx.SetLoop("GrindLoop", 1)
		elseif kind == "GrindEnd" then
			Sfx.SetLoop("GrindLoop", 0)
		elseif kind == "RailBounce" then
			Sfx.Play("GrindStart", { volume = 0.6, pitch = 1.15 })
		elseif kind == "BoostToggle" then
			Music.SetBoost(value == true)
			if value == true then
				Sfx.Play("Boost")
				Sfx.Play("BoostRiser")
			end
		end
	end)

	on(Ride and Ride.Trick, function(tr: any)
		if type(tr) == "table" and tr.kind == "Air" then
			local key = Sfx.ExclaimKey(tonumber(tr.points) or 0)
			if key then
				task.delay(0.12, function() -- после стомпа посадки
					Sfx.Play(key)
				end)
			end
			return
		end
		if type(tr) ~= "table" or tr.kind ~= "Bonus" then
			return
		end
		local name = string.upper(tostring(tr.name))
		Sfx.Play(if string.find(name, "NEAR") then "NearMiss" else "TrickBonus")
	end)

	local uberReady = false
	on(Ride and Ride.HypeChanged, function(h: any)
		local r = type(h) == "table" and h.uberReady == true
		if r and not uberReady then
			Sfx.Play("UberReady")
		end
		uberReady = r
	end)

	on(Ride and Ride.Crashed, function(info: any)
		local speed = if type(info) == "table" then tonumber(info.speed) or 60 else 60
		local k = math.clamp(speed / 120, 0.4, 1.2)
		Music.Crash()
		uberInChain = false
		local lostPts = if type(info) == "table" then tonumber(info.comboLost) or 0 else 0
		if speed >= 70 or lostPts >= 500 then
			Sfx.CrowdOoh()
		end
		Sfx.Play("Scratch")
		Sfx.Play("CrashBurst", { volume = k })
		Sfx.Play("BodyFall", { volume = k })
		Sfx.SetLoop("GrindLoop", 0)
		Sfx.SetLoop("AirRush", 0)
		airborne, crashing, crashT, lastVel = false, true, 0, nil
	end)

	on(Run.BoneBroken, function(info: any)
		local name = if type(info) == "table" then tostring(info.name or info.bone or "") else ""
		Sfx.Play(boneKey(name))
	end)
	on(Run.ComboBanked, function(bank: any)
		local mult = if type(bank) == "table" then tonumber(bank.multiplier) or 1 else 1
		Sfx.Play("ComboBanked", { pitch = 1 + math.min(mult, 10) * 0.02 }) -- длиннее серия — чуть выше
		Sfx.Play("Pickup", { pitch = 1.2 })
		Sfx.Crowd(Sfx.CrowdTier(mult, uberInChain))
		uberInChain = false
	end)
	on(Run.ComboLost, function()
		uberInChain = false
		Sfx.Play("ComboLost")
	end)
	on(Run.PickupTaken, function()
		Sfx.Play("Pickup")
	end)
	on(Run.Store and Run.Store.ShopReply, function(r: any)
		if type(r) ~= "table" then
			return
		end
		if r.ok and (r.action == "ClaimDaily" or r.action == "Group") then
			claimFallback(r.action) -- fix-1119: the «ding» already played on the CLAIM press (ui/util/ClaimSfx)
		end
		if r.ok and (r.action == "BuyBoard" or r.action == "UnlockZone" or r.action == "UnlockStart" or r.action == "Robux") then
			Sfx.Play("Purchase")
			if r.action == "Robux" then
				Sfx.Play("ConfettiPop") -- confetti-port 14.11: AnimeTycoon purchase + confetti_pop (confetti — ui/UiRoot)
			end
		elseif r.ok == false and r.error == "NoCash" then
			Sfx.Play("PurchaseFail")
		end
	end)
	on(Run.PhaseChanged, function(p: string)
		if p ~= "Crashed" then
			crashing = false
		end
	end)

	-- sfx-rewards 19.11: CLAIM награды за время — PlaytimeState приходит и по таймеру, поэтому звук только когда
	-- число забранных слотов выросло (первый снимок — базовый, без звука).
	task.spawn(function()
		local prog = script.Parent.Parent:WaitForChild("Progression", 10)
		local ok, P = pcall(require, prog)
		if not ok or not P or not P.PlaytimeChanged then
			return
		end
		local last: number? = nil
		local function count(v: any): number
			return if type(v) == "table" and type(v.claimed) == "table" then #v.claimed else 0
		end
		local cur = P.Playtime and P.Playtime()
		if cur then
			last = count(cur)
		end
		P.PlaytimeChanged:Connect(function(v: any)
			local n = count(v)
			if last ~= nil and n > last then
				claimFallback("Playtime") -- fix-1119: normally already played on the CLAIM press
			end
			last = n
		end)
	end)

	-- UI-клики: любая кнопка в PlayerGui
	local gui = player:WaitForChild("PlayerGui")
	local function hook(d: Instance)
		if d:IsA("GuiButton") and not d:GetAttribute("NoClickSfx") then
			d.Activated:Connect(function()
				Sfx.Play("UiClick")
			end)
		end
	end
	for _, d in gui:GetDescendants() do
		hook(d)
	end
	gui.DescendantAdded:Connect(hook)

	RunService.Heartbeat:Connect(function(dt: number)
		stepLoops(dt)
		local c = char
		if not c then
			return
		end
		local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- полёт: свист по высоте + фильтр музыки
		local isAir = c:GetAttribute("Airborne") == true and c:GetAttribute("RideActive") ~= false and not crashing
		if isAir ~= airborne then
			airborne = isAir
			airT = 0
			ringsThisAir = 0
			Music.SetAir(isAir)
			if not isAir then
				Sfx.SetLoop("AirRush", 0)
				Music.SetHeight(0)
			end
		end
		if airborne and root then
			airT += dt
			hAcc += dt
			if hAcc >= 0.1 then
				hAcc = 0
				local h = heightOf(c, root)
				Music.SetHeight(h)
				local lvl = math.clamp(h / Sfx.AirRushMaxHeight, 0, 1) * math.clamp(airT / 0.6, 0, 1)
				Sfx.SetLoop("AirRush", 0.25 + 0.95 * lvl)
			end
		end
		-- крах: удары тела
		if crashing then
			crashT += dt
			impactCd -= dt
			local torso = (c:FindFirstChild("UpperTorso") or root) :: BasePart?
			if torso and crashT > 0.15 and crashT < 9 then
				local v = torso.AssemblyLinearVelocity
				if lastVel then
					local dv = (v - lastVel).Magnitude
					if dv >= Sfx.ImpactDv and impactCd <= 0 then
						impactCd = Sfx.ImpactCooldown
						Sfx.Play(surfaceKey(c, torso.Position), { volume = math.clamp(dv / 70, 0.35, 1.2) })
					end
				end
				lastVel = v
			end
		end
	end)
end

return Sfx
