--!strict
-- Onboarding (onboarding v3, 17.11, Daniil: «онбординг-туториал интерфейса для нового игрока»): right after the join
-- (UiBoot starts it after the loading screen) a NEWCOMER is led through the lobby UI with a spotlight on the real buttons
-- (ui/onboarding/Spotlight): 1 PLAY in the lobby HUD → 2 the Main Line row in the PLAY menu → 3 GO! → the run starts and
-- the existing scripted ride tutorial v2 (client/Tutorial: TURN → JUMP → SPIN → FLIP → UBER) takes over — not repeated.
-- Who: profile TutorialDone = false (attribute Setting_TutorialDone from SettingsSync) AND no finished run yet
-- (Store.Data.totalRuns = 0). Once per session, only from the join (Settings → SHOW AGAIN replays the ride part only).
-- The step is derived from the screen every frame, so anything off-script brings the player back to the right step:
-- the PLAY window closed → step 1; another window opened (lobby zone walk-in …) → it is closed, back to step 1; the
-- start failed (PlayFailed → phase Lobby) → step 1. GO! pressed and the phase leaves the lobby → done.
-- SKIP (small, top right) ends it for this session; the ride tutorial still runs on the first run.
-- DAILY / Limited Offer never open over it: UiRoot opens them only for players with TutorialDone and ≥ 1 run.
-- Analytics v2 (19.11): the spotlight taps are no longer onboarding steps (not every player sees the spotlight —
-- the funnel uses PlayOpen / Go from the real actions); SKIP → Client.Analytics.Send("Skip", "Guide", <step id>).
-- Dev (Studio only): workspace.OnboardingDev = true → run it even with TutorialDone / runs (prints [Onboarding] …);
-- workspace.OnboardingDevAuto = true → each step «taps» itself after CONFIG.DevAutoDelay (MCP clicks cannot reach the
-- real buttons). Both back to nil after a test.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ui = script.Parent.Parent
local Bridge = require(ui.Bridge) :: any
local WindowStore = require(ui.WindowStore) :: any
local Spotlight = require(script.Parent.Spotlight)
local PlayConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PlayConfig")) :: any

local Onboarding = {}

Onboarding.CONFIG = {
	StartDelay = 0.9, -- s after the lobby HUD is up (its tiles pop in first)
	Zone = 1, -- PEAK
	Line = "Center", -- «Main Line» (PlayConfig) — free for everyone
	StepGap = 0.25, -- s the light waits after a tap (window open motion) before it looks for the next button
	DevAutoDelay = 1.2,
	GoTimeout = 10, -- s: GO! pressed but no run (PlayConfig.ReplyTimeout 8) → the light comes back to PLAY
	-- step = { id, gui (ScreenGui in PlayerGui), name (instance name inside it), text [device], analytics step }
	Steps = {
		{ id = "Play", gui = "SnowLobby", name = "PlayButton", text = { touch = "TAP PLAY", pc = "CLICK PLAY", pad = "PRESS PLAY" }, analytics = "UiPlayTap" },
		{ id = "Start", gui = "SnowUI", name = "Line%d", text = { touch = "TAP MAIN LINE", pc = "CLICK MAIN LINE", pad = "PICK MAIN LINE" }, analytics = "UiStartPick" },
		{ id = "Go", gui = "SnowUI", name = "GoButton", text = { touch = "TAP GO!", pc = "CLICK GO!", pad = "PRESS GO!" }, analytics = "UiGo" },
	},
}
local C = Onboarding.CONFIG

local player = Players.LocalPlayer
local started = false
local running = false
local stopCurrent: ((why: string) -> ())? = nil
local playerGui: Instance? = nil

local Analytics: any = nil
local Sfx: any = nil
do
	local client = script:FindFirstAncestor("Client")
	if client then
		local a = client:FindFirstChild("Analytics")
		if a and a:IsA("ModuleScript") then
			local ok, m = pcall(require, a)
			Analytics = if ok then m else nil
		end
		local au = client:FindFirstChild("Audio")
		local sf = au and au:FindFirstChild("Sfx")
		if sf and sf:IsA("ModuleScript") then
			local ok, m = pcall(require, sf)
			Sfx = if ok then m else nil
		end
	end
end

local function dev(name: string): any
	if not RunService:IsStudio() then
		return nil
	end
	return workspace:GetAttribute(name)
end

local function log(...)
	if dev("OnboardingDev") then
		print("[Onboarding]", ...)
	end
end

local function device(): string
	local t = UserInputService:GetLastInputType()
	if t.Name:sub(1, 7) == "Gamepad" then
		return "pad"
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "touch"
	end
	local cam = workspace.CurrentCamera
	if UserInputService.TouchEnabled and cam and cam.ViewportSize.Y < 500 then
		return "touch"
	end
	return "pc"
end

local function mainLineIndex(): number
	local m = PlayConfig.Map(C.Zone)
	if m then
		for i, l in m.Lines do
			if l.Id == C.Line then
				return i
			end
		end
	end
	return 3
end

local function finder(pg: Instance, guiName: string, name: string): () -> GuiObject?
	local cache: GuiObject? = nil
	return function()
		local g = pg:FindFirstChild(guiName)
		if not g then
			return nil
		end
		local c = cache
		if c and c.Parent and c:IsDescendantOf(g) and c.Name == name then
			return c
		end
		local f = g:FindFirstChild(name, true)
		cache = if f and f:IsA("GuiObject") then f else nil
		return cache
	end
end

local function want(): boolean
	if dev("OnboardingDev") == true then
		return true
	end
	local d = Bridge.Store and Bridge.Store.Data
	return player:GetAttribute("Setting_TutorialDone") == false and d ~= nil and (d.totalRuns or 0) == 0
end

local function run(pg: Instance)
	running = true
	playerGui = pg
	local idx = mainLineIndex()
	local finders = {
		finder(pg, C.Steps[1].gui, C.Steps[1].name),
		finder(pg, C.Steps[2].gui, string.format(C.Steps[2].name, idx)),
		finder(pg, C.Steps[3].gui, C.Steps[3].name),
	}
	local picked = false -- step 2 done in this PLAY window
	local goPressed = false
	local sent: { [string]: boolean } = {}
	local hold = 0.0 -- s: pause after a tap (window motion)
	local step = 0
	local hooked: { [number]: GuiObject? } = {}
	local hookConns: { [number]: RBXScriptConnection? } = {}
	local finished = false
	local spot: any = nil
	local conns: { RBXScriptConnection } = {}
	local autoT = 0.0
	local lastPhase = "Lobby"
	local goWait = 0.0

	local function send(i: number)
		sent[C.Steps[i].id] = true
		if Sfx and Sfx.Play then
			pcall(Sfx.Play, "ExclaimNice", { volume = 0.5 })
		end
	end

	local function finish(why: string)
		if finished then
			return
		end
		finished = true
		running = false
		stopCurrent = nil
		log("done:", why)
		for _, c in conns do
			c:Disconnect()
		end
		for _, c in hookConns do
			if c then
				c:Disconnect()
			end
		end
		if spot then
			spot:SetTarget(nil, nil)
			task.delay(0.6, function()
				spot:Destroy()
			end)
		end
		-- give the Roblox thumbstick back in the lobby (UiRoot does it on its own changes)
		if Bridge.Run.Phase() == "Lobby" and not WindowStore.isOpen() then
			pcall(function()
				GuiService.TouchControlsEnabled = true
			end)
		end
	end

	local function tapped(i: number)
		if finished then
			return
		end
		log("tap", C.Steps[i].id)
		hold = C.StepGap
		if i == 1 then
			send(1)
		elseif i == 2 then
			picked = true
			send(2)
		elseif i == 3 then
			goPressed = true
			send(3)
			spot:SetTarget(nil, nil) -- the window closes, the start flies in: the light goes out now
		end
	end

	-- connect Activated of the real button (the instance can change when React remounts it)
	local function hook(i: number, inst: GuiObject?)
		if hooked[i] == inst then
			return
		end
		local old = hookConns[i]
		if old then
			old:Disconnect()
		end
		hooked[i] = inst
		hookConns[i] = nil
		if inst and inst:IsA("GuiButton") then
			hookConns[i] = (inst :: GuiButton).Activated:Connect(function()
				tapped(i)
			end)
		end
	end

	stopCurrent = finish
	spot = Spotlight.new(pg, {
		onSkip = function()
			log("skip at step", step)
			if Analytics and Analytics.Send and C.Steps[step] then
				Analytics.Send("Skip", "Guide", C.Steps[step].id) -- analytics v2
			end
			finish("skip")
		end,
	})

	local function devTap(i: number)
		if i == 1 then
			tapped(1)
			WindowStore.open("Play")
		elseif i == 2 then
			tapped(2)
		elseif i == 3 then
			tapped(3)
			WindowStore.close()
			Bridge.Run.PlayStart(C.Zone, C.Line)
		end
	end

	table.insert(conns, RunService.Heartbeat:Connect(function(dt: number)
		if finished then
			return
		end
		local phase = Bridge.Run.Phase()
		if phase ~= "Lobby" then
			lastPhase = phase
			if goPressed and (phase == "Countdown" or phase == "Riding") then
				finish("riding")
			elseif phase == "Riding" or phase == "Countdown" then
				finish("riding (no GO)")
			else -- Starting (flying to the start) / Results …: nothing to light up
				spot:SetTarget(nil, nil)
			end
			return
		end
		if lastPhase ~= "Lobby" then
			goPressed = false -- back in the lobby (PlayFailed / timeout) → the script goes on
		end
		lastPhase = phase
		if goPressed then -- GO! pressed, the start is on its way (phase still Lobby for a moment): keep the light off
			goWait += dt
			if goWait < C.GoTimeout then
				spot:SetTarget(nil, nil)
				return
			end
			goPressed = false -- the start never came → back to step 1
		end
		goWait = 0
		local id, args = WindowStore.get()
		local s = 1
		if id == "Play" then
			local z = args and args.zone
			if z == nil then
				z = (Bridge.Run.LastStart and Bridge.Run.LastStart()) or C.Zone
			end
			if z ~= C.Zone then -- the menu opened on another map (drop-in arch) → our map / start
				WindowStore.open("Play", { zone = C.Zone, line = C.Line })
				return
			end
			s = if picked then 3 else 2
		elseif id ~= nil then
			log("closing", id)
			WindowStore.close() -- nothing but PLAY during the onboarding
			picked = false
			return
		else
			picked = false
		end
		if s ~= step then
			log("step", s)
			step = s
			autoT = 0
		end
		-- keep the Roblox thumbstick / jump out of the way
		if GuiService.TouchControlsEnabled then
			pcall(function()
				GuiService.TouchControlsEnabled = false
			end)
		end
		if hold > 0 then
			hold -= dt
			spot:SetTarget(nil, nil)
			return
		end
		local f = finders[s]
		hook(s, f())
		local text = C.Steps[s].text
		spot:SetTarget(f, text[device()] or text.pc)
		if dev("OnboardingDevAuto") == true and f() then
			autoT += dt
			if autoT >= C.DevAutoDelay then
				autoT = 0
				devTap(s)
			end
		end
	end))
end

-- UiBoot: after the React root is rendered (the loading screen is already gone — LoadingGate)
function Onboarding.Start(pg: Instance)
	if started then
		return
	end
	started = true
	task.spawn(function()
		-- wait for the profile + settings (TutorialDone) — at most ~20 s, then give up for this session
		local t0 = os.clock()
		while os.clock() - t0 < 20 do
			if dev("OnboardingDev") == true then
				break
			end
			if Bridge.Store and Bridge.Store.Data and player:GetAttribute("Setting_TutorialDone") ~= nil then
				break
			end
			task.wait(0.2)
		end
		if not want() then
			return
		end
		-- the lobby HUD has to be on screen (phase Lobby)
		local t1 = os.clock()
		while Bridge.Run.Phase() ~= "Lobby" and os.clock() - t1 < 30 do
			task.wait(0.2)
		end
		task.wait(C.StartDelay)
		if Bridge.Run.Phase() == "Lobby" and want() then
			log("start")
			run(pg)
		end
	end)
end

-- Debug «RESTART TUTORIAL» (DebugConfig.DEBUG_TUTORIAL_BUTTON): start again from step PLAY at once, for anyone
-- (no TutorialDone / runs check) — the caller resets TutorialDone itself.
function Onboarding.Restart(pg: Instance?)
	local g = pg or playerGui or player:FindFirstChildOfClass("PlayerGui")
	if not g then
		return
	end
	started = true
	local stop = stopCurrent
	if stop then
		stop("restart")
	end
	WindowStore.close()
	task.delay(0.7, function() -- the old light fades out (0.6 s) before the new one
		if not running then
			log("restart")
			run(g :: Instance)
		end
	end)
end

function Onboarding.Running(): boolean
	return running
end

return Onboarding
