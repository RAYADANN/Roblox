--!nonstrict
-- KartAudio (client): engine loop pitched by speed/throttle, tyre squeal while drifting (pitch rises per spark
-- level), one-shots for landing / wall / bump / spark-level ticks. Random pitch ±7% on one-shots. v3: no boost.
-- 3D sounds on the chassis so other karts are heard positionally; own kart a bit louder.

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("KartConfig"))
local Fx = require(Shared:WaitForChild("Fx"))

local KartAudio = {}
KartAudio.__index = KartAudio

local sfxGroup = SoundService:FindFirstChild("SFX") :: SoundGroup?
if not sfxGroup then
	sfxGroup = Instance.new("SoundGroup")
	sfxGroup.Name = "SFX"
	sfxGroup.Volume = 1
	sfxGroup.Parent = SoundService
end

-- { sound, volume, pitch, placeholderOnly }. placeholderOnly = vfx's Fx plays its own sound for it
-- (Fx.Land / WallHit / KartBump); ours plays only while Fx.UsePlaceholders is true.
local ONESHOT = {
	Land = { "Land", 0.7, 1.0, true },
	WallHit = { "Wall", 0.8, 1.0, true },
	Bump = { "Bump", 0.8, 0.8, true },
}

local function sound(parent: Instance, id: string, vol: number, looped: boolean): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.Looped = looped
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 12
	s.RollOffMaxDistance = 220
	s.SoundGroup = sfxGroup
	s.Parent = parent
	return s
end

function KartAudio.new(model: Model, isLocal: boolean)
	local chassis = model:WaitForChild("Chassis") :: BasePart
	local self = setmetatable({}, KartAudio)
	self.Model, self.Chassis = model, chassis
	self.VolMul = isLocal and 1 or Config.OtherKartVolumeMul
	self.Engine = sound(chassis, Config.Sfx.Engine, 0, true)
	self.Skid = sound(chassis, Config.Sfx.Skid, 0, true)
	self.Engine.TimePosition = math.random() * 10
	self.Engine:Play()
	self.Skid:Play()
	self.Pitch = Config.EnginePitchIdle
	self.SkidVol = 0
	self.Level = 0
	return self
end

function KartAudio:OneShot(name: string, vol: number, pitch: number)
	local s = sound(self.Chassis, Config.Sfx[name], vol * self.VolMul, false)
	s.PlaybackSpeed = pitch * (0.93 + math.random() * 0.14)
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
end

function KartAudio:OnEvent(kind: string, a, b, c)
	local def = ONESHOT[kind]
	if not def or (def[4] and not Fx.UsePlaceholders) then
		return
	end
	-- impact arg position per event: Land(impact), Bump(pos, impact), WallHit(pos, normal, impact)
	local impact = (kind == "Land" and a) or (kind == "Bump" and b) or (kind == "WallHit" and c) or nil
	local vol = def[2]
	if type(impact) == "number" then
		vol *= math.clamp(impact / 50, 0.35, 1.2)
	end
	self:OneShot(def[1], vol, def[3])
end

function KartAudio:SetDriftLevel(level: number)
	if level > self.Level and level > 0 then
		-- rising "ding" per spark level: the charge is heard, not only seen
		self:OneShot("SparkTick", 0.45, 0.9 + level * 0.18)
	end
	self.Level = level
end

function KartAudio:Update(dt: number, throttle: number, drifting: boolean, grounded: boolean)
	local v = self.Chassis.AssemblyLinearVelocity
	local speed01 = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / Config.MaxSpeed, 0, 1.4)
	local load = math.abs(throttle)
	local want = Config.EnginePitchIdle + (Config.EnginePitchMax - Config.EnginePitchIdle) * speed01 + load * 0.08
	if not grounded then
		want += 0.12 * load -- wheels free in the air: revs flare
	end
	self.Pitch += (want - self.Pitch) * (1 - math.exp(-6 * dt))
	self.Engine.PlaybackSpeed = self.Pitch
	self.Engine.Volume = Config.EngineVolume * self.VolMul * (0.55 + 0.45 * math.max(load, speed01))
	local wantSkid = (drifting and grounded) and Config.SkidVolume or 0
	self.SkidVol += (wantSkid - self.SkidVol) * (1 - math.exp(-14 * dt))
	self.Skid.Volume = self.SkidVol * self.VolMul
	self.Skid.PlaybackSpeed = 1 + self.Level * 0.06
end

function KartAudio:Destroy()
	self.Engine:Destroy()
	self.Skid:Destroy()
end

return KartAudio
