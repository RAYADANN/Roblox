local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kit = require(Shared.Config.Kit)
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
-- required for its SIDE EFFECT as much as its return: requiring it writes the laser
-- numbers out of GameCache onto Weapons.Cutter, which every weapon.Range and
-- weapon.Interval read in this file depends on.
require(Shared.Config.Laser)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local BEAM_LIFETIME = 0.12
local BEAM_THICKNESS = 0.35
local AIM_PROBE = 512

local VoxelWeaponController = {
	Name = "VoxelWeaponController",
}

local byToolName = {}
for key, weapon in VoxelConfig.Weapons do
	byToolName[weapon.ToolName] = key
end

-- weapons an input slot fires directly. picking one of these up as a Tool would put
-- it on two buttons at once, so the hotbar route is closed for them.
local bound = {}
for _, binding in VoxelConfig.Controls.Actions do
	if binding.Weapon then
		bound[binding.Weapon] = true
	end
end

function VoxelWeaponController:Init()
	self._held = false
	self._casting = false
	self._nextFire = 0
	self._nextCut = 0
	self._drawn = 0
	self._nextDwell = 0
	self._markParts = {}
	self._comboIndex = 0
	self._lastPunch = 0
end

function VoxelWeaponController:Start()
	self._player = Players.LocalPlayer
	self._remote = Remotes.Event("VoxelCarve")
	self._slashRemote = Remotes.Event("VoxelSlash")
	self._cutRemote = Remotes.Event("VoxelCut")
	self._cutEndRemote = Remotes.Event("VoxelCutEnd")
	self._drawRemote = Remotes.Event("VoxelDraw")

	Remotes.Unreliable("VoxelSlashFx").OnClientEvent:Connect(function(blade, width, range)
		if self._lastBlade == blade then
			return
		end
		self:_blade(VoxelConfig.Weapons.Slicer, blade, width, range)
	end)
	self._audio = ControllerLoader:Get("VoxelAudioController")
	self._vfx = ControllerLoader:Get("VoxelSmokeController")
	self._flight = ControllerLoader:Get("VoxelFlightController")
	self._camera = ControllerLoader:Get("VoxelCameraController")

	local world = Workspace:WaitForChild(VoxelConfig.RenderFolder, 20)
	local debris = Workspace:WaitForChild(VoxelConfig.DebrisFolder, 20)
	if not world or not debris then
		warn("[VoxelWeapon] voxel folders never appeared, weapons will not fire")
		return
	end

	self._params = RaycastParams.new()
	self._params.FilterType = Enum.RaycastFilterType.Include
	self._params.FilterDescendantsInstances = { world, debris }

	-- the same two folders, as a VOLUME query. used when the aim ray misses but there
	-- is plainly something in front of the fist -- see _reach.
	self._nearParams = OverlapParams.new()
	self._nearParams.FilterType = Enum.RaycastFilterType.Include
	self._nearParams.FilterDescendantsInstances = { world, debris }
	-- one part is enough to answer "is anything there", and stopping at one keeps this
	-- cheap on a swing into a wall made of several hundred of them
	self._nearParams.MaxParts = 1

	-- finding what the CURSOR is over, which is a different question from what a swing
	-- can damage. this one hits anything that is not the player, so aiming at a
	-- baseplate or a prop still points the swing in the right direction even though
	-- neither is carveable.
	self._aimParams = RaycastParams.new()
	self._aimParams.FilterType = Enum.RaycastFilterType.Exclude

	local effects = Instance.new("Folder")
	effects.Name = "VoxelBeams"
	effects.Parent = Workspace
	self._effects = effects

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= VoxelConfig.SlashToggleKey then
			return
		end
		self._vertical = not self._vertical
		print(`[VoxelWeapon] slash is now {self._vertical and "vertical" or "horizontal"}`)
	end)

	self._input = ControllerLoader:Get("VoxelInputController")
	if self._input then
		self:_bind()
	else
		warn("[VoxelWeapon] no input controller, nothing will fire")
	end

	RunService.Heartbeat:Connect(function()
		self:_holdTick()
		self:_chargeGhost()
	end)

	self._beams = {}
	self._laserRemote = Remotes.Event("VoxelLaser")

	-- the tank, pushed by the server. read only here: the server refuses the cuts on
	-- its own count, so predicting it locally would only add a second number that can
	-- disagree with the one that actually decides anything.
	self._fuel, self._fuelMax = nil, nil
	Remotes.Unreliable("VoxelLaserFuel").OnClientEvent:Connect(function(value, max)
		self._fuel, self._fuelMax = value, max

		-- dry cuts the beam rather than leaving it drawn and inert. the server has
		-- already stopped carving, and a beam that still looks like it is working is
		-- worse than no beam -- it reads as the laser being broken instead of empty.
		if value <= 0 and (self._live or self._strokeAt) then
			self:_drop()
		end

		-- AND THE TOGGLE GOES WITH IT.
		--
		-- dropping the beam stops what is happening now; the latch is what happens
		-- next. left set, it re-fires the moment the tank has anything in it at all,
		-- so an empty laser stutters back to life in slivers the player never asked
		-- for -- and the button still reads On throughout, which is the part that
		-- makes it look broken rather than empty.
		--
		-- unconditional on the touch controller existing: this is the toggle fire
		-- mode, which only a touchscreen has.
		if value <= 0 then
			self._touch = self._touch or ControllerLoader:Get("VoxelTouchController")
			if self._touch then
				self._touch:ClearLatch("Ability")
			end
		end
	end)

	-- the shooter ignores its own echo. it is already drawing the beam every frame
	-- from live aim, and taking the round trip back would replace that with a copy
	-- that is one packet stale.
	self._laserRemote.OnClientEvent:Connect(function(player: Player, to: Vector3?)
		if player == self._player then
			return
		end

		if typeof(to) ~= "Vector3" then
			local entry = self._beams[player]
			if entry then
				if entry.Part then
					entry.Part:Destroy()
				end
				self._beams[player] = nil
			end
			return
		end

		local entry = self._beams[player]
		if entry then
			entry.To, entry.At = to, os.clock()
		else
			self._beams[player] = {
				To = to,
				At = os.clock(),
				Color = VoxelConfig.Weapons.Cutter.MarkColor,
			}
		end
	end)

	RunService.RenderStepped:Connect(function()
		self:_remoteBeams()

		local key, weapon = self:_hand()

		-- a HOLD is not an input event, so the lobby's press gate never sees it. it
		-- refuses presses and lets releases through, which is right for both -- but
		-- a button already down is neither, and the loop below keeps firing off it.
		-- a player carried into the lobby mid burst went on firing until they
		-- happened to let go.
		--
		-- ended as though they released, rather than suppressed while the button
		-- stays down: a suppressed hold leaves a live beam standing in the lobby,
		-- and it starts firing again by itself the moment the round lets them out.
		if self:_barred() then
			self:_drop()
		end

		-- whatever was in hand went away mid draw -- put down, respawned, swapped.
		-- the line still goes: it was already drawn, and leaving it on the wall
		-- uncut would be worse than cutting it.
		if self._marks and key ~= "Pencil" then
			self:_commit(VoxelConfig.Weapons.Pencil)
		end

		if self._held and weapon and weapon.Hold then
			self:_tryFire(key, weapon)
		end

		if self._casting then
			self:_special()
		elseif self._strokeAt or self._live then
			-- the beam outlives its button on the paths a release never covers:
			-- death, a dropped input, the ability being taken away mid stroke.
			self:_endStroke()
		end
	end)
end

-- is something still running that the lobby would not have allowed to start.
--
-- IsInLobby rather than Refuse, because the player pressed nothing -- they were
-- moved. telling them off for holding a button they were already holding reads as
-- the game blaming them for the round ending.
function VoxelWeaponController:_barred(): boolean
	if not (self._held or self._live or self._strokeAt or self._marks or self._casting) then
		return false
	end

	local lobby = ControllerLoader:Get("VoxelLobbyController")
	return lobby ~= nil and lobby:IsInLobby()
end

-- everything a release would have cleared, without the shot a release commits.
--
-- a drawn pencil line is DROPPED rather than committed. the release path sends it
-- because the player asked for that cut; this path is the round taking the map
-- away mid stroke, and finishing the cut into a map nobody is standing in is not
-- what they asked for.
function VoxelWeaponController:_drop()
	self._held = false
	self._casting = false
	self._marks = nil
	self:_endStroke()
end

-- the two ability slots. neither is a Tool any more, which is the point: a hotbar
-- slot can only ever be the ONE thing in hand, so a punch and a laser could not be
-- on two buttons at the same time no matter how they were bound.
--
-- the punch button still yields to an equipped Tool. the admin tools -- the pencil,
-- the rocket, the slicer -- are the only things left on the hotbar and they keep
-- working exactly as they did, with the punch coming back when one is put away.
function VoxelWeaponController:_bind()
	local Actions = VoxelConfig.Controls.Actions

	self._input:Bind("Punch", function()
		if self._marks then
			self:_commit(VoxelConfig.Weapons.Pencil)
		end

		self._held = true
		local strike = self:_strike()
		if strike and strike.Charge then
			self._charging = os.clock()
			return
		end
		if strike and strike.Hold then
			self._holdingStrike = true
			return
		end
		self:_tryFire(self:_hand())
	end, function()
		local strike = self:_strike()
		local charging = self._charging
		self._held = false
		self._holdingStrike = false
		self._charging = nil
		if charging and strike and strike.Charge then
			local power = math.clamp((os.clock() - charging) / (strike.ChargeTime or 1.4), 0, 1)
			self._player:SetAttribute("StrikeCharge", power)
			self:_tryFire(self:_hand())
		end
		if self._marks then
			self:_commit(VoxelConfig.Weapons.Pencil)
		end
	end)

	if not Actions.Ability.Weapon then
		return
	end

	self._input:Bind("Ability", function()
		self._casting = true
		self:_special()
	end, function()
		self._casting = false
		self:_endStroke()
	end)
end

-- what the punch button fires: an equipped Tool if there is one, the slot's default
-- otherwise. weapons an input slot already owns are skipped, so picking one up as a
-- Tool cannot put it on two buttons.
function VoxelWeaponController:_hand(): (string?, any)
	local character = self._player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	local key = tool and byToolName[tool.Name]

	if key and not bound[key] then
		return key, VoxelConfig.Weapons[key]
	end

	local default = VoxelConfig.Controls.Actions.Punch.Weapon
	return default, VoxelConfig.Weapons[default]
end

-- the ability slot, on its own clock. it has to be a separate timer from the punch
-- or holding both would have each of them eating the other's cooldown.
function VoxelWeaponController:_special()
	-- SELF GATED ON THE SLOT. the input layer fires the ability button unconditionally
	-- and every ability decides for itself whether it is the one bound to it, so a hero
	-- that swaps the laser out for the grab needs no edit here and nothing in this file
	-- has to know the grab exists.
	if not Kit.Is(self._player, "Ability", "Cutter") then
		return
	end

	local weapon = VoxelConfig.Weapons[VoxelConfig.Controls.Actions.Ability.Weapon]
	if not weapon then
		return
	end

	local now = os.clock()
	if now < self._nextCut then
		return
	end

	self._carry = self._carry or ControllerLoader:Get("VoxelGrabController")
	if self._carry and self._carry:IsHolding() then
		return
	end

	local character = self._player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	-- the ABILITY's own aim mode, passed rather than left to default. with no argument
	-- Heading answers for what is in HAND, which is the punch -- and the punch asks for
	-- camera aim on every device, so the laser would have quietly inherited it.
	local origin, heading = self:_aim(root, weapon.CameraAim == true)
	if not origin then
		return
	end

	self:_cut(weapon, origin, heading, now)
end

-- where the player is aiming, as a point on the view at the character's depth plus
-- the direction of the view itself.
--
-- a pad has no cursor, so it aims down the middle: the camera's own LookVector,
-- taken directly rather than by casting through the centre of the viewport, which
-- avoids having to reason about whether the GUI inset is in that coordinate space.
-- it is the same answer with nothing to get wrong.
--
-- the mouse path is measured exact -- GetMouseLocation with ViewportPointToRay
-- lands on the cursor's true target to within a thousandth of a stud, where
-- ScreenPointToRay is out by over a hundred.
function VoxelWeaponController:_aim(root: BasePart, cameraOnly: boolean?): (Vector3?, Vector3?)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil, nil
	end

	local origin, heading = self:Heading(cameraOnly)
	if not heading then
		return nil, nil
	end

	local ahead = math.max((root.Position - origin):Dot(heading), 0)
	return origin + heading * ahead, heading
end

-- the direction the player is aiming, and the point on the view it starts from.
--
-- public because the head tracker needs the same answer. it used to be buried in
-- _aim, so anything else that wanted to know where the player was looking had to
-- reimplement the pad-versus-cursor branch -- and two copies of that would drift,
-- which for the head means the character aims somewhere the laser does not go.
--
-- CALLED WITH NOTHING it answers for whatever is in hand, which is what keeps the
-- head honest: the punch asks for camera aim on every device, so a caller that did
-- not know that would swivel the character at a cursor the swing ignores.
function VoxelWeaponController:Heading(cameraOnly: boolean?): (Vector3?, Vector3?)
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil, nil
	end

	if cameraOnly == nil then
		local _, held = self:_hand()
		cameraOnly = held ~= nil and held.CameraAim == true
	end

	-- camera facing on anything without a cursor, which is a pad AND a touchscreen,
	-- and on a weapon that asks for it whether there is a cursor or not.
	if cameraOnly or (self._input and not self._input:UsesCursor()) then
		return camera.CFrame.Position, camera.CFrame.LookVector
	end

	local point = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	return ray.Origin, ray.Direction
end

-- the world point the cursor is over.
--
-- a ranged shot never needs this: it fires from a point on the camera ray ALONG the
-- camera ray, one consistent frame, and lands where the crosshair is. a melee swing
-- fires from the CHARACTER, and a direction that is right from the camera is not right
-- from somewhere else. the two origins coincide only in first person, which is exactly
-- why the punch aimed true there and drifted in third: measured 52 degrees out on a
-- click near the edge of the screen, and dead on at the centre.
--
-- probed from the character's own depth rather than from the camera, so geometry
-- between the camera and the player cannot be mistaken for the target.
function VoxelWeaponController:_pointer(root: BasePart, cameraOnly: boolean?): Vector3?
	local camera = Workspace.CurrentCamera
	local origin, aimed = self:_aim(root, cameraOnly)
	if not origin or not aimed or not camera then
		return nil
	end

	self._aimParams.FilterDescendantsInstances = { root.Parent }

	-- probed from the CAMERA, not from the character's depth.
	--
	-- it used to start at the plane through the character, so that geometry between the
	-- camera and the player could not be mistaken for the target. measured, that plane
	-- sits 11.5 studs down the view -- which is a dead zone that size centred on the
	-- player, and NOTHING inside it can be aimed at. a corner right beside you is nearer
	-- than your own depth, so the probe passed through it and answered with the far wall.
	--
	-- for the punch that is worse than it sounds: its reach is 6 studs, so the probe
	-- could never see anything the fist could actually touch.
	--
	-- what the old start point protected against barely happens. the default camera
	-- pulls itself in to keep line of sight to the character, and on the occasions it
	-- does clip scenery the view is already unusable. the character itself is excluded
	-- either way, so the one thing certain to be in the way is not a candidate.
	local from = camera.CFrame.Position
	local hit = Workspace:Raycast(from, aimed * AIM_PROBE, self._aimParams)

	return if hit then hit.Position else from + aimed * AIM_PROBE
end

function VoxelWeaponController:_tryFire(key: string?, weapon: any)
	-- carrying a piece of the map takes over the click: it throws instead of
	-- firing whatever is equipped
	self._carry = self._carry or ControllerLoader:Get("VoxelGrabController")
	if self._carry and self._carry:IsHolding() then
		return
	end

	if not weapon then
		return
	end

	local now = os.clock()
	if now < self._nextFire then
		return
	end

	local character = self._player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local origin, heading = self:_aim(root, weapon.CameraAim == true)
	if not origin then
		return
	end

	if key == "Punch" then
		local strike = self:_strike()
		local cooldown = weapon.Cooldown
		if strike and strike.Cooldown then
			cooldown = strike.Cooldown
		end
		self._nextFire = now + cooldown
		self:_punch(weapon, root)
		return
	end

	if key == "Slicer" then
		self._nextFire = now + weapon.Cooldown
		self:_slash(weapon, origin, heading)
		return
	end

	if key == "Pencil" then
		self:_draw(weapon, origin, heading)
		return
	end

	local result = Workspace:Raycast(origin, heading * weapon.Range, self._params)
	if not result then
		return
	end

	self._nextFire = now + weapon.Cooldown
	self._remote:FireServer(result.Position, key)

	if weapon.Beam then
		local character = self._player.Character
		local head = character and character:FindFirstChild("Head")
		if head then
			self:_beam(head.Position, result.Position)
		end
	end
end

-- the beam. one segment per interval, always bridging from where the last one ended.
--
-- what it records is where the player AIMED, not where a raycast landed: a sample that
-- hits nothing is projected to the last range that did. that is the corner fix the
-- pencil taught it -- a miss used to break the stroke, and a broken stroke is one the
-- player has to pixel hunt to keep going.
--
-- and there is no trailing head any more. the cut lands exactly where the cursor is on
-- the frame it gets there; Interval, MaxStroke and MaxCells bound the cost between
-- them, which is all the trail was ever buying.
function VoxelWeaponController:_cut(weapon, origin: Vector3, heading: Vector3, now: number)
	local range = self:_cutRange(weapon)

	local character = self._player.Character
	local head = character and character:FindFirstChild("Head")
	local root = character and character:FindFirstChild("HumanoidRootPart")

	-- fired from the HEAD towards whatever the cursor is over, not along the camera ray.
	--
	-- _aim returns a point on the CAMERA's line at the character's depth, so in third
	-- person the cast ran parallel to the view but offset sideways from the player.
	-- anything standing beside them was skipped: a wall between the player and the
	-- cursor took nothing while the wall beyond it was cut.
	--
	-- the beam was already DRAWN from the head, so the picture and the damage disagreed
	-- about where the laser came from. this is the same correction _pointer and _reach
	-- make for the punch, for the same reason.
	local muzzle = if head then head.Position else origin
	local course = heading

	local aimed = if root then self:_pointer(root, weapon.CameraAim == true) else nil
	if aimed then
		local toward = aimed - muzzle
		if toward.Magnitude > 0.001 then
			course = toward.Unit
		end
	end

	local hit = Workspace:Raycast(muzzle, course * range, self._params)

	local target
	if hit then
		self._range = (hit.Position - muzzle).Magnitude
		self._normal = hit.Normal
		target = hit.Position
	elseif aimed then
		-- the beam found nothing, but the CURSOR is over something -- which is what
		-- happens sweeping onto a corner, where the line from the head slips past the
		-- edge. use where the cursor actually is rather than a distance remembered from
		-- an earlier sample: that remembered distance was the far wall, so projecting
		-- along the new direction put the cut out to the side of where it was aimed.
		target = muzzle + course * math.min((aimed - muzzle).Magnitude, range)
	else
		-- nothing under the beam and nothing under the cursor either. only here is a
		-- remembered distance the best guess available.
		target = muzzle + course * (self._range or range * 0.2)
	end

	-- on whether or not there is anything under it. it is a laser: aiming past an edge
	-- should not make it blink out.
	if weapon.Beam then
		if head then
			-- with nothing under the cursor and no earlier hit to project from, the cut
			-- falls back to a short stub -- fine for the cut, wrong for the beam, which
			-- would appear to stop in mid air. the beam is drawn to full reach in that
			-- one case. where the CUT goes and where the beam is DRAWN are different
			-- questions, and only the cut needs to stay near the last known surface.
			local shown = target
			if not hit and not self._range then
				shown = muzzle + course * range
			end
			self:_laser(weapon, muzzle, shown)
		end
	end

	local from = self._strokeAt

	if from then
		local span = target - from
		local reach = span.Magnitude

		if reach >= weapon.MinStroke then
			-- clamped here as well as on the server, so a flick across the map spends
			-- its remote on the part that will survive validation rather than on all of it
			if reach > weapon.MaxStroke then
				from = target - span.Unit * weapon.MaxStroke
			end
			self:_sendCut(weapon, from, target, course, now)
			return
		end
	end

	-- stationary, or the first tick of a stroke. bores on its own slower clock rather
	-- than doing nothing, so the beam can drill a hole as well as draw a line.
	if now >= self._nextDwell then
		self._nextDwell = now + weapon.DwellInterval
		self:_sendCut(weapon, target, target, course, now)
	end
end

-- the surface normal rides along with the segment.
--
-- Depth is measured along the beam, and along the beam is barely INTO a surface being
-- looked at edge on -- which is what a corner turns into as the cursor sweeps towards
-- it. the server needs the normal to hold the depth honest, and the raycast already
-- had it; it was being thrown away.
--
-- the last known normal stands in when the ray missed, for the same reason the last
-- known range does: a sample over open air is still part of the stroke.
function VoxelWeaponController:_sendCut(weapon, from: Vector3, to: Vector3, heading: Vector3, now: number)
	self._nextCut = now + weapon.Interval
	self._strokeAt = to
	self._cutRemote:FireServer(from, to, heading, self._normal or -heading)
end

-- ending the stroke is what runs the structural check, so it fires on release and on
-- unequipping. the server settles a stroke on its own timer as well, so a dropped
-- event delays the collapse rather than losing it.
function VoxelWeaponController:_endStroke()
	self:_laserOff()

	if not self._strokeAt then
		return
	end

	self._strokeAt = nil
	self._nextDwell = 0

	-- the remembered range and normal die with the stroke.
	--
	-- they survived every release, every weapon switch and every respawn, so a miss on
	-- a fresh stroke projected to whatever was last hit -- possibly minutes earlier,
	-- somewhere else entirely. that is why letting go and clicking again never cleared
	-- the fault: there was nothing in the release that reset it.
	self._range = nil
	self._normal = nil

	self._cutEndRemote:FireServer()
end

-- studs of line the player may draw in one stroke. read from the level attribute the
-- server already replicates, so no controller is coupled to another for it.
--
-- safe to decide on the client: the server bounds the payload by MaxMarks and every
-- point by Range, so a client that lied about its length can only draw a line it was
-- allowed to draw anyway.
function VoxelWeaponController:_level(ability: string): number
	local level = self._player:GetAttribute(ability .. VoxelConfig.Power.Suffix)
	if type(level) ~= "number" then
		level = VoxelConfig.Power.DefaultLevel
	end
	return math.clamp(math.floor(level), 1, VoxelConfig.Power.MaxLevel)
end

function VoxelWeaponController:_drawLength(weapon): number
	return weapon.MaxLength + weapon.LengthPerLevel * (self:_level("Pencil") - 1)
end

-- reach grows with rank. levelled here rather than through the power curve for the
-- reason in the config: the curve would put rank 1 at about half the base, and a laser
-- that only works at arm's length is not a laser.
--
-- the server recomputes the same number from its own copy of the level and validates
-- against that, so this deciding how far the ray goes costs nothing in trust.
function VoxelWeaponController:_cutRange(weapon): number
	return weapon.Range + weapon.RangePerLevel * (self:_level("Cutter") - 1)
end

-- the stroke is DRAWN, not burned.
--
-- what is recorded is where the player aimed, not where a raycast landed. a sample
-- that hits nothing is projected to the last known range and kept, so the line stays
-- continuous across a gap, past a silhouette edge, and around a corner -- which is
-- what made corners need pixel hunting before, when a miss broke the chain.
--
-- nothing is sent while drawing. the whole line goes in one message at commit.
function VoxelWeaponController:_draw(weapon, origin: Vector3, heading: Vector3)
	local hit = Workspace:Raycast(origin, heading * weapon.Range, self._params)

	-- a sample that hits nothing is kept, projected to the last range that DID hit.
	-- that is the whole corner fix: the line no longer needs a surface under every
	-- sample to stay continuous, so running past an edge or across a window leaves the
	-- stroke intact instead of breaking it.
	local target
	if hit then
		self._range = (hit.Position - origin).Magnitude
		target = hit.Position
	else
		target = origin + heading * (self._range or weapon.Range * 0.2)
	end

	-- the beam is on whether or not there is anything under it. it is a laser: aiming
	-- past an edge should not make it blink out.
	if weapon.Beam then
		local character = self._player.Character
		local head = character and character:FindFirstChild("Head")
		if head then
			self:_laser(weapon, head.Position, target)
		end
	end

	local marks = self._marks
	if not marks then
		self._marks = { target }
		self._drawn = 0
		return
	end

	local tail = marks[#marks]
	local step = (target - tail).Magnitude
	if step < weapon.MinStroke then
		return
	end

	-- the line is full. the beam stays on and the stroke stays live, it just stops
	-- growing, so running out of length reads as the cut reaching its limit rather
	-- than as the ability cutting out.
	if #marks >= weapon.MaxMarks or self._drawn + step > self:_drawLength(weapon) then
		return
	end

	marks[#marks + 1] = target
	self._drawn += step
	self:_mark(weapon, tail, target)
end

-- the drawn line, one segment at a time, held until the cut lands. this is the whole
-- of the feedback during a stroke: instant, local, and free.
function VoxelWeaponController:_mark(weapon, from: Vector3, to: Vector3)
	local distance = (to - from).Magnitude
	if distance < 0.05 then
		return
	end

	local mark = Instance.new("Part")
	mark.Name = "CutMark"
	mark.Size = Vector3.new(weapon.MarkThickness, weapon.MarkThickness, distance)
	mark.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance * 0.5)
	mark.Anchored = true
	mark.CanCollide = false
	mark.CanQuery = false
	mark.CanTouch = false
	mark.CastShadow = false
	mark.Material = Enum.Material.Neon
	mark.Color = weapon.MarkColor
	mark.Parent = self._effects

	local held = self._markParts
	held[#held + 1] = mark
end

-- one persistent part rather than one per frame. the streaming version made a fresh
-- beam every tick and tweened it out, which at sixty frames a second is sixty parts
-- and sixty tweens for something that never moves off the screen.
-- the drawing, with no opinion about whose beam it is. one implementation so a
-- watcher sees the same beam the shooter does rather than a second version of it
-- that drifts as one of them is changed.
function VoxelWeaponController:_drawBeam(beam: Part?, from: Vector3, to: Vector3, color: Color3): Part?
	local distance = (to - from).Magnitude
	if distance < 0.1 then
		return beam
	end

	if not beam or not beam.Parent then
		beam = Instance.new("Part")
		beam.Name = "Laser"
		beam.Anchored = true
		beam.CanCollide = false
		beam.CanQuery = false
		beam.CanTouch = false
		beam.CastShadow = false
		beam.Material = Enum.Material.Neon
		beam.Color = color
		beam.Parent = self._effects
	end

	beam.Transparency = 0
	beam.Size = Vector3.new(BEAM_THICKNESS, BEAM_THICKNESS, distance)
	beam.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance * 0.5)
	return beam
end

-- everything that fires WITH the beam rather than being the beam.
--
-- keyed off the beam part appearing and disappearing rather than off the trigger,
-- because the beam is what the player is actually looking at -- and it already ends
-- on every path a trigger does not cover: running dry, dying, walking into the lobby.
function VoxelWeaponController:_laserOn(weapon, from: Vector3, to: Vector3)
	-- rate limited, because this fires on the beam coming ON and the beam can be
	-- tapped as fast as the button allows. without a floor on the gap, flicking the
	-- trigger stacks a burst per tap and the muzzle turns into a strobe.
	--
	-- the LOOP below is deliberately not limited: it has to start whenever the beam
	-- does or the beam plays silently, and it costs nothing to restart because
	-- stopping it is what ends it.
	local now = os.clock()
	local vfx = ControllerLoader:Get("VoxelSmokeController")

	if vfx and weapon.ActivateVfx and now >= (self._nextLaserVfx or 0) then
		self._nextLaserVfx = now + (weapon.ActivateVfxCooldown or 0)
		local heading = to - from
		vfx:Play(weapon.ActivateVfx, vfx:Frame(from, if heading.Magnitude > 0.001 then heading.Unit else nil))
	end

	if not weapon.LoopSound then
		return
	end

	local audio = ControllerLoader:Get("VoxelAudioController")
	local template = audio and audio:Template(weapon.LoopSound)
	local character = self._player.Character
	local head = character and character:FindFirstChild("Head")
	if not (template and head) then
		return
	end

	-- cloned rather than pooled: a pooled voice is handed out for a one-shot and
	-- taken back when it ends, and this one never ends on its own.
	local sound = template:Clone()
	sound.Looped = true
	sound.Parent = head
	sound:Play()
	self._laserVoice = sound
end

function VoxelWeaponController:_laser(weapon, from: Vector3, to: Vector3)
	local had = self._live ~= nil
	self._live = self:_drawBeam(self._live, from, to, weapon.MarkColor)

	if self._live and not had then
		self:_laserOn(weapon, from, to)
	end

	-- topped up every frame rather than kicked once. Sustain holds trauma at this
	-- level for as long as the beam is live and lets the camera's own decay carry it
	-- out the moment it stops, so there is nothing to switch off here.
	local camera = ControllerLoader:Get("VoxelCameraController")
	if camera then
		local juice = VoxelConfig.CameraJuice.Laser
		camera:Sustain(juice and juice.Trauma)
	end

	-- only the AIM POINT crosses the wire, and only every LaserSync seconds. the
	-- muzzle does not: every watcher already has this character's head and reads the
	-- origin off it themselves, which keeps the beam welded to the head between
	-- updates instead of lagging it by a packet.
	local now = os.clock()
	if self._laserRemote and now >= (self._nextLaserSync or 0) then
		self._nextLaserSync = now + (VoxelConfig.Vfx.LaserSync or 0.08)
		self._laserRemote:FireServer(to)
	end
end

function VoxelWeaponController:_laserOff()
	if self._live then
		self._live:Destroy()
		self._live = nil
	end

	-- the loop dies with the beam. it is the one piece of this that would keep
	-- running on its own if it were forgotten, and a laser hum with no laser is the
	-- kind of bug players report as the sound being broken rather than the weapon.
	if self._laserVoice then
		self._laserVoice:Stop()
		self._laserVoice:Destroy()
		self._laserVoice = nil
	end

	-- told explicitly rather than left to the staleness timeout, so the beam ends on
	-- the same beat for a watcher as it does for the shooter. the timeout is still
	-- what catches this going missing.
	if self._laserRemote and self._nextLaserSync then
		self._nextLaserSync = nil
		self._laserRemote:FireServer(nil)
	end
end

-- somebody else's beam. drawn from THEIR head to the last point they sent, refreshed
-- every frame so it tracks their head while the aim point updates far more slowly.
--
-- dropped on a timeout as well as on an explicit off. an off that never arrives --
-- a disconnect mid stroke, a dropped packet -- would otherwise leave a beam hanging
-- in the air pointing at nothing, and that is a lot more noticeable than a beam that
-- ends a fraction late.
function VoxelWeaponController:_remoteBeams()
	local hold = VoxelConfig.Vfx.LaserHold or 0.4
	local now = os.clock()

	for player, entry in self._beams do
		local character = player.Character
		local head = character and character:FindFirstChild("Head")

		if not head or now - entry.At > hold then
			if entry.Part then
				entry.Part:Destroy()
			end
			self._beams[player] = nil
		else
			entry.Part = self:_drawBeam(entry.Part, head.Position, entry.To, entry.Color)
		end
	end
end

-- releasing closes the line and, a beat later, cuts it.
--
-- the delay is the point rather than a cost. the drawing is already done and already
-- on screen, so this is a wind up before the pop instead of the ability lagging the
-- hand, which is what the burn-as-you-go version could never stop feeling like.
-- hand back the walk speed a punch borrowed, immediately.
--
-- flight calls this before it saves WalkSpeed. a punch drops the humanoid to
-- CommitSpeed for CommitTime, and taking off inside that window had flight sample
-- the REDUCED value and store it as the player's real walking speed -- then write it
-- back on landing. the result was a permanently slow walk that nothing cleared but
-- respawning, because every later punch saved the already-slowed value as its base.
--
-- bumping _commitId also cancels the pending restore, so the two cannot both fire.
function VoxelWeaponController:ReleaseCommit()
	local humanoid = self._commitHumanoid
	self._commitHumanoid = nil
	self._commitId = (self._commitId or 0) + 1

	-- only while it is still the commit value. if something else has since taken
	-- ownership -- a landing lock, a respawn -- that owner's value is the right one
	if humanoid and humanoid.Parent and self._baseSpeed and humanoid.WalkSpeed > 0 then
		humanoid.WalkSpeed = self._baseSpeed
	end
end

function VoxelWeaponController:_commit(weapon)
	local marks = self._marks
	self._marks = nil
	self._drawn = 0
	self:_laserOff()

	if not marks or #marks < 2 then
		self:_clearMarks(0)
		return
	end

	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else marks[1]

	self:_clearMarks(weapon.CommitDelay)

	task.delay(weapon.CommitDelay, function()
		self._drawRemote:FireServer(eye, marks)
	end)
end

function VoxelWeaponController:_clearMarks(after: number)
	local held = self._markParts
	if #held == 0 then
		return
	end

	self._markParts = {}

	if after <= 0 then
		for _, mark in held do
			mark:Destroy()
		end
		return
	end

	-- the line brightens out rather than simply vanishing, so the moment it goes is
	-- the moment the cut lands
	local info = TweenInfo.new(after, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, mark in held do
		TweenService:Create(mark, info, { Transparency = 1, Size = mark.Size * 1.6 }):Play()
	end

	task.delay(after, function()
		for _, mark in held do
			mark:Destroy()
		end
	end)
end

function VoxelWeaponController:_slash(weapon, origin: Vector3, heading: Vector3)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end

	local up = camera.CFrame.UpVector
	local roll = if self._vertical then CFrame.Angles(0, 0, math.rad(90)) else CFrame.identity
	local blade = CFrame.lookAt(origin, origin + heading, up) * roll

	self._lastBlade = blade
	self._slashRemote:FireServer(blade)
	self:_blade(weapon, blade, weapon.Width, weapon.Range)

	if self._camera then
		self._camera:Punch()
	end
	if self._audio then
		self._audio:Play(weapon.SwingSound or "PunchSwing", origin, 3)
	end
	if self._vfx then
		self._vfx:Play(weapon.SwingVfx or "PunchSwing", origin + heading * 4)
	end
end

function VoxelWeaponController:_blade(weapon, cframe: CFrame, width: number, range: number)
	local blade = Instance.new("Part")
	blade.Name = "SlashBlade"
	blade.Size = Vector3.new(width, weapon.BladeThickness, range)
	blade.CFrame = cframe * CFrame.new(0, 0, -range * 0.5)
	blade.Anchored = true
	blade.CanCollide = false
	blade.CanQuery = false
	blade.CanTouch = false
	blade.CastShadow = false
	blade.Material = Enum.Material.Neon
	blade.Color = weapon.BladeColor
	blade.Transparency = weapon.BladeTransparency
	blade.Parent = self._effects

	TweenService:Create(blade, TweenInfo.new(weapon.BladeLifetime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
		Size = Vector3.new(width * 1.15, weapon.BladeThickness * 0.2, range),
	}):Play()

	task.delay(weapon.BladeLifetime, function()
		blade:Destroy()
	end)
end

function VoxelWeaponController:_punchTracks(humanoid: Humanoid, weapon)
	if self._punchTracksFor == humanoid then
		return self._punchAnims
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end

	local tracks = {}
	for index, id in weapon.Combo do
		local animation = Instance.new("Animation")
		animation.Name = `Punch{index}`
		animation.AnimationId = `rbxassetid://{id}`

		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action2
		track.Looped = false
		tracks[index] = track
	end

	self._punchAnims = tracks
	self._punchTracksFor = humanoid
	return tracks
end

function VoxelWeaponController:_reach(weapon, root: BasePart): (Vector3, boolean)
	-- aimed AT the point aimed at, FROM the character -- see _pointer above.
	local target = self:_pointer(root, weapon.CameraAim == true)
	local heading = root.CFrame.LookVector

	if target then
		local toward = target - root.Position
		if toward.Magnitude > 0.001 then
			heading = toward.Unit
		end
	end

	-- reach comes from the character, not the weapon, because a melee range is
	-- measured from a root that rides up as the body grows. the server checks the
	-- answer against the same helper, so aiming and validation cannot disagree.
	local reach = VoxelConfig.ReachFor(weapon, root.Parent)
	local result = Workspace:Raycast(root.Position, heading * reach, self._params)

	-- the raw surface point. the crater profile used to be applied here, which put the
	-- shape of a hole in the client's hands and gave it to the punch alone; the server
	-- offsets it now for every ability, from VoxelConfig.CraterInset.
	--
	-- the second return is whether anything was actually THERE. the fallback below is a
	-- point in open air, and without a way to tell it apart from a surface a whiff
	-- placed an impact exactly like a connect -- same sound, same ring, over nothing.
	if result then
		return result.Position, true
	end

	-- THE RAY MISSING IS NOT THE SAME AS THE PUNCH MISSING.
	--
	-- heading is worked out from where the CAMERA probe landed, so it is only as
	-- accurate as what the cursor happened to be over -- measured, a character stood
	-- one stud from a wall registered a ray hit on four swings out of six, and the two
	-- that missed were aimed no differently. gating the impact on that alone meant the
	-- effect vanished at random while the punch itself connected every time.
	--
	-- so a miss is checked a second way: is there anything within reach AT ALL. that
	-- is the question "did I hit something" actually asks, and a volume answers it
	-- where a line cannot. open air still reports nothing, which is the case the gate
	-- exists for.
	local fallback = root.Position + heading * (reach * weapon.FallbackReach)

	local near = Workspace:GetPartBoundsInRadius(fallback, math.max(reach * 0.5, 2), self._nearParams)
	return fallback, #near > 0
end

function VoxelWeaponController:_punch(weapon, root: BasePart)
	local character = root.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local target = self:_reach(weapon, root)

	if weapon.TurnToTarget then
		local flat = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
		if flat.Magnitude > 0.001 then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
		end
	end

	-- the swing resets to the first whenever punching stops for longer than
	-- ComboWindow, so a fresh engagement always opens on the same animation and the
	-- second swing reads as a FOLLOW UP rather than just the other hand.
	--
	-- while punching continuously the gap between punches is Cooldown, which sits
	-- inside the window, so held punching alternates and never resets. it is only a
	-- real pause that sends it back to the first swing.
	local now = os.clock()
	if now - self._lastPunch > weapon.ComboWindow then
		self._comboIndex = 0
	end
	self._lastPunch = now
	self._comboIndex = (self._comboIndex % #weapon.Combo) + 1

	local flying = self._flight and self._flight:IsActive()
	if flying then
		-- a punch in the air commits too, it just cannot do it through WalkSpeed --
		-- flight has that pinned to zero and owns movement itself. so flight is asked
		-- to slow its own speed for the same window instead.
		if self._flight.Commit then
			self._flight:Commit(weapon.CommitTime)
		end
	else
		if humanoid.WalkSpeed ~= weapon.CommitSpeed and humanoid.WalkSpeed > 0 then
			self._baseSpeed = humanoid.WalkSpeed
		end

		self._commitId = (self._commitId or 0) + 1
		local commit = self._commitId

		-- held so ReleaseCommit can hand the speed back without hunting for the
		-- character again
		self._commitHumanoid = humanoid

		humanoid.WalkSpeed = weapon.CommitSpeed
		task.delay(weapon.CommitTime, function()
			if
				humanoid.Parent
				and self._commitId == commit
				and humanoid.WalkSpeed == weapon.CommitSpeed
			then
				humanoid.WalkSpeed = self._baseSpeed or VoxelConfig.Flight.DefaultWalkSpeed
				self._commitHumanoid = nil
			end
		end)
	end

	if self._audio then
		self._audio:Play(weapon.SwingSound, root.Position, 3)
	end
	if self._vfx then
		-- aimed at what the swing is aimed at, not merely placed in front of the
		-- character. the template's front face is its forward, so handing it a
		-- direction is what makes a directional effect point the right way at all
		local swing = (target - root.Position)
		local scale = self._vfx:CharacterScale(character)
		self._vfx:Emit(weapon.SwingVfx, self._vfx:Frame(root.Position, swing), scale)
	end

	local tracks = self:_punchTracks(humanoid, weapon)
	local track = tracks and tracks[self._comboIndex]

	if not track then
		self:_land(weapon, root, target)
		return
	end

	local previous = self._swing
	if previous then
		-- a cancelled swing that never reached its marker still LANDS.
		--
		-- the cooldown gates the CLICK and the damage gates on the animation's Hit
		-- marker, and those are two different clocks. at Cooldown 0.45 a second click
		-- arrives while the first swing is still short of its marker, cancels it, and
		-- both the marker handler and the Stopped fallback then bail on Cancelled -- so
		-- the first punch dealt nothing whatsoever. spamming produced one hit out of
		-- two clicks while spacing the clicks produced two, which is exactly what it
		-- looked like from the outside: a second punch that "wasn't ready yet".
		--
		-- an accepted click deals its damage. it lands a little earlier than the marker
		-- would have, which at ComboBlend 0.06 is not visible.
		--
		-- both flags are set before _land, not after: Stop can raise Stopped
		-- synchronously, and the fallback in there would otherwise land the same swing
		-- a second time.
		local owed = not previous.Landed
		previous.Landed = true
		previous.Cancelled = true

		if previous.Track.IsPlaying then
			previous.Track:Stop(weapon.ComboBlend)
		end

		if owed then
			self:_land(weapon, root, previous.Target)
		end
	end

	local swing = { Track = track, Landed = false, Cancelled = false, Target = target }
	self._swing = swing

	local marker = track:GetMarkerReachedSignal(weapon.HitMarker):Connect(function()
		if swing.Landed or swing.Cancelled then
			return
		end
		swing.Landed = true
		self:_land(weapon, root, target)
	end)

	track.Stopped:Once(function()
		marker:Disconnect()
		if self._swing == swing then
			self._swing = nil
		end
		if not swing.Landed and not swing.Cancelled then
			swing.Landed = true
			self:_land(weapon, root, target)
		end
	end)

	track:Play(weapon.ComboBlend)
end

function VoxelWeaponController:_strike()
	local name = self._player:GetAttribute("Strike")
	return name and VoxelConfig.Strikes[name]
end

function VoxelWeaponController:_holdTick()
	if not self._holdingStrike or not self._held then
		return
	end
	local now = os.clock()
	if now < (self._nextHold or 0) then
		return
	end
	self._nextHold = now + 0.28

	local character = self._player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local heading = root.CFrame.LookVector
	if heading.Magnitude < 0.001 then
		return
	end
	self._remote:FireServer(root.Position + heading * 5, "Punch")

	local strike = self:_strike()
	if strike then
		self:_previewHold(root, heading, strike)
	end
end

function VoxelWeaponController:_previewHold(root: BasePart, heading: Vector3, strike)
	if self._preview then
		self._preview:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "StrikePreview"
	folder.Parent = Workspace
	self._preview = folder

	local length = if strike.HoldStyle == "Beam" then 26 else 8
	local diameter = strike.Diameter or 4
	local tint = strike.Color
	local from = root.Position + heading * 2
	local bar = Instance.new("Part")
	bar.Name = "HoldBeam"
	bar.Anchored = true
	bar.CanCollide = false
	bar.CanQuery = false
	bar.CanTouch = false
	bar.CastShadow = false
	bar.Material = Enum.Material.Neon
	bar.Color = if tint then Color3.fromRGB(tint[1], tint[2], tint[3]) else Color3.fromRGB(255, 90, 40)
	bar.Transparency = 0.35
	bar.Shape = Enum.PartType.Cylinder
	bar.Size = Vector3.new(length, diameter, diameter)
	bar.CFrame = CFrame.lookAt(from + heading * length * 0.5, from + heading * length) * CFrame.Angles(0, math.rad(90), 0)
	bar.Parent = folder

	task.delay(0.25, function()
		if self._preview == folder then
			self._preview = nil
		end
		if folder.Parent then
			folder:Destroy()
		end
	end)
end

function VoxelWeaponController:_chargeGhost()
	if not self._charging then
		if self._chargeGhostPart then
			self._chargeGhostPart:Destroy()
			self._chargeGhostPart = nil
		end
		return
	end

	local strike = self:_strike()
	local character = self._player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not strike or not root then
		return
	end

	local power = math.clamp((os.clock() - self._charging) / (strike.ChargeTime or 1.4), 0, 1)
	local part = self._chargeGhostPart
	if not part then
		part = Instance.new("Part")
		part.Name = "ChargeGhost"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.ForceField
		part.Shape = Enum.PartType.Ball
		part.Parent = Workspace
		self._chargeGhostPart = part
	end

	local tint = strike.Color
	part.Color = if tint then Color3.fromRGB(tint[1], tint[2], tint[3]) else Color3.fromRGB(80, 140, 255)
	part.Transparency = 0.5
	part.Size = Vector3.one * ((strike.Diameter or 6) * (0.45 + power))
	part.CFrame = CFrame.new(root.Position + root.CFrame.LookVector * (6 + power * 10))
end

function VoxelWeaponController:_previewPillars(folder: Folder, origin: Vector3, strike, life: number)
	if self._pillarSpin then
		self._pillarSpin:Disconnect()
		self._pillarSpin = nil
	end

	local function blackClone(character: Model): (Model?, number)
		local was = character.Archivable
		character.Archivable = true
		local clone = character:Clone()
		character.Archivable = was
		if not clone then
			return nil, 3
		end

		local hip = 3
		local humanoid = clone:FindFirstChildOfClass("Humanoid")
		if humanoid then
			hip = humanoid.HipHeight
		end

		local drop = {}
		for _, child in clone:GetDescendants() do
			if child:IsA("BasePart") then
				child.Anchored = true
				child.CanCollide = false
				child.CanQuery = false
				child.CanTouch = false
				child.CastShadow = false
				child.Color = Color3.new(0, 0, 0)
				child.Material = Enum.Material.SmoothPlastic
				child.Transparency = 0
				if child:IsA("MeshPart") then
					child.TextureID = ""
				end
			elseif child:IsA("Decal")
				or child:IsA("Texture")
				or child:IsA("SurfaceAppearance")
				or child:IsA("Shirt")
				or child:IsA("Pants")
				or child:IsA("ShirtGraphic")
				or child:IsA("LuaSourceContainer")
				or child:IsA("Humanoid")
				or child:IsA("Animator")
				or child:IsA("ParticleEmitter")
				or child:IsA("Beam")
				or child:IsA("Trail")
				or child:IsA("Light")
				or child:IsA("Highlight")
			then
				table.insert(drop, child)
			end
		end
		for _, child in clone:GetChildren() do
			if child:IsA("Tool") or child:IsA("LuaSourceContainer") then
				table.insert(drop, child)
			end
		end
		for _, child in drop do
			child:Destroy()
		end
		return clone, hip
	end

	local count = strike.RingCount or 8
	local diameter = strike.Diameter or 7
	local height = strike.PillarHeight or 18
	local character = self._player.Character
	local clones = {}
	local hips = {}
	local feet = {}
	local bodies = {}

	local function marker(size: number): Part
		local part = Instance.new("Part")
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * size
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.ForceField
		part.Color = Color3.fromRGB(18, 0, 24)
		part.Transparency = 0.35
		part.Parent = folder
		return part
	end

	for index = 1, count do
		feet[index] = marker(diameter * 1.7)
		bodies[index] = marker(diameter)
		if character then
			local clone, hip = blackClone(character)
			if clone then
				clone.Name = "ShadowClone"
				clone.Parent = folder
				clones[index] = clone
				hips[index] = hip
			end
		end
	end

	local started = os.clock()
	self._pillarSpin = RunService.Heartbeat:Connect(function()
		if not folder.Parent then
			if self._pillarSpin then
				self._pillarSpin:Disconnect()
				self._pillarSpin = nil
			end
			return
		end

		local alpha = math.clamp((os.clock() - started) / life, 0, 1)
		local grow = math.clamp(alpha / 0.4, 0, 1)
		for index = 1, count do
			local base, angle = VoxelConfig.PillarBase(origin, strike, index, alpha)
			local face = Vector3.new(-math.sin(angle), 0, math.cos(angle))
			feet[index].CFrame = CFrame.new(base + Vector3.yAxis * -1.2)
			local rise = height * grow
			bodies[index].CFrame = CFrame.new(base + Vector3.yAxis * math.max(rise * 0.55, 1))
			bodies[index].Size = Vector3.one * (diameter * (0.55 + 0.45 * grow))
			local clone = clones[index]
			if clone then
				local stand = base + Vector3.yAxis * (hips[index] or 3)
				clone:PivotTo(CFrame.lookAt(stand, stand + face))
			end
		end

		if alpha >= 1 and self._pillarSpin then
			self._pillarSpin:Disconnect()
			self._pillarSpin = nil
		end
	end)
end

function VoxelWeaponController:_previewStrike(root: BasePart, contact: Vector3)
	local name = self._player:GetAttribute("Strike")
	local strike = name and VoxelConfig.Strikes[name]
	if not strike or strike.Legacy then
		return
	end

	if strike.Charge then
		strike = VoxelConfig.ChargedStrike(strike, tonumber(self._player:GetAttribute("StrikeCharge")) or 0.35)
	end

	local heading = contact - root.Position
	if heading.Magnitude < 0.001 then
		return
	end
	heading = heading.Unit

	local center, radius, sweep = VoxelConfig.StrikePose(contact, heading, strike)

	if self._preview then
		self._preview:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "StrikePreview"
	folder.Parent = Workspace
	self._preview = folder

	local color = if strike.Color
		then Color3.fromRGB(strike.Color[1], strike.Color[2], strike.Color[3])
		elseif strike.Hero == "Gojo"
		then Color3.fromRGB(170, 120, 255)
		elseif strike.Fan then Color3.fromRGB(120, 220, 190)
		elseif strike.Shape == "Capsule" then Color3.fromRGB(255, 168, 64)
		else Color3.fromRGB(110, 186, 255)

	local function ball(at: Vector3, diameter: number)
		local part = Instance.new("Part")
		part.Name = "StrikeSphere"
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * diameter
		part.CFrame = CFrame.new(at)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.ForceField
		part.Color = color
		part.Transparency = 0.55
		part.Parent = folder
		return part
	end

	local life = 0.45

	if strike.Holes then
		life = strike.Grow or 0.9
		local from = strike.GrowFrom or 0.18
		local diameter = strike.Diameter or 6.5
		for _, point in VoxelConfig.HolePoints(root.Position, strike) do
			local orb = ball(point, diameter * from)
			orb.Color = Color3.fromRGB(12, 0, 18)
			orb.Transparency = 0.15
			local pupil = ball(point, diameter * from * 0.45)
			pupil.Material = Enum.Material.Neon
			pupil.Color = Color3.new(0, 0, 0)
			pupil.Transparency = 0.05
			local grow = TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(orb, grow, { Size = Vector3.one * diameter }):Play()
			TweenService:Create(pupil, grow, { Size = Vector3.one * (diameter * 0.45) }):Play()
		end
	elseif strike.BlackHole then
		life = strike.Duration or 2.8
		local center = root.Position + Vector3.yAxis * (strike.Height or 14)
		local full = strike.CoreDiameter or 32
		local growTime = strike.CarveTime or 1.2
		local grow = TweenInfo.new(growTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		local core = ball(center, full * 0.15)
		core.Material = Enum.Material.Neon
		core.Color = Color3.new(0, 0, 0)
		core.Transparency = 0
		TweenService:Create(core, grow, { Size = Vector3.one * full }):Play()

		local glow = ball(center, full * 0.4)
		glow.Color = Color3.fromRGB(70, 18, 120)
		glow.Transparency = 0.72
		TweenService:Create(glow, grow, { Size = Vector3.one * (full * 1.7) }):Play()

		local disk = Instance.new("Part")
		disk.Name = "BlackHoleDisk"
		disk.Shape = Enum.PartType.Cylinder
		disk.Size = Vector3.new(0.35, full * 0.7, full * 0.7)
		disk.CFrame = CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90))
		disk.Anchored = true
		disk.CanCollide = false
		disk.CanQuery = false
		disk.CanTouch = false
		disk.CastShadow = false
		disk.Material = Enum.Material.Neon
		disk.Color = Color3.fromRGB(96, 28, 170)
		disk.Transparency = 0.35
		disk.Parent = folder
		TweenService:Create(disk, grow, { Size = Vector3.new(0.45, full * 2.6, full * 2.6) }):Play()
		TweenService:Create(disk, TweenInfo.new(life, Enum.EasingStyle.Linear), {
			CFrame = disk.CFrame * CFrame.Angles(math.rad(520), 0, 0),
		}):Play()
	elseif strike.Cast == "Pillars" then
		life = strike.Duration or 3.2
		self:_previewPillars(folder, root.Position, strike, life)
	elseif strike.Cast == "Surge" then
		life = strike.Duration or 2.6
		if self._surgeSpin then
			self._surgeSpin:Disconnect()
			self._surgeSpin = nil
		end
		local flat = Vector3.new(heading.X, 0, heading.Z)
		if flat.Magnitude < 0.05 then
			flat = Vector3.zAxis
		else
			flat = flat.Unit
		end
		local travel = strike.Travel or 70
		local full = math.min(strike.Diameter or 32, VoxelConfig.MaxCarveRadius * 2)
		local fromScale = strike.GrowFrom or 0.08
		local startAt = contact + Vector3.yAxis * 2
		local orb = ball(startAt, full * fromScale)
		local started = os.clock()
		self._surgeSpin = RunService.Heartbeat:Connect(function()
			if not folder.Parent then
				if self._surgeSpin then
					self._surgeSpin:Disconnect()
					self._surgeSpin = nil
				end
				return
			end
			local alpha = math.clamp((os.clock() - started) / life, 0, 1)
			orb.Size = Vector3.one * (full * (fromScale + (1 - fromScale) * alpha))
			orb.CFrame = CFrame.new(startAt + flat * travel * alpha)
			if alpha >= 1 and self._surgeSpin then
				self._surgeSpin:Disconnect()
				self._surgeSpin = nil
			end
		end)
	elseif strike.Cast then
		life = strike.Duration or strike.SweepTime or 0.6
		local steps = if strike.Cast == "Wave"
				or strike.Cast == "Bloom"
				or strike.Cast == "Slam"
			then 4
			else 1
		for step = 1, steps do
			local hits = VoxelConfig.StrikeCast(
				strike,
				step / steps,
				if step == 1 then nil else (step - 1) / steps,
				root.Position,
				heading,
				contact
			)
			for _, hit in hits do
				if #folder:GetChildren() > 32 then
					break
				end
				local orb = ball(hit.At, math.max(hit.Radius * 2, 0.6))
				if strike.Cast == "Linger" or strike.Cast == "Bloom" then
					local from = strike.GrowFrom or 0.4
					orb.Size = Vector3.one * (hit.Radius * 2 * from)
					TweenService:Create(orb, TweenInfo.new(life, Enum.EasingStyle.Linear), {
						Size = Vector3.one * (hit.Radius * 2),
					}):Play()
				elseif hit.Sweep and hit.Sweep.Magnitude > 0.2 then
					TweenService:Create(orb, TweenInfo.new(life, Enum.EasingStyle.Linear), {
						CFrame = CFrame.new(hit.At + hit.Sweep),
					}):Play()
				end
			end
		end
		if strike.Cast == "Linger" then
			for index = 1, 6 do
				local crow = ball(contact + Vector3.yAxis * 2, 0.8)
				crow.Color = Color3.fromRGB(20, 20, 24)
				crow.Material = Enum.Material.SmoothPlastic
				crow.Transparency = 0.1
				local angle = (index - 1) / 6 * math.pi * 2
				TweenService:Create(crow, TweenInfo.new(life * 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(contact + Vector3.new(math.cos(angle) * 14, 6 + index, math.sin(angle) * 14)),
				}):Play()
			end
		end
	elseif strike.Fan and strike.Fan >= 2 then
		life = strike.SweepTime or life
		for _, ray in VoxelConfig.StrikeHeadings(heading, strike) do
			local rayCenter, rayRadius, raySweep = VoxelConfig.StrikePose(contact, ray, strike)
			local orb = ball(rayCenter, rayRadius * 2)
			if raySweep and strike.SweepTime and raySweep.Magnitude > 0.05 then
				TweenService:Create(orb, TweenInfo.new(strike.SweepTime, Enum.EasingStyle.Linear), {
					CFrame = CFrame.new(rayCenter + raySweep),
				}):Play()
			end
		end
	else
		local sphere = ball(center, radius * 2)

		if strike.Grow and strike.Grow > 0 then
			local from = strike.GrowFrom or 0.35
			sphere.Size = Vector3.one * (radius * 2 * from)
			TweenService:Create(sphere, TweenInfo.new(strike.Grow, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.one * (radius * 2),
			}):Play()
			life = strike.Grow
		elseif strike.SweepTime and sweep and sweep.Magnitude > 0.05 then
			TweenService:Create(sphere, TweenInfo.new(strike.SweepTime, Enum.EasingStyle.Linear), {
				CFrame = CFrame.new(center + sweep),
			}):Play()
			life = strike.SweepTime
		elseif sweep and sweep.Magnitude > 0.05 then
			ball(center + sweep, radius * 2)

			local bridge = Instance.new("Part")
			bridge.Name = "StrikeTravel"
			bridge.Shape = Enum.PartType.Cylinder
			bridge.Size = Vector3.new(sweep.Magnitude, radius * 2, radius * 2)
			bridge.CFrame = CFrame.lookAt(center + sweep * 0.5, center + sweep) * CFrame.Angles(0, math.rad(90), 0)
			bridge.Anchored = true
			bridge.CanCollide = false
			bridge.CanQuery = false
			bridge.CanTouch = false
			bridge.CastShadow = false
			bridge.Material = Enum.Material.ForceField
			bridge.Color = color
			bridge.Transparency = 0.72
			bridge.Parent = folder
		end
	end

	task.delay(life + 0.2, function()
		if self._preview == folder then
			self._preview = nil
		end
		folder:Destroy()
	end)
end

function VoxelWeaponController:_land(weapon, root: BasePart, cast: Vector3)
	local target, hit = cast, false
	if root.Parent then
		target, hit = self:_reach(weapon, root)
	end

	self:_previewStrike(root, target)

	-- the swing still RESOLVES on a miss. the server is told either way, because a
	-- punch into open air can still catch loose debris the raycast never saw, and the
	-- camera still kicks because the player still threw it.
	self._remote:FireServer(target, "Punch")

	if self._camera then
		self._camera:Punch()
	end

	-- the impact is only an impact if something was there. a miss keeps the swing
	-- sound, which already played when the animation started, and adds nothing --
	-- a hit sound over open air made every whiff read as a connect, which is worse
	-- than silence because it teaches the wrong thing about range.
	if hit and self._audio then
		self._audio:Play(weapon.ImpactSound, target, 4)
	end
	if hit and self._vfx then
		-- the impact faces BACK along the punch, out of the surface towards the
		-- puncher, which is the direction a ring or a shockwave has to open in.
		-- aiming it down the swing would bury it in the wall it just hit.
		local away = (root.Position - target)
		self._vfx:Emit(weapon.ImpactVfx, self._vfx:Frame(target, away), self._vfx:CharacterScale(root.Parent))
	end
end

function VoxelWeaponController:_beam(from: Vector3, to: Vector3)
	local distance = (to - from).Magnitude
	if distance < 0.1 then
		return
	end

	local beam = Instance.new("Part")
	beam.Name = "Beam"
	beam.Size = Vector3.new(BEAM_THICKNESS, BEAM_THICKNESS, distance)
	beam.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -distance * 0.5)
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = Color3.fromRGB(255, 92, 64)
	beam.Parent = self._effects

	TweenService:Create(beam, TweenInfo.new(BEAM_LIFETIME, Enum.EasingStyle.Linear), {
		Transparency = 1,
	}):Play()

	task.delay(BEAM_LIFETIME, function()
		beam:Destroy()
	end)
end

return VoxelWeaponController
