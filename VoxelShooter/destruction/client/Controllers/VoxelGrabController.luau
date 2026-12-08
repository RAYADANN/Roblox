local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared.Config.Kit)
-- required for its SIDE EFFECT: it writes Grab.ThrowAimPitch out of GameCache, which
-- the throw below reads.
require(Shared.Config.HeroTuning)
local Remotes = require(Shared.Remotes.Remotes)
local Signal = require(Shared.Util.Signal)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Grab = VoxelConfig.Grab

local VoxelGrabController = {
	Name = "VoxelGrabController",
}

function VoxelGrabController:Init()
	self._holding = false
	self._busy = false
	self._tracks = {}
	self.Changed = Signal.new()
end

function VoxelGrabController:Start()
	self._player = Players.LocalPlayer
	self._grab = Remotes.Event("VoxelGrab")
	self._throw = Remotes.Event("VoxelThrow")

	Remotes.Event("VoxelCarried").OnClientEvent:Connect(function(player: Player, holding: boolean)
		if player == self._player then
			self:_state(holding)
		end
	end)

	Remotes.Event("VoxelThrown").OnClientEvent:Connect(function(model, launch, spin)
		self:_launch(model, launch, spin)
	end)

	-- THE ABILITY SLOT, not a key of its own.
	--
	-- this used to listen for Grab.Key directly on UserInputService, which made it a
	-- keyboard feature: E on a desktop and nothing at all on a phone or a pad. it is a
	-- hero's SPECIAL now -- Smash carries it where the flying hero carries the laser --
	-- so it rides the same action those do and reaches every device for free.
	--
	-- self gated on the slot, like every other ability: the input layer fires the button
	-- unconditionally and this decides whether it is the one bound to it.
	local input = ControllerLoader:Get("VoxelInputController")
	if not input then
		warn("[Grab] no input controller, the grab has no button")
		return
	end

	input:Bind("Ability", function()
		self:_trigger(true)
	end)

	-- AND THE PUNCH THROWS IT, which is the other half of how carrying reads: the mass
	-- in your hands takes the attack button over. bound through the action rather than
	-- watching MouseButton1 as it did before, so it works on a pad and a touchscreen
	-- and not only under a mouse.
	--
	-- VoxelWeaponController already refuses to fire anything while IsHolding, so this
	-- cannot land a punch and a throw on the same press.
	input:Bind("Punch", function()
		self:_trigger(false)
	end)
end

-- one press of either button, resolved against what is in the player's hands.
--
-- `pickup` says whether this button is allowed to START a carry. the ability button is;
-- the punch button only ever ends one, because a hero whose basic attack picked up the
-- floor could never punch anything.
function VoxelGrabController:_trigger(pickup: boolean)
	if not Grab.Enabled or self._busy or not self:Owns() then
		return
	end

	-- ONE BUTTON EACH, which is the whole change: the ability button picks up and the
	-- punch button throws. it used to be that either would throw, so the ability was a
	-- toggle in everything but name and the player had two ways to do one thing and no
	-- way to tell which they had pressed.
	if not pickup then
		if self._holding then
			self:_throwIt()
		end
		return
	end

	-- already carrying: the ability button has nothing left to offer, and making it
	-- throw is exactly the toggle that was asked to go away
	if self._holding then
		return
	end

	-- picking up is refused in the lobby; THROWING is not. carrying a chunk in and
	-- being unable to put it down would strand both the player and the chunk
	local lobby = ControllerLoader:Get("VoxelLobbyController")
	if lobby and lobby:Refuse() then
		return
	end
	self:_pickup()
end

function VoxelGrabController:Owns(): boolean
	return Kit.Is(self._player, "Ability", "Grab")
end

-- true while carrying and also during either animation, so the weapon controller
-- knows the click belongs to this and not to whatever is equipped
function VoxelGrabController:IsHolding(): boolean
	return self._holding or self._busy
end

function VoxelGrabController:_pickup()
	self._busy = true

	self:_once("Pickup", Grab.PickupMarker, function()
		-- DOWN THE CAMERA, like the throw and the punch. sent at the moment the hands
		-- close rather than at the press, so a rip aimed during the wind up goes where
		-- the player is looking when it actually happens.
		local camera = Workspace.CurrentCamera
		self._grab:FireServer(camera and camera.CFrame.LookVector or Vector3.zero)
	end)
end

function VoxelGrabController:_throwIt()
	self._busy = true

	self:_once("Throw", Grab.ThrowMarker, function()
		-- aimed at the moment it leaves the hand, not the moment of the click.
		-- a rock thrown after a half second wind up should go where the player is
		-- looking then.
		-- DOWN THE CAMERA, NOT AT THE CURSOR, which is what the punch has always done --
		-- see Weapons.Punch.CameraAim. throwing at the mouse meant the rock went wherever
		-- the pointer was resting rather than where the player was looking, and the two
		-- only agree under shift lock.
		--
		-- then pitched UP by ThrowAimPitch. a thrown rock drops on the way and players
		-- aim low at something on the ground, so a few degrees of lift is the difference
		-- between hitting the target and landing in front of it.
		local camera = Workspace.CurrentCamera
		local heading = camera and camera.CFrame.LookVector or Vector3.xAxis

		local pitch = Grab.ThrowAimPitch or 0
		if camera and pitch ~= 0 then
			heading = CFrame.fromAxisAngle(camera.CFrame.RightVector, math.rad(pitch)) * heading
		end

		self:_stop("Hold")
		self._throw:FireServer(heading)
	end)
end

-- plays a one shot and runs the action on its marker. if the animation is missing
-- the action runs immediately; if the marker never arrives it runs when the track
-- stops. a missing marker must never leave the player stuck.
function VoxelGrabController:_once(name: string, marker: string, action: () -> ())
	local track = self:_load(name, false)

	if not track then
		action()
		self._busy = false
		return
	end

	local done = false
	local function fire()
		if done then
			return
		end
		done = true
		action()
	end

	local hit = track:GetMarkerReachedSignal(marker):Connect(fire)

	track.Stopped:Once(function()
		hit:Disconnect()
		fire()
		self._busy = false
	end)

	track:Play(0.08)
end

-- the throw is applied here rather than on the server, because this client owns
-- the piece the moment it is let go and a velocity written server side onto a
-- client owned body is only a suggestion. applying it locally means the rock is
-- moving under this machine's own simulation from its first frame.
--
-- reapplied for a few frames because ownership may land a frame or two after this
-- message does, and a write made before it arrives is discarded.
function VoxelGrabController:_launch(model, launch: Vector3, spin: Vector3)
	if not model then
		return
	end

	local hub = model.PrimaryPart
	if not hub then
		return
	end

	-- applied unconditionally for a few frames, never gated on reading the current
	-- velocity. the server writes the launch too, so reading it back says "already
	-- moving" and this bailed out without ever applying anything under local
	-- simulation. whether that happened to work was down to which arrived first,
	-- which is why only some throws dropped.
	task.spawn(function()
		for _ = 1, Grab.LaunchFrames do
			if not hub.Parent then
				return
			end

			hub.AssemblyLinearVelocity = launch
			hub.AssemblyAngularVelocity = spin
			RunService.Heartbeat:Wait()
		end
	end)
end

function VoxelGrabController:_state(holding: boolean)
	if self._holding == holding then
		return
	end

	self._holding = holding
	self.Changed:Fire(holding)

	-- TELL THE BUTTON WHAT IT IS NOW FOR. the kit knows this slot holds the grab; it
	-- has no idea whether the player's hands are full, so the caption for that state
	-- cannot come from Kit.Caption and is pushed from here instead.
	local caption = if holding then Grab.HoldingCaption else nil
	for _, name in { "VoxelTouchController", "VoxelPromptController" } do
		local controller = ControllerLoader:Get(name)
		if controller and controller.Override then
			controller:Override("Ability", caption)
		end
	end

	if holding then
		local hold = self:_load("Hold", true)
		if hold then
			hold:Play(0.15)
		end
	else
		self:_stop("Hold")
	end
end

function VoxelGrabController:_load(name: string, looped: boolean)
	local id = Grab.Animations[name]
	if not id or id == 0 then
		return nil
	end

	local character = self._player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end

	local entry = self._tracks[name]
	if entry and entry.Animator == animator then
		return entry.Track
	end

	local animation = Instance.new("Animation")
	animation.Name = `Grab{name}`
	animation.AnimationId = `rbxassetid://{id}`

	local track = animator:LoadAnimation(animation)
	track.Priority = Enum.AnimationPriority.Action2
	track.Looped = looped

	self._tracks[name] = { Animator = animator, Track = track }
	return track
end

function VoxelGrabController:_stop(name: string)
	local entry = self._tracks[name]
	if entry and entry.Track.IsPlaying then
		entry.Track:Stop(0.15)
	end
end

return VoxelGrabController
