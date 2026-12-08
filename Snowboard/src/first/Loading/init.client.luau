--!strict
-- Loading (ReplicatedFirst, loading-screen v2 11.11): our loading screen instead of Roblox's.
--   1. at once: RemoveDefaultLoadingScreen, light 2D screen (Screen), loading music fades in, controls + CoreGui off;
--   2. Preloader: lobby area stream, Assets.* models, lobby, every image / SFX / first tracks (PreloadList);
--   3. loaded (or Timeout) and at least MinTime → bar 100 % → LoadingState = "Done" (UiBoot, ProgressionBoot, Audio
--      start under the screen, shared/LoadingGate) + controls back → the screen fades out (FadeTime). No PLAY / SKIP.
-- MODE "Cutscene" (18.11): step 3 differs — once the lobby has streamed in (Flyover.WaitLobby) the 2D screen fades into a
--   camera flyover around the lobby (Flyover + Overlay: logo + thin bar); at ≥ Cut.StartAt and ≥ Cut.OrbitMin the camera
--   flies to the player, the character appears with a puff, camera → Custom, then LoadingState = "Done".
--   Lobby not streamed by Cut.LobbyWait → the 2D screen stays for the whole load (as MODE "Screen").
-- v1 (3D flyover + ghost rider + PLAY) → docs/snapshots/loading_v1 (Daniil 11.11: laggy, wants auto-enter).
-- Player attribute LoadingState: "Loading" → "Done" (contract: docs/contracts.md «Экран загрузки»).
-- loading-dataready (19.11): «in the lobby = can play». Exit = assets (or Timeout) AND the profile is loaded (server
--   attribute DataReady = true, DataService) AND (2D path) the character is there. No timeout skips the profile:
--   after Config.DataSlow s the status says «STILL LOADING YOUR PROFILE...» and it keeps waiting; DataState = "Failed"
--   (ProfileStore could not load → the server kicks) → «COULD NOT LOAD YOUR PROFILE».
-- Studio: workspace attribute SkipLoading = true (or the dev autostart RideDevAutoStart + Armed) skips the screen.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer
-- 16.11 Daniil: на телефоне сразу горизонтальный режим (до экрана загрузки). StarterGui.ScreenOrientation в place
-- тоже LandscapeSensor; здесь — для текущего PlayerGui, чтобы сработало с первого кадра.
pcall(function()
	game:GetService("StarterGui").ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
end)
task.spawn(function()
	local pg = player:WaitForChild("PlayerGui", 10)
	if pg then
		(pg :: any).ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor
	end
end)

local function skipFlags(): boolean
	if workspace:GetAttribute("SkipLoading") == true then
		return true
	end
	return workspace:GetAttribute("RideDevAutoStart") ~= nil and workspace:GetAttribute("RideDevAutoStartArmed") == true
end

-- ReplicatedFirst runs BEFORE the first replication: workspace attributes set in Edit are not on the client yet
-- (v1 read them at once → SkipLoading was ignored). In Studio wait for them (game loaded, max 3 s).
local function skipWanted(): boolean
	if not RunService:IsStudio() then
		return false
	end
	local t0 = os.clock()
	while not skipFlags() and not game:IsLoaded() and os.clock() - t0 < 3 do
		task.wait()
	end
	return skipFlags()
end

if skipWanted() then
	player:SetAttribute("LoadingState", "Done")
	print("[Loading] skipped (Studio SkipLoading / dev autostart)")
	return
end
player:SetAttribute("LoadingState", "Loading")

local Config = require(script:WaitForChild("Config"))
local PreloadList = require(script:WaitForChild("PreloadList"))
local Screen = require(script:WaitForChild("Screen"))
local Preloader = require(script:WaitForChild("Preloader"))
local Flyover = require(script:WaitForChild("Flyover"))
local Overlay = require(script:WaitForChild("Overlay"))

local started = os.clock()
local screen: any = nil
local music: Sound? = nil
local controls: any = nil
local coreSaved: { [Enum.CoreGuiType]: boolean } = {}
local finished = false
local runCutscene: (loaded: () -> (boolean, number, string, number)) -> ()
local profileText: (assets: boolean, elapsed: number) -> string?

-- loading-dataready: the player's profile (server DataService sets the attributes)
local dataAt: number? = nil
local function dataReady(): boolean
	local ok = player:GetAttribute("DataReady") == true
	if ok and not dataAt then
		dataAt = os.clock() - started
		print(string.format("[Loading] profile ready at %.1f s", dataAt))
	end
	return ok
end

-- status line while the profile is missing: nil = nothing special to say yet (assets still loading, not slow)
profileText = function(assets: boolean, elapsed: number): string?
	if player:GetAttribute("DataState") == "Failed" then
		return Config.Text.ProfileFailed
	elseif elapsed >= Config.DataSlow then
		return Config.Text.ProfileSlow
	elseif assets then
		return Config.Text.Profile
	end
	return nil
end

local function coreGui(on: boolean)
	for _, kind in { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health } do
		pcall(function()
			if on then
				if coreSaved[kind] ~= nil then
					StarterGui:SetCoreGuiEnabled(kind, coreSaved[kind])
				end
			else
				coreSaved[kind] = StarterGui:GetCoreGuiEnabled(kind)
				StarterGui:SetCoreGuiEnabled(kind, false)
			end
		end)
	end
end

local function disableControls()
	task.spawn(function()
		local ok, mod = pcall(function()
			local ps = player:WaitForChild("PlayerScripts", 10)
			local pm = ps and ps:WaitForChild("PlayerModule", 10)
			return pm and (require(pm :: ModuleScript) :: any):GetControls()
		end)
		if ok and mod and not finished then
			controls = mod
			mod:Disable()
		end
	end)
end

-- the player is in: controls, CoreGui, music hand-over, LoadingState = "Done" (lobby UI mounts under the fading screen)
local function restore()
	if finished then
		return
	end
	finished = true
	if controls then
		pcall(function()
			controls:Enable()
		end)
	end
	coreGui(true)
	local m = music
	if m then
		TweenService:Create(m, TweenInfo.new(Config.MusicFadeOut, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		task.delay(Config.MusicFadeOut + 0.1, function()
			m:Destroy() -- by time, not Tween.Completed (tweens pause when the window does not render)
		end)
	end
	player:SetAttribute("LoadingState", "Done")
end

-- MODE "Cutscene" after the lobby streamed in: flyover under the minimal overlay → fly down to the player → game
local overlay: any = nil
runCutscene = function(loaded: () -> (boolean, number, string, number))
	local Cut = Config.Cut
	player:SetAttribute("LoadingStage", "Cutscene") -- analytics v2: 2D-экран ушёл (онбординг LoadingDone, Leave Where)
	Flyover.Start()
	overlay = Overlay.new(screen.shown, function()
		local _, p, _, elapsed = loaded()
		local msg = if dataReady() then nil else profileText(Preloader.Done() or elapsed >= Config.Timeout, elapsed)
		return p, elapsed, msg
	end)
	screen:FadeOut(Cut.FadeIn)
	print(string.format("[Loading] flyover from %.1f s", os.clock() - started))
	-- orbit at least OrbitMin, then go once the real progress is ≥ StartAt (or loaded / timeout) and the character is in
	local loadedAt: number? = nil
	while true do
		local isLoaded, p = loaded()
		if isLoaded and not loadedAt then
			loadedAt = os.clock()
		end
		local hasChar = Flyover.Character() ~= nil
		-- the profile is a hard condition: p is capped below 100 % without it, but may still pass StartAt
		if Flyover.Elapsed() >= Cut.OrbitMin and (p >= Cut.StartAt or isLoaded) and hasChar and dataReady() then
			break
		end
		if loadedAt and not hasChar and os.clock() - loadedAt > Cut.NoCharacter then
			warn("[Loading] no character after loading — entering without the fly-down")
			break
		end
		RunService.Heartbeat:Wait()
	end
	if Flyover.Character() then
		Flyover.Approach() -- yields Cut.Approach s, character appears with a puff
	end
	while not (loaded()) do -- rare: the fly-down started at StartAt, wait for the rest (Timeout caps it)
		RunService.Heartbeat:Wait()
	end
	if not Preloader.Done() then
		warn("[Loading] timeout: letting the player in before every asset loaded")
	end
	overlay:Complete()
	task.wait(Config.FullHold)
	Flyover.Finish()
	restore()
	overlay:FadeOut(Cut.OverlayFade)
	print(string.format("[Loading] done in %.1f s, cutscene (failed assets: %d)", os.clock() - started, Preloader.Failed()))
end

local function run()
	screen = Screen.new()
	coreGui(false)
	disableControls()
	local m = Instance.new("Sound")
	m.Name = "LoadingAudio"
	m.SoundId = PreloadList.LoadingTrack
	m.Volume = 0
	m.Looped = true
	m.Archivable = false
	m.Parent = SoundService
	m:Play()
	music = m
	TweenService:Create(m, TweenInfo.new(Config.MusicFadeIn, Enum.EasingStyle.Sine), { Volume = Config.MusicVolume }):Play()
	Preloader.Start()

	-- MODE "Cutscene": stream the lobby in the background; the 2D screen stays until it is really there
	local lobby = "off" -- off · waiting · ready · failed
	if Config.MODE == "Cutscene" then
		lobby = "waiting"
		task.spawn(function()
			local okWait, ready = pcall(Flyover.WaitLobby)
			lobby = if okWait and ready then "ready" else "failed"
		end)
	end
	local function loaded(): (boolean, number, string, number)
		local p, status = Preloader.Progress()
		local elapsed = os.clock() - started
		local assets = Preloader.Done() or elapsed >= Config.Timeout
		local ready = dataReady()
		if not ready then
			p = math.min(p, Config.DataCap)
			status = profileText(assets, elapsed) or status
		end
		return assets and ready, p, status, elapsed
	end

	-- 1) 2D screen: until loaded (classic) or until the lobby is ready (cutscene)
	while true do
		local isLoaded, p, status, elapsed = loaded()
		screen:SetProgress(p, status, elapsed)
		if lobby == "ready" and elapsed >= 1 then -- ≥ 1 s of the 2D screen: no flash of it
			break
		end
		if isLoaded and elapsed >= Config.MinTime and lobby ~= "waiting" then
			break
		end
		RunService.Heartbeat:Wait() -- Heartbeat: keeps going even when the window does not render
	end

	if lobby == "ready" then
		runCutscene(loaded)
		return
	end
	if not Preloader.Done() then
		warn("[Loading] timeout: letting the player in before every asset loaded")
	end
	-- «in the lobby = can play»: the character too (else the HUD / PLAY menu came before it — analytics LobbyControl)
	local charT0 = os.clock()
	while not player.Character and os.clock() - charT0 < Config.CharWait do
		screen:SetProgress(Config.DataCap, "SPAWNING", os.clock() - started)
		RunService.Heartbeat:Wait()
	end
	screen:Complete()
	task.wait(Config.FullHold)
	restore()
	screen:FadeOut(Config.FadeTime)
	print(string.format("[Loading] done in %.1f s (failed assets: %d)", os.clock() - started, Preloader.Failed()))
end

local ok, err = xpcall(run, debug.traceback)
if not ok then
	-- never trap the player behind a broken loading screen
	warn("[Loading] failed, entering the game:", err)
	pcall(Flyover.Abort)
	pcall(restore)
	if overlay then
		pcall(function()
			overlay:Destroy()
		end)
	end
	if screen then
		pcall(function()
			screen:Destroy()
		end)
	end
end
