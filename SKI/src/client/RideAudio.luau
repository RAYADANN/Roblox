--!strict
-- RideAudio (GDD §4.4, §8.1; SKI v1: + PolePush one-shot): ski carve loop (pitch + volume by speed, quieter/brighter on ice, silent in
-- the air), wind loop (by speed), yellow-zone creak, one-shots: landing (by impact), bump, soft hit, boost.
-- One-shots get ±7% random pitch. Temporary ids = free Roblox library sounds in RideConfig.Sfx; the sound role
-- replaces them there (empty id = skipped). All sounds on the SFX SoundGroup.
-- v3: three board loops from the same scrape recording, mixed by what the board does: BASE = soft hiss on the flat
-- base (low pitch), EDGE = the sharp, higher «carve» of an engaged edge, SKID = the loud brake scrape of a sideways
-- slide (hockey stop, skid, 180). The edge loop screams before a catch/washout (danger).
-- v4: Pop (ollie), GrindStart, Uber one-shots and a Grind loop on rails — own ids in RideConfig.Sfx when the sound
-- role ships them; until then the existing recordings stand in (re-pitched), Uber is silent.

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local RideAudio = {}
RideAudio.__index = RideAudio

export type RideAudio = typeof(setmetatable(
	{} :: {
		Parent: BasePart,
		Carve: Sound?,
		EdgeLoop: Sound?,
		SkidLoop: Sound?,
		Wind: Sound?,
		Creak: Sound?,
		GrindLoop: Sound?,
		CarveVol: number,
		Rng: Random,
	},
	RideAudio
))

local function group(): SoundGroup
	local g = SoundService:FindFirstChild("SFX")
	if g and g:IsA("SoundGroup") then
		return g
	end
	local ng = Instance.new("SoundGroup")
	ng.Name = "SFX"
	ng.Parent = SoundService
	return ng
end

local function make(parent: Instance, id: string, looped: boolean): Sound?
	if id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = looped
	s.Volume = 0
	s.SoundGroup = group()
	s.Parent = parent
	return s
end

function RideAudio.new(parent: BasePart): RideAudio
	local self = setmetatable({
		Parent = parent,
		Carve = make(parent, Config.Sfx.Carve, true),
		EdgeLoop = make(parent, Config.Sfx.EdgeCarve ~= "" and Config.Sfx.EdgeCarve or Config.Sfx.Carve, true),
		SkidLoop = make(parent, Config.Sfx.Skid ~= "" and Config.Sfx.Skid or Config.Sfx.Carve, true),
		Wind = make(parent, Config.Sfx.Wind, true),
		Creak = make(parent, Config.Sfx.Creak, true),
		GrindLoop = make(parent, Config.Sfx.Grind ~= "" and Config.Sfx.Grind or Config.Sfx.Carve, true),
		CarveVol = 0,
		Rng = Random.new(),
	}, RideAudio)
	for _, s in self:Loops() do
		s:Play()
	end
	return self
end

-- The loops that exist (an empty id in Config gives none).
function RideAudio.Loops(self: RideAudio): { Sound }
	local list = {}
	for _, snd in { self.Carve, self.EdgeLoop, self.SkidLoop, self.GrindLoop } do
		if snd then
			table.insert(list, snd)
		end
	end
	if self.Wind then
		table.insert(list, self.Wind)
	end
	if self.Creak then
		table.insert(list, self.Creak)
	end
	return list
end

local ONESHOT: { [string]: { id: string, vol: number, pitch: number } } = {
	Land = { id = Config.Sfx.Land, vol = 0.8, pitch = 1 },
	Bump = { id = Config.Sfx.Bump, vol = 0.6, pitch = 1.1 },
	Soft = { id = Config.Sfx.Soft, vol = 0.8, pitch = 0.9 },
	Boost = { id = Config.Sfx.Boost, vol = 0.7, pitch = 1 },
	Wall = { id = Config.Sfx.Soft, vol = 0.5, pitch = 1.15 },
	Pop = { id = Config.Sfx.Pop ~= "" and Config.Sfx.Pop or Config.Sfx.Bump, vol = 0.55, pitch = if Config.Sfx.Pop ~= "" then 1 else 1.45 },
	GrindStart = { id = Config.Sfx.GrindStart ~= "" and Config.Sfx.GrindStart or Config.Sfx.Land, vol = 0.7, pitch = if Config.Sfx.GrindStart ~= "" then 1 else 1.5 },
	Uber = { id = Config.Sfx.Uber, vol = 0.8, pitch = 1 },
	-- SKI v1: pole plant on a drop-in push; until the sound role ships one, the Bump recording pitched down, quiet
	PolePush = { id = Config.Sfx.PolePush ~= "" and Config.Sfx.PolePush or Config.Sfx.Bump, vol = if Config.Sfx.PolePush ~= "" then 0.6 else 0.35,
		pitch = if Config.Sfx.PolePush ~= "" then 1 else 0.8 },
}

-- strength 0..~1.5 scales the volume (landing impact etc.)
function RideAudio.OneShot(self: RideAudio, kind: string, strength: number?)
	local def = ONESHOT[kind]
	if not def or def.id == "" or not self.Parent.Parent then
		return
	end
	local s = make(self.Parent, def.id, false) :: Sound
	s.Volume = def.vol * math.clamp(strength or 1, 0.25, 1.5)
	s.PlaybackSpeed = def.pitch * self.Rng:NextNumber(0.93, 1.07)
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

export type Mix = {
	speed: number,
	grounded: boolean,
	ice: boolean,
	yellow: number, -- 0..1 warning of either axis (creak)
	danger: number, -- 0..1 edge meters (the edge "screams")
	edge: number, -- 0..1 how much the board is on its edge
	skid: number, -- 0..1 sideways slide
	brake: boolean,
	grind: boolean?, -- v4: on a rail / box
}

local function follow(snd: Sound?, vol: number, pitch: number, k: number)
	if snd then
		snd.Volume += (vol - snd.Volume) * k
		snd.PlaybackSpeed = pitch
	end
end

function RideAudio.Update(self: RideAudio, dt: number, m: Mix)
	local u = math.clamp(m.speed / Config.AudioSpeedRef, 0, 1.3)
	local k = 1 - math.exp(-8 * dt)
	local g = if m.grounded then 1 else 0
	local ice = if m.ice then Config.IceCarveVolMul else 1
	local level = Config.CarveVolume * (0.25 + 0.75 * math.min(u, 1)) * g * ice
	local e = math.clamp(m.edge, 0, 1)
	local skid = math.clamp(m.skid * 1.6, 0, 1)
	local d = math.clamp(m.danger, 0, 1)
	local basePitch = Config.CarvePitchLow + (Config.CarvePitchHigh - Config.CarvePitchLow) * math.min(u, 1)
		+ (if m.ice then 0.1 else 0)
	-- base hiss fades as the edge bites or the board goes sideways
	follow(self.Carve, level * Config.BaseHissVol * (1 - e) * (1 - skid), basePitch * Config.BaseHissPitch, k)
	-- the edge: sharper, higher, louder with the edge angle; screams before it lets go
	follow(self.EdgeLoop, level * Config.EdgeCarveVol * e * (1 - skid) * (1 + Config.EdgeScrapeVol * d),
		basePitch * Config.EdgeCarvePitch + Config.EdgeScrapePitch * d, k)
	-- skid / hockey stop scrape: loud, low, grows with speed
	follow(self.SkidLoop, Config.SkidVolume * skid * g * (0.4 + 0.6 * math.min(u, 1)) * (if m.brake then 1.2 else 1),
		Config.SkidPitch + 0.2 * math.min(u, 1), 1 - math.exp(-14 * dt))
	if self.Wind then
		self.Wind.Volume += (Config.WindVolume * u * u - self.Wind.Volume) * k
		self.Wind.PlaybackSpeed = Config.WindPitchLow + (Config.WindPitchHigh - Config.WindPitchLow) * math.min(u, 1)
	end
	if self.Creak then
		self.Creak.Volume += (Config.CreakVolume * m.yellow - self.Creak.Volume) * k
	end
	-- v4: rail slide (thin, high when it stands in with the snow recording)
	local own = Config.Sfx.Grind ~= ""
	follow(self.GrindLoop, if m.grind then Config.GrindVolume * (0.5 + 0.5 * math.min(u, 1)) else 0,
		(if own then 1 else 1.7) + 0.2 * math.min(u, 1), 1 - math.exp(-20 * dt))
end

function RideAudio.Destroy(self: RideAudio)
	for _, s in self:Loops() do
		s:Destroy()
	end
	self.Carve, self.EdgeLoop, self.SkidLoop, self.Wind, self.Creak, self.GrindLoop = nil, nil, nil, nil, nil, nil
end

return RideAudio
