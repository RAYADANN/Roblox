local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local VoxelConfig = require(Shared.Voxel.VoxelConfig)

local VoxelAudioController = {
	Name = "VoxelAudioController",
}

function VoxelAudioController:Init()
	self._pools = {}
	self._flat = {}
	self._library = nil
end

function VoxelAudioController:Start()
	local fx = ReplicatedStorage:WaitForChild(VoxelConfig.FxFolder, 20)
	self._library = fx and fx:WaitForChild(VoxelConfig.SoundFolder, 20)

	if not self._library then
		warn(`[VoxelAudio] no {VoxelConfig.FxFolder}/{VoxelConfig.SoundFolder}, sounds disabled`)
		return
	end

	local holder = Instance.new("Folder")
	holder.Name = "VoxelAudio"
	holder.Parent = Workspace
	self._holder = holder
end

function VoxelAudioController:Template(name: string): Sound?
	if not self._library then
		return nil
	end

	local sound = self._library:FindFirstChild(name)
	if not sound or not sound:IsA("Sound") or sound.SoundId == "" then
		return nil
	end

	return sound
end

function VoxelAudioController:Pool(name: string, voices: number)
	if self._pools[name] then
		return self._pools[name]
	end

	local template = self:Template(name)
	if not template then
		return nil
	end

	local pool = { Voices = {}, Rotation = 0 }

	for index = 1, voices do
		local emitter = Instance.new("Part")
		emitter.Name = `{name}{index}`
		emitter.Size = Vector3.one * 0.2
		emitter.Anchored = true
		emitter.CanCollide = false
		emitter.CanQuery = false
		emitter.CanTouch = false
		emitter.Transparency = 1
		emitter.Parent = self._holder

		local sound = template:Clone()
		sound.Parent = emitter

		table.insert(pool.Voices, { Part = emitter, Sound = sound })
	end

	self._pools[name] = pool
	return pool
end

-- flat, unpositioned sound, for anything that is not happening somewhere.
--
-- a Sound parented to a Part is 3D: it rolls off with distance and it PANS. ui
-- sounds were being played at the camera to fake 2D, and a 3D source sitting
-- essentially on top of the listener is the worst case for panning -- sub stud
-- differences decide which ear it favours, so clicks arrived from one side at
-- random. parenting to SoundService instead removes the position entirely rather
-- than trying to place it somewhere neutral.
-- pitch behaves exactly as it does on Play: a MULTIPLIER on the natural speed, with
-- any authored jitter riding on top rather than replacing it.
function VoxelAudioController:Play2D(name: string, voices: number?, pitch: number?)
	local template = self:Template(name)
	if not template then
		return
	end

	local pool = self._flat[name]
	if not pool then
		pool = { Voices = {}, Rotation = 0 }
		for _ = 1, voices or 3 do
			local sound = template:Clone()
			sound.Parent = SoundService
			table.insert(pool.Voices, sound)
		end
		self._flat[name] = pool
	end

	local chosen
	for _, sound in pool.Voices do
		if not sound.IsPlaying then
			chosen = sound
			break
		end
	end

	if not chosen then
		pool.Rotation = (pool.Rotation % #pool.Voices) + 1
		chosen = pool.Voices[pool.Rotation]
	end

	local jitter = template:GetAttribute("Jitter")
	local wobble = if type(jitter) == "number" and jitter > 0
		then 1 + (math.random() * 2 - 1) * jitter
		else 1
	chosen.PlaybackSpeed = (pitch or 1) * wobble

	chosen.TimePosition = 0
	chosen:Play()
end

-- pitch is a MULTIPLIER on the natural speed, and the random variance rides on top
-- of it rather than replacing it.
--
-- written the other way -- variance added to a pitch -- a deliberate ladder and a
-- random wobble fight each other, and at the bottom of the ladder the wobble is a
-- larger interval than the step is. multiplying keeps the variance proportional, so
-- a note high up the ladder wobbles by the same musical amount as one at the bottom.
--
-- omitted, it is 1 and this behaves exactly as it always did.
function VoxelAudioController:Play(name: string, position: Vector3, voices: number?, pitch: number?)
	local pool = self:Pool(name, voices or 4)
	if not pool then
		return
	end

	local chosen
	for _, voice in pool.Voices do
		if not voice.Sound.IsPlaying then
			chosen = voice
			break
		end
	end

	if not chosen then
		pool.Rotation = (pool.Rotation % #pool.Voices) + 1
		chosen = pool.Voices[pool.Rotation]
		chosen.Sound:Stop()
	end

	chosen.Part.Position = position
	chosen.Sound.PlaybackSpeed = (pitch or 1) * (1 + (math.random() * 2 - 1) * VoxelConfig.PitchVariance)
	chosen.Sound.TimePosition = 0
	chosen.Sound:Play()
end

return VoxelAudioController
