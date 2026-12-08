--!strict
-- RideAudio (GDD §4.4, §8.1): board carve loop (pitch + volume by speed, quieter/brighter on ice, silent in
-- the air), wind loop (by speed), yellow-zone creak, one-shots: landing (by impact), bump, soft hit, boost.
-- One-shots get ±7% random pitch. Temporary ids = free Roblox library sounds in RideConfig.Sfx; the sound role
-- replaces them there (empty id = skipped). All sounds on the SFX SoundGroup.

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("RideConfig"))

local RideAudio = {}
RideAudio.__index = RideAudio

export type RideAudio = typeof(setmetatable(
	{} :: {
		Parent: BasePart,
		Carve: Sound?,
		Wind: Sound?,
		Creak: Sound?,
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
		Wind = make(parent, Config.Sfx.Wind, true),
		Creak = make(parent, Config.Sfx.Creak, true),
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
	if self.Carve then
		table.insert(list, self.Carve)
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

-- yellow 0..1 = warning of either axis (creak); edge 0..1 = edge meter (v2: the carve loop gets louder/higher —
-- the edge "screams" before it catches or washes out).
function RideAudio.Update(self: RideAudio, dt: number, speed: number, grounded: boolean, ice: boolean, yellow: number, edge: number?)
	local e = math.clamp(edge or 0, 0, 1)
	local u = math.clamp(speed / Config.AudioSpeedRef, 0, 1.3)
	local k = 1 - math.exp(-8 * dt)
	local wantCarve = if grounded then Config.CarveVolume * (0.25 + 0.75 * math.min(u, 1)) else 0
	if ice then
		wantCarve *= Config.IceCarveVolMul
	end
	if grounded then
		wantCarve *= 1 + Config.EdgeScrapeVol * e
	end
	self.CarveVol += (wantCarve - self.CarveVol) * k
	if self.Carve then
		self.Carve.Volume = self.CarveVol
		self.Carve.PlaybackSpeed = Config.CarvePitchLow + (Config.CarvePitchHigh - Config.CarvePitchLow) * math.min(u, 1)
			+ (if ice then 0.1 else 0) + Config.EdgeScrapePitch * e
	end
	if self.Wind then
		self.Wind.Volume += (Config.WindVolume * u * u - self.Wind.Volume) * k
		self.Wind.PlaybackSpeed = Config.WindPitchLow + (Config.WindPitchHigh - Config.WindPitchLow) * math.min(u, 1)
	end
	if self.Creak then
		self.Creak.Volume += (Config.CreakVolume * yellow - self.Creak.Volume) * k
	end
end

function RideAudio.Destroy(self: RideAudio)
	for _, s in self:Loops() do
		s:Destroy()
	end
	self.Carve, self.Wind, self.Creak = nil, nil, nil
end

return RideAudio
