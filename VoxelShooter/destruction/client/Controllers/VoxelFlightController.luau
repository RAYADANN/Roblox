local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Abilities = require(Shared.Config.Abilities)
local Kit = require(Shared.Config.Kit)
local Remotes = require(Shared.Remotes.Remotes)
local Signal = require(Shared.Util.Signal)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Flight = VoxelConfig.Flight
local Pad = VoxelConfig.Controls.Gamepad

local ACTION = "MovementAbility"

local BLOCKED_STATES = {
	Enum.HumanoidStateType.Running,
	Enum.HumanoidStateType.RunningNoPhysics,
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.Landed,
	Enum.HumanoidStateType.Jumping,
}

local VoxelFlightController = {
	Name = "VoxelFlightController",
}

local function axis(positive: Enum.KeyCode, negative: Enum.KeyCode): number
	local value = 0
	if UserInputService:IsKeyDown(positive) then
		value += 1
	end
	if UserInputService:IsKeyDown(negative) then
		value -= 1
	end
	return value
end

function VoxelFlightController:Init()
	self._flying = false
	self._active = false
	self._boostUntil = 0
	self._nextBoost = 0
	self._dashUntil = 0
	self._velocity = Vector3.zero
	self.ActiveChanged = Signal.new()
end

function VoxelFlightController:Start()
	self._player = Players.LocalPlayer
	self._remote = Remotes.Event("VoxelBoost")
	self._stateRemote = Remotes.Event("VoxelFlightState")

	-- the same remote answers in both directions: the client reports entering and
	-- leaving flight, and the server sends false to CANCEL it.
	--
	-- needed because flight is client owned and the round is not. a player lifted
	-- back to the lobby while flying arrives still flying, and the lobby refuses the
	-- toggle -- so they cannot land, and the one control that would fix it is the
	-- control being blocked.
	self._stateRemote.OnClientEvent:Connect(function(on)
		if on == false then
			self:Cancel()
		end
	end)

	-- THE GATE CLOSING PUTS THEM DOWN, and this is the same bug as the one above
	-- arriving by a different route.
	--
	-- rebirthing resets the level and flight unlocks at 10, so a player who rebirths
	-- in the air keeps flying with a button that now refuses them. the toggle is a
	-- TAP, and a tap meant to turn it off is still a press -- which the lock turns
	-- down. the one control that would land them is the control being blocked.
	--
	-- so the ability is taken away rather than merely refused: the toggle goes off,
	-- the flight ends, and they cannot start it again until level 10.
	--
	-- THEY FALL, deliberately. there is nowhere unsafe to land here, so putting them
	-- down where they are is the whole of it -- no search for ground, no teleport.
	self._player:GetAttributeChangedSignal(VoxelConfig.Power.PlayerLevel.Attribute):Connect(function()
		self:_gate()
	end)
	self:_gate()
	Kit.Watch(self._player, "Movement", function()
		self:_gate()
	end)

	-- flight is the movement ability, so it answers to that binding rather than to
	-- a key of its own. Q on a keyboard, the right shoulder on a pad, and neither
	-- named here -- a hero who flies and a hero who dashes fill the same slot.
	--
	-- Q used to fire the mid air dash. that binding is gone rather than moved:
	-- _boost already refused to run unless _flying, so the dash and the toggle
	-- would have been the same key at exactly the times both wanted it. the method
	-- stays for whatever binding it lands on later.
	self._input = ControllerLoader:Get("VoxelInputController")
	if self._input then
		self._input:Bind("MovementAbility", function()
			self:Toggle()
		end)
	else
		warn("[VoxelFlight] no input controller, flight cannot be toggled at all")
	end

	self._player.CharacterRemoving:Connect(function()
		self:Cancel()
	end)
	self._player.CharacterAdded:Connect(function()
		self:Cancel()
	end)

	UserInputService.InputChanged:Connect(function(input, processed)
		if processed or input.UserInputType ~= Enum.UserInputType.MouseWheel then
			return
		end
		self._resync = os.clock() + Flight.CameraZoomResync
	end)

	RunService.Heartbeat:Connect(function(delta)
		self:_step(delta)
	end)
end

function VoxelFlightController:_character()
	local character = self._player.Character
	if not character then
		return nil, nil, nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return nil, nil, nil
	end

	return character, humanoid, root
end

function VoxelFlightController:IsActive(): boolean
	return self._active == true
end

-- drop the ability if the level no longer earns it. safe to call at any time.
--
-- AN UNKNOWN LEVEL ALLOWS, matching the input controller's own gate. LevelOf is nil
-- until the hero loads and Abilities.Locked reads nil as level 1, so trusting it here
-- would cancel the flight of a level 40 player for the moment after they spawn.
function VoxelFlightController:_gate()
	if not (self._active or self._flying or self._bound) then
		return
	end
	if not Kit.Is(self._player, "Movement", "Flight") then
		self:Cancel()
		return
	end

	local level = Abilities.LevelOf(self._player)
	if level == nil or not Abilities.Locked(level, ACTION) then
		return
	end

	self:Cancel()
	self:SetActive(false)
end

function VoxelFlightController:Toggle()
	self:SetActive(not self._active)
end

-- put down, from outside. anything that moves the player somewhere flight is not
-- allowed calls this BEFORE it moves them.
--
-- public because there are two such callers and they arrive by different routes:
-- the round lift comes over a remote from the server, the lobby button is local and
-- never touches the wire. both want the identical teardown, and the alternative was
-- each reaching into _exit -- two callers of a private method is how the two paths
-- start to drift.
--
-- no-op when not flying, so no caller has to ask first.
function VoxelFlightController:Cancel()
	self:SetActive(false)
	if not self._flying then
		self:_releaseCamera()
		return
	end

	self:_exit(self._flightHumanoid)
end

-- every path in or out of flight goes through here, so the on screen prompt has
-- one thing to listen to. it used to be a bare assignment in three places, which is
-- fine until something outside the controller needs to know.
function VoxelFlightController:SetActive(on: boolean)
	if on and not Kit.Is(self._player, "Movement", "Flight") then return end
	on = on == true
	if self._active == on then
		return
	end

	self._active = on
	self.ActiveChanged:Fire(on)
end

function VoxelFlightController:_enter(humanoid: Humanoid, root: BasePart)
	self._flying = true
	self._flightHumanoid = humanoid
	self:_loadTracks(humanoid)

	if self._stateRemote then
		self._stateRemote:FireServer(true)
	end
	self._velocity = root.AssemblyLinearVelocity

	-- a punch borrows WalkSpeed for CommitTime, so taking off mid punch would sample
	-- the REDUCED value below and save it as the player's real walking speed, then
	-- write it back on landing. that is a permanent slowdown -- every later punch
	-- then saves the already-slowed value as its own base -- and only respawning
	-- cleared it. asking the weapon controller to let go first is what makes the
	-- sample honest.
	--
	-- resolved here rather than in Start, because the two controllers reference each
	-- other and whichever starts second would get nil.
	self._weapons = self._weapons or ControllerLoader:Get("VoxelWeaponController")
	if self._weapons and self._weapons.ReleaseCommit then
		self._weapons:ReleaseCommit()
	end

	self._walkSpeed = humanoid.WalkSpeed > 0 and humanoid.WalkSpeed or Flight.DefaultWalkSpeed
	self._jumpPower = humanoid.JumpPower > 0 and humanoid.JumpPower or Flight.DefaultJumpPower
	self._jumpHeight = humanoid.JumpHeight > 0 and humanoid.JumpHeight or Flight.DefaultJumpHeight

	humanoid.WalkSpeed = 0
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0

	self._surfaces = {}
	for _, part in humanoid.Parent:GetDescendants() do
		if part:IsA("BasePart") then
			self._surfaces[part] = part.CustomPhysicalProperties or false
			local density = part.CurrentPhysicalProperties.Density
			part.CustomPhysicalProperties = PhysicalProperties.new(
				density,
				Flight.Friction,
				Flight.Elasticity,
				Flight.FrictionWeight,
				Flight.ElasticityWeight
			)
		end
	end

	for _, state in BLOCKED_STATES do
		humanoid:SetStateEnabled(state, false)
	end
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	self:_mute(root, true)
	self:_holdCamera(root)

	local attachment = Instance.new("Attachment")
	attachment.Name = "FlightAttachment"
	attachment.Parent = root

	local mover = Instance.new("LinearVelocity")
	mover.Name = "FlightVelocity"
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.MaxForce = math.max(root.AssemblyMass, 1) * Flight.MaxAcceleration
	mover.VectorVelocity = self._velocity
	mover.Parent = root

	-- without this the character is a free rigid body: any glancing collision at
	-- speed spins it and it never rights itself, because nothing owns orientation
	-- while the humanoid's own locomotion is switched off.
	local align = Instance.new("AlignOrientation")
	align.Name = "FlightOrientation"
	align.Attachment0 = attachment
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.RigidityEnabled = true
	align.CFrame = CFrame.lookAt(Vector3.zero, self:_facing(root))
	align.Parent = root

	self._attachment = attachment
	self._mover = mover
	self._align = align
end

function VoxelFlightController:_loadTracks(humanoid: Humanoid)
	if self._tracks and self._trackOwner == humanoid then
		return
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		warn("[VoxelFlight] humanoid has no Animator, flight animations will not play")
		return
	end

	self._tracks = {}
	self._trackOwner = humanoid

	for name, id in Flight.Animations do
		if type(id) == "number" and id > 0 then
			local animation = Instance.new("Animation")
			animation.Name = name
			animation.AnimationId = `rbxassetid://{id}`

			local track = animator:LoadAnimation(animation)
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = not Flight.OneShot[name]
			self._tracks[name] = track
		end
	end
end

function VoxelFlightController:_setAnimation(name: string?)
	if self._animation == name then
		return
	end

	local previous = self._animation and self._tracks and self._tracks[self._animation]
	if previous then
		previous:Stop(Flight.AnimationFade)
	end

	self._animation = name

	local track = name and self._tracks and self._tracks[name]
	if track then
		track:Play(Flight.AnimationFade)
	end
end

function VoxelFlightController:_pickAnimation(drive: number, strafe: number, boosting: boolean): string
	-- the dash holds for the length of its own animation rather than for the whole
	-- boost, so a charge that is shorter than the boost hands back to normal flight
	-- instead of freezing on the last frame.
	if os.clock() < self._dashUntil then
		return "Dash"
	end
	if drive == 0 and strafe == 0 then
		return "Idle"
	end

	if not self:_locked() then
		return "Forward"
	end

	if math.abs(drive) >= math.abs(strafe) then
		return if drive > 0 then "Forward" else "Back"
	end
	return if strafe > 0 then "Right" else "Left"
end

function VoxelFlightController:_holdCamera(root: BasePart)
	if not Flight.HoldCameraDistance or self._bound then
		return
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local focus = root.Position + Flight.CameraFocusOffset
	self._distance = math.clamp(
		(camera.CFrame.Position - focus).Magnitude,
		math.max(self._player.CameraMinZoomDistance, 0.5),
		self._player.CameraMaxZoomDistance
	)

	self._bound = true
	RunService:BindToRenderStep("VoxelFlightCamera", Enum.RenderPriority.Camera.Value + 1, function()
		self:_placeCamera()
	end)
end

function VoxelFlightController:_placeCamera()
	if not self._active or not Kit.Is(self._player, "Movement", "Flight") then
		self:Cancel()
		return
	end
	local camera = Workspace.CurrentCamera
	local character = self._player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not camera or not root or not self._distance then
		return
	end

	local focus = root.Position + Flight.CameraFocusOffset
	local look = camera.CFrame.LookVector
	if look.Magnitude < 0.001 then
		return
	end

	local current = (camera.CFrame.Position - focus).Magnitude

	if os.clock() >= self._boostUntil then
		self._distance = current
		return
	end

	if os.clock() < (self._resync or 0) or current > self._distance then
		self._distance = current
	end

	camera.CFrame = CFrame.lookAt(focus - look.Unit * self._distance, focus)
end

function VoxelFlightController:_releaseCamera()
	if not self._bound then
		return
	end

	RunService:UnbindFromRenderStep("VoxelFlightCamera")
	self._bound = false
	self._distance = nil
end

-- whether the character is held facing the camera, which is what decides between the
-- directional flight animations and a plain forward.
--
-- a pad has no mouse to lock, so this read false there forever and every direction
-- played the forward animation. shift lock on a controller is ours -- the rotation
-- type toggle on the d-pad -- so that is the thing to ask.
--
-- a touchscreen has no mouse either, and for the same reason: its shift lock is the
-- on screen button, and MouseBehavior on a phone is whatever it was left at.
function VoxelFlightController:_locked(): boolean
	if self._input and (self._input:IsGamepad() or self._input:IsTouch()) then
		return self._input:IsShiftLocked()
	end
	return UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
end

function VoxelFlightController:_facing(root: BasePart): Vector3
	local own = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)

	if not self:_locked() then
		local travel = self._heading or Vector3.zero
		local flat = Vector3.new(travel.X, 0, travel.Z)
		if flat.Magnitude > 0.001 then
			return flat.Unit
		end
		return if own.Magnitude > 0.001 then own.Unit else Vector3.zAxis
	end

	local camera = Workspace.CurrentCamera
	local look = camera and camera.CFrame.LookVector or root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)

	if flat.Magnitude < 0.001 then
		flat = own
	end
	if flat.Magnitude < 0.001 then
		return Vector3.zAxis
	end

	return flat.Unit
end

function VoxelFlightController:_exit(humanoid: Humanoid?)
	humanoid = self._flightHumanoid or humanoid
	self._flightHumanoid = nil
	self._flying = false
	self:SetActive(false)
	self:_setAnimation(nil)
	self:_releaseCamera()

	if self._stateRemote then
		self._stateRemote:FireServer(false)
	end

	if self._align then
		self._align:Destroy()
		self._align = nil
	end
	if self._mover then
		self._mover:Destroy()
		self._mover = nil
	end
	if self._attachment then
		self._attachment:Destroy()
		self._attachment = nil
	end

	if self._surfaces then
		for part, properties in self._surfaces do
			if part.Parent then
				part.CustomPhysicalProperties = properties or nil
			end
		end
		self._surfaces = nil
	end


	self:_mute(nil, false)

	if humanoid and humanoid.Parent then
		humanoid.WalkSpeed = self._walkSpeed or Flight.DefaultWalkSpeed
		humanoid.JumpPower = self._jumpPower or Flight.DefaultJumpPower
		humanoid.JumpHeight = self._jumpHeight or Flight.DefaultJumpHeight

		for _, state in BLOCKED_STATES do
			humanoid:SetStateEnabled(state, true)
		end
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

-- Roblox's own character sounds, silenced for the length of a flight.
--
-- the running loop is the one that matters and blocking its STATE does not stop it:
-- the core sound script drives that loop from the humanoid's velocity, not from the
-- state machine, so a character flying fast still reads as running to it and played
-- footsteps over open air on every device.
--
-- by VOLUME rather than by stopping it. the core script owns Playing and will set it
-- back the moment the velocity says so, where a volume it never writes after creation
-- stays where it is put.
--
-- restoring walks what was MUTED rather than the config list, so a character that
-- changed mid flight cannot leave a sound silenced on a body nothing will revisit.
function VoxelFlightController:_mute(root: BasePart?, quiet: boolean)
	if quiet then
		if not root or not Flight.MuteSounds then
			return
		end
		self._muted = self._muted or {}
		for _, name in Flight.MuteSounds do
			local sound = root:FindFirstChild(name)
			if sound and sound:IsA("Sound") and self._muted[sound] == nil then
				self._muted[sound] = sound.Volume
				sound.Volume = 0
			end
		end
		return
	end

	if not self._muted then
		return
	end
	for sound, volume in self._muted do
		if sound.Parent then
			sound.Volume = volume
		end
	end
	self._muted = nil
end

-- a punch landed while airborne. flight owns movement here, so the commit has to be
-- paid out of flight speed rather than WalkSpeed, which is pinned to zero.
--
-- the longest pending window wins rather than the newest, so a fast combo cannot
-- shorten its own slowdown by re-committing.
function VoxelFlightController:Commit(duration: number)
	self._commitUntil = math.max(self._commitUntil or 0, os.clock() + duration)
end

function VoxelFlightController:_boost()
	if not self._flying then
		return
	end

	local now = os.clock()
	if now < self._nextBoost then
		return
	end

	self._boostUntil = now + Flight.BoostDuration
	self._nextBoost = now + Flight.BoostDuration + Flight.BoostCooldown

	local camera = ControllerLoader:Get("VoxelCameraController")
	if camera then
		camera:Dash()
	end

	local dash = self._tracks and self._tracks.Dash
	local length = dash and dash.Length or 0
	self._dashUntil = now + (if length > 0 then length else Flight.BoostDuration)

	self._remote:FireServer()
end

-- the thumbstick, as strafe and drive, from the module that owns it.
--
-- MoveDirection is the obvious place to read this and the wrong one: _enter pins
-- WalkSpeed to 0 for the whole flight, and a humanoid told to move at zero speed is
-- not reliably reporting a direction. GetMoveVector is the RAW stick, taken before
-- WalkSpeed is anywhere near it, and it is already camera relative with -Z forward --
-- the same shape the pad branch above gets from Move().
--
-- MoveDirection is still the fallback, for a client whose PlayerModule has been
-- replaced or has not loaded. it is world space and flat, so it is resolved against
-- the FLAT camera axes rather than the pitched forward: taking it against the pitched
-- vector would shorten the input as the camera tilted and stop the character dead
-- when looking straight down.
function VoxelFlightController:_stick(humanoid: Humanoid, forward: Vector3, right: Vector3): Vector2
	if not self._controls then
		local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
		local module = scripts and scripts:FindFirstChild("PlayerModule")
		if module then
			local ok, controls = pcall(function()
				return require(module):GetControls()
			end)
			if ok then
				self._controls = controls
			end
		end
	end

	if self._controls then
		local ok, vector = pcall(function()
			return self._controls:GetMoveVector()
		end)
		if ok and typeof(vector) == "Vector3" and vector.Magnitude > 0.001 then
			local move = Vector2.new(vector.X, -vector.Z)
			return if move.Magnitude > 1 then move.Unit else move
		end
	end

	local flat = Vector3.new(forward.X, 0, forward.Z)
	flat = if flat.Magnitude > 0.001 then flat.Unit else Vector3.zAxis

	local direction = humanoid.MoveDirection
	return Vector2.new(direction:Dot(right), direction:Dot(flat))
end

function VoxelFlightController:_step(delta: number)
	self:_gate()
	local character, humanoid, root = self:_character()

	if not self._active or not humanoid then
		if self._flying then
			self:_exit(humanoid)
		end
		return
	end

	if not self._flying then
		self:_enter(humanoid, root)
	end

	if not self._mover or not self._mover.Parent then
		return
	end

	-- MaxForce is sized from the character's MASS, and mass is not constant: gaining
	-- a size band mid flight makes the body heavier while the force holding it up
	-- stays at whatever it was on take off. the mover then cannot carry its own
	-- weight and the character sinks, which is why toggling flight fixed it -- that
	-- rebuilt the mover against the new mass.
	--
	-- mass also moves for reasons that have nothing to do with size, so this reads
	-- the assembly rather than watching the scale attribute.
	--
	-- compared before writing: this runs every frame, mass is unchanged on almost
	-- all of them, and writing a constraint property is a physics change rather than
	-- a plain field set.
	local wanted = math.max(root.AssemblyMass, 1) * Flight.MaxAcceleration
	if math.abs(self._mover.MaxForce - wanted) > 0.01 then
		self._mover.MaxForce = wanted
	end

	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local forward = camera.CFrame.LookVector
	local right = camera.CFrame.RightVector
	right = Vector3.new(right.X, 0, right.Z)
	if right.Magnitude > 0.001 then
		right = right.Unit
	end

	local direction = Vector3.zero
	local drive, strafe = 0, 0
	local push = 0

	if not UserInputService:GetFocusedTextBox() then
		local lift

		-- a pad has none of the keys this used to read. flight moved on W/A/S/D and
		-- climbed on space and C, so toggling it on a controller left the player
		-- hovering with nothing that could move them -- the ability turned on and
		-- took away walking without giving anything back.
		--
		-- the stick replaces the two axes rather than adding to them: mixing an
		-- analog push with a digital key would let a half held stick be overridden
		-- to full by a keyboard that is not there.
		local pad = self._input
		if pad and pad:IsGamepad() then
			local move = pad:Move()
			drive, strafe = move.Y, move.X

			lift = 0
			if pad:IsButtonDown(Pad.Up) then
				lift += 1
			end
			if pad:IsButtonDown(Pad.Down) then
				lift -= 1
			end
		elseif pad and pad:IsTouch() then
			-- a phone has neither the keys nor a stick to poll, and flight read the
			-- keyboard on anything that was not a pad -- so toggling it on a phone
			-- was the same dead hover the pad used to give.
			local move = self:_stick(humanoid, forward, right)
			drive, strafe = move.Y, move.X

			-- the climb is the jump button, which is dead weight while flying
			-- otherwise. there is no descend button and none is needed: forward
			-- carries the camera's pitch, so looking down and pushing is the dive.
			lift = 0
			self._touch = self._touch or ControllerLoader:Get("VoxelTouchController")
			if self._touch and self._touch:IsJumpHeld() then
				lift = 1
			end
		else
			drive = axis(Enum.KeyCode.W, Enum.KeyCode.S)
			strafe = axis(Enum.KeyCode.D, Enum.KeyCode.A)
			lift = axis(Enum.KeyCode.Space, Enum.KeyCode.C)
			if lift == 0 and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				lift = -1
			end
		end

		-- how hard the player is pushing, taken from the AXES and not from the summed
		-- vector, and taken before they can cancel each other.
		--
		-- forward carries the camera's pitch. holding forward and up while looking
		-- down pointed one input down and the other up, and the sum came out around
		-- half length -- looking straight down it came out at zero. the old clamp
		-- only ever SHORTENED an over-long vector, so a cancelled one was left short
		-- and flown at half speed.
		--
		-- reading the axes keeps an analog stick analog: a half held stick is a push
		-- of 0.5 and still flies at half speed, which normalising the sum would have
		-- thrown away.
		push = math.min(math.sqrt(drive * drive + strafe * strafe + lift * lift), 1)
		direction = forward * drive + right * strafe + Vector3.yAxis * lift
	end

	-- length carries the push, direction carries only the heading. the guard is
	-- against Unit on a zero vector, which is where the axes cancelled exactly --
	-- looking straight down while asking to go both forward and up is a genuinely
	-- contradictory request and correctly produces no movement.
	if direction.Magnitude > 0.001 then
		direction = direction.Unit * push
	else
		direction = Vector3.zero
	end

	self._heading = direction

	local boosting = os.clock() < self._boostUntil
	local speed = if boosting then Flight.BoostSpeed else Flight.Speed

	-- a punch thrown in the air costs speed, the way one thrown on the ground costs
	-- WalkSpeed. without this, flying was strictly the faster way to punch
	if os.clock() < (self._commitUntil or 0) then
		speed *= Flight.CommitScale
	end

	local target = direction * speed

	local alpha = math.clamp(Flight.Responsiveness * delta * 60, 0, 1)
	self._velocity = self._velocity:Lerp(target, alpha)
	self._mover.VectorVelocity = self._velocity

	if self._align then
		self._align.CFrame = CFrame.lookAt(Vector3.zero, self:_facing(root))
	end

	self:_setAnimation(self:_pickAnimation(drive, strafe, boosting))
end

return VoxelFlightController
