--!strict
-- Loading (ReplicatedFirst, loading-screen 11.11): our loading screen instead of Roblox's.
--   1. at once: RemoveDefaultLoadingScreen, overlay (title, bar, tips, snow), loading music fades in;
--   2. Preloader: map around the flyover, Assets.* models, lobby, every image / SFX / first tracks (PreloadList);
--   3. when the character and the map are in: flyover cutscene (Cutscene) behind the overlay;
--   4. loaded (or Timeout) and at least MinTime: PLAY / TAP TO RIDE + SKIP;
--   5. PLAY: white flash → camera back to the player, controls on, attribute LoadingState = "Done" → UiBoot,
--      ProgressionBoot and Audio start (shared/LoadingGate). SKIP = the same with a short flash.
-- Player attribute LoadingState: "Loading" → "Ready" → "Done" (contract: docs/contracts.md «Экран загрузки»).
-- Studio: workspace attribute SkipLoading = true (or the dev autostart RideDevAutoStart + Armed) skips the screen;
-- LoadingAutoPlay = true presses PLAY 1.5 s after loading (to check the whole flow without input).
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

ReplicatedFirst:RemoveDefaultLoadingScreen()

local player = Players.LocalPlayer

local function skipWanted(): boolean
	if not RunService:IsStudio() then
		return false
	end
	if workspace:GetAttribute("SkipLoading") == true then
		return true
	end
	return workspace:GetAttribute("RideDevAutoStart") ~= nil and workspace:GetAttribute("RideDevAutoStartArmed") == true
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
local Cutscene = require(script:WaitForChild("Cutscene"))

local WIND = "rbxassetid://9125742111" -- = SfxConfig.Wind (airy wind loop)
local WHOOSH = "rbxassetid://9114377525" -- = SfxConfig.Boost (fast whoosh)

local started = os.clock()
local screen: any = nil
local music: Sound? = nil
local wind: Sound? = nil
local controls: any = nil
local coreSaved: { [Enum.CoreGuiType]: boolean } = {}
local cutsceneOn = false
local finished = false

local function sound(id: string, vol: number, looped: boolean): Sound
	local s = Instance.new("Sound")
	s.Name = "LoadingAudio"
	s.SoundId = id
	s.Volume = vol
	s.Looped = looped
	s.Archivable = false
	s.Parent = SoundService
	return s
end

local function fadeOut(s: Sound?, t: number)
	if s then
		TweenService:Create(s, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		task.delay(t + 0.1, function()
			s:Destroy() -- by time, not Tween.Completed (tweens pause when the window does not render)
		end)
	end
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

local function restore()
	finished = true
	if cutsceneOn then
		Cutscene.Stop()
		cutsceneOn = false
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	if controls then
		pcall(function()
			controls:Enable()
		end)
	end
	coreGui(true)
	fadeOut(music, Config.MusicFadeOut)
	fadeOut(wind, 0.6)
	player:SetAttribute("LoadingState", "Done")
end

local function finish(fast: boolean)
	local w = sound(WHOOSH, 0.7, false)
	w:Play()
	task.delay(4, function()
		w:Destroy()
	end)
	screen:Flash(fast, restore)
	print(string.format("[Loading] done in %.1f s (failed assets: %d)", os.clock() - started, Preloader.Failed()))
end

local function startCutscene()
	if cutsceneOn or finished then
		return
	end
	cutsceneOn = true
	Cutscene.Start(player.Character, function()
		screen:Dip()
	end)
	screen:Reveal()
	-- no character yet: the ghost starts as a board alone, the rider joins when the character arrives
	if not (player.Character and player.Character:FindFirstChild("HumanoidRootPart")) then
		task.spawn(function()
			local char = player.Character or player.CharacterAdded:Wait()
			char:WaitForChild("HumanoidRootPart", 10)
			task.wait(1) -- accessories / clothes
			if not finished then
				Cutscene.SetRider(char)
			end
		end)
	end
	wind = sound(WIND, 0, true)
	local wnd = wind :: Sound
	wnd:Play()
	TweenService:Create(wnd, TweenInfo.new(2), { Volume = Config.WindVolume }):Play()
end

local function run()
	screen = Screen.new()
	coreGui(false)
	disableControls()
	music = sound(PreloadList.LoadingTrack, 0, true)
	local m = music :: Sound
	m:Play()
	TweenService:Create(m, TweenInfo.new(Config.MusicFadeIn, Enum.EasingStyle.Sine), { Volume = Config.MusicVolume }):Play()
	Preloader.Start()

	-- the flyover starts when the character and the mountain are here (or RevealMax)
	task.spawn(function()
		local t0 = os.clock()
		while not finished and os.clock() - t0 < Config.RevealMax do
			local mountain = workspace:FindFirstChild("Mountain")
			local zone = mountain and mountain:FindFirstChild(Config.Zone)
			local char = player.Character
			local appearance = player:HasAppearanceLoaded() or os.clock() - t0 > 3
			if game:IsLoaded() and zone and char and char:FindFirstChild("HumanoidRootPart") and appearance then
				break
			end
			task.wait(0.1)
		end
		startCutscene()
	end)

	while true do
		local p, status = Preloader.Progress()
		local elapsed = os.clock() - started
		local timedOut = elapsed >= Config.Timeout
		screen:SetProgress(if timedOut then 1 else p, status, elapsed)
		if (Preloader.Done() or timedOut) and elapsed >= Config.MinTime and screen.shown > 0.985 then
			break
		elseif timedOut then
			screen.shown = 1
		end
		RunService.Heartbeat:Wait() -- Heartbeat: keeps going even when the window does not render
	end
	if not Preloader.Done() then
		warn("[Loading] timeout: letting the player in before every asset loaded")
	end
	startCutscene()
	player:SetAttribute("LoadingState", "Ready")
	local entered = false
	local function enter(fast: boolean)
		if not entered then
			entered = true
			finish(fast)
		end
	end
	screen:Ready(function()
		enter(false)
	end, function()
		enter(true)
	end)
	-- Studio: workspace LoadingAutoPlay = true presses PLAY by itself (agents' checks of the whole flow)
	if RunService:IsStudio() and workspace:GetAttribute("LoadingAutoPlay") == true then
		task.delay(1.5, enter, false)
	end
end

local ok, err = xpcall(run, debug.traceback)
if not ok then
	-- never trap the player behind a broken loading screen
	warn("[Loading] failed, entering the game:", err)
	pcall(restore)
	if screen then
		pcall(function()
			screen:Destroy()
		end)
	end
end
