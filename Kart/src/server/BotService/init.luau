--!nonstrict
-- BotService (server): bots drive the same KartController as players, only through KartService.SetBotInput.
-- Brain (5 Hz): goal + card use (Brain, Shoot, Targets). Drive (every frame): steering (Drive). Nav: waypoints/A*.
-- Difficulty only changes reaction/aim/decisions (ItemConfig.Bot.Levels).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ItemConfig"))
local KartService = require(script.Parent:WaitForChild("KartService"))
local Nav = require(script.Nav)
local Geo = require(script.Geo)
local Brain = require(script.Brain)
local Drive = require(script.Drive)
local Targets = require(script.Targets)
local Persona = require(script.Persona) -- ui-hud2 07.11: bots' nicknames + avatars

-- flow 07.11: only the live arena in workspace (maps waiting in ServerStorage.Maps carry the same tags)
local function arenaTagged(tag: string): { Instance }
	local out = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsDescendantOf(workspace) then
			table.insert(out, p)
		end
	end
	return out
end

local B = Config.Bot
local BotService = {}
local state: { [Model]: any } = {}
local hazards = {} -- { Pos, Axis (jump direction, flat), HalfLen, HalfWidth }

local env = { Round = nil, Items = nil, State = state, Hazards = hazards }

function env.HazardNear(p: Vector3, r: number)
	for _, hz in hazards do
		if Geo.Flat(hz.Pos - p).Magnitude < r then
			return hz
		end
	end
	return nil
end

-- lined up for the jump over this pit: fast, along the jump axis, inside the pit's lane band, closing in
function env.JumpReady(c: BasePart, hz): boolean
	local v = Geo.Flat(c.AssemblyLinearVelocity)
	if v.Magnitude < B.JumpMinSpeed then
		return false
	end
	local rel = Geo.Flat(c.Position - hz.Pos)
	local along = rel:Dot(hz.Axis)
	if (rel - hz.Axis * along).Magnitude > hz.HalfWidth - 2 then
		return false
	end
	if math.abs(v.Unit:Dot(hz.Axis)) < math.cos(math.rad(B.JumpMaxAngle)) then
		return false
	end
	return v:Dot(-rel) > 0
end

local function newState()
	return { Path = {}, RepathAt = 0, DecideAt = os.clock() + math.random() * B.DecideInterval, StuckT = 0, ReverseT = 0 }
end

-- pits for the jump logic (tag Hazard); again after a new arena is loaded
function BotService.LoadMap()
	table.clear(hazards)
	for _, h in arenaTagged("Hazard") do
		if h:IsA("BasePart") then
			local alongX = h.Size.X <= h.Size.Z -- the short side of the pit is the jump direction
			table.insert(hazards, {
				Pos = h.Position,
				Axis = Geo.Flat(alongX and h.CFrame.RightVector or h.CFrame.LookVector).Unit,
				HalfLen = (alongX and h.Size.X or h.Size.Z) * 0.5,
				HalfWidth = (alongX and h.Size.Z or h.Size.X) * 0.5,
			})
		end
	end
end

function BotService.Start(roundService, itemService)
	env.Round, env.Items = roundService, itemService
	Persona.Start()
	Nav.Init(itemService.Projectiles.Params)
	Drive.Params = itemService.Projectiles.Params
	BotService.LoadMap()
	if roundService.OnMapLoaded then -- flow 07.11: map vote loaded a new arena → waypoints / pits again
		roundService.OnMapLoaded.Event:Connect(function()
			Nav.Init(itemService.Projectiles.Params)
			BotService.LoadMap()
		end)
	end
	roundService.OnPhase.Event:Connect(function(phase)
		if phase == "Lobby" then -- new match ahead: new bot personas (karts are spawned after the lobby, before Intro)
			Persona.Clear()
		end
		if phase == "Intro" then
			table.clear(state)
			Targets.Clear()
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		for kart, entry in roundService.Participants do
			local c = kart.Parent and kart:FindFirstChild("Chassis")
			if entry.Player or not c then
				state[kart] = nil
				continue
			end
			if kart:GetAttribute("BotManual") then
				continue
			end
			if kart:GetAttribute("Dead") == true or kart:GetAttribute("Frozen") == true then
				KartService.SetBotInput(kart, 0, 0, false)
				if kart:GetAttribute("Dead") == true then
					state[kart] = nil -- fresh brain after respawn
				end
				continue
			end
			local st = state[kart]
			if not st then
				st = newState()
				state[kart] = st
			end
			if os.clock() >= st.DecideAt then
				st.DecideAt = os.clock() + B.DecideInterval
				local ok, err = pcall(Brain.Decide, env, kart, c, st)
				if not ok then
					warn("[Bot] decide", kart.Name, err)
				end
			end
			local ok, err = pcall(Drive.Step, env, kart, c, st, dt)
			if not ok and not st.DriveWarned then
				st.DriveWarned = true
				warn("[Bot] drive", kart.Name, err)
			end
		end
		for kart in state do
			if not kart.Parent then
				state[kart] = nil
			end
		end
	end)
end

return BotService
