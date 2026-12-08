local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Fall = VoxelConfig.HeroFall

local VoxelFallController = {
	Name = "VoxelFallController",
}

function VoxelFallController:Init()
	self._airborne = 0
	self._diving = false
end

function VoxelFallController:Start()
	if not Fall.Enabled then
		return
	end

	self._player = Players.LocalPlayer
	self._remote = Remotes.Event("VoxelLand")
	self._audio = ControllerLoader:Get("VoxelAudioController")
	self._vfx = ControllerLoader:Get("VoxelSmokeController")
	self._flight = ControllerLoader:Get("VoxelFlightController")
	self._camera = ControllerLoader:Get("VoxelCameraController")

	self._player.CharacterAdded:Connect(function()
		self._tracks = nil
		self._airborne = 0
		self._diving = false
	end)

	RunService.Heartbeat:Connect(function(delta)
		self:_step(delta)
	end)
end

function VoxelFallController:_step(delta: number)
	local character = self._player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local leapPhase = self._player:GetAttribute("LeapPhase")
	if leapPhase and leapPhase ~= "Idle" then
		self:_stopDive()
		self._airborne, self._apex = 0, nil
		return
	end

	-- flight is not falling, whatever the velocity says. leaving flight in mid air is
	-- the normal way to start one of these, so the two genuinely overlap for a moment
	-- and asking the flight controller is the only thing that can tell them apart.
	local flying = self._flight and self._flight:IsActive()
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	local dropping = root.AssemblyLinearVelocity.Y < -Fall.MinSpeed

	if flying or grounded or not dropping then
		if self._diving then
			-- the landing fires on GROUND CONTACT and nothing else.
			--
			-- the tempting version ends the dive whenever the fall stops, but a fall
			-- can stop in mid air -- catching flight again, or simply being slowed
			-- below the speed gate -- and that would have cratered the sky and locked
			-- the player in place with nothing under them.
			if grounded and not flying then
				self:_land(root)
			else
				self:_stopDive()
			end
		end

		self._airborne = 0
		self._apex = nil
		return
	end

	self._airborne += delta
	self._apex = math.max(self._apex or root.Position.Y, root.Position.Y)

	if self._diving or self._airborne < Fall.MinAir then
		return
	end

	-- time OR distance, whichever comes first. the apex is the highest point since
	-- the fall began, so the second number is the drop actually taken.
	if self._airborne < Fall.Delay and self._apex - root.Position.Y < Fall.MinDrop then
		return
	end

	self:_dive(humanoid, root)
end

function VoxelFallController:_dive(humanoid: Humanoid, root: BasePart)
	self._diving = true

	local track = self:_track(humanoid, "Dive")
	if track then
		track.Looped = true
		track:Play(Fall.DiveFade)
	end

	if self._audio and Fall.FallSound then
		self._audio:Play(Fall.FallSound, root.Position, 4)
	end
	if self._vfx and Fall.FallVfx then
		-- trailing upward behind a falling body
		self._vfx:Emit(Fall.FallVfx, self._vfx:Frame(root.Position, Vector3.yAxis), self._vfx:CharacterScale(root.Parent))
	end
end

function VoxelFallController:_stopDive()
	self._diving = false

	local tracks = self._tracks
	local dive = tracks and tracks.Dive
	if dive and dive.IsPlaying then
		dive:Stop(Fall.DiveFade)
	end
end

function VoxelFallController:_land(root: BasePart)
	self:_stopDive()

	local character = root.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	-- the contact point is MEASURED, not derived from HipHeight.
	--
	-- deriving it was wrong on this rig and wrong in the direction that hides it.
	-- measured standing still: the root's bottom rests on the floor, yet HipHeight
	-- still reports 2 -- so subtracting it put the crater two studs underground, and
	-- on any floor thinner than that the whole dish sat in the void BENEATH the slab
	-- with nothing in it to remove. the animation played, the request went, and the
	-- world was untouched.
	--
	-- a ray down from the root cannot be wrong about this on any rig, at any scale,
	-- and it costs one cast per landing.
	local feet = root.Position - Vector3.new(0, root.Size.Y * 0.5, 0)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	local ground = Workspace:Raycast(root.Position, Vector3.new(0, -(root.Size.Y * 0.5 + humanoid.HipHeight + 8), 0), params)
	if ground then
		feet = ground.Position
	end

	local track = self:_track(humanoid, "Land")
	if track then
		track.Looped = false
		track:Play(Fall.LandFade)
	end

	self:Impact(root, feet, Vector3.yAxis)

	if Fall.Debug then
		print(
			`[HeroFall] landing at ({string.format("%.1f", feet.X)}, {string.format("%.1f", feet.Y)}, {string.format("%.1f", feet.Z)})`
				.. ` on {ground and ground.Instance:GetFullName() or "NOTHING"}`
		)
	end

	-- landing in the lobby craters nothing. gated silently rather than through Refuse
	-- -- this is not an input the player made, so telling them off for landing would
	-- be noise
	local lobby = ControllerLoader:Get("VoxelLobbyController")
	if lobby and lobby:IsInLobby() then
		return
	end

	self._remote:FireServer(feet)
	self:_lock(humanoid)
end

-- the landing holds the player still while it plays out.
--
-- the walk speed is captured on the way in rather than read from config, because
-- the punch does the same thing on its own timer and a landing mid combo would
-- otherwise hand back whatever the punch had lowered it to -- or worse, hand back a
-- default and cancel the punch's own hold.
function VoxelFallController:Impact(root: BasePart, point: Vector3, normal: Vector3)
	if self._audio and Fall.LandSound then self._audio:Play(Fall.LandSound, point, 5) end
	if self._vfx and Fall.LandVfx then
		self._vfx:Emit(Fall.LandVfx, self._vfx:Frame(point, normal), self._vfx:CharacterScale(root.Parent))
	end
	if self._camera then self._camera:Punch() end
end

function VoxelFallController:_lock(humanoid: Humanoid)
	if Fall.LockTime <= 0 then
		return
	end

	local speed = humanoid.WalkSpeed
	if speed > 0 then
		self._speed = speed
		self._jump = humanoid.JumpPower
		self._height = humanoid.JumpHeight
	end

	-- both jump properties, not just JumpPower. which one is live depends on
	-- Humanoid.UseJumpPower, so zeroing one and leaving the other lets the player
	-- hop straight out of the landing on whichever rig has the other setting.
	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0

	self._lockId = (self._lockId or 0) + 1
	local id = self._lockId

	task.delay(Fall.LockTime, function()
		if humanoid.Parent and self._lockId == id then
			humanoid.WalkSpeed = self._speed or VoxelConfig.Flight.DefaultWalkSpeed
			humanoid.JumpPower = self._jump or VoxelConfig.Flight.DefaultJumpPower
			humanoid.JumpHeight = self._height or VoxelConfig.Flight.DefaultJumpHeight
		end
	end)
end

function VoxelFallController:_track(humanoid: Humanoid, which: string): AnimationTrack?
	if self._trackOwner ~= humanoid then
		self._tracks = nil
	end

	local tracks = self._tracks
	if not tracks then
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			return nil
		end

		tracks = {}
		for name, id in { Dive = Fall.DiveAnimation, Land = Fall.LandAnimation } do
			local animation = Instance.new("Animation")
			animation.Name = `Hero{name}`
			animation.AnimationId = `rbxassetid://{id}`

			local track = animator:LoadAnimation(animation)
			track.Priority = Enum.AnimationPriority.Action3
			tracks[name] = track
		end

		self._tracks = tracks
		self._trackOwner = humanoid
	end

	return tracks[which]
end

return VoxelFallController
