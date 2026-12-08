--!strict
-- Replay.Recorder: records the local run into a fixed buffer (Format) + an event list.
--   Begin(char) on RunClient.RunStarted, Step(dt) each Heartbeat, Stop() on Results/Lobby.
--   Board source: character.Board while riding; after the crash the local flying copy workspace.CrashBoard
--   (Crash/init launchBoard — the original is hidden).
--   Events (t, kind, args): "Fx" (vfx calls on our rider — hooked once via HookFx, args with the rider replaced by
--   a marker and body parts by their index) and game events (Trick, Landed, Bone, Stunt, Ride).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ReplayConfig"))
local Format = require(script.Parent.Format)

local Recorder = {}

export type Event = { t: number, k: string, a: { any } }
export type Recording = {
	Buf: buffer,
	Count: number,
	Rate: number,
	Duration: number,
	Events: { Event },
	Zone: number,
	Snapshot: Model?, -- frozen copy of the character + board (Replay.Dummy builds the mannequin from it)
}

Recorder.RIDER = "\0rider" -- marker of «our character» in recorded args
local PART_TAG = "\0part:"

local active: Recording? = nil
local last: Recording? = nil
local char: Model? = nil
local parts: { BasePart? } = {}
local acc = 0
local crashBoard: Model? = nil
local scratch: { CFrame? } = table.create(Format.NP)
local shared: buffer? = nil -- one allocation, reused by every run (the previous replay dies with a new run)

local function snapshot(c: Model): Model?
	local was = c.Archivable
	c.Archivable = true
	local ok, copy = pcall(function()
		return c:Clone()
	end)
	c.Archivable = was
	return if ok then copy else nil
end

function Recorder.Begin(c: Model, zone: number)
	shared = shared or buffer.create(Config.MaxSamples * Format.Stride)
	if last and last.Snapshot then
		last.Snapshot:Destroy()
	end
	last = nil
	char = c
	crashBoard = nil
	parts = {}
	for k, n in Format.Parts do
		local p = c:FindFirstChild(n)
		parts[k] = if p and p:IsA("BasePart") then p else nil
	end
	active = {
		Buf = shared :: buffer,
		Count = 0,
		Rate = Config.Rate,
		Duration = 0,
		Events = {},
		Zone = zone,
		Snapshot = nil,
	}
	acc = 1 / Config.Rate -- first sample at once
	-- the board is attached in Ride.Start (before RunStarted); clone off the hot path
	task.defer(function()
		local rec = active
		if rec and char == c and c.Parent then
			rec.Snapshot = snapshot(c)
		end
	end)
end

local function boardPart(c: Model): BasePart?
	local board: Instance? = nil
	if c:GetAttribute("Ragdolled") == true then
		if not (crashBoard and crashBoard.Parent) then
			local m = workspace:FindFirstChild("CrashBoard")
			crashBoard = if m and m:IsA("Model") then m else nil
		end
		board = crashBoard
	else
		board = c:FindFirstChild("Board")
	end
	if board and board:IsA("Model") then
		return board.PrimaryPart or board:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function decimate(rec: Recording)
	local b, s = rec.Buf, Format.Stride
	local n = rec.Count // 2
	for i = 0, n - 1 do
		buffer.copy(b, i * s, b, (i * 2) * s, s)
	end
	rec.Count = n
	rec.Rate /= 2
	local kept, flip = {}, false
	for _, e in rec.Events do
		local spray = e.k == "Fx" and e.a[1] == "SnowSpray"
		if spray then
			flip = not flip
		end
		if not spray or flip then -- thin only the 10 Hz spray
			table.insert(kept, e)
		end
	end
	rec.Events = kept
end

function Recorder.Step(dt: number)
	local rec, c = active, char
	if not (rec and c) then
		return
	end
	rec.Duration += dt
	acc += dt
	local step = 1 / rec.Rate
	if acc < step then
		return
	end
	acc %= step
	if rec.Count >= Config.MaxSamples then
		decimate(rec)
	end
	for k = 1, Format.NP do
		local p = parts[k]
		scratch[k] = if p and p.Parent then p.CFrame else nil
	end
	if not scratch[1] then
		return -- no root (character gone)
	end
	local bp = boardPart(c)
	local visible = bp ~= nil and bp.LocalTransparencyModifier < 1 and bp.Transparency < 1
	Format.Write(rec.Buf, rec.Count, rec.Duration, scratch, if visible and bp then bp.CFrame else nil)
	rec.Count += 1
end

-- any game event; value: primitives / Vector3 / small tables (instances are dropped)
local function clean(v: any, depth: number): any
	local t = typeof(v)
	if t == "number" or t == "string" or t == "boolean" or t == "Vector3" or t == "CFrame" then
		return v
	elseif t == "table" and depth < 2 then
		local o = {}
		for k, x in v do
			local c = clean(x, depth + 1)
			if c ~= nil then
				o[k] = c
			end
		end
		return o
	end
	return nil
end

function Recorder.Event(kind: string, ...: any)
	local rec = active
	if not rec or #rec.Events >= Config.MaxEvents then
		return
	end
	local n = select("#", ...)
	local a = table.create(n)
	for i = 1, n do
		a[i] = clean((select(i, ...)), 0)
	end
	table.insert(rec.Events, { t = rec.Duration, k = kind, a = a })
end

local function onFx(name: string, ...: any)
	local rec, c = active, char
	if not (rec and c) or #rec.Events >= Config.MaxEvents then
		return
	end
	local n = select("#", ...)
	local first = (select(1, ...))
	local a = { name }
	if first == c then
		a[2] = Recorder.RIDER
	elseif typeof(first) == "Instance" and first:IsA("BasePart") and first:IsDescendantOf(c) then
		local k = Format.Index[first.Name]
		if not k then
			return
		end
		a[2] = PART_TAG .. k
	else
		return -- not our rider (other players / pickups)
	end
	for i = 2, n do
		a[i + 1] = clean((select(i, ...)), 1)
	end
	table.insert(rec.Events, { t = rec.Duration, k = "Fx", a = a })
end

-- wraps the Fx functions once (the table is looked up at call time by Ride/Crash/RunClient), records calls whose
-- first argument is our character or one of its body parts; the original runs unchanged.
local hooked = false
function Recorder.HookFx(Fx: any, names: { string })
	if hooked or type(Fx) ~= "table" then
		return
	end
	hooked = true
	for _, name in names do
		local orig = Fx[name]
		if type(orig) == "function" then
			Fx[name] = function(...)
				if active then
					local ok, err = pcall(onFx, name, ...)
					if not ok then
						warn("[Replay] fx record", name, err)
					end
				end
				return orig(...)
			end
		end
	end
end

-- recorded arg → live value for the mannequin
function Recorder.Resolve(v: any, rider: Model, partOf: (number) -> BasePart?): any
	if v == Recorder.RIDER then
		return rider
	elseif type(v) == "string" and string.sub(v, 1, #PART_TAG) == PART_TAG then
		return partOf(tonumber(string.sub(v, #PART_TAG + 1)) or 1)
	end
	return v
end

function Recorder.Stop()
	local rec = active
	if not rec then
		return
	end
	active = nil
	char = nil
	crashBoard = nil
	if rec.Count >= 2 then
		last = rec
		print(string.format("[Replay] recorded %.1f s, %d samples @%g Hz, %d events, %.0f KB", rec.Duration, rec.Count,
			rec.Rate, #rec.Events, rec.Count * Format.Stride / 1024))
	elseif rec.Snapshot then
		rec.Snapshot:Destroy()
	end
end

function Recorder.IsRecording(): boolean
	return active ~= nil
end

function Recorder.Last(): Recording?
	return last
end

return Recorder
