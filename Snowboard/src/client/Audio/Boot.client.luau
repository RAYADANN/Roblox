--!strict
-- Audio Boot (sound v2): шины, музыка, звуки, dev-панель. Музыка следует фазам RunClient (coder-systems):
--   Lobby → лобби-рок · Riding → плейлист заезда · Crashed → обрыв (Music.Crash уже из Ride.Crashed) ·
--   Results → пауза ResultsDelay → лобби-рок; рекорд в итогах → стингер Record.
-- loading-screen (11.11): UI starts after the player leaves the loading screen (ReplicatedFirst/Loading)
require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LoadingGate")).Wait()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local client = script.Parent.Parent -- StarterPlayerScripts.Client

local Groups = require(script.Parent:WaitForChild("Groups"))
local Music = require(script.Parent:WaitForChild("Music"))
local Sfx = require(script.Parent:WaitForChild("Sfx"))
require(script.Parent:WaitForChild("MusicPlayer")) -- API плеера для UI (v3)
local DevPanel = require(script.Parent:WaitForChild("DevPanel"))
local MusicConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MusicConfig"))

local Run: any = require(client:WaitForChild("RunClient"))
local okRide, Ride = pcall(function()
	return require(client:WaitForChild("Ride", 10) :: ModuleScript)
end)
if not okRide then
	warn("[Audio] Ride not loaded — ride sounds off:", Ride)
	Ride = nil
end

Groups.Start()
Music.Start()
Sfx.Start(Ride, Run)
DevPanel.Start()

local resultsToken = 0
local function onPhase(p: string)
	resultsToken += 1
	if p == "Riding" then
		if Music.Mode() ~= "Ride" then
			Music.Ride()
		end
	elseif p == "Results" then
		local my = resultsToken
		task.delay(MusicConfig.Mix.ResultsDelay, function()
			if my == resultsToken then
				Music.Lobby()
			end
		end)
	elseif p == "Lobby" then
		Music.Lobby()
	end
end
Run.PhaseChanged:Connect(onPhase)
onPhase(Run.Phase())

Run.Result:Connect(function(v: any)
	if type(v) ~= "table" then
		return
	end
	local rec = (v.recordKind ~= nil and v.recordKind ~= "None") or v.recordCombo == true
	if rec then
		task.delay(0.3, function()
			Music.Stinger("Record")
		end)
	end
end)

print("[Audio] ready")
