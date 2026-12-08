--!strict
-- Sfx (sound v2): проигрыватель звуков из SfxConfig (2D для своего игрока: вариации Variants + случайный pitch,
-- петли с плавной громкостью) и подключение к событиям игры. Чужие файлы не трогаем — только их сигналы/атрибуты:
--   Ride.Event: Pop (ollie) · Grab · UberStart · Landed{quality} · GrindStart/GrindEnd · RailBounce · BoostToggle
--   Ride.Trick{kind="Bonus"} (NEAR MISS / прочие бонусы) · Ride.HypeChanged{uberReady} (если есть) · атрибуты
--   персонажа Airborne (свист по высоте) и Trick (whoosh на каждом приросте вращения) · Ride.Crashed
--   RunClient: BoneBroken · ComboBanked · ComboLost · PickupTaken · Store.ShopReply · PhaseChanged (удары тела в крахе)
--   UI: любой GuiButton.Activated в PlayerGui → клик (ui-файлы не трогаем).
-- Удары тела о снег/дерево/камень в рэгдолле считаем сами: скачок скорости торса ≥ ImpactDv → луч → материал.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cfg = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SfxConfig"))
local Groups = require(script.Parent.Groups)
local Music = require(script.Parent.Music)

local Sfx = {}
Sfx.ImpactDv = 26 -- studs/s: скачок скорости торса = удар
Sfx.ImpactCooldown = 0.14
Sfx.AirRushMaxHeight = 45 -- studs: на этой высоте свист в полную силу
local MUSIC_KEYS = { MusicHit = true, ComboBanked = true, ComboLost = true, Scratch = true }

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
	s:Play()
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
	folder.Parent = SoundService
	local char: Model? = nil
	local airborne, airT, hAcc, lastTrickWhoosh = false, 0, 0, 0
	local crashing, crashT, impactCd = false, 0, 0
	local lastVel: Vector3? = nil

	local function bindChar(c: Model)
		char = c
		c:GetAttributeChangedSignal("Trick"):Connect(function()
			local t = c:GetAttribute("Trick")
			if airborne and type(t) == "string" and t ~= "" and os.clock() - lastTrickWhoosh > 0.12 then
				lastTrickWhoosh = os.clock()
				Sfx.Play("Spin")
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
		elseif kind == "UberStart" then
			Sfx.Play("Uber")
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
	end)
	on(Run.ComboLost, function()
		Sfx.Play("ComboLost")
	end)
	on(Run.PickupTaken, function()
		Sfx.Play("Pickup")
	end)
	on(Run.Store and Run.Store.ShopReply, function(r: any)
		if type(r) ~= "table" then
			return
		end
		if r.ok and (r.action == "BuyBoard" or r.action == "UnlockZone" or r.action == "Robux") then
			Sfx.Play("Purchase")
		elseif r.ok == false and r.error == "NoCash" then
			Sfx.Play("PurchaseFail")
		end
	end)
	on(Run.PhaseChanged, function(p: string)
		if p ~= "Crashed" then
			crashing = false
		end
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
