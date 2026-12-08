local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared.Remotes.Remotes)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
local ControllerLoader = require(script.Parent.Parent.Framework.ControllerLoader)

local VoxelEjectaController = {
	Name = "VoxelEjectaController",
}

local function randomDirection(): Vector3
	local theta = math.random() * math.pi * 2
	local height = math.random() * 2 - 1
	local ring = math.sqrt(math.max(0, 1 - height * height))
	return Vector3.new(math.cos(theta) * ring, height, math.sin(theta) * ring)
end

local SINGLE = { Boxes = { { Offset = Vector3.zero, Size = Vector3.one } } }

-- only shapes the remaining part budget can afford are eligible, so the last
-- fragment of a burst is always a single box rather than an L that overspends.
local function pickShape(budget: number)
	local shapes = VoxelConfig.EjectaShapes
	if not shapes then
		return SINGLE
	end

	local total = 0
	for _, entry in shapes do
		if #entry.Boxes <= budget then
			total += entry.Weight
		end
	end

	if total <= 0 then
		return SINGLE
	end

	local roll = math.random() * total
	for _, entry in shapes do
		if #entry.Boxes <= budget then
			roll -= entry.Weight
			if roll <= 0 then
				return entry
			end
		end
	end

	return SINGLE
end

-- one bucket per patch of world, so a player working at one wall cannot keep filling
-- the same hole. the per burst and global caps do not cover this between them: every
-- burst is within its limit and the total is within its limit, and the crater still
-- fills up because they all land in the same place.
local function areaKey(position: Vector3): number
	local size = VoxelConfig.EjectaAreaSize
	local x = math.floor(position.X / size)
	local y = math.floor(position.Y / size)
	local z = math.floor(position.Z / size)
	return (x % 1024) * 1048576 + (y % 1024) * 1024 + (z % 1024)
end

function VoxelEjectaController:Init()
	self._live = 0
	self._area = {}
	self._lingering = 0
	self._voices = {}
	self._nextVoice = 0
	self._rotation = 0
end

function VoxelEjectaController:Start()
	local folder = Instance.new("Folder")
	folder.Name = "VoxelEjecta"
	folder.Parent = Workspace
	self._folder = folder
	self._audio = ControllerLoader:Get("VoxelAudioController")

	self._camera = ControllerLoader:Get("VoxelCameraController")

	-- a lingering fragment can outlive the map it was thrown off. without this a
	-- reset rebuilds the world underneath fragments that are still sitting where the
	-- old one used to be, and they are left hanging in the air.
	--
	-- the linger counter is deliberately NOT reset here. every waiting fragment
	-- still decrements it when its own timer comes up, so zeroing it would drive it
	-- negative and quietly lift the cap. it drains on its own instead.
	Remotes.Event("VoxelRound").OnClientEvent:Connect(function()
		folder:ClearAllChildren()
		-- the buckets go with the fragments they were counting. the linger counter is
		-- deliberately left alone for the reason above; this one is not a counter of
		-- pending work, it is a census of parts that no longer exist.
		self._area = {}
	end)

	Remotes.Unreliable("VoxelCarveFx").OnClientEvent:Connect(function(
		position,
		radius,
		color,
		material,
		heading,
		bias,
		sound,
		quiet,
		cells,
		_vfx,
		cap,
		inert,
		variant,
		clear,
		shine,
		top,
		bottom,
		left,
		right,
		front,
		back
	)
		self:Burst(
			position,
			radius,
			color,
			material,
			heading,
			bias,
			cells,
			cap,
			inert,
			variant,
			clear,
			shine,
			top,
			bottom,
			left,
			right,
			front,
			back
		)

		-- a quiet burst is dust and chips only. the seam of a fracture sends one
		-- of these every few studs, and letting each one bring a sound and a
		-- shake with it would fire ten of both for a single break.
		if quiet then
			return
		end

		self:Report(position, sound)
		if self._camera then
			self._camera:Carve(position, radius)
		end
	end)
end

function VoxelEjectaController:Report(position: Vector3, sound: string?)
	local spec = VoxelConfig.DestructionSfx
	if not self._audio then
		return
	end

	local now = os.clock()
	if now < self._nextVoice then
		return
	end
	self._nextVoice = now + (spec.MinInterval or 0)

	-- an override falls back to the carve sample when that template is missing, so
	-- a break is still audible before anyone has authored a sound for it
	local name = sound or spec.Sound
	if sound and not self._audio:Template(sound) then
		name = spec.Sound
	end

	self._audio:Play(name, position, spec.Voices)
end

function VoxelEjectaController:Burst(
	position: Vector3,
	radius: number,
	color: Color3,
	material: Enum.Material,
	heading: Vector3?,
	bias: number?,
	cells: number?,
	cap: number?,
	inert: boolean?,
	variant: string?,
	clear: number?,
	shine: number?,
	top: Enum.SurfaceType?,
	bottom: Enum.SurfaceType?,
	left: Enum.SurfaceType?,
	right: Enum.SurfaceType?,
	front: Enum.SurfaceType?,
	back: Enum.SurfaceType?
)
	if typeof(color) ~= "Color3" then
		return
	end

	local lean = math.clamp(bias or VoxelConfig.EjectaBias, 0, 1)
	local course = if heading and heading.Magnitude > 0.001 then heading.Unit else nil

	local camera = Workspace.CurrentCamera
	local toViewer = camera and (camera.CFrame.Position - position) or Vector3.yAxis
	if toViewer.Magnitude < 0.001 then
		toViewer = Vector3.yAxis
	end
	toViewer = toViewer.Unit

	local inner = math.max(radius * VoxelConfig.EjectaInnerRatio, VoxelConfig.EjectaMinOffset)
	local band = math.max(radius - radius * VoxelConfig.EjectaInnerRatio, 0.1)

	local wanted = if cells and cells > 0
		then VoxelConfig.EjectaPerCell * cells ^ (1 / 3)
		else VoxelConfig.EjectaPerCarve * radius / VoxelConfig.EjectaReferenceRadius

	local count = math.clamp(
		math.round(wanted),
		VoxelConfig.MinEjectaPerCarve,
		VoxelConfig.MaxEjectaPerCarve
	)

	-- a sender that fires on a RATE rather than on a shot caps its own burst. the
	-- curve above sizes a burst against how much was removed, which is the right
	-- answer once and the wrong one twenty five times a second -- the fragments pile
	-- up faster than they retire and the cost is in the live part count, not in the
	-- carve. applied after the clamp so it beats MinEjectaPerCarve too.
	if cap then
		count = math.min(count, cap)
	end

	if count < 1 then
		return
	end

	-- TRIMMED to what the patch has room for, never refused for being too big.
	--
	-- it used to refuse any burst that would not fit whole, on the reasoning that one
	-- fragment added to a packed crater is not worth simulating. that holds when the
	-- area is already full and is badly wrong when the burst simply exceeds the cap ON
	-- ITS OWN -- which is exactly what a large carve does, because the count is drawn
	-- from cells removed.
	--
	-- the result was that the bigger the crater, the more certain it produced NOTHING:
	-- past about 787 cells the burst always wanted more than the cap and was dropped
	-- entire. a level 30 punch asked for 37 and got none, while a level 10 punch asked
	-- for 19 and was fine. punching an edge worked and punching into thick material did
	-- not, which is the shape of the bug from the outside.
	local area = areaKey(position)
	local taken = self._area[area] or 0
	local room = VoxelConfig.MaxEjectaPerArea - taken

	if room < 1 then
		return
	end

	count = math.min(count, room)
	self._area[area] = taken + count

	-- the reward pickups ride this burst, at a share of its count and from its exact
	-- point, so rubble and reward are one event rather than two.
	--
	-- OFFERED, not commanded: the reward controller takes it only while the local
	-- player is owed something, and being owed only ever arrives on their own remote.
	-- so this fires for every carve in the world and pays for none of them but yours.
	self._reward = self._reward or ControllerLoader:Get("VoxelRewardController")
	if self._reward and self._reward.Offer then
		self._reward:Offer(position, count)
	end

	-- spent in PARTS, not in fragments, so a burst that used to be six loose cubes
	-- is six parts however they get grouped
	local budget = count

	while budget > 0 do
		local shape = pickShape(budget)
		budget -= #shape.Boxes

		local direction = randomDirection()
		if direction:Dot(toViewer) < 0 then
			direction = -direction
		end
		local spawnAt = position + direction * (inner + math.random() * band)

		local cell = VoxelConfig.CellSize * (0.6 + math.random() * 0.7)
		local pivot = CFrame.new(spawnAt)
			* CFrame.Angles(math.random() * 6.28, math.random() * 6.28, math.random() * 6.28)

		local throw = (direction + Vector3.yAxis * VoxelConfig.EjectaLift).Unit
		if course and lean > 0 then
			local turned = throw:Lerp(course, lean)
			if turned.Magnitude > 0.001 then
				throw = turned.Unit
			end
		end

		local pieces = table.create(#shape.Boxes)
		local root = nil

		for _, box in shape.Boxes do
			local part = Instance.new("Part")
			part.Shape = box.Shape or Enum.PartType.Block
			part.Size = box.Size * cell
			part.CFrame = pivot * CFrame.new(box.Offset * cell)
			part.Color = color
			if typeof(material) == "EnumItem" then
				part.Material = material
			end
			-- the source part's skin, so a chip off a studded wall is studded too. set
			-- unconditionally: a variant is NOT cleared by assigning Material, so a
			-- blank one has to be written rather than left alone.
			part.MaterialVariant = variant or ""
			part.Transparency = clear or 0
			part.Reflectance = shine or 0
			part.Anchored = false
			-- late, not never. see EjectaNoCollideTime: the camera pops off anything
			-- opaque AND collidable that crosses the line to the character, and a
			-- burst throws these right through it. holding collision off for the
			-- moment they are near that line is what keeps the view still.
			part.CanCollide = VoxelConfig.EjectaNoCollideTime <= 0
			-- collides with the world, with other ejecta, and with debris for as long as
			-- EjectaCollideTime allows. after that _retire moves it to the resting group
			-- and the debris pairing is dropped: a fragment wedged under a SETTLED slab
			-- is a permanent contact on whichever client owns that slab, and it shakes
			-- the slab rather than the other way round.
			-- inert fragments never meet debris at all, not even during flight. see
			-- Cutter.EjectaInert: a beam makes its fragments ON the thing it is cutting
			-- and they fall straight back onto it.
			part.CollisionGroup = if inert
				then VoxelConfig.EjectaRestGroup
				else VoxelConfig.EjectaGroup
			part.CanQuery = false
			part.CanTouch = false
			part.TopSurface = top or Enum.SurfaceType.Smooth
			part.BottomSurface = bottom or Enum.SurfaceType.Smooth
			part.LeftSurface = left or Enum.SurfaceType.Smooth
			part.RightSurface = right or Enum.SurfaceType.Smooth
			part.FrontSurface = front or Enum.SurfaceType.Smooth
			part.BackSurface = back or Enum.SurfaceType.Smooth
			part.Parent = self._folder

			if root then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = part
				weld.Parent = root
			else
				root = part
			end

			table.insert(pieces, part)
		end

		-- after the welds, or the assembly does not exist yet and only the first box
		-- is thrown
		local spread = 1 + (math.random() * 2 - 1) * VoxelConfig.EjectaVariance
		root.AssemblyLinearVelocity = throw * VoxelConfig.EjectaSpeed * spread
		root.AssemblyAngularVelocity = randomDirection() * 12

		self:_retire(pieces, position, area, inert)
	end
end

function VoxelEjectaController:_retire(pieces: { BasePart }, origin: Vector3, area: number, inert: boolean?)
	-- the flight is the half of the collision worth paying for. what came off a slab
	-- glancing off the next one on the way down is the effect; the same fragment
	-- pinned under that slab a second later is a contact the solver never finishes
	-- resolving. one group swap ends the second without touching the first.
	-- an inert fragment is already in the resting group and has nothing to swap to
	local settle = VoxelConfig.EjectaCollideTime
	if not inert and VoxelConfig.EjectaHitsDebris and settle > 0 then
		task.delay(settle, function()
			for _, part in pieces do
				if part.Parent then
					part.CollisionGroup = VoxelConfig.EjectaRestGroup
				end
			end
		end)
	end

	-- collision arrives once the fragment is clear of the camera's line to the
	-- character. guarded on Parent AND on the fade, because _retire turns collision
	-- off deliberately on its way out and this must not turn it back on behind it.
	if VoxelConfig.EjectaNoCollideTime > 0 then
		task.delay(VoxelConfig.EjectaNoCollideTime, function()
			for _, part in pieces do
				if part.Parent and part.Transparency < 1 then
					part.CanCollide = true
				end
			end
		end)
	end

	-- the fade below tweens Transparency to 1 from whatever the part already has, so a
	-- chip off a glass wall starts part transparent and fades the rest of the way. it
	-- covers less distance in the same time, which is correct: it had less to lose.
	local hold = math.max(VoxelConfig.EjectaLifetime - VoxelConfig.EjectaFadeTime, 0)

	task.delay(hold, function()
		local root = pieces[1]

		-- decided here rather than at spawn, because where a fragment ENDED UP is
		-- the question and it has only just finished moving. one compare, once.
		local linger = 0
		if root.Parent and self._lingering < VoxelConfig.MaxLingeringEjecta then
			if (root.Position - origin).Magnitude <= VoxelConfig.EjectaLingerRadius then
				linger = math.max(VoxelConfig.EjectaLingerTime - VoxelConfig.EjectaLifetime, 0)
			end
		end

		if linger > 0 then
			self._lingering += 1
			task.wait(linger)
			self._lingering -= 1
		end

		local info = TweenInfo.new(VoxelConfig.EjectaFadeTime, Enum.EasingStyle.Linear)

		for _, part in pieces do
			if part.Parent then
				part.CanCollide = false
				TweenService:Create(part, info, { Transparency = 1 }):Play()
			end
		end

		task.delay(VoxelConfig.EjectaFadeTime, function()
			for _, part in pieces do
				part:Destroy()
			end

			-- the bucket is released when the fragments actually go, not when they were
			-- spawned, or the cap would only ever throttle the first instant of a burst
			self._area[area] = math.max((self._area[area] or 0) - #pieces, 0)
			if self._area[area] == 0 then
				self._area[area] = nil
			end
		end)
	end)
end

return VoxelEjectaController
