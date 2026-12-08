local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes.Remotes)
local Signal = require(Shared.Util.Signal)
local Kit = require(Shared.Config.Kit)
local HeroTuning = require(Shared.Config.HeroTuning)
local LeapMotion = require(Shared.Util.LeapMotion)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)
local Leap = VoxelConfig.Leap
local VoxelLeapController = { Name = "VoxelLeapController" }

local function gravityCorrection(root)
	local mass = root.AssemblyMass
	if root.Anchored or not (mass > 0 and mass < math.huge) then return Vector3.zero end
	local existing = Vector3.zero
	for _, child in root:GetChildren() do
		if child.Name == "Weight" and child:IsA("VectorForce") then
			local force = child.Force
			if math.abs(force.X) < math.huge and math.abs(force.Y) < math.huge and math.abs(force.Z) < math.huge then
				existing += force
			end
		end
	end
	return Vector3.new(0, mass * (Workspace.Gravity - Leap.Gravity), 0) - existing
end

function VoxelLeapController:Init()
	self._charging, self._charge, self._serial = false, 0, 0
	self._beams = {}
	self.Changed = Signal.new()
end

function VoxelLeapController:Start()
	self._player = Players.LocalPlayer
	self._remote = Remotes.Event("VoxelLeapControl")
	self._contactRemote = Remotes.Event("VoxelLeapContact")
	Remotes.Event("VoxelLeapImpact").OnClientEvent:Connect(function(point, normal)
		local root = self._player.Character and self._player.Character:FindFirstChild("HumanoidRootPart")
		local fall = ControllerLoader:Get("VoxelFallController")
		if root and fall then fall:Impact(root, point, normal) end
	end)
	self._folder = Instance.new("Folder")
	self._folder.Name, self._folder.Parent = "VoxelLeapArc", Workspace

	-- ONE ANCHORED PART AT THE ORIGIN, holding every attachment the ribbon hangs off.
	--
	-- a Beam needs two Attachments and an Attachment needs a part, so rather than a part
	-- per point this parks a single identity-CFrame host and moves the attachments in
	-- world space -- Position on a part sitting at the origin IS the world position.
	self._anchor = Instance.new("Part")
	self._anchor.Name, self._anchor.Anchored, self._anchor.Transparency = "ArcAnchor", true, 1
	self._anchor.Size, self._anchor.CFrame = Vector3.one, CFrame.new()
	self._anchor.CanCollide, self._anchor.CanQuery, self._anchor.CanTouch = false, false, false
	self._anchor.Parent = self._folder
	local input = ControllerLoader:Get("VoxelInputController")
	input:Bind("MovementAbility", function() self:_begin() end, function() self:_release() end)

	-- THE PUNCH, watched by the WALL system rather than the other way round. the weapon
	-- controller has no business knowing walls exist, and this is the same self-gating
	-- every ability does: it fires for every punch and only acts on the ones thrown by
	-- somebody holding a wall.
	input:Bind("Punch", function() self:_punchNudge() end)
	UserInputService.InputBegan:Connect(function(key, processed)
		if not processed and (key.KeyCode == Enum.KeyCode.Space or key.KeyCode == Enum.KeyCode.ButtonA) then self:Jump() end
	end)
	Remotes.Event("VoxelLeapState").OnClientEvent:Connect(function(packet)
		if packet.Serial <= self._serial then return end
		self._serial = packet.Serial
		if self._predictedHopAt and (packet.Phase == "WallLand" or packet.Phase == "Cling" or packet.Phase == "Sliding") then return end
		if packet.PassThrough and self._pendingContact then
			self._ignoredParts = self._ignoredParts or {}
			table.insert(self._ignoredParts, self._pendingContact.Part)
		elseif packet.Phase ~= "Airborne" then
			self._ignoredParts = nil
		end
		self._pendingContact = nil
		self:_clearMotion()
		self._packet = if packet.Phase == "Idle" then nil else packet
		if packet.Phase ~= "Charge" then self._charging = false self:_clearArc() end
		local root = packet.Root
		if root and root.Parent then
			local humanoid = root.Parent:FindFirstChildOfClass("Humanoid")
			root.AssemblyAngularVelocity = Vector3.zero
			if packet.Phase == "WallLand" or packet.Phase == "Cling" or packet.Phase == "Sliding" then
				self._predictedGrabAt = nil
				for _, saved in packet.Collisions do if saved.Part.Parent then saved.Part.CanCollide = saved.CanCollide end end
				self:_holdWall(root, packet.Normal, packet.Phase == "Sliding")
			elseif packet.Phase == "WallHop" then
				self:_hop(root, packet.Normal, self._predictedHopAt ~= nil)
				self._predictedHopAt = nil
			elseif packet.Phase == "Airborne" then
				root.Anchored = false
				root.AssemblyLinearVelocity = packet.Velocity
				local orientationAttachment = Instance.new("Attachment")
				orientationAttachment.Name, orientationAttachment.Parent = "LeapOrientationAttachment", root
				local align = Instance.new("AlignOrientation")
				align.Name, align.Attachment0 = "LeapOrientation", orientationAttachment
				align.Mode = Enum.OrientationAlignmentMode.OneAttachment
				align.RigidityEnabled = true
				align.CFrame = CFrame.lookAt(Vector3.zero, packet.Facing)
				align.Parent = root
				self._align, self._orientationAttachment = align, orientationAttachment
				if humanoid then humanoid.AutoRotate = false end
				local attachment = Instance.new("Attachment")
				attachment.Name, attachment.Parent = "LeapGravityAttachment", root
				local force = Instance.new("VectorForce")
				force.Name, force.Attachment0 = "LeapGravity", attachment
				force.RelativeTo, force.ApplyAtCenterOfMass = Enum.ActuatorRelativeTo.World, true
				force.Force = gravityCorrection(root)
				force.Parent = root
				self._force, self._attachment = force, attachment
				if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Physics) end
			elseif packet.Phase == "Idle" then
				self._wallNormal, self._wallRestore, self._predictedGrabAt, self._predictedHopAt, self._hopAt = nil, nil, nil, nil, nil
				root.Anchored = false
				for _, saved in packet.Collisions do if saved.Part.Parent then saved.Part.CanCollide = saved.CanCollide end end
				if humanoid then humanoid.AutoRotate = packet.AutoRotate humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end
			elseif packet.Phase ~= "Sliding" then
				root.Anchored = true
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = packet.Frame
			end
		end
		self.Changed:Fire(self._charging, packet.Phase)
	end)
	Kit.Watch(self._player, "Movement", function(ability)
		if ability ~= "Leap" then self:Cancel() end
	end)
	self._player.CharacterRemoving:Connect(function() self:Cancel() end)
	UserInputService.WindowFocusReleased:Connect(function() if self._charging then self:Cancel() end end)
	RunService.RenderStepped:Connect(function(delta) self:_step(delta) end)
	RunService.PreSimulation:Connect(function(delta)
		local packet = self._packet
		if packet and packet.Phase == "Airborne" then
			for _, saved in packet.Collisions do if saved.Part.Parent then saved.Part.CanCollide = false end end
			self:_contactStep(delta)
		end
		if self._force and packet and packet.Root and packet.Root.Parent then
			self._force.Force = gravityCorrection(packet.Root)
		end
	end)
end

function VoxelLeapController:Owns()
	return Leap.Enabled and Kit.Is(self._player, "Movement", "Leap")
end

function VoxelLeapController:IsCharging()
	return self._charging
end

function VoxelLeapController:_direction()
	local camera = Workspace.CurrentCamera
	local character = self._player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if camera then camera.CFrame.LookVector elseif root then root.CFrame.LookVector else -Vector3.zAxis
end

function VoxelLeapController:_begin()
	if not self:Owns() or self._charging then return end
	local phase = self._player:GetAttribute("LeapPhase")
	if phase and phase ~= "Idle" then return end
	local character = self._player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.FloorMaterial == Enum.Material.Air then return end
	self._charging, self._charge, self._beganAt = true, 0, os.clock()
	self._remote:FireServer("Begin", self:_direction())
	self.Changed:Fire(true, "Charge")
end

function VoxelLeapController:_release()
	if not self._charging then return end
	self._charging = false
	self:_clearArc()
	self._remote:FireServer("Release", self:_direction())
	self.Changed:Fire(false, "Launching")
end

function VoxelLeapController:Jump()
	if not self:Owns() then return end
	-- PREDICTED LOCALLY, which is why gating only the server did nothing: the hop was
	-- already on screen before the server ever answered, so wall jumping looked alive
	-- while clinging -- the half that was meant to stay -- was the part that broke.
	if HeroTuning.WallJump and self._wallNormal and os.clock() - (self._hopAt or -math.huge) >= Leap.WallJumpCooldown then
		local root = self._player.Character and self._player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			self:_hop(root, self._wallNormal, false)
			self._predictedHopAt = os.clock()
			if self._packet then self._packet.Phase = "WallHop" end
		end
	end
	self._remote:FireServer("Jump", self:_direction())
end

-- pushed into the pocket the punch just opened.
--
-- DRIVEN THROUGH THE MOVER THAT ALREADY HOLDS THEM rather than by writing the root.
-- the cling is a LinearVelocity pinned at zero and the client owns this root, so
-- setting a CFrame from anywhere would be fought by the constraint still asking for
-- zero. changing what that constraint asks for IS the movement.
--
-- the hold is restored to whatever the phase wants afterwards -- still zero while
-- clinging, still falling while sliding -- so a nudge cannot leave them drifting.
function VoxelLeapController:_punchNudge()
	local spec = Leap.WallPunchNudge
	if not spec or not self:Owns() or not self._wallNormal then
		return
	end

	local normal = self._wallNormal
	task.delay(spec.Delay or 0.12, function()
		local mover = self._wallMoverInstance
		-- re-checked at the moment it fires: the punch may have brought the wall down
		-- and dropped them already, and pushing a falling player sideways is not a nudge
		if not mover or not mover.Parent or self._wallNormal ~= normal then
			return
		end

		mover.VectorVelocity = -normal * (spec.Speed or 14)

		task.delay(spec.Time or 0.18, function()
			if not mover.Parent or self._wallMoverInstance ~= mover then
				return
			end
			local sliding = self._packet ~= nil and self._packet.Phase == "Sliding"
			mover.VectorVelocity = if sliding then -Vector3.yAxis * Leap.WallSlideSpeed else Vector3.zero
		end)
	end)
end

function VoxelLeapController:_wallMover(root, velocity)
	local attachment = Instance.new("Attachment")
	attachment.Name, attachment.Parent = "WallMovementAttachment", root
	local mover = Instance.new("LinearVelocity")
	mover.Name, mover.Attachment0 = "WallMovement", attachment
	mover.RelativeTo, mover.MaxForce = Enum.ActuatorRelativeTo.World, math.huge
	mover.VectorVelocity, mover.Parent = velocity, root
	self._wallMoverInstance, self._wallAttachment = mover, attachment
end

function VoxelLeapController:_wallOrientation(root, normal)
	local attachment = Instance.new("Attachment")
	attachment.Name, attachment.Parent = "LeapOrientationAttachment", root
	local align = Instance.new("AlignOrientation")
	align.Name, align.Attachment0 = "LeapOrientation", attachment
	align.Mode, align.RigidityEnabled = Enum.OrientationAlignmentMode.OneAttachment, true
	align.CFrame, align.Parent = CFrame.lookAt(Vector3.zero, -normal), root
	self._align, self._orientationAttachment = align, attachment
end

function VoxelLeapController:_holdWall(root, normal, sliding)
	self:_clearMotion()
	local humanoid = root.Parent:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	self._wallRestore = self._wallRestore or { Humanoid = humanoid, AutoRotate = if self._packet then self._packet.AutoRotate else humanoid.AutoRotate }
	self._wallNormal = normal
	root.Anchored = false
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	humanoid.AutoRotate = false
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	self:_wallOrientation(root, normal)
	self:_wallMover(root, if sliding then -Vector3.yAxis * Leap.WallSlideSpeed else Vector3.zero)
end

function VoxelLeapController:_hop(root, normal, predicted)
	self:_clearMotion()
	local humanoid = root.Parent:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	if not predicted then self._hopAt = os.clock() end
	self._wallNormal, self._predictedGrabAt = nil, nil
	self._jumpHeight = root.Position.Y
	self._nextGrab = self._hopAt + Leap.WallHopBoostTime
	root.Anchored = false
	root.AssemblyAngularVelocity = Vector3.zero
	humanoid.AutoRotate = false
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	self:_wallOrientation(root, normal)
	local velocity = normal * Leap.WallPullSpeed + Vector3.yAxis * Leap.WallJumpUp
	if not predicted then root.AssemblyLinearVelocity = velocity end
	if os.clock() - self._hopAt < Leap.WallHopBoostTime then self:_wallMover(root, velocity) end
end

function VoxelLeapController:Cancel()
	self:_clearMotion()
	local packet = self._packet
	if packet and packet.Root and packet.Root.Parent then
		packet.Root.Anchored = false
		for _, saved in packet.Collisions do if saved.Part.Parent then saved.Part.CanCollide = saved.CanCollide end end
		local humanoid = packet.Root.Parent:FindFirstChildOfClass("Humanoid")
		if humanoid then humanoid.AutoRotate = packet.AutoRotate humanoid:ChangeState(Enum.HumanoidStateType.Freefall) end
	end
	self._pendingContact, self._ignoredParts = nil, nil
	local restore = self._wallRestore
	if restore and restore.Humanoid.Parent then
		restore.Humanoid.AutoRotate = restore.AutoRotate
		restore.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
	self._wallNormal, self._wallRestore, self._predictedGrabAt, self._predictedHopAt, self._hopAt = nil, nil, nil, nil, nil
	self._packet, self._charging = nil, false
	self:_clearArc()
	if self._remote then self._remote:FireServer("Cancel", Vector3.zero) end
	self.Changed:Fire(false, "Idle")
end

function VoxelLeapController:_clearMotion()
	if self._wallMoverInstance then self._wallMoverInstance:Destroy() self._wallMoverInstance = nil end
	if self._wallAttachment then self._wallAttachment:Destroy() self._wallAttachment = nil end
	if self._align then self._align:Destroy() self._align = nil end
	if self._orientationAttachment then self._orientationAttachment:Destroy() self._orientationAttachment = nil end
	if self._force then self._force:Destroy() self._force = nil end
	if self._attachment then self._attachment:Destroy() self._attachment = nil end
end

function VoxelLeapController:_contactStep(delta)
	local packet = self._packet
	local root = packet.Root
	local humanoid = root and root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	if self._pendingContact then
		if os.clock() - self._pendingContact.At > Leap.ContactTimeout then self:Cancel() end
		return
	end
	local params = RaycastParams.new()
	params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	local excluded = table.clone(self._ignoredParts or {})
	for _, player in Players:GetPlayers() do if player.Character then table.insert(excluded, player.Character) end end
	params.FilterDescendantsInstances = excluded
	local velocity = root.AssemblyLinearVelocity
	local travel = velocity * delta - Vector3.yAxis * (Leap.Gravity * delta * delta * 0.5)
	local height = humanoid.HipHeight + root.Size.Y / 2
	local hit = Workspace:Raycast(root.Position, travel, params)
	local horizontal = Vector3.new(travel.X, 0, travel.Z)
	if horizontal.Magnitude > 0.001 then
		local clearance = Leap.SurfaceOffset * root.Size.Y / 2 + Leap.ContactSkin
		local wall = Workspace:Raycast(root.Position, travel + horizontal.Unit * clearance, params)
		if wall and math.abs(wall.Normal.Y) <= Leap.MaxWallNormalY then hit = wall end
	end
	local floor = if velocity.Y <= 0 then Workspace:Raycast(root.Position, travel - Vector3.yAxis * (height + Leap.ContactSkin), params) else nil
	if floor and floor.Normal.Y >= Leap.MinFloorNormalY then hit = floor end
	if not hit then return end
	local normal = hit.Normal
	local isFloor = normal.Y >= Leap.MinFloorNormalY and velocity.Y <= 0
	if not isFloor and math.abs(normal.Y) > Leap.MaxWallNormalY then return end
	local offset = if isFloor then Vector3.yAxis * (height + Leap.ContactSkin) else normal * (Leap.SurfaceOffset * root.Size.Y / 2 + Leap.ContactSkin)
	local position = hit.Position + offset
	root.Anchored = true
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	root.CFrame = CFrame.lookAt(position, position + packet.Facing)
	self._pendingContact = { At = os.clock(), Part = hit.Instance }
	self._contactRemote:FireServer(packet.Serial, hit.Position)
end

function VoxelLeapController:_tryGrab()
	if not self:Owns() or self._wallNormal or self._predictedHopAt or os.clock() < (self._nextGrab or 0) then return end
	-- NO LEAP, NO GRAB.
	--
	-- this read "if packet and packet.Phase ~= WallHop", which does NOTHING when packet
	-- is nil -- and packet is nil for every ordinary jump. so the one guard meant to keep
	-- this inside a leap was skipped by exactly the case it had to catch, and the client
	-- clung locally before the server was even asked.
	local packet = self._packet
	if not packet or packet.Phase ~= "WallHop" then return end
	local character = self._player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not humanoid or humanoid.FloorMaterial ~= Enum.Material.Air or humanoid.MoveDirection.Magnitude < 0.1 then return end
	if packet and self._jumpHeight and root.Position.Y < self._jumpHeight + Leap.MinRegrabHeight and root.AssemblyLinearVelocity.Y > 0 then return end
	local params = RaycastParams.new()
	params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	params.FilterDescendantsInstances = { character }
	local direction = humanoid.MoveDirection.Unit
	local reach = Leap.SurfaceOffset * root.Size.Y / 2 + Leap.RegrabReach
	local hit = Workspace:Raycast(root.Position, direction * reach, params)
	if hit and math.abs(hit.Normal.Y) <= Leap.MaxWallNormalY and hit.Normal:Dot(direction) < -0.4 then
		self._nextGrab = os.clock() + Leap.GrabRequestInterval
		self._predictedGrabAt = os.clock()
		self:_holdWall(root, hit.Normal, false)
		self._remote:FireServer("Grab", direction)
	end
end

function VoxelLeapController:_step(delta)
	if self._predictedGrabAt and os.clock() - self._predictedGrabAt > Leap.WallGrabTimeout then self:Cancel() end
	if self._predictedHopAt and os.clock() - self._predictedHopAt > Leap.WallGrabTimeout then self:Cancel() end
	if not self._wallNormal and self._hopAt and os.clock() - self._hopAt >= Leap.WallHopBoostTime then
		if self._wallMoverInstance then self._wallMoverInstance:Destroy() self._wallMoverInstance = nil end
		if self._wallAttachment then self._wallAttachment:Destroy() self._wallAttachment = nil end
	end
	self:_tryGrab()
	if self._charging then
		if os.clock() - self._beganAt > Leap.ChargeTimeout then self:Cancel() return end
		self._charge = math.clamp((os.clock() - self._beganAt) / Leap.ChargeTime, 0, 1)
		local root = self._player.Character and self._player.Character:FindFirstChild("HumanoidRootPart")
		if root then self:_drawArc(root) end
	end
end

-- one ribbon segment, made once and reused.
function VoxelLeapController:_segment(index: number)
	local segment = self._beams[index]
	if segment then
		return segment
	end

	local from = Instance.new("Attachment")
	from.Parent = self._anchor
	local to = Instance.new("Attachment")
	to.Parent = self._anchor

	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = from, to
	-- FaceCamera is what stops a flat ribbon disappearing when it is edge on, which a
	-- ballistic arc is for most of its length from behind the thrower
	beam.FaceCamera, beam.LightEmission, beam.LightInfluence = true, Leap.ArcBeamGlow or 0.55, 0
	beam.Segments = 1

	-- set once at creation: the texture never changes per frame, and writing it on every
	-- draw would restart the scroll thirty times a second and freeze it in place
	if Leap.ArcTexture and Leap.ArcTexture ~= "" then
		beam.Texture = Leap.ArcTexture
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = Leap.ArcTextureSpeed or 2.5
		beam.TextureLength = 1
	end

	beam.Parent = self._anchor

	segment = { From = from, To = to, Beam = beam }
	self._beams[index] = segment
	return segment
end

function VoxelLeapController:_drawArc(root)
	local launch = LeapMotion.Launch(self:_direction(), self._charge)
	local params = RaycastParams.new()
	params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	params.FilterDescendantsInstances = { root.Parent, self._folder }

	-- TRACED TO WHERE IT LANDS, rather than for a fixed slice of time.
	--
	-- the ground under the player is found first, then this solves the ballistic path for
	-- the moment it reaches that height -- so the whole curve is spent on flight the
	-- player will actually make, at low charge and high alike. spreading a fixed window
	-- over the points is what made a short hop look like a straight line: the interesting
	-- part was over in a fifth of it.
	local floor = Workspace:Raycast(root.Position, -Vector3.yAxis * (Leap.ArcProbeDepth or 260), params)
	local drop = if floor then math.max(root.Position.Y - floor.Position.Y, 0) else 0

	-- t = (vy + sqrt(vy^2 + 2*g*drop)) / g, the positive root of the fall to that height
	local vertical = launch.Y
	local span = (vertical + math.sqrt(math.max(vertical * vertical + 2 * Leap.Gravity * drop, 0))) / Leap.Gravity
	span = math.max(span * (Leap.ArcSpan or 1.06), 0.25)

	-- CAPPED, and the cap is why the marker below can be trusted: past it the guide is
	-- guessing at a landing it cannot see.
	local capped = false
	local ceiling = Leap.ArcMaxTime or 2.2
	if span > ceiling then
		span, capped = ceiling, true
	end

	local previous, shown, landing = root.Position, 0, nil
	local struck = false
	for index = 1, Leap.ArcPoints do
		local point = LeapMotion.Position(root.Position, launch, -Vector3.yAxis * Leap.Gravity, span * index / Leap.ArcPoints)
		local hit = Workspace:Raycast(previous, point - previous, params)
		if hit then point = hit.Position end

		local share = index / Leap.ArcPoints
		local segment = self:_segment(index)
		segment.From.Position, segment.To.Position = previous, point

		-- TAPERED ALONG THE ARC, wide underfoot and narrow at the far end. the colour
		-- ramp runs the same way, so near and far read differently in both channels.
		local near = Leap.ArcBeamWidth
		local far = Leap.ArcBeamFarWidth or Leap.ArcBeamWidth
		segment.Beam.Width0 = near + (far - near) * ((index - 1) / Leap.ArcPoints)
		segment.Beam.Width1 = near + (far - near) * share
		segment.Beam.Color = ColorSequence.new(
			Leap.ArcColor:Lerp(Leap.ArcFarColor, (index - 1) / Leap.ArcPoints),
			Leap.ArcColor:Lerp(Leap.ArcFarColor, share)
		)
		segment.Beam.Transparency = NumberSequence.new(Leap.ArcBeamTransparency or 0.1)
		segment.Beam.Enabled = true

		previous, shown, landing = point, index, point
		if hit then
			struck = true
			break
		end
	end

	for index = shown + 1, #self._beams do
		self._beams[index].Beam.Enabled = false
	end

	-- shown only when the arc actually MET something, or ran its full predicted flight
	-- without being cut short. a marker on the end of a truncated guide is a landing
	-- spot the player has no reason to doubt and every reason to.
	self:_marker(if struck or not capped then landing else nil)
end

-- the ball at the end, which is the one thing a ribbon cannot say on its own: where
-- this actually comes down.
function VoxelLeapController:_marker(point: Vector3?)
	if not point then
		if self._dot then
			self._dot.Transparency = 1
		end
		return
	end

	if not self._dot then
		local dot = Instance.new("Part")
		dot.Name, dot.Shape, dot.Material = "ArcLanding", Enum.PartType.Ball, Enum.Material.Neon
		dot.Anchored, dot.CanCollide, dot.CanTouch, dot.CanQuery, dot.CastShadow = true, false, false, false, false
		dot.Size, dot.Parent = Vector3.one * (Leap.ArcMarkerSize or 1.8), self._folder
		self._dot = dot
	end

	self._dot.Position, self._dot.Transparency, self._dot.Color = point, 0.1, Leap.ArcFarColor
end

function VoxelLeapController:_clearArc()
	for _, segment in self._beams do
		segment.Beam.Enabled = false
	end
	self:_marker(nil)
end

return VoxelLeapController
