--!nonstrict
-- ItemClient (client): shot button (KartInput.Fire) → UseItem("Forward"), start-boost timing on GO, hit feel
-- (game feel 04.11: own shot predicted in the press frame — ShotPredict; hit tick / kill ding + white flash), card knock effects on the own kart
-- (remote Knock → CombatMotion), match events → Hud + CameraDirector.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local Fx = require(Shared.Fx)
local Motion = require(Shared.CombatMotion)
local Client = script.Parent
local KartInput = require(Client:WaitForChild("KartInput"))
local KartCamera = require(Client:WaitForChild("KartCamera"))
local CameraDirector = require(script.CameraDirector)
local WorldFx = require(script.WorldFx)
local TargetLock = require(script.TargetLock)
local ShotPredict = require(script.ShotPredict)

local ItemClient = {}
local player = Players.LocalPlayer
-- network: Zap (net.zap). UseItem C→S; Hit / Feed / ItemRoll / Knock / RoundState S→C.
local Net = require(script.Parent:WaitForChild("net"):WaitForChild("NetClient"))
local F = Config.Feel
local M = Config.Match

local Hud = nil
local gasSince: number? = nil
local goAt: number? = nil
local boostSent = false

local function myKart(): Model?
	local f = workspace:FindFirstChild("Karts")
	return f and f:FindFirstChild(tostring(player.UserId))
end

local function displayName(kartName: string?): string
	local f = workspace:FindFirstChild("Karts")
	local k = kartName and f and f:FindFirstChild(kartName)
	return k and (k:GetAttribute("DisplayName") or k.Name) or (kartName or "?")
end

-- Hit feel (game feel 04.11). Numbers here so they can be tuned without touching the logic.
-- Sounds: only Assets.Sfx that already exist (nothing uploaded). 2D, the shooter only.
local HIT = {
	MinGap = 0.05, -- s: Spirit Wave ticks / shotgun pellets on one frame make one tick, not a buzz
	ComboWindow = 0.6, -- s: hits closer than this raise the tick pitch (a burst "climbs")
	ComboStep = 0.06, ComboMax = 0.42, -- pitch added per hit in a row / cap
	Tick = { { "RouletteTick", 1.55, 0.9, 0.2 }, { "HitConfirm", 2.15, 0.55, 0.35 } }, -- {sfx, pitch, volume, maxLen}
	Kill = { { "HitConfirm", 1.0, 1.1, 0.8 }, { "CoinPickup", 1.35, 0.9, 0.9 }, { "KartBump", 0.6, 0.55, 0.5 } },
	FlashTime = 0.08, -- s: white flash on the car that was hit (everyone sees it)
	BufferTime = 0.2, -- s: a press during the card roulette fires when the card lands (input buffer)
}
local sfxFolder = ReplicatedStorage:WaitForChild("Assets"):FindFirstChild("Sfx")

local function play2D(name: string, pitch: number, volume: number, maxLen: number)
	local src = sfxFolder and sfxFolder:FindFirstChild(name)
	if not (src and src:IsA("Sound")) then
		return
	end
	local s = src:Clone()
	s.PlaybackSpeed = pitch * (0.97 + math.random() * 0.06)
	s.Volume = volume
	s.Looped = false
	local g = SoundService:FindFirstChild("SFX")
	if g and g:IsA("SoundGroup") then
		s.SoundGroup = g
	end
	s.Parent = SoundService
	s:Play()
	task.delay(maxLen, function()
		s:Destroy()
	end)
end

local lastTick, combo, lastComboAt = 0, 0, 0
local function hitSound(kill: boolean)
	local now = os.clock()
	if kill then
		for _, l in HIT.Kill do
			play2D(l[1], l[2], l[3], l[4])
		end
		lastTick = now
		return
	end
	if now - lastTick < HIT.MinGap then
		return
	end
	combo = (now - lastComboAt < HIT.ComboWindow) and math.min(combo + HIT.ComboStep, HIT.ComboMax) or 0
	lastTick, lastComboAt = now, now
	for _, l in HIT.Tick do
		play2D(l[1], l[2] + combo, l[3], l[4])
	end
end

-- crisp white flash on the hit car: one reused Highlight per kart (Roblox caps live Highlights at 31)
local flashes = setmetatable({}, { __mode = "k" })
local function hitFlash(kart: Model?)
	local c = kart and kart:FindFirstChild("Chassis")
	if not c then
		return
	end
	local f = flashes[kart]
	if not (f and f.hl.Parent) then
		local hl = Instance.new("Highlight")
		hl.Name = "FxHitFlash"
		hl.FillColor = Color3.new(1, 1, 1)
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.FillTransparency = 0.05
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = kart:FindFirstChild("Visual") or kart
		hl.Enabled = false
		hl.Parent = c
		f = { hl = hl, token = 0 }
		flashes[kart] = f
	end
	f.token += 1
	local token = f.token
	f.hl.Enabled = true
	task.delay(HIT.FlashTime, function()
		if f.token == token then
			f.hl.Enabled = false
		end
	end)
end

local function onHit(data)
	if type(data) ~= "table" then
		return
	end
	local me = tostring(player.UserId)
	local amount = tonumber(data.Amount) or 0
	if data.Shield ~= true and (amount > 0 or data.Out) then
		local f = workspace:FindFirstChild("Karts")
		hitFlash(f and f:FindFirstChild(tostring(data.Victim)))
	end
	if data.Victim == me then
		CameraDirector.LastAttacker = data.Attacker
		-- v5 coder-kart (Daniil 04.11 «камера отдаляется при попадании»): no freeze frame / FOV kick / trauma,
		-- only a tiny jolt (KartCamera.Jolt ≤0.15 studs, 0.12 s) when a real hit lands on me
		if data.Shield ~= true then
			KartCamera.Jolt()
		end
		Hud.Hurt(data.Shield == true)
		if data.Out then
			Hud.KnockedOut(displayName(data.Attacker), data.Card)
		end
	elseif data.Attacker == me then
		if data.Out then
			KartCamera.Jolt() -- v5 coder-kart: my kill = the tiny jolt; no freeze frame / FOV kick / trauma
		end
		if data.Shield ~= true then
			hitSound(data.Out == true) -- game feel 04.11: "tick" per confirmed hit (pitch climbs in a burst), "ding" on a kill
		end
		Hud.HitConfirm(displayName(data.Victim), data.Out == true, amount, data.Shield == true)
	end
end

local function onRound(state: string, data)
	if state == "Count" then
		Hud.Countdown(data)
		return
	end
	CameraDirector.SetPhase(state, data)
	if state == "Intro" then
		gasSince, goAt, boostSent = nil, nil, false
		CameraDirector.LastAttacker = nil
		Hud.Flash("KART ARENA", Color3.fromRGB(255, 230, 60), 1.4)
	elseif state == "Play" then
		Hud.Countdown(0)
		goAt = os.clock()
	elseif state == "Podium" then
		Hud.Podium(type(data) == "table" and data.Top or {}, (type(data) == "table" and data.Time) or M.PodiumTime)
	end
end

-- Gas held at most StartBoostEarly before GO (or pressed up to StartBoostLate after) = start boost.
local function startBoostStep()
	local phase = workspace:GetAttribute("MatchPhase")
	local thr = KartInput.Get()
	local held = thr > 0.5
	if phase == "Countdown" then
		if held and not gasSince then
			gasSince = os.clock()
		elseif not held then
			gasSince = nil
		end
	elseif phase == "Play" and goAt and not boostSent then
		local now = os.clock()
		local ok = false
		if gasSince and goAt - gasSince <= M.StartBoostEarly and held then
			ok = true
		elseif not gasSince and held and now - goAt <= M.StartBoostLate then
			ok = true
		end
		if ok then
			boostSent = true
			-- v3: no start boost (Daniil 03.11)
			-- (popup removed)
		elseif now - goAt > M.StartBoostLate or (gasSince and goAt - gasSince > M.StartBoostEarly) then
			boostSent = true -- missed (too early or too late)
		end
	end
end

function ItemClient.Start(hud)
	Hud = hud
	Fx.ShakeHook = function(_amount: number) end -- v5 coder-kart: Fx shakes (explosions, shots nearby) don't move the camera
	Fx.HitConfirmSound = false -- the shooter's hit / kill sounds are hitSound below (no double ping)
	ShotPredict.Start()
	-- game feel 04.11: the shot is sent AND drawn in the frame of the press (ShotPredict), not one round trip later
	local buffered = 0
	local function shoot(kart: Model): boolean
		local card = kart:GetAttribute("Card") or ""
		if card == "" or kart:GetAttribute("Dead") == true then
			return false
		end
		local aim = TargetLock.Current()
		Net.UseItem.Fire({ action = "Forward", target = aim }) -- v7: the lock frame's car (server re-checks it)
		ShotPredict.Try(kart, card, aim)
		return true
	end
	local watchedKart: Model? = nil
	local function watch(kart: Model)
		if watchedKart == kart then
			return
		end
		watchedKart = kart
		kart:GetAttributeChangedSignal("Card"):Connect(function()
			if os.clock() - buffered <= HIT.BufferTime and (kart:GetAttribute("Card") or "") ~= "" then
				buffered = 0
				shoot(kart)
			end
		end)
	end
	-- the single shot button (LMB / Space / gamepad / touch); KartInput swallows double presses
	KartInput.Fire.Event:Connect(function()
		local kart = myKart()
		if not kart then
			return
		end
		watch(kart)
		if not shoot(kart) and kart:GetAttribute("CardRolling") == true then
			buffered = os.clock() -- pressed just before the roulette landed: fire when the card arrives
		end
	end)
	-- Zap structs → the old tables / arguments the HUD and camera code read
	Net.Hit.On(function(v)
		onHit({ Victim = v.victim, Attacker = v.attacker, Card = v.card, Amount = v.amount, Pos = v.pos, Out = v.out,
			Shield = v.shield or nil })
	end)
	Net.Feed.On(function(v)
		local data = nil
		if v.victim or v.killer or v.boss or v.card then
			data = { Killer = v.killer, Victim = v.victim, Card = v.card, Boss = v.boss }
		end
		Hud.Feed(v.text, data)
	end)
	Net.ItemRoll.On(function(card)
		Hud.Roll(card)
		if Fx.ItemRoll then
			Fx.ItemRoll(card)
		end
	end)
	Net.Knock.On(function(v)
		local kart = myKart()
		if kart then
			Motion.Apply(kart:FindFirstChild("Chassis"), v.kind, { Height = v.height, Side = v.side,
				Target = v.target or v.targetPos, Time = v.time, Speed = v.speed, Mul = v.mul })
		end
	end)
	Net.RoundState.On(function(v)
		if v.phase == "Count" then
			onRound("Count", v.count)
			return
		end
		local top = nil
		if v.top then
			top = {}
			for i, e in v.top do
				top[i] = { Kart = e.kart, Name = e.name, Kills = e.kills, Coins = e.coins, Car = e.car }
			end
		end
		onRound(v.phase, { Time = v.time, From = v.from, GoTime = v.goTime, EndsAt = v.endsAt, Top = top,
			Kart = v.kart, Name = v.name })
	end)
	CameraDirector.Start(KartCamera, Hud)
	WorldFx.Start()
	TargetLock.Start()
	RunService.RenderStepped:Connect(startBoostStep)
end

return ItemClient
