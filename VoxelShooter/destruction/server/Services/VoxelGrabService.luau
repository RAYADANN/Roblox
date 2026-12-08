local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Logger = require(Shared.Util.Logger)
local NetGuard = require(Shared.Net.NetGuard)
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local VoxelGrabService = {
	Name = "VoxelGrabService",
}

-- refused while the player is standing in the lobby.
--
-- the lobby is a no-powers zone, and this is the authoritative half of that -- the
-- client also declines to fire, but a client is not evidence. resolved through the
-- loader per call rather than cached, because it costs a table lookup and removes a
-- start-order dependency.
local function inLobby(player: Player): boolean
	local lobby = ServiceLoader:Get("LobbyService")
	return lobby ~= nil and lobby:Blocked(player)
end

function VoxelGrabService:Init()
	self._log = Logger.new("VoxelGrab")
	self._held = {}
	self._flying = {}
	self._lastGrab = {}
end

function VoxelGrabService:Start()
	self._world = ServiceLoader:Get("VoxelWorldService")
	self._structure = ServiceLoader:Get("VoxelStructureService")
	self._debris = ServiceLoader:Get("VoxelDebrisService")
	self._damage = ServiceLoader:Get("VoxelDamageService")
	self._score = ServiceLoader:Get("VoxelScoreService")
	self._power = ServiceLoader:Get("VoxelPowerService")
	self._carried = Remotes.Event("VoxelCarried")
	self._thrown = Remotes.Event("VoxelThrown")

	self._ground = RaycastParams.new()
	self._ground.FilterType = Enum.RaycastFilterType.Include
	self._ground.FilterDescendantsInstances = {}

	self._flight = RaycastParams.new()
	self._flight.FilterType = Enum.RaycastFilterType.Exclude

	-- the heading is the CAMERA's, sent by the client for the same reason the throw's is:
	-- this side cannot see where anybody is looking. it only ever chooses WHICH surface
	-- is ripped -- every rule about whether a rip is allowed is still decided here.
	NetGuard.ConnectEvent(Remotes.Event("VoxelGrab"), {
		rate = { 4, 1 },
		args = { "Vector3" },
	}, function(player: Player, heading: Vector3)
		if inLobby(player) then
			return
		end

		self:_requestGrab(player, heading)
	end)

	NetGuard.ConnectEvent(Remotes.Event("VoxelThrow"), {
		rate = { 4, 1 },
		args = { "Vector3" },
	}, function(player: Player, heading: Vector3)
		if inLobby(player) then
			return
		end

		self:_requestThrow(player, heading)
	end)

	Players.PlayerRemoving:Connect(function(player)
		self:_drop(player)
		self._lastGrab[player] = nil
	end)

	RunService.Heartbeat:Connect(function()
		self:_carry()
		self:_track()
	end)
end

function VoxelGrabService:_folders()
	if not self._ground.FilterDescendantsInstances[1] then
		local world = Workspace:FindFirstChild(VoxelConfig.RenderFolder)
		local debris = Workspace:FindFirstChild(VoxelConfig.DebrisFolder)
		if world and debris then
			self._ground.FilterDescendantsInstances = { world, debris }
		end
	end
	return self._ground.FilterDescendantsInstances[1] ~= nil
end

function VoxelGrabService:_requestGrab(player: Player, heading: Vector3?)
	local Grab = VoxelConfig.Grab
	if not Grab.Enabled or self._held[player] or not self:_folders() then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local now = os.clock()
	local last = self._lastGrab[player]
	if last and now - last < Grab.Cooldown then
		return
	end

	-- a rip is only allowed out of something the player is actually standing on
	-- this probe looks DOWN from the root to decide what is being stood on, so it
	-- grows with the character for the same reason melee reach does: the root of a
	-- 2x body sits twice as far above the floor it is trying to tear up.
	local scale = root.Parent and root.Parent:GetAttribute(VoxelConfig.Power.Size.Attribute)
	scale = if type(scale) == "number" and scale > 0 then scale else 1

	-- WHAT THEY ARE LOOKING AT, BEFORE WHAT THEY ARE STANDING ON.
	--
	-- aiming DOWN is how you ask for the floor: past AimDownCutoff the forward probe is
	-- skipped entirely, because once this exists it is otherwise impossible to pick up
	-- the ground you are stood on while facing anything.
	--
	-- the probe uses the same Include filter as the down one, so it can only ever find
	-- carveable world -- never a prop, never another player.
	local hit
	if typeof(heading) == "Vector3" and heading.Magnitude > 0.001 then
		local look = heading.Unit
		if look.Y > -(Grab.AimDownCutoff or 0.5) then
			hit = Workspace:Raycast(root.Position, look * (Grab.ForwardReach or 14) * scale, self._ground)
		end
	end

	-- and the ground beneath, which is both the fallback and what a downward aim asks
	-- for. clung to a wall there is nothing below, so the forward probe above is the
	-- only thing that finds anything -- which is exactly the leap into a wall and rip
	-- it out case.
	hit = hit or Workspace:Raycast(root.Position, Vector3.new(0, (-Grab.Reach - 3) * scale, 0), self._ground)
	if not hit then
		return
	end

	self._lastGrab[player] = now

	local credit = self._score:CreditFor(player)

	-- how much land the rip takes is a strength stat, so a stronger character tears
	-- out a bigger piece of the same ground.
	--
	-- probed at the SURFACE rather than under it. the offset below depends on the
	-- radius, so it cannot be applied before the radius is known -- and probing the
	-- surface is the better question anyway: that is the thing being picked up, where
	-- a point some studs down can easily sit in something else entirely.
	local radius = self._power:RadiusAt(credit, "Grab", Grab.Radius, hit.Position)

	-- centred a SHARE OF THE RADIUS below the surface, so the shape of the rip is the
	-- same at every level.
	--
	-- it used to be a fixed number of studs, and that quietly made the rip a different
	-- shape at each end of the ladder: the radius scales with power but four studs does
	-- not, so at level 1 the offset was most of the radius and the sphere sat almost
	-- entirely underground -- burrowing deep and coming up with a buried ball. at the
	-- top of the ladder the same four studs was a nudge and it read as a dome.
	--
	-- as a fraction it is scale free: 0 is an exact hemisphere at every level.
	local point = hit.Position - Vector3.new(0, radius * Grab.Inset, 0)

	-- standing on an angled part rips out of THAT, in its own frame, so the lump comes
	-- away still angled. the world store does not contain it, so without this the
	-- Hulk tears a hole in the ground beside a pipe rather than picking the pipe up.
	local standingOn = self._debris:RecordFor(hit.Instance)
	if standingOn then
		local torn, piece = self._debris:RipFrom(standingOn, hit.Position, radius, Grab.MaxCells)
		if torn >= Grab.MinCells and piece then
			self._score:Award(credit, "Cell", torn, self._debris:MaterialOf(piece), 0)
			self._held[player] = { Pending = true }

			-- into the piece's own creation space, which is where _attach needs it.
			--
			-- a lump torn out of an ANGLED record inherits that record's delta, so its
			-- creation space is rotated and displaced from the world. storing the raw
			-- world hit here made the hold offset the difference between two unrelated
			-- frames: measured on a held piece, 103.5 studs out, which is the whole
			-- "picking up an angled piece misaligns it by a lot" report.
			--
			-- the world-store path below needs no such conversion: its cells ARE world
			-- cells, so its delta is identity and the hit point is already in frame.
			local rip = piece.Root.CFrame * piece.BaseCFrame:Inverse()
			piece.Grip = rip:Inverse() * hit.Position
			self._debris:Claim(piece, true)
			self:_attach(player, piece)

			self._damage:Announce(point, radius, self._debris:MaterialOf(piece), nil, 0.3)
			self._log:Info(`{player.Name} tore {torn} cells out of an angled part`)
			return
		end
		return
	end

	-- connected, not a plain sphere. a sphere reaches through gaps and takes a bite
	-- out of whatever happens to be under the floor as well.
	local removed, cells = self._world:CarveConnected(point, radius)

	if removed < Grab.MinCells then
		return
	end

	self._score:Award(credit, "Cell", removed, cells[1] and cells[1][4] or 1, 0)

	-- tearing a hole can leave the rest of the structure hanging, exactly as any
	-- other carve can. without this the rip was the one damage path in the game
	-- that never asked, so anything it severed just floated until it was punched.
	self._structure:ResolveAround(point, radius, cells, 1, credit)
	self._held[player] = { Pending = true }

	self._debris:Spawn(cells, point, 0, credit, nil, function(record)
		local slot = self._held[player]
		if not slot or not slot.Pending then
			-- the player let go, died or left while it was still being built
			self._debris:Discard(record)
			return
		end

		-- the exact spot underfoot when it was torn out. that point is what ends up
		-- in the hands, which is what makes the piece sit right no matter what
		-- shape came away.
		record.Grip = hit.Position

		self._debris:Claim(record, true)
		self:_attach(player, record)
	end)

	self._damage:Announce(point, radius, cells[1] and cells[1][4] or 1, nil, 0.3)
	self._log:Info(`{player.Name} tore out {removed} cells`)
end

function VoxelGrabService:_attach(player: Player, record)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")

	if not root then
		self._debris:Discard(record)
		self._held[player] = nil
		return
	end

	-- massless and non colliding, so a few thousand cells of rock contributes
	-- neither mass nor inertia to the humanoid it is riding on
	for _, chunk in record.Chunks do
		for _, part in chunk.Parts do
			part.Massless = true
			part.CanCollide = false
			part.CanQuery = false
		end
	end

	-- welded to the hand rather than to the root. the throw animation moves the
	-- arm, and anything welded to the torso just floats there while the arm swings
	-- past it, so the release looks disconnected from the action that caused it.
	local hand = character:FindFirstChild(VoxelConfig.Grab.HoldPart)
		or character:FindFirstChild("Right Arm")
		or root

	-- the piece is gripped at the point that was under the player's feet, and it is
	-- carried UPSIDE DOWN. the rip takes a sphere out from below, so what comes
	-- away is flat across the top where the player was standing and domed
	-- underneath. flipping it puts that flat cut face against the hands with the
	-- dome above, which is the shape the hold animation is holding.
	--
	-- deriving the grip from a bounding box instead never worked, because the box
	-- centre says nothing about which face was the ground.
	-- the inversion comes from the hand itself. in the hold pose the hands are
	-- palm up above the head, so RightHand's own up vector points at the ground
	-- (measured: 0.08, -0.95, 0.31). gripping in the hand's frame therefore turns
	-- the piece over on its own, and adding an explicit flip on top of that simply
	-- cancelled it back to upright.
	-- Grip is in the piece's own CREATION space, not in world space -- see where it is
	-- assigned. that matters because this offset has to be time invariant: parts are
	-- welded to the Root with axis-aligned C0, so a material point sits at a fixed place
	-- in the Root's frame however far the piece has since fallen. reading the Root's
	-- CFrame here instead would fold in whatever drift happened between the rip and this
	-- call, which for an unanchored piece is never zero.
	local anchor = record.Grip or record.BaseCFrame.Position
	local grip = CFrame.new(anchor - record.BaseCFrame.Position)

	if VoxelConfig.Grab.HoldFlip then
		grip = grip * CFrame.Angles(math.pi, 0, 0)
	end

	-- a fixed offset in the hand's own frame, not one derived from where the hand
	-- currently is. the hand is posed by Motor6Ds that the CLIENT animates, so the
	-- server sees it in its rest pose: anything baked from the server's copy of
	-- hand.CFrame is wrong the moment the animation plays.
	local seat = CFrame.new(VoxelConfig.Grab.HoldOffset)

	record.Root.Anchored = false
	record.Anchored = false
	record.Root.CFrame = hand.CFrame * seat * grip:Inverse()

	-- genuinely welded, not driven. following the character by writing its CFrame
	-- from here every frame chases the SERVER's copy of a client owned character,
	-- so the piece inherits the character's upload lag, its own download lag and
	-- the interpolation on both: it trails and stutters. a weld makes it part of
	-- the character's own assembly, which the client owns and simulates locally,
	-- and it moves perfectly because it is no longer following anything.
	local carry = Instance.new("Weld")
	carry.Name = "Carry"
	-- C0 is where the grip point sits relative to the hand; C1 is where that grip
	-- point is on the piece. a weld holds Part0.CFrame * C0 == Part1.CFrame * C1,
	-- so together these seat the underside of the mass in the hand.
	carry.Part0 = hand
	carry.Part1 = record.Root
	carry.C0 = seat
	carry.C1 = grip
	carry.Parent = record.Root

	record.Carry = carry

	self._held[player] = { Record = record, Root = root }
	self._carried:FireAllClients(player, true)
end

function VoxelGrabService:_unweld(record)
	if record.Carry then
		record.Carry:Destroy()
		record.Carry = nil
	end

	for _, chunk in record.Chunks do
		for _, part in chunk.Parts do
			part.Massless = false
			part.CanQuery = true
		end
	end
end

-- the weld does the carrying, so this only has to notice when the thing being
-- carried, or the character carrying it, has stopped existing
function VoxelGrabService:_carry()
	for player, slot in self._held do
		if slot.Pending then
			continue
		end

		if not slot.Record.Model.Parent or not slot.Root.Parent then
			self:_drop(player)
		end
	end
end

function VoxelGrabService:_requestThrow(player: Player, heading: Vector3)
	local Grab = VoxelConfig.Grab
	local slot = self._held[player]
	if not slot or slot.Pending then
		return
	end

	local record = slot.Record
	self._held[player] = nil
	self._carried:FireAllClients(player, false)

	if not record.Model.Parent then
		return
	end

	if heading.Magnitude < 0.001 then
		heading = Vector3.xAxis
	end
	heading = heading.Unit

	local character = player.Character
	local exclude = { character }

	self:_unweld(record)

	local launch = (heading + Vector3.yAxis * Grab.ThrowLift).Unit * Grab.ThrowSpeed
	local spin = heading:Cross(Vector3.yAxis) * Grab.ThrowSpin

	-- set here so the server's own flight tracking and every other client start
	-- from something sensible. on a client owned body this is a suggestion, which
	-- is exactly why the thrower is told to apply it themselves below.
	record.Root.AssemblyLinearVelocity = launch
	record.Root.AssemblyAngularVelocity = spin
	self:_lift(record)

	if Grab.ThrowerOwns then
		-- the thrower owns it and launches it. handing ownership over and setting
		-- the velocity from here is the combination that does not work: the new
		-- owner simulates from the state it already has, which is the stationary
		-- rock it was holding, so the throw drops out of the air.
		--
		-- ownership first, then the client applies the launch itself. it is moving
		-- under local simulation from its very first frame, with no window of
		-- server replicated stepping to stutter through and no handoff to snap at.
		pcall(function()
			record.Root:SetNetworkOwner(player)
		end)
		self._thrown:FireClient(player, record.Model, launch, spin)
	else
		pcall(function()
			record.Root:SetNetworkOwner(nil)
		end)
	end

	table.insert(self._flying, {
		Record = record,
		Credit = self._score:CreditFor(player),
		Owner = player,
		Until = os.clock() + Grab.FlightLife,
		Exclude = exclude,
	})

	self._log:Info(`{player.Name} threw a {record.Count} cell piece`)
end

-- roblox gravity is 196 studs per second squared, which is savage: a thrown rock
-- goes flat and then drops, with almost no middle. cancelling part of gravity
-- while it is in flight is what turns that corner into an arc you can read and
-- lead. it is a constant force, so the path is still a true parabola, just a
-- lazier one.
function VoxelGrabService:_lift(record)
	local Grab = VoxelConfig.Grab
	if Grab.ThrowGravity >= 1 then
		return
	end

	local mount = Instance.new("Attachment")
	mount.Name = "ThrowLift"
	mount.Parent = record.Root

	local force = Instance.new("VectorForce")
	force.Name = "ThrowLift"
	force.Attachment0 = mount
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.new(
		0,
		record.Root.AssemblyMass * Workspace.Gravity * (1 - Grab.ThrowGravity),
		0
	)
	force.Parent = record.Root

	record.Lift = force
	record.LiftMount = mount
end

function VoxelGrabService:_land(record)
	if record.Lift then
		record.Lift:Destroy()
		record.Lift = nil
	end
	if record.LiftMount then
		record.LiftMount:Destroy()
		record.LiftMount = nil
	end
end

function VoxelGrabService:_drop(player: Player)
	local slot = self._held[player]
	if not slot then
		return
	end

	self._held[player] = nil
	self._carried:FireAllClients(player, false)

	if slot.Pending then
		return
	end

	local record = slot.Record
	if not record.Model.Parent then
		return
	end

	-- let go rather than thrown: it becomes ordinary debris again
	self:_unweld(record)

	for _, chunk in record.Chunks do
		for _, part in chunk.Parts do
			part.CanCollide = true
		end
	end

	self._debris:Claim(record, false)
end

function VoxelGrabService:_track()
	local Grab = VoxelConfig.Grab
	local now = os.clock()

	for index = #self._flying, 1, -1 do
		local flight = self._flying[index]
		local record = flight.Record

		if not record.Model.Parent then
			table.remove(self._flying, index)
			continue
		end

		local root = record.Root
		local velocity = root.AssemblyLinearVelocity
		local speed = velocity.Magnitude

		if now >= flight.Until then
			table.remove(self._flying, index)
			-- it stops being a projectile here, so it stops being buoyant too or it
			-- would drift down under a fraction of gravity forever
			self:_land(record)
			for _, chunk in record.Chunks do
				for _, part in chunk.Parts do
					part.CanCollide = true
				end
			end
			self._debris:Claim(record, false)
			continue
		end

		if speed < 1 then
			continue
		end

		-- one raycast down its own heading, rather than touch events on every part
		-- the piece happens to be made of
		-- cast from the middle of the mass, not from the Hub. the Hub sits on the
		-- flat face that was in the player's hands, so casting from there reports
		-- an impact while most of the rock is still short of what it hit — and at
		-- close range it reports one before the throw is visible at all.
		--
		-- its own bulk is added to the reach so the impact lands when the rock's
		-- SURFACE meets the obstacle rather than when its centre does.
		local delta = root.CFrame * record.BaseCFrame:Inverse()
		local centre = delta * (record.Middle or record.BaseCFrame.Position)
		local span = record.Span or Vector3.one
		local bulk = (span.X + span.Y + span.Z) / 6

		self._flight.FilterDescendantsInstances = { record.Model, table.unpack(flight.Exclude) }
		local reach = speed * (1 / 60) * Grab.FlightProbe + bulk
		local hit = Workspace:Raycast(centre, velocity.Unit * reach, self._flight)

		if hit then
			table.remove(self._flying, index)
			self:_burst(flight, hit.Position, velocity.Unit)
		end
	end
end

function VoxelGrabService:_burst(flight, point: Vector3, heading: Vector3)
	local Grab = VoxelConfig.Grab
	local record = flight.Record
	local cells = record.Count

	-- cells scale with volume, so the crater comes from their cube root. four
	-- times the mass is about a 60% wider hole rather than four times one.
	local radius = math.clamp(cells ^ (1 / 3) * Grab.CraterScale, Grab.MinCrater, Grab.MaxCrater)

	-- pushed into the surface it hit. a sphere centred exactly on the contact point
	-- spends half of itself in open air, so the hole that shows is half the crater
	-- that was asked for. this is the same inset the punch uses.
	point += heading * (radius * Grab.CraterInset)

	local material = 1
	for _, id in record.Cells do
		material = id
		break
	end

	self:_land(record)
	self._debris:Discard(record)

	local removed = self._damage:Carve(
		point,
		radius,
		flight.Owner,
		Grab.CraterImpulse,
		true,
		heading,
		Grab.CraterBias,
		VoxelConfig.Weapons.Rocket.Shock
	)

	-- a piece that lands on something indestructible still has to visibly break.
	-- Carve only announces when it actually removed cells, so without this a throw
	-- onto the stock baseplate just deletes the rock in silence.
	if removed == 0 then
		self._damage:Announce(point, radius, material, heading, Grab.CraterBias, nil, nil, cells)
	end

	-- extra spray, because a boulder landing should throw far more than a shot
	-- does. these are quiet: every burst rides the same broadcast, which carries
	-- the sound and the camera shake as well as the debris, so a loud one would
	-- fire that many sounds and stack that much trauma.
	--
	-- scattered across the crater rather than stacked on the same spot, and spread
	-- over frames because the smoke controller only starts a few bursts per frame
	-- and silently drops the rest.
	if Grab.EjectaBursts > 1 then
		task.spawn(function()
			for index = 2, Grab.EjectaBursts do
				local scatter = Vector3.new(
					(math.random() - 0.5) * radius,
					(math.random() - 0.5) * radius * 0.5,
					(math.random() - 0.5) * radius
				)
				self._damage:Announce(
					point + scatter,
					radius,
					material,
					heading,
					Grab.CraterBias,
					nil,
					true,
					math.max(1, math.round(cells / Grab.EjectaBursts))
				)
				task.wait(Grab.EjectaStagger)
			end
		end)
	end

	self._log:Info(`a thrown {cells} cell piece cratered {math.floor(radius)} studs wide`)
end

function VoxelGrabService:IsHolding(player: Player): boolean
	return self._held[player] ~= nil
end

return VoxelGrabService
