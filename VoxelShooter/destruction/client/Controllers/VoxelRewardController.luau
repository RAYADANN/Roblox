local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Util.Format)
local GameCache = require(Shared.Config.GameCache)
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local Rewards = GameCache.Rewards
local Vfx = VoxelConfig.Vfx

local TEMPLATES = "VFX"
local FLIGHT_SCREEN = "RewardFlightUI"
local WAIT = 20

local SCATTER = "Scatter"
local GATHER = "Gather"

-- the currency keys, shared with Rewards.Templates and Rewards.Prefix in GameCache.
-- one place decides the spelling; a mismatch there is a pool that never fills.
local CASH = "Cash"
local POWER = "Power"

local VoxelRewardController = {
	Name = "VoxelRewardController",
}

function VoxelRewardController:Init()
	self._live = {}
	self._templates = {}
	self._pools = { [CASH] = {}, [POWER] = {} }
	-- the kinds still owed, in the order they should fly out
	self._queue = {}
	self._value = {}
	-- the second leg: icons in flight across the gui, and their pool
	self._flights = {}
	self._flightPool = {}
	-- how far round its ring each lane has stepped
	self._phase = {}
end

function VoxelRewardController:Start()
	if not Rewards or not Rewards.Enabled then
		return
	end

	local templates = ReplicatedStorage:WaitForChild(TEMPLATES, WAIT)
	if not templates then
		warn(`[Reward] no {TEMPLATES} folder, pickups will not show`)
		return
	end

	-- one authored body per currency, so cash and power can differ in every respect
	-- an artist cares about -- icon, colour, size, trail, the lot -- without any of it
	-- being assembled from config at spawn.
	for kind, name in Rewards.Templates do
		local template = templates:FindFirstChild(name, true)
		if template and template:IsA("BasePart") then
			self._templates[kind] = template
		else
			warn(`[Reward] no {TEMPLATES} Part named "{name}", {kind} pickups will not show`)
		end
	end

	if not next(self._templates) then
		return
	end

	self._folder = Instance.new("Folder")
	self._folder.Name = "RewardPickups"
	self._folder.Parent = Workspace.CurrentCamera

	self._trail = templates:FindFirstChild(Rewards.Trail, true)
	if Rewards.Trail and not self._trail then
		warn(`[Reward] no trail template named "{Rewards.Trail}", pickups will fly without one`)
	end

	-- the award arrives as a BUDGET rather than as a spawn.
	--
	-- what actually puts pickups in the world is the ejecta burst offering itself
	-- below, so they leave the carve with the rubble instead of appearing near it a
	-- moment later. the fallback covers a carve too small to throw any.
	-- the burst is a queue of currencies, ALTERNATING, so what the ejecta takes next
	-- is always a mix rather than all the cash first and the strength afterwards.
	--
	-- SPLIT PER CURRENCY, not per pickup: a burst of six is three cash and three
	-- strength, and dividing each total by six would have every pickup claiming half
	-- of what it was worth. adding them up would then come out short, which is worse
	-- than showing nothing -- a player who checks is being told the game shorted them.
	Remotes.Unreliable("VoxelReward").OnClientEvent:Connect(
		function(origin: Vector3, count: number, cash: number, strength: number)
			-- ONLY THE CURRENCIES THAT WERE ACTUALLY PAID.
			--
			-- the alternation used to be unconditional, so anything paying one
			-- currency threw pickups for both and half the burst read "+0". the
			-- punching bags are the case that exposed it -- they pay strength and no
			-- cash -- but it was always wrong: a "+0" pickup flying into the player is
			-- a reward that says it gave them nothing.
			local kinds = {}
			if (cash or 0) > 0 then
				table.insert(kinds, CASH)
			end
			if (strength or 0) > 0 then
				table.insert(kinds, POWER)
			end
			if #kinds == 0 then
				return
			end

			local totals = { [CASH] = cash or 0, [POWER] = strength or 0 }

			-- NEVER MORE PICKUPS THAN THE AMOUNT CAN FILL.
			--
			-- the labels are whole numbers, so a reward of 2 split four ways is four
			-- pickups reading "+0" -- which is what a punching bag looked like, three
			-- icons all claiming to have given nothing. capping each currency at
			-- floor(total) means every pickup carries at least 1, and a small reward
			-- simply arrives as ONE pickup instead of a handful of zeros.
			local shares = { [CASH] = 0, [POWER] = 0 }
			local room = {}
			local wanted = math.max(math.floor(count / #kinds), 1)
			for _, kind in kinds do
				room[kind] = math.clamp(math.floor(totals[kind]), 1, wanted)
			end

			-- interleaved rather than one currency then the other, so what the ejecta
			-- carries next is always a mix. a currency that has run out of room drops
			-- out of the rotation and the rest carry on.
			local placed = true
			while placed do
				placed = false
				for _, kind in kinds do
					if shares[kind] < room[kind] then
						table.insert(self._queue, kind)
						shares[kind] += 1
						placed = true
					end
				end
			end

			-- SPLIT PER CURRENCY, not per pickup: a burst of six is three cash and
			-- three strength, and dividing each total by six would have every pickup
			-- claiming half of what it was worth. adding them up would then come out
			-- short, which is worse than showing nothing -- a player who checks is
			-- being told the game shorted them.
			self._value[CASH] = totals[CASH] / math.max(shares[CASH], 1)
			self._value[POWER] = totals[POWER] / math.max(shares[POWER], 1)

			self._fallbackAt = os.clock() + Rewards.FallbackDelay
			self._fallback = origin
		end
	)

	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	self._flightGui = gui:WaitForChild(FLIGHT_SCREEN, 180)
	self._flightTemplate = self._flightGui and self._flightGui:FindFirstChild("Template")
	if not self._flightTemplate then
		warn(`[Reward] no {FLIGHT_SCREEN}.Template, pickups will credit the hud without flying to it`)
	end

	RunService.RenderStepped:Connect(function(delta)
		self:_step(delta)
		self:_flightStep(delta)
	end)

	Players.LocalPlayer.CharacterRemoving:Connect(function()
		self:_clear()
	end)
end

-- the ejecta controller offering the burst it is about to throw.
--
-- pickups come out of THAT, at a share of its fragment count and from its exact
-- point, so the rubble and the reward are one event. spawning them from the award
-- message instead put them near the carve a moment after it, which reads as two
-- things happening rather than one.
--
-- an offer is only taken while something is owed, and what is owed only arrives on
-- the owner's own remote -- so somebody else's crater cannot pay you. two players
-- carving inside the same batch window can briefly source your pickups from their
-- burst; they still fly to you and still pay you, and the alternative is plumbing a
-- position through every Award call site in the damage path for a cosmetic gain.
function VoxelRewardController:Offer(origin: Vector3, ejecta: number)
	if #self._queue == 0 then
		return
	end

	local wanted = math.max(1, math.round(ejecta * Rewards.EjectaShare))
	self:_burst(origin, math.min(wanted, #self._queue))
end

-- parented to the CAMERA, not to Workspace.
--
-- these are the owner's alone and never replicate either way, and the camera is
-- cleared on respawn without anything having to remember to do it. it also keeps
-- them out of the render folder, which the voxel side clears wholesale on a map
-- swap and would take the pickups with it mid flight.
function VoxelRewardController:_burst(origin: Vector3, count: number)
	self:_trim(count)

	for index = 1, count do
		local kind = table.remove(self._queue, 1)
		if not kind then
			return
		end

		local pickup = self:_take(kind)
		if not pickup then
			return
		end

		-- thrown out and up, in a ring rather than at random. a random direction
		-- clusters by accident and reads as a clump; a ring with jitter on top
		-- always looks like a burst.
		local angle = (index / count) * math.pi * 2 + math.random() * 0.6
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))

		pickup.Phase = SCATTER
		pickup.Elapsed = 0
		pickup.Value = each
		pickup.Origin = origin
		pickup.Velocity = out * Rewards.ScatterSpeed * (0.7 + math.random() * 0.6)
			+ Vector3.yAxis * Rewards.ScatterLift * (0.8 + math.random() * 0.4)
		pickup.Delay = (index - 1) * Rewards.GatherStagger
		pickup.Spin = (math.random() - 0.5) * 6

		-- the amount this ONE pickup is worth, which is the whole point of showing it:
		-- a per hit figure the player can read at a glance, the same on every pickup
		-- in the burst however much was broken. the burst grows in COUNT with the
		-- damage; the number on each stays legible.
		--
		-- the ICON is not set here. it belongs to the template, which is the whole
		-- reason there are two of them -- everything about how a currency looks is
		-- authored rather than assembled from config at spawn.
		if pickup.Amount then
			-- NEVER "+0" FOR SOMETHING THAT WAS ACTUALLY PAID.
			--
			-- Abbreviate floors, so a reward under 1 renders as zero. the count cap
			-- above keeps every pickup at 1 or more whenever the total allows it, and
			-- this covers the last case it cannot -- a total that is itself below 1,
			-- where there is no split that helps.
			--
			-- rounding UP by a fraction of a point, rather than telling the player a
			-- reward they earned was worth nothing. the bank keeps the real value; it
			-- is only the label that is generous.
			local value = self._value[kind] or 0
			pickup.Amount.Text = Rewards.Prefix[kind] .. Format.Abbreviate(if value > 0 then math.max(value, 1) else 0)
		end

		pickup.Part.CFrame = CFrame.new(origin)
		pickup.Part.Parent = self._folder

		-- the trail is cleared and only then enabled. a pooled part carries the
		-- ribbon from wherever it was last collected, so reusing it without this
		-- draws a streak from the player's chest to the new crater.
		if pickup.Trail then
			pickup.Trail.Enabled = false
			pickup.Trail:Clear()
			pickup.Trail.Enabled = true
		end

		table.insert(self._live, pickup)
	end
end

-- past the cap the OLDEST are collected early rather than the newest refused.
--
-- a pickup that never spawns is invisible. a pickup that hangs in the air because
-- the cap was hit is something the player can see going wrong, and dropping the new
-- ones would make a big collapse pay out less visibly than a small one.
function VoxelRewardController:_trim(incoming: number)
	local over = (#self._live + incoming) - Rewards.MaxLive
	for _ = 1, over do
		local oldest = self._live[1]
		if not oldest then
			return
		end
		self:_collect(oldest, 1)
	end
end

function VoxelRewardController:_step(delta: number)
	-- anything the ejecta never claimed comes out at the player instead. a carve too
	-- small to throw fragments still earns, and paying it silently would make small
	-- hits feel like they did nothing rather than like they did a little.
	if #self._queue > 0 and self._fallbackAt and os.clock() >= self._fallbackAt then
		self:_burst(self._fallback or self:_target() or Vector3.zero, #self._queue)
		self._fallbackAt = nil
	end

	local target = self:_target()

	for index = #self._live, 1, -1 do
		local pickup = self._live[index]
		pickup.Elapsed += delta

		if pickup.Elapsed > Rewards.Lifetime then
			self:_collect(pickup, index)
			continue
		end

		if pickup.Phase == SCATTER then
			-- kinematic, NOT a physics body. these must not collide with the debris
			-- they were just thrown out of, and must not be shoved by the next
			-- shockwave -- a pickup knocked into a crater never reaches anybody.
			pickup.Velocity -= Vector3.yAxis * Rewards.ScatterGravity * delta
			pickup.Part.CFrame = pickup.Part.CFrame + pickup.Velocity * delta

			if pickup.Elapsed >= Rewards.ScatterTime + pickup.Delay then
				pickup.Phase = GATHER
				pickup.Elapsed = 0
				pickup.From = pickup.Part.Position

				-- the control point is pushed OUT from the midpoint and up, so the
				-- path bows away from the straight line. a bezier whose control sits
				-- on the line between the ends is just a slower straight line.
				local mid = (pickup.From + (target or pickup.From)) * 0.5
				local away = pickup.From - (target or pickup.From)
				local side = Vector3.new(-away.Z, 0, away.X)
				if side.Magnitude > 0.001 then
					side = side.Unit
				end
				pickup.Control = mid
					+ Vector3.yAxis * Rewards.GatherArc
					+ side * Rewards.GatherArc * (math.random() - 0.5)
			end
			continue
		end

		if not target then
			self:_collect(pickup, index)
			continue
		end

		local alpha = math.clamp(pickup.Elapsed / Rewards.GatherTime, 0, 1)

		-- eased IN, so it hangs a moment and then rushes the last stretch. a linear
		-- gather reads as a conveyor belt; the acceleration is what makes it look
		-- like the player pulled it in rather than it politely travelling.
		local eased = alpha * alpha

		local a = pickup.From:Lerp(pickup.Control, eased)
		local b = pickup.Control:Lerp(target, eased)
		pickup.Part.CFrame = CFrame.new(a:Lerp(b, eased))
			* CFrame.Angles(0, pickup.Elapsed * pickup.Spin, 0)

		if alpha >= 1 then
			self:_collect(pickup, index)
		end
	end
end

-- THE TORSO PART ITSELF, not a height worked out from the root.
--
-- it used to take HipHeight plus the root's height and go that far up from the root
-- -- but HumanoidRootPart already sits AT the torso, so that added a whole body
-- height on top of a point that was already correct and the pickups arrived at the
-- head. the effect and the pop landed there with them, which is what made it read as
-- distracting rather than as being absorbed.
--
-- taking the part directly also gets the scaling for free: a torso that grows with a
-- size band moves and resizes on its own, where anything derived from HipHeight has
-- to be kept in step with whatever else is scaling the rig.
--
-- UpperTorso is R15 and Torso is R6; the root is the last resort and is in the right
-- place anyway, just without the part's own height to offset against.
function VoxelRewardController:_target(): Vector3?
	local character = Players.LocalPlayer.Character
	if not character then
		return nil
	end

	local torso = character:FindFirstChild("UpperTorso")
		or character:FindFirstChild("Torso")
		or character:FindFirstChild("HumanoidRootPart")
	if not torso or not torso:IsA("BasePart") then
		return nil
	end

	return torso.Position + Vector3.yAxis * torso.Size.Y * Rewards.CollectHeight
end

function VoxelRewardController:_collect(pickup, index: number)
	table.remove(self._live, index)
	if pickup.Trail then
		pickup.Trail.Enabled = false
	end
	pickup.Part.Parent = nil
	-- back to the pool it came from. one shared pool would hand a cash body out for a
	-- power pickup, and the icon is authored on the template rather than set at spawn
	-- -- so the wrong currency would fly in wearing the wrong face.
	table.insert(self._pools[pickup.Kind], pickup)

	local at = pickup.Part.Position

	-- the LANDING note, in the world, where the pickup actually touched the player.
	-- separate from the arrival note in _note, which is on the screen a second later
	-- when the number moves -- two different events, so two different sounds.
	--
	-- 3D and debounced hard: this fires per pickup and a burst is up to fourteen of
	-- them, where the arrival note is already thinned by the pitch ladder's own gap.
	local audio = ControllerLoader:Get("VoxelAudioController")
	if audio and Vfx.RewardLandSound and os.clock() - (self._landAt or 0) >= Rewards.LandGap then
		self._landAt = os.clock()
		audio:Play(Vfx.RewardLandSound, at, Rewards.LandVoices)
	end

	self:_toHud(
		pickup.Kind,
		at,
		pickup.Image and pickup.Image.Image,
		pickup.Amount and pickup.Amount.Text
	)
	local smoke = ControllerLoader:Get("VoxelSmokeController")
	if smoke and Vfx.RewardCollect then
		smoke:Play(Vfx.RewardCollect, CFrame.new(at))
	end

end

-- the note plays when the value CHANGES, which is the icon reaching its readout --
-- not when the world pickup reached the body.
--
-- it was on the landing, a second and a half earlier, so the sound and the number it
-- was announcing had drifted apart entirely. moving it here puts the note, the pop on
-- the label and the number all on the same frame.
--
-- 2D, because by this point the event is on the screen rather than in the world.
-- played positionally it would pan by where the character happened to be standing,
-- which says nothing about a number in the corner.
function VoxelRewardController:_note()
	local audio = ControllerLoader:Get("VoxelAudioController")
	if not audio or not Vfx.RewardCollectSound then
		return
	end

	-- nil means this arrival landed inside the debounce and is silent. the pop and
	-- the hud pulse still fire -- what is thinned is the note, not the collection.
	local pitch = self:_pitch()
	if pitch then
		audio:Play2D(Vfx.RewardCollectSound, Rewards.CollectVoices, pitch)
	end
end

-- the rising note, one step per consecutive pickup.
--
-- the streak is counted on COLLECTIONS rather than on spawns, so the ladder follows
-- what the player is hearing arrive rather than what was thrown a moment ago -- a
-- burst that gets trimmed at the cap would otherwise climb past notes that never
-- played.
--
-- it drops back after a gap rather than decaying, because a half descended ladder
-- means the next engagement opens on an arbitrary note. starting from the bottom
-- every time is what makes the climb legible.
--
-- nil means "collect this one silently": a laser floods pickups faster than a note
-- can be heard as a note, so one is played per MinGap and the rest are thinned.
--
-- BOTH the timer and the streak key off the last note PLAYED rather than the last
-- pickup collected. that is what keeps the audible notes one step apart instead of
-- jumping in twos and threes, and it means the reset measures a gap in the music
-- rather than a gap in the collecting.
function VoxelRewardController:_pitch(): number?
	local pitch = Rewards.Pitch
	if not pitch then
		return 1
	end

	local now = os.clock()
	local last = self._noteAt

	if last and now - last < pitch.MinGap then
		return nil
	end

	if not last or now - last > pitch.Reset then
		self._streak = 0
	end
	self._noteAt = now

	local step = math.min(self._streak or 0, pitch.Steps)
	self._streak = step + 1

	return pitch.Step ^ step
end

-- THE SECOND LEG, ON THE SCREEN.
--
-- the world pickup has just landed on the chest. this is the same icon popping back
-- out INSIDE the gui and flying to the readout it belongs to, so the number in the
-- corner changes because something arrived at it rather than on its own.
--
-- the hud pulse moved here from the landing. that is the entire point: the pop now
-- marks the moment the value actually changes, not the moment the world pickup
-- reached the body.
function VoxelRewardController:_toHud(kind: string, from: Vector3, image: string?, text: string?)
	local hud = ControllerLoader:Get("VoxelHudController")
	local anchor = hud and hud.Anchor and hud:Anchor(kind)
	local camera = Workspace.CurrentCamera
	if not anchor or not camera or not self._flightTemplate then
		return
	end

	local point, onScreen = camera:WorldToViewportPoint(from)
	if not onScreen then
		-- collected behind the camera. there is nowhere honest to start the flight
		-- from, so the value is credited straight to the readout instead of an icon
		-- sliding in from an edge it never came from.
		if hud.Pulse then
			hud:Pulse(kind)
		end
		return
	end

	local icon = table.remove(self._flightPool) or self._flightTemplate:Clone()

	-- the icon and the amount are found by CLASS inside the clone, so the template can
	-- be rebuilt in Studio -- renamed, re-laid out, given a stroke or a backing frame
	-- -- without any of this having to learn about it.
	local picture = icon:FindFirstChildWhichIsA("ImageLabel", true)
	if picture and image then
		picture.Image = image
	end
	local label = icon:FindFirstChildWhichIsA("TextLabel", true)
	if label then
		label.Text = text or ""
	end

	-- a UIScale of OUR OWN rather than one the template might already carry, so an
	-- authored scale on the frame is not fought over. reset to 1, because a pooled
	-- icon comes back holding whatever it shrank to last time.
	local scale = icon:FindFirstChild("FlightScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "FlightScale"
		scale.Parent = icon
	end
	scale.Scale = 1

	icon.Visible = true
	icon.Parent = self._flightGui

	local spec = Rewards.Flight

	-- EVERYTHING BELOW IS IN HEIGHT UNITS, never pixels.
	--
	-- both axes are divided by the screen's HEIGHT, so one unit means the same
	-- distance horizontally as vertically and a ring comes out round. dividing X by
	-- width instead -- which is what scale does natively -- squashes every circle
	-- into an ellipse that changes shape with the window.
	--
	-- measured against THIS SCREENGUI'S OWN FRAME, not against camera.ViewportSize.
	-- IgnoreGuiInset puts its AbsolutePosition at (0, -58), so a position worked out
	-- against the viewport lands a topbar's height high -- which is exactly the near
	-- miss the icons were making. WorldToViewportPoint and AbsolutePosition share a
	-- space, measured, so subtracting the origin is the whole correction.
	local origin, screen = self._flightGui.AbsolutePosition, self._flightGui.AbsoluteSize
	local start = (Vector2.new(point.X, point.Y) - origin) / screen.Y

	-- INTO ITS OWN LANE, at the next place around that lane's RING.
	--
	-- cash goes right and climbs, strength goes left and sinks -- each already
	-- travelling toward the readout it will end at, and neither ever swapping sides.
	--
	-- within the lane there is no randomness at all any more. each icon takes the
	-- next step around a small circle, clockwise for cash and counter clockwise for
	-- strength, so a burst lays itself out in a readable arc instead of stacking
	-- several numbers on the same spot where they cover each other.
	--
	-- screen Y grows downward, so Rise is negated to turn it into a lift -- and that
	-- same flip is why an INCREASING angle traces clockwise here rather than counter.
	local lane = spec.Lanes[kind] or spec.Lanes.Cash
	local side = lane.Side
	local direction = Vector2.new(side, -lane.Rise).Unit

	-- the two axes are taken separately rather than as one distance down a diagonal,
	-- so the sideways clearance can be widened without also pushing the icons into
	-- the bar they are heading for. sideways comes from the LANE, because strength is
	-- thrown wider than cash.
	local offset = Vector2.new(side * lane.Out, -lane.Rise * spec.PopLift)
	local reach = offset.Magnitude

	local phase = (self._phase[kind] or 0) + spec.CircleStep * (lane.Spin or 1)
	self._phase[kind] = phase

	-- clamped into the screen, in height units. the width of the view in those units
	-- is its aspect ratio, which is what makes this one comparison rather than a
	-- conversion back to pixels and out again.
	local wide = screen.X / math.max(screen.Y, 1)
	local margin = spec.EdgeMargin
	local centre = Vector2.new(
		math.clamp(start.X + offset.X, margin, wide - margin),
		math.clamp(start.Y + offset.Y, margin, 1 - margin)
	)

	local kick = centre + Vector2.new(math.cos(phase), math.sin(phase)) * spec.CircleRadius
	local across = Vector2.new(-direction.Y, direction.X)

	table.insert(self._flights, {
		Icon = icon,
		Anchor = anchor,
		Kind = kind,
		From = start,
		Kick = kick,
		Bend = start + direction * (reach * 0.5) + across * (reach * spec.PopArc * side),
		Rise = lane.Rise,
		Scale = scale,
		Elapsed = 0,
	})
end

-- the flights are stepped together rather than tweened individually, because the
-- TARGET moves: the hud element pops when a previous icon lands, and a tween created
-- against its position a moment ago would drift off it.
function VoxelRewardController:_flightStep(delta: number)
	local spec = Rewards.Flight
	local hud = ControllerLoader:Get("VoxelHudController")
	if not self._flightGui then
		return
	end

	-- height units in, scale out, both against THIS SCREEN'S frame rather than the
	-- viewport -- see _toHud: the two differ by the topbar inset and that difference
	-- is what was making every icon land just short.
	local origin, screen = self._flightGui.AbsolutePosition, self._flightGui.AbsoluteSize
	local aspect = screen.X / math.max(screen.Y, 1)
	local drift = spec.HangDrift

	for index = #self._flights, 1, -1 do
		local flight = self._flights[index]
		flight.Elapsed += delta

		-- the readout's centre, brought into the same height units everything else is
		-- in -- through this screen's origin, exactly as the start point was.
		local target = (flight.Anchor.AbsolutePosition + flight.Anchor.AbsoluteSize * 0.5 - origin) / screen.Y
		local here

		if flight.Elapsed < spec.Pop then
			-- OUT of the body, on a curve, decelerating -- so it reads as thrown
			-- clear rather than as sliding off in a straight line
			local t = flight.Elapsed / spec.Pop
			local eased = 1 - (1 - t) * (1 - t)
			local a = flight.From:Lerp(flight.Bend, eased)
			local b = flight.Bend:Lerp(flight.Kick, eased)
			here = a:Lerp(b, eased)
		elseif flight.Elapsed < spec.Pop + spec.Hang then
			-- HANGING, and readable. drifting rather than frozen: a frozen icon reads
			-- as the game hitching, a drifting one reads as hanging in the air.
			--
			-- and it drifts TOWARD its readout -- cash up to the top bar, strength
			-- down to the bottom one -- so the pause is already carrying it the way it
			-- has to go, and the shoot continues the move rather than reversing it.
			local t = (flight.Elapsed - spec.Pop) / spec.Hang
			here = flight.Kick - Vector2.new(0, drift * t * flight.Rise)
			flight.Launch = here
		else
			-- and SHOOTING. eased in from a standstill, so it accelerates away rather
			-- than sliding off at the speed it was already going.
			local launch = flight.Launch or flight.Kick
			local alpha = math.clamp((flight.Elapsed - spec.Pop - spec.Hang) / spec.Time, 0, 1)
			local eased = alpha * alpha

			local gap = target - launch
			local side = Vector2.new(-gap.Y, gap.X) * spec.Arc
			local control = launch + gap * 0.5 + side

			local a = launch:Lerp(control, eased)
			local b = control:Lerp(target, eased)
			here = a:Lerp(b, eased)

			-- and it SHRINKS into the number as it arrives, so the icon does not
			-- simply blink out at full size over the label it was heading for. the
			-- scale runs on the same eased alpha as the travel, so it is smallest
			-- exactly when it lands rather than finishing early and coasting.
			if flight.Scale then
				flight.Scale.Scale = 1 + (spec.ShrinkTo - 1) * eased
			end

			if alpha >= 1 then
				table.remove(self._flights, index)
				flight.Icon.Visible = false
				flight.Icon.Parent = nil
				table.insert(self._flightPool, flight.Icon)
				if hud and hud.Pulse then
					hud:Pulse(flight.Kind)
				end
				self:_note()
				continue
			end
		end

		-- THE ONE CONVERSION, and the only place scale is touched. X is divided by the
		-- aspect because scale X measures against WIDTH while these units measure
		-- against height -- without it every ring stretches into an oval and the
		-- whole layout changes shape between a phone and a monitor.
		flight.Icon.Position = UDim2.fromScale(here.X / aspect, here.Y)
	end
end

function VoxelRewardController:_take(kind: string)
	local pool = self._pools[kind]
	local pickup = table.remove(pool)
	if pickup then
		return pickup
	end

	local template = self._templates[kind]
	if not template then
		return nil
	end

	local part = template:Clone()
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false

	-- the trail comes from the TEMPLATE if it carries one, so cash and power can look
	-- different, and falls back to the shared one otherwise. either way it is authored
	-- rather than built here: width curve, transparency ramp, lifetime and colour all
	-- live on the instance and are tunable in Studio without a sync.
	--
	-- the two attachments are on the pickup body; a trail needs both and draws the
	-- ribbon between them, so their spacing IS the width.
	local trail = part:FindFirstChildWhichIsA("Trail")
	if not trail and self._trail then
		trail = self._trail:Clone()
		trail.Parent = part
	end

	if trail then
		local a0 = part:FindFirstChild("TrailA")
		local a1 = part:FindFirstChild("TrailB")
		if a0 and a1 then
			trail.Attachment0 = a0
			trail.Attachment1 = a1
			trail.Enabled = false
		else
			warn(`[Reward] "{part.Name}" has a trail but no TrailA/TrailB attachments`)
			trail:Destroy()
			trail = nil
		end
	end

	-- found by class rather than by name, so the billboard can be rebuilt or the
	-- label renamed in Studio without unbinding the icon
	local billboard = part:FindFirstChildWhichIsA("BillboardGui")
	local image = billboard and billboard:FindFirstChildWhichIsA("ImageLabel")
	if not image then
		warn("[Reward] the pickup template has no ImageLabel, pickups will be invisible")
	end

	-- optional. no label simply means no number, which is a template the artist can
	-- strip back without touching any of this
	local amount = billboard and billboard:FindFirstChildWhichIsA("TextLabel")

	return { Part = part, Trail = trail, Image = image, Amount = amount, Kind = kind }
end

function VoxelRewardController:_clear()
	for index = #self._live, 1, -1 do
		self:_collect(self._live[index], index)
	end
end

return VoxelRewardController
