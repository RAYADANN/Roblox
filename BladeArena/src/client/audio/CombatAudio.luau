--!strict
-- Звук боя/движения/матча BladeArena (sound v1). Подписан на сигналы CombatClient/MatchClient/Viewmodel.
-- Данные — shared/data/SoundDatabase (blade_*, ui_*). 2D — свои действия, 3D — чужие броски/попадания/втыкания.
-- Все play в pcall; битый assetId не роняет клиент. Лог: Logger.debug("CombatAudio", "play <id>").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local SoundDatabase = require(ReplicatedStorage.shared.data.SoundDatabase)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local SurfaceKind = require(ReplicatedStorage.shared.combat.SurfaceKind)
-- perf v4 28.11: голоса из пула (≤16 одновременных 3D, ≤24 2D) вместо Instance.new на каждое событие.
-- Studio-замер «до»: workspace.BA_PerfLegacy = true — старый путь (новый Sound на событие).
local SoundPool = require(script.Parent.SoundPool)

local CombatAudio = {}

local VARIANTS: { [string]: { string } } = {
	throw = { "blade_throw_1", "blade_throw_2", "blade_throw_3" },
	clink = { "blade_clink_1", "blade_clink_2" },
}

-- звук втыкания: бакет SurfaceKind → суффикс blade_stick_*; отдельного звука земли нет — глухой бетон
local STICK_SOUND: { [string]: string } = { metal = "metal", concrete = "concrete", wood = "wood", ground = "concrete", other = "other" }
local STEP_BY_MATERIAL: { [string]: string } = {
	Metal = "metal", DiamondPlate = "metal", CorrodedMetal = "metal", Foil = "metal",
	Wood = "wood", WoodPlanks = "wood",
}

local MAX_3D_DISTANCE = 140
local FADE = 0.08
local FOOT_STRIDE = 9 -- studs между шагами
local WALLRUN_STRIDE = 6
local LAND_MIN_AIR = 0.25

local rng = Random.new()
local lastVariant: { [string]: number } = {}
local lastHitAt = 0
local sfxGroup: SoundGroup
local uiGroup: SoundGroup
local started = false
local playCount = 0

-- Звуки попадания/убийства — в группу BladeHit (громкость Settings → Hit sounds; группу создаёт client/settings).
local HIT_IDS = { blade_hit = true, blade_hit_confirm = true, blade_kill_chime = true, blade_headshot = true }

local function groupFor(id: string): SoundGroup
	if HIT_IDS[id] then
		local g = SoundService:FindFirstChild("BladeHit")
		if g and g:IsA("SoundGroup") then
			return g
		end
	end
	return if string.sub(id, 1, 3) == "ui_" then uiGroup else sfxGroup
end

local function pick(listName: string): string
	local list = VARIANTS[listName]
	local n = #list
	local i = rng:NextInteger(1, n)
	if n > 1 and i == lastVariant[listName] then
		i = i % n + 1
	end
	lastVariant[listName] = i
	return list[i]
end

-- Daniil 01.12: в бою — только его звуки. Остальные (подобранные агентами) выключены здесь; вернуть — убрать из списка.
local MUTED: { [string]: boolean } = {
	blade_headshot = true, blade_streak_2 = true, blade_streak_3 = true, blade_kill_chime = true,
	blade_draw = true, blade_flip = true, blade_grab = true, blade_clink_1 = true, blade_clink_2 = true, blade_reload_end = true,
	blade_jump = true, blade_land = true, blade_wallrun_step = true, blade_respawn = true,
	ui_match_end = true, ui_vote_open = true, ui_vote_pick = true,
}

local function configure(sound: Sound, entry: SoundDatabase.SoundEntry, volumeScale: number, pitchScale: number)
	local pmin = entry.pitchMin or 1
	local pmax = entry.pitchMax or pmin
	sound.SoundId = entry.id
	sound.Volume = entry.volume * volumeScale
	sound.PlaybackSpeed = rng:NextNumber(pmin, pmax) * pitchScale
	sound.TimePosition = entry.start or 0
end

local function scheduleStop(sound: Sound, entry: SoundDatabase.SoundEntry)
	local length = entry.length
	if length then
		task.delay(math.max(0, length - FADE), function()
			if sound.Parent then
				TweenService:Create(sound, TweenInfo.new(FADE), { Volume = 0 }):Play()
			end
		end)
		task.delay(length, function()
			if sound.Parent then
				sound:Destroy()
			end
		end)
	else
		sound.Ended:Once(function()
			sound:Destroy()
		end)
		task.delay(6, function()
			if sound.Parent then
				sound:Destroy()
			end
		end)
	end
end

local function legacyPlayback(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("BA_PerfLegacy") == true
end

-- 2D: свой звук (HUD, свой бросок, подтверждения).
function CombatAudio.play2D(id: string, volumeScale: number?, pitchScale: number?)
	if MUTED[id] then
		return
	end
	local entry = SoundDatabase[id]
	if not entry or entry.id == "rbxassetid://0" then
		return
	end
	local ok, err = pcall(function()
		if not legacyPlayback() then
			SoundPool.play2D(SoundService, groupFor(id), entry.length, function(sound: Sound)
				configure(sound, entry, volumeScale or 1, pitchScale or 1)
			end)
			return
		end
		local sound = Instance.new("Sound")
		configure(sound, entry, volumeScale or 1, pitchScale or 1)
		sound.SoundGroup = groupFor(id)
		sound.Parent = SoundService
		sound:Play()
		scheduleStop(sound, entry)
	end)
	if ok then
		playCount += 1
		Logger.debug("CombatAudio", `2D {id}`)
	else
		Logger.warn("CombatAudio", `play2D failed {id}: {err}`)
	end
end

-- 3D: чужой звук в мире (Attachment на Terrain, инвертированно-сужающееся затухание).
function CombatAudio.play3D(id: string, position: Vector3, volumeScale: number?, pitchScale: number?)
	if MUTED[id] then
		return
	end
	local entry = SoundDatabase[id]
	if not entry or entry.id == "rbxassetid://0" then
		return
	end
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - position).Magnitude > MAX_3D_DISTANCE * 1.5 then
		return
	end
	local ok, err = pcall(function()
		if not legacyPlayback() then
			local dist = if cam then (cam.CFrame.Position - position).Magnitude else 0
			SoundPool.play3D(workspace.Terrain, position, dist, groupFor(id), entry.length, function(sound: Sound)
				configure(sound, entry, volumeScale or 1, pitchScale or 1)
				sound.RollOffMode = Enum.RollOffMode.InverseTapered
				sound.RollOffMinDistance = 8
				sound.RollOffMaxDistance = MAX_3D_DISTANCE
			end)
			return
		end
		local att = Instance.new("Attachment")
		att.WorldPosition = position
		att.Parent = workspace.Terrain
		local sound = Instance.new("Sound")
		configure(sound, entry, volumeScale or 1, pitchScale or 1)
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 8
		sound.RollOffMaxDistance = MAX_3D_DISTANCE
		sound.SoundGroup = groupFor(id)
		sound.Parent = att
		sound:Play()
		scheduleStop(sound, entry)
		task.delay((entry.length or 6) + 0.2, function()
			att:Destroy()
		end)
	end)
	if ok then
		playCount += 1
		Logger.debug("CombatAudio", `3D {id}`)
	else
		Logger.warn("CombatAudio", `play3D failed {id}: {err}`)
	end
end

function CombatAudio.getPlayCount(): number
	return playCount
end

local function localCharacter(): Model?
	return Players.LocalPlayer.Character
end

local function isLocal(model: Model?): boolean
	return model ~= nil and model == Players.LocalPlayer.Character
end

local function modelPosition(model: Model?): Vector3?
	if not model then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

-- ── Бой ─────────────────────────────────────────────────────────────

local function bindCombat()
	local CombatClient = require(script.Parent.Parent.combat.CombatClient)

	CombatClient.Thrown:Connect(function()
		CombatAudio.play2D(pick("throw"), 1)
	end)
	CombatClient.RemoteThrown:Connect(function(shooter: Model)
		if isLocal(shooter) then
			return
		end
		local pos = modelPosition(shooter)
		if pos then
			CombatAudio.play3D(pick("throw"), pos, 0.8)
		end
	end)
	CombatClient.ReloadStart:Connect(function()
		CombatAudio.play2D("blade_grab", 0.8)
	end)
	CombatClient.ReloadEnd:Connect(function()
		CombatAudio.play2D("blade_reload_end", 1)
	end)
	-- coder-hitreg 30.11: звук попадания — по подтверждению сервера (Hit mine), не по HitPredicted (id звуков не менялись)
	CombatClient.Hit:Connect(function(victim: Model, position: Vector3, mine: boolean)
		if mine then
			if os.clock() - lastHitAt > 0.3 then
				CombatAudio.play2D("blade_hit_confirm", 1) -- Daniil Hit sound (blade_hit = тот же звук — не дублируем слоем)
			end
			lastHitAt = 0
			return
		end
		if isLocal(victim) then
			CombatAudio.play2D("blade_hit", 0.9, 0.9) -- в меня попали
		else
			CombatAudio.play3D("blade_hit", position, 0.8)
		end
	end)
	CombatClient.Stuck:Connect(function(part, material: string, position: Vector3, _normal, mine: boolean)
		local kind = SurfaceKind.resolve(part, material)
		local bucket = STICK_SOUND[kind] or "other"
		Logger.debug("CombatAudio", `stick {material} -> {kind} ({bucket})`) -- dev-флаг BA_DevLogs
		CombatAudio.play3D("blade_stick_" .. bucket, position, if mine then 1 else 0.8)
	end)
	CombatClient.Kill:Connect(function(killer: Model?, victim: Model?, _kn, _vn, streak: number, _knifeId, _coins, headshot: boolean?)
		if isLocal(killer) then
			CombatAudio.play2D("blade_kill", 1)
			-- Daniil: на убийстве только его MoneyCollect and Kill sound; старый blade_kill_chime отключён
			if headshot then
				CombatAudio.play2D("blade_headshot", 1)
			end
			if streak == 2 then
				task.delay(0.12, CombatAudio.play2D, "blade_streak_2")
			elseif streak >= 3 then
				task.delay(0.12, CombatAudio.play2D, "blade_streak_3")
			end
		elseif isLocal(victim) then
			CombatAudio.play2D("blade_death", 1)
		else
			local pos = modelPosition(victim)
			if pos then
				CombatAudio.play3D("blade_death", pos, 0.6)
			end
		end
	end)
end

-- События анимаций рук: release (звук даёт Thrown), knife_in_hand, clink, flip, plant, grab.
local function bindViewmodel()
	local Viewmodel = require(script.Parent.Parent.viewmodel.Viewmodel)
	Viewmodel.onAnimEvent(function(name: string, _hand: string?, _clip: string)
		if name == "knife_in_hand" then
			CombatAudio.play2D("blade_draw")
		elseif name == "clink" then
			CombatAudio.play2D(pick("clink"))
		elseif name == "flip" then
			CombatAudio.play2D("blade_flip")
		elseif name == "grab" or name == "plant" then
			CombatAudio.play2D("blade_grab")
		end
	end)
end

-- ── Движение ────────────────────────────────────────────────────────

local function bindMovement()
	local player = Players.LocalPlayer
	-- Daniil: blade_slide_loop теперь ОДИНОЧНЫЙ рывок (Side Dash) в начале слайда, лупа нет.
	local stepAccum = 0
	local airTime = 0
	local prevState = "Run"

	RunService.Heartbeat:Connect(function(dt: number)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then
			return
		end
		local state = char:GetAttribute("MoveState") or "Run"
		local speed = char:GetAttribute("Speed") or 0

		if state ~= prevState then
			if state == "Air" and prevState ~= "WallRun" and prevState ~= "Vault" and prevState ~= "Climb" then
				CombatAudio.play2D("blade_jump")
			end
			if prevState == "Air" and state ~= "Air" and airTime >= LAND_MIN_AIR then
				CombatAudio.play2D("blade_land", math.clamp(airTime / 0.8, 0.5, 1.2))
			end
			if state == "Slide" then
				CombatAudio.play2D("blade_slide_loop")
			end
			prevState = state
			stepAccum = 0
		end

		if state == "Air" then
			airTime += dt
		else
			airTime = 0
		end

		if state == "Run" and speed > 3 then
			stepAccum += speed * dt
			if stepAccum >= FOOT_STRIDE then
				stepAccum -= FOOT_STRIDE
				local mat = STEP_BY_MATERIAL[hum.FloorMaterial.Name] or "concrete"
				CombatAudio.play2D("blade_step_" .. mat, math.clamp(speed / 26, 0.5, 1.1))
			end
		elseif state == "WallRun" then
			stepAccum += math.max(speed, 12) * dt
			if stepAccum >= WALLRUN_STRIDE then
				stepAccum -= WALLRUN_STRIDE
				CombatAudio.play2D("blade_wallrun_step")
			end
		end
	end)

	player.CharacterAdded:Connect(function()
		prevState = "Run"
		airTime = 0
		stepAccum = 0
		task.delay(0.25, CombatAudio.play2D, "blade_respawn")
	end)
end

-- ── Матч / UI ───────────────────────────────────────────────────────

local function bindMatch()
	local MatchClient = require(script.Parent.Parent.match.MatchClient)
	local lastSecond = -1

	MatchClient.MatchEnded:Connect(function()
		CombatAudio.play2D("ui_match_end")
	end)
	MatchClient.VoteStarted:Connect(function()
		CombatAudio.play2D("ui_vote_open")
	end)
	MatchClient.VoteUpdated:Connect(function(_counts, yourVote: number?)
		if yourVote then
			CombatAudio.play2D("ui_vote_pick")
		end
	end)
	MatchClient.StateChanged:Connect(function()
		lastSecond = -1
	end)

	-- Daniil: звук повышения уровня (QuestClient.LevelUp — рулетка уровня; очередь подряд идущих — не чаще 1,6 с)
	local okQ, QuestClient = pcall(function()
		return require(script.Parent.Parent.quests.QuestClient)
	end)
	if okQ and QuestClient and QuestClient.LevelUp then
		local lastUp = -10
		QuestClient.LevelUp:Connect(function()
			if os.clock() - lastUp > 1.6 then
				lastUp = os.clock()
				CombatAudio.play2D("ui_level_up")
			end
		end)
	end

	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local s = MatchClient.getState()
		if not s or s.phase ~= "Playing" then
			return
		end
		local left = math.ceil(MatchClient.getTimeLeft())
		if left <= 10 and left >= 1 and left ~= lastSecond then
			lastSecond = left
			CombatAudio.play2D(if left <= 3 then "ui_tick_final" else "ui_tick")
		end
	end)
end

-- ── Музыка лобби (Daniil: Background lobby) ────────────────────────
-- Один Looped Sound в группе BladeMusic (Settings → Music = Master × Music). Играет только при InLobby = true;
-- вход в матч — фейд 1,5 с и пауза, возврат в лобби — фейд-ин с того же места.
local MUSIC_FADE_OUT = 1.5
local MUSIC_FADE_IN = 2.0

local function bindMusic()
	local player = Players.LocalPlayer
	local MatchConfig = require(ReplicatedStorage.shared.config.MatchConfig)
	local entry = SoundDatabase.music_lobby
	local group = SoundService:FindFirstChild("BladeMusic")
	if not group then
		group = Instance.new("SoundGroup")
		group.Name = "BladeMusic"
		group.Volume = 1
		group.Parent = SoundService
	end
	local music = Instance.new("Sound")
	music.Name = "LobbyMusic"
	music.SoundId = entry.id
	music.Looped = true
	music.Volume = 0
	music.SoundGroup = group :: SoundGroup
	music.Parent = SoundService
	local fadeTween: Tween? = nil
	local want = false

	local function fadeTo(volume: number, t: number, thenPause: boolean)
		if fadeTween then
			fadeTween:Cancel()
		end
		local tw = TweenService:Create(music, TweenInfo.new(t), { Volume = volume })
		fadeTween = tw
		tw.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed and thenPause and not want then
				music:Pause()
			end
		end)
		tw:Play()
	end

	local function apply()
		local inLobby = player:GetAttribute(MatchConfig.InLobbyAttribute) == true
		if inLobby == want then
			return
		end
		want = inLobby
		if inLobby then
			if not music.IsPlaying then
				music:Resume()
				if not music.IsPlaying then
					music:Play()
				end
			end
			fadeTo(entry.volume, MUSIC_FADE_IN, false)
		else
			fadeTo(0, MUSIC_FADE_OUT, true)
		end
	end

	player:GetAttributeChangedSignal(MatchConfig.InLobbyAttribute):Connect(apply)
	task.defer(apply)
end

function CombatAudio.start()
	if started then
		return
	end
	started = true
	sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = "BladeSfx"
	sfxGroup.Volume = 1
	sfxGroup.Parent = SoundService
	uiGroup = Instance.new("SoundGroup")
	uiGroup.Name = "BladeUi"
	uiGroup.Volume = 1
	uiGroup.Parent = SoundService
	-- единый клик UI: SoundManager вешает ui_click на любые GuiButton (hookGlobalClick), preload UI-звуков
	task.spawn(function()
		pcall(function()
			require(script.Parent.Parent.core.SoundManager).preloadUi()
		end)
	end)

	for name, fn in { combat = bindCombat, viewmodel = bindViewmodel, movement = bindMovement, match = bindMatch, music = bindMusic } do
		local ok, err = pcall(fn)
		if not ok then
			Logger.warn("CombatAudio", `bind {name} failed: {err}`)
		end
	end
	Logger.info("CombatAudio", "started")
end

return CombatAudio
