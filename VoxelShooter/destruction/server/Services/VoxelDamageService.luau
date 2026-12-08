local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
-- a FORWARDING module, like Shared.Config.Laser below. the carve path asks it which
-- abilities a level has unlocked without ever naming GameCache itself, so the arrow
-- still runs one way and the engine can be handed over without the game following it
local Abilities = require(Shared.Config.Abilities)
local Logger = require(Shared.Util.Logger)
local NetGuard = require(Shared.Net.NetGuard)
local Remotes = require(Shared.Remotes.Remotes)
local Signal = require(Shared.Util.Signal)
local VoxelConfig = require(Shared.Voxel.VoxelConfig)
-- required for its SIDE EFFECT as much as its return: requiring it writes the laser
-- numbers out of GameCache onto Weapons.Cutter. every weapon.Range / weapon.Depth
-- read below depends on that having happened, so it is required here at load rather
-- than reached for inside a function.
require(Shared.Config.Laser)
local VoxelPalette = require(script.Parent.Parent.Voxel.VoxelPalette)
local Heroes = require(Shared.Heroes)
local HeroKits = require(Shared.Config.HeroKits)
local Kit = require(Shared.Config.Kit)
local ServiceLoader = require(script.Parent.Parent.Framework.ServiceLoader)

local REACH_SLACK = 8
local COOLDOWN_SLACK = 0.03

-- seconds between clamp warnings. a COOLDOWN rather than a one-shot on purpose: a
-- warning that fires once and is spent may well spend itself during startup or on
-- somebody else's stray shot, and then the person actually tuning the numbers never
-- sees it. repeating means the message is there whenever the problem is.
local CLAMP_WARN_EVERY = 10
local nextClampWarn = 0

-- says so when a carve came back full.
--
-- MaxCells is frame budget, and a carve that reaches it is TRUNCATED -- the rest of
-- the slab is simply not removed. that makes it the one place where turning a number
-- up stops doing anything, silently: cells scale as roughly Kerf squared times Depth,
-- so raising either past the budget buys nothing and looks like the config being
-- ignored rather than a limit being hit.
--
-- MaxStrokeCells is deliberately NOT checked. that one resolves the stroke and starts
-- a fresh one, so nothing is lost and there is nothing to report.
--
-- declared UP HERE, above every caller. luau has no hoisting for locals, so a call
-- written above this line would compile fine and then look for a global at runtime.
local function clamped(weapon, removed: number)
	local ceiling = weapon.MaxCells
	if not ceiling or removed < ceiling then
		return
	end

	local now = os.clock()
	if now < nextClampWarn then
		return
	end
	nextClampWarn = now + CLAMP_WARN_EVERY

	warn(
		`[VoxelDamage] {weapon.ToolName or "a weapon"} hit MaxCells ({ceiling}) and the cut was`
			.. ` truncated. Kerf and Depth past this point remove nothing extra --`
			.. ` lower them, or raise MaxCells in VoxelConfig and watch the frame time.`
	)
end

local VoxelDamageService = {
	Name = "VoxelDamageService",

	-- a validated swing arrived, whatever it hit. fired from the VoxelCarve handler
	-- after the rate limit and the guards, so a listener sees what the carve path saw
	-- rather than raw client traffic.
	--
	-- it fires on a MISS too, because the client still sends a carve at FallbackReach
	-- when nothing is in range. that is what makes it "the player swung" rather than
	-- "the player did damage", and the tutorial wants the former -- a beat that only
	-- advances on a hit strands anyone punching at open air.
	--
	-- on the melee remote only. the cutter carves twenty five times a second and
	-- nothing wants a signal at that rate.
	Swung = Signal.new(),
}

local slotted = {}
for _, binding in VoxelConfig.Controls.Actions do
	if binding.Weapon then
		slotted[binding.Weapon] = true
	end
end

-- whether the player may fire this weapon at all.
--
-- holding the Tool used to be the whole check, and for the hotbar weapons it still
-- is. the punch and the special have no Tool left to hold: they answer to input
-- slots now, are meant to be reachable at all times, and demanding a Tool would
-- have rejected every one of them on the server while the client happily played the
-- animation. that is the failure this function exists to prevent.
--
-- what the check was buying is worth naming rather than assuming. it meant a forged
-- packet could not claim the ROCKET without the rocket in hand. a slot weapon has no
-- equivalent, so what bounds it is what always did the real work: the rate limit,
-- the reach, and the level the server holds and the client cannot write. those decide
-- HOW MUCH damage a lie can do. the Tool only ever decided WHICH.
local function armed(character: Model, key: string, weapon): boolean
	if slotted[key] then
		return true
	end

	local tool = character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool.Name == weapon.ToolName
end

-- how much to grow the carve radius so that offsetting the sphere by CraterInset still
-- removes the same material.
--
-- what a sphere takes out of a flat surface is a spherical cap of height R(1 + inset),
-- whose volume is pi/3 * h^2 * (3R - h). against a hemisphere, that is a factor of
-- (1 + inset)^2 * (2 - inset) / 2, and volume goes as the cube of the radius -- so the
-- radius carries the cube root of its reciprocal.
--
-- the reference is a HEMISPHERE, i.e. inset 0, which makes a weapon's Radius mean "the
-- radius of the equivalent flat-on bite" whatever profile it is wearing.
local function craterCompensation(inset: number): number
	local shape = math.clamp(inset, -0.85, 0.85)
	return (2 / ((1 + shape) * (1 + shape) * (2 - shape))) ^ (1 / 3)
end

-- and the same for the sweep. a capsule of radius R swept a length fR holds
-- pi*R^3*(f + 4/3) against a sphere's 4/3*pi*R^3, so the radius carries the cube root
-- of the ratio and a swept hit takes what an unswept one did.
local function sweepCompensation(sweep: number): number
	local span = math.max(sweep, 0)
	return (4 / (3 * span + 4)) ^ (1 / 3)
end

local function dominantMaterial(cells: { { number } }): number
	local counts = {}
	local best, bestId = 0, 0

	for _, cell in cells do
		local id = cell[4]
		local seen = (counts[id] or 0) + 1
		counts[id] = seen
		if seen > best then
			best, bestId = seen, id
		end
	end

	return bestId
end

local function broadcast(
	remote,
	position: Vector3,
	radius: number,
	id: number,
	heading: Vector3?,
	bias: number?,
	sound: string?,
	quiet: boolean?,
	cells: number?,
	vfx: string?,
	cap: number?,
	inert: boolean?
)
	local entry = VoxelPalette.Get(id)
	remote:FireAllClients(
		position,
		radius,
		entry.Color,
		entry.Material,
		heading or Vector3.zero,
		bias or 0,
		sound,
		quiet,
		cells,
		-- a named template in the smoke folder, played on top of the ordinary dust puff.
		-- everything already listening reads by position and simply does not see it.
		vfx,
		-- ceiling on fragments, for anything that announces on a RATE rather than on a
		-- shot. nil leaves the cells-removed curve to decide, which is what every
		-- one-shot weapon wants.
		cap,
		-- spawn straight into the resting group, never colliding with debris even in
		-- flight. for anything that makes fragments ON the thing it is cutting.
		inert,
		-- the palette already carries the source part's variant and the world and debris
		-- renderers both apply it; the ejecta never got told. a builder who skins a wall
		-- gets skinned rubble and unskinned chips flying off it.
		--
		-- sent rather than looked up because VoxelPalette is server only by design -- it
		-- lives under Server/Voxel so the store and the palette are not handed to every
		-- client. usually the empty string, so it costs almost nothing on the wire.
		entry.Variant or "",
		-- and the rest of the appearance the palette already carries. the world and the
		-- debris renderers both apply these; only the ejecta was missing them, so a
		-- glass wall threw opaque chips.
		--
		-- the per-call cost is already paid by sending the packet at all, so two more
		-- numbers on it are a rounding error rather than a decision -- which is the
		-- reason to send them rather than to weigh them.
		entry.Transparency or 0,
		entry.Reflectance or 0,
		entry.TopSurface,
		entry.BottomSurface,
		entry.LeftSurface,
		entry.RightSurface,
		entry.FrontSurface,
		entry.BackSurface
	)
end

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

-- the level gate, enforced rather than drawn.
--
-- the client refuses the input and says why, which is the part the player sees. this
-- is the part that makes it true: without it the gate is a suggestion that anyone
-- sending the remote directly can decline.
--
-- comes at the rule from the WEAPON end, because a weapon name is all these remotes
-- carry -- Abilities resolves it back to the action the client gated on, so both ends
-- are reading one entry in one table.
--
-- AN UNKNOWN LEVEL ALLOWS, matching the client. a carve arriving before the hero has
-- loaded is a race, not an exploit, and refusing it would drop legitimate damage in
-- the first moments of a life.
local function locked(player: Player, weapon: string?): boolean
	local level = Abilities.LevelOf(player)
	if level == nil then
		return false
	end
	return Abilities.Locked(level, Abilities.ActionForWeapon(weapon)) ~= nil
end

function VoxelDamageService:Init()
	self._log = Logger.new("VoxelDamage")
	self._lastFire = {}
	self._strokes = {}
	self._fuels = {}
	-- NOT _heat: that is the method below, and a service is a singleton, so a state
	-- table on the same key overwrites it and every call gets "attempt to call a
	-- table value"
	self._heats = {}
	self._cutVoice = 0

	-- punches since the last crit, and the count this player is aiming at. kept apart
	-- so the target can be re-rolled without disturbing the tally.
	self._punches = {}
	self._critAt = {}
	self._strikes = {}
	self._plays = {}
	self._holds = {}
end

function VoxelDamageService:Start()
	self._world = ServiceLoader:Get("VoxelWorldService")
	self._structure = ServiceLoader:Get("VoxelStructureService")
	self._debris = ServiceLoader:Get("VoxelDebrisService")
	self._score = ServiceLoader:Get("VoxelScoreService")
	self._power = ServiceLoader:Get("VoxelPowerService")

	for id, hero in Heroes.Roster do
		if hero.Strike and not VoxelConfig.Strikes[hero.Strike] then
			self._log:Warn(`{id} points at a strike named {hero.Strike}, which is not in VoxelConfig.Strikes`)
		end
	end
	self._effects = Remotes.Unreliable("VoxelCarveFx")
	self._slashEffects = Remotes.Unreliable("VoxelSlashFx")
	-- the anime heroes' basic attack, so everyone draws the slash / lightning / chakra
	self._heroBasicFx = Remotes.Unreliable("HeroBasicFx")
	self._chains = {}
	Players.PlayerRemoving:Connect(function(player)
		self._chains[player] = nil
	end)

	-- RELIABLE, unlike the carve effects beside it. a dropped dust puff is a dust puff
	-- nobody misses; a dropped crit is the one hit in seven the player was waiting for,
	-- landing with no readout and no bang.
	--
	-- created at startup rather than on the first crit, because the client waits for it
	-- by name and a remote first named inside a branch does not exist until that branch
	-- runs.
	self._critFx = Remotes.Event("VoxelCritFx")

	local function useStrike(player: Player, name: string)
		if not VoxelConfig.Strikes[name] then
			return
		end
		self._strikes[player] = name
		player:SetAttribute("Strike", name)
	end

	local function giveStrike(player: Player)
		useStrike(player, self._strikes[player] or VoxelConfig.DefaultStrike)
	end

	Players.PlayerAdded:Connect(giveStrike)
	for _, player in Players:GetPlayers() do
		giveStrike(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		self._punches[player] = nil
		self._critAt[player] = nil
		self._strikes[player] = nil
		self._holds[player] = nil
		for index = #self._plays, 1, -1 do
			if self._plays[index].Player == player then
				table.remove(self._plays, index)
			end
		end
	end)

	-- unreliable on purpose. it is a bar, sent ten times a second, and every message
	-- supersedes the one before it -- a dropped one is a frame of staleness nobody
	-- can see, where a reliable queue would be head-of-line blocking a cosmetic.
	self._fuelRemote = Remotes.Unreliable("VoxelLaserFuel")

	-- the laser beam, so everyone sees who is cutting what.
	--
	-- a RELAY and nothing else: it carries no damage and grants nothing, so it is not
	-- validated the way a carve is. the carve itself already goes through VoxelCut
	-- with its own reach and rate checks, and a client that lies here has drawn a
	-- misleading line on other people's screens and gained not one cell for it.
	--
	-- the aim point crosses; the origin does not. every client reads the shooter's
	-- head themselves, which is one fewer thing to trust and keeps the beam attached
	-- to the head between updates.
	local laser = Remotes.Event("VoxelLaser")
	NetGuard.ConnectEvent(laser, {
		-- the client sends at Vfx.LaserSync, about 12 a second, and the cap is well
		-- clear of that so a burst of frames cannot trip it mid stroke
		rate = { 40, 1 },
	}, function(player: Player, to: any)
		if to ~= nil and typeof(to) ~= "Vector3" then
			return
		end
		laser:FireAllClients(player, to)
	end)

	-- a player who leaves mid stroke never sends their own off, and the watchers'
	-- timeout would clear it a beat later. this makes it immediate.
	Players.PlayerRemoving:Connect(function(player)
		laser:FireAllClients(player, nil)
	end)

	NetGuard.ConnectEvent(Remotes.Event("VoxelCarve"), {
		rate = { VoxelConfig.CarveRate, 1 },
		args = { "Vector3", "string" },
	}, function(player: Player, position: Vector3, weaponName: string)
		if inLobby(player) or locked(player, weaponName) then
			return
		end

		self.Swung:Fire(player, weaponName)
		self:_requestCarve(player, position, weaponName)
	end)

	NetGuard.ConnectEvent(Remotes.Event("VoxelSlash"), {
		rate = { 4, 1 },
		args = { "CFrame" },
	}, function(player: Player, blade: CFrame)
		if inLobby(player) then
			return
		end

		self:_requestSlash(player, blade)
	end)

	-- the beam. one segment at a time as the cursor moves.
	NetGuard.ConnectEvent(Remotes.Event("VoxelCut"), {
		rate = { math.ceil(1 / VoxelConfig.Weapons.Cutter.Interval) + 6, 1 },
		args = { "Vector3", "Vector3", "Vector3", "Vector3" },
	}, function(player: Player, from: Vector3, to: Vector3, aim: Vector3, normal: Vector3)
		-- named outright, unlike VoxelCarve above -- this remote is the Cutter's and
		-- carries no weapon to resolve, the same way the rate limit on it reads the
		-- Cutter's own interval
		if inLobby(player) or locked(player, "Cutter") then
			return
		end

		self:_requestCut(player, from, to, aim, normal)
	end)

	-- releasing ends the beam's stroke early rather than waiting out SettleTime. losing
	-- this event costs nothing: the sweep below resolves the stroke anyway.
	NetGuard.ConnectEvent(Remotes.Event("VoxelCutEnd"), {
		rate = { 12, 1 },
		args = {},
	}, function(player: Player)
		self:_resolveStroke(player)
	end)

	-- the pencil. one finished line per stroke: the eye it was drawn from, and the
	-- points of it. a handful a second rather than one per segment, because nothing is
	-- sent until the player lets go.
	NetGuard.ConnectEvent(Remotes.Event("VoxelDraw"), {
		rate = { 8, 1 },
		args = { "Vector3", "table" },
	}, function(player: Player, eye: Vector3, marks: { Vector3 })
		if inLobby(player) then
			return
		end

		self:_requestDraw(player, eye, marks)
	end)

	RunService.Heartbeat:Connect(function()
		self:_advanceStrikes()
		self:_shields()

		if not next(self._strokes) then
			return
		end

		local settle = VoxelConfig.Weapons.Cutter.SettleTime
		local now = os.clock()
		for player, stroke in self._strokes do
			if now - stroke.Touched >= settle then
				self:_resolveStroke(player)
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		self._lastFire[player] = nil
		self._strokes[player] = nil
		self._heats[player] = nil
		self._fuels[player] = nil
	end)

	self:_fuelLoop()
end

function VoxelDamageService:_requestSlash(player: Player, blade: CFrame)
	local weapon = VoxelConfig.Weapons.Slicer
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	if not armed(character, "Slicer", weapon) then
		return
	end

	if (root.Position - blade.Position).Magnitude > weapon.Range + REACH_SLACK then
		return
	end

	local now = os.clock()
	local fired = self._lastFire[player]
	if fired and fired.Slicer and now - fired.Slicer < weapon.Cooldown - COOLDOWN_SLACK then
		return
	end

	if not fired then
		fired = {}
		self._lastFire[player] = fired
	end
	fired.Slicer = now

	self:Slash(blade, weapon, player)
end

function VoxelDamageService:Slash(blade: CFrame, weapon, source: Player?): number
	local credit = self._score:CreditFor(source)
	local scale = self._power:ScaleAt(credit, "Slicer", blade.Position)
	local half = Vector3.new(weapon.Width * scale, weapon.Thickness * scale, weapon.Range) * 0.5
	local removed, cells = self._world:CarveBox(blade * CFrame.new(0, 0, -half.Z), half, weapon.MaxCells)
	clamped(weapon, removed)

	-- the blade cuts anything it crosses, including pieces already cut loose
	local sliced, slicedMaterial = self._debris:SlashAt(blade, half, weapon.Impulse, credit)
	self._score:Award(credit, "Cell", sliced, slicedMaterial, 0)

	local heading = blade.LookVector

	local function shockAlongCut()
		for index = 1, weapon.EffectPoints do
			local along = (index - 0.5) / weapon.EffectPoints
			self._debris:Shockwave(blade.Position + heading * (weapon.Range * along), weapon.Shock, heading)
		end
	end

	if removed == 0 then
		if sliced > 0 then
			shockAlongCut()
			broadcast(
				self._effects,
				blade.Position,
				weapon.EffectRadius,
				slicedMaterial,
				heading,
				weapon.EjectaBias,
				nil,
				nil,
				sliced
			)
			self._slashEffects:FireAllClients(blade, weapon.Width, weapon.Range)
			self._log:Info(`{source and source.Name or "server"} slashed {sliced} cells off fallen pieces`)
		end
		return sliced
	end

	local material = dominantMaterial(cells)
	self._score:Award(credit, "Cell", removed, material, 0)

	local collapsed = self._structure:ResolveAround(blade.Position, half.X, cells, weapon.Impulse, credit)

	shockAlongCut()
	self._slashEffects:FireAllClients(blade, weapon.Width, weapon.Range)

	-- the cut is announced at several points along itself, so each one carries its
	-- share of the cells rather than the whole slash
	local share = math.max(1, math.round((removed + sliced) / weapon.EffectPoints))

	for index = 1, weapon.EffectPoints do
		local along = (index - 0.5) / weapon.EffectPoints
		local point = blade.Position + heading * (weapon.Range * along)
		broadcast(self._effects, point, weapon.EffectRadius, material, heading, weapon.EjectaBias, nil, nil, share)
	end

	self._log:Info(
		`{source and source.Name or "server"} slashed {removed} cells`,
		`({sliced} off fallen pieces), {collapsed} collapsed`
	)

	return removed + sliced
end
-- one slab per drawn segment, all in one call.
--
-- the whole point of drawing rather than burning is that the server does nothing at
-- all until the player lets go. what arrives is the finished line, so the batch can
-- carve it, sum what it removed, and run ONE structural check over the lot -- where
-- the streaming version ran a connectivity flood twenty five times a second over an
-- area that had mostly not finished being cut yet.
--
-- the eye is sent rather than derived. a direction that is right from the CAMERA is
-- not right from anywhere else, and the player drew this on screen; deriving it from
-- the character would slant every cut by the third person offset.
function VoxelDamageService:_requestDraw(player: Player, eye: Vector3, marks: { Vector3 })
	local weapon = VoxelConfig.Weapons.Pencil
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	if not armed(character, "Pencil", weapon) then
		return
	end

	local count = #marks
	if count < 2 or count > weapon.MaxMarks then
		return
	end

	-- NetGuard checks that the argument is a table and stops there, so the contents
	-- are checked here: an array of Vector3, every one of them inside the weapon's
	-- reach. a sparse or mistyped array would otherwise reach the carve.
	local limit = weapon.Range + REACH_SLACK
	for index = 1, count do
		local mark = marks[index]
		if typeof(mark) ~= "Vector3" or (root.Position - mark).Magnitude > limit then
			return
		end
	end

	-- the eye is a camera position, which in third person sits behind the character.
	-- anything further out than that is not a camera and the head is used instead.
	if (root.Position - eye).Magnitude > VoxelConfig.MaxCarveRange then
		eye = root.Position
	end

	local now = os.clock()
	local fired = self._lastFire[player]
	if fired and fired.Pencil and now - fired.Pencil < weapon.CommitDelay then
		return
	end
	if not fired then
		fired = {}
		self._lastFire[player] = fired
	end
	fired.Pencil = now

	self:Draw(eye, marks, weapon, player)
end

-- the slab for one drawn segment. the near face sits Overcut in front of the line
-- rather than on it, because the two ends of a segment can be at different ranges --
-- that is what a corner is -- and a flat plane through both can start behind one of
-- them and miss it.
-- how much longer the slab has to be along the beam to keep Depth into the surface.
--
-- the depth of a cut is measured along the BEAM, and along the beam is barely any
-- distance INTO a wall being looked at edge on: at 70 degrees off normal, five studs
-- of beam is 1.7 studs of wall. sweeping towards a corner is exactly that rotation, so
-- the cut thinned out precisely where it needed to close.
--
-- 1/cos of the angle between the beam and the surface normal, capped -- 1/cos runs
-- away at the limit and a surface past about 70 degrees is not really being aimed at.
-- square on this is exactly 1, so it corrects rather than rewards.
local function stretch(aim: Vector3, normal: Vector3?, cap: number): number
	if not normal or normal.Magnitude < 0.001 then
		return 1
	end

	local face = math.abs(normal.Unit:Dot(aim))
	return math.clamp(1 / math.max(face, 0.001), 1, cap)
end

local function slab(aim: Vector3, from: Vector3, to: Vector3, kerf: number, depth: number, lead: number): (CFrame, Vector3)
	local mid = (from + to) * 0.5
	local span = to - from
	local reach = span.Magnitude

	-- the blade's width runs along the line and its depth runs along the view, so the
	-- line direction has to be squared up against the view before it can be an axis.
	local along = if reach > 0.001 then span.Unit else Vector3.zero
	along -= aim * along:Dot(aim)
	if along.Magnitude < 0.001 then
		along = aim:Cross(Vector3.yAxis)
		if along.Magnitude < 0.001 then
			along = aim:Cross(Vector3.xAxis)
		end
	end
	along = along.Unit

	-- LookVector is -Z, so the up axis that puts Look on the view is (-aim) x along.
	-- the near face convention is the slicer's: the blade sits where the cut STARTS
	-- and CarveBox and SlashAt each push it forward by half the depth themselves.
	local blade = CFrame.fromMatrix(mid - aim * lead, along, (-aim):Cross(along).Unit)

	-- the kerf is added to the length so consecutive slabs overlap rather than leaving
	-- a rung of uncut cells between them
	local half = Vector3.new(reach * 0.5 + kerf * 0.5, kerf * 0.5, (depth + lead) * 0.5)

	return blade, half
end

function VoxelDamageService:Draw(eye: Vector3, marks: { Vector3 }, weapon, source: Player?): number
	local credit = self._score:CreditFor(source)
	local scale = self._power:ScaleAt(credit, "Pencil", marks[1])

	local depth = weapon.Depth * scale ^ weapon.DepthScale
	local kerf = weapon.Kerf * scale ^ weapon.KerfScale
	if depth <= 0 or kerf <= 0 then
		return 0
	end

	local cells = {}
	local removed, sliced = 0, 0
	local slicedMaterial = 0
	local skipped = 0

	for index = 1, #marks - 1 do
		if removed >= weapon.MaxStrokeCells then
			skipped += 1
			continue
		end

		local from, to = marks[index], marks[index + 1]

		-- a segment this long is not a stroke, it is the line jumping between two
		-- surfaces at very different ranges. dropped rather than clamped: the rest of
		-- the drawn line still cuts, and nothing opens a slot through the gap.
		if (to - from).Magnitude > weapon.MaxStroke then
			skipped += 1
			continue
		end

		local aim = (from + to) * 0.5 - eye
		aim = if aim.Magnitude > 0.001 then aim.Unit else Vector3.new(0, -1, 0)

		-- the same grazing correction the beam gets, from a different signal. the pencil
		-- sends no per-mark normal, so the tilt is estimated from how fast the RANGE
		-- changes across the segment: a surface being looked at edge on recedes almost
		-- as fast as the cursor crosses it, and one seen square on does not recede at
		-- all. that is sin of the tilt, so its cosine is the face-on factor.
		--
		-- it catches tilt ALONG the stroke, which is the direction a corner sweep tilts
		-- in, and misses tilt across it. the beam does better because it has the real
		-- normal; this is the cheap version, and free -- everything in it is already here.
		local run = (to - from).Magnitude
		local slope = if run > 0.001
			then math.clamp(math.abs((to - eye).Magnitude - (from - eye).Magnitude) / run, 0, 1)
			else 0
		local face = math.sqrt(math.max(1 - slope * slope, 0.001))
		local lift = math.clamp(1 / face, 1, weapon.MaxStretch)

		local blade, half = slab(aim, from, to, kerf, depth * lift, weapon.Overcut)

		local took, taken = self._world:CarveBox(blade * CFrame.new(0, 0, -half.Z), half, weapon.MaxCells, weapon.Fringe)
		clamped(weapon, took)
		if took > 0 then
			removed += took
			local at = #cells
			for spot = 1, #taken do
				cells[at + spot] = taken[spot]
			end
		end

		local cut, material = self._debris:SlashAt(blade, half, weapon.Impulse, credit)
		if cut > 0 then
			sliced += cut
			slicedMaterial = material
		end
	end

	if sliced > 0 then
		self._score:Award(credit, "Cell", sliced, slicedMaterial, 0)
	end

	local total = removed + sliced
	if total == 0 then
		return 0
	end

	local material = if removed > 0 then dominantMaterial(cells) else slicedMaterial

	local collapsed = 0
	if removed > 0 then
		self._score:Award(credit, "Cell", removed, material, 0)

		local low, high = marks[1], marks[1]
		for index = 2, #marks do
			low = low:Min(marks[index])
			high = high:Max(marks[index])
		end

		local centre = (low + high) * 0.5
		local reach = (high - low).Magnitude * 0.5 + depth + kerf
		collapsed = self._structure:ResolveAround(centre, reach, cells, weapon.Impulse, credit)
	end

	self:_drawFx(marks, eye, material, total, weapon)

	self._log:Info(
		`{source and source.Name or "server"} cut {removed} cells`,
		`({sliced} off fallen pieces) across {#marks - 1 - skipped} segments, {collapsed} collapsed`
	)

	return total
end

function VoxelDamageService:_drawFx(marks: { Vector3 }, eye: Vector3, material: number, cells: number, weapon)
	-- measured along the drawn line rather than end to end, so a line that doubles
	-- back still gets its effects spread over the whole of itself
	local length = 0
	for index = 1, #marks - 1 do
		length += (marks[index + 1] - marks[index]).Magnitude
	end

	local points = math.clamp(math.ceil(length / weapon.EffectSpacing), 1, weapon.MaxEffectPoints)
	local share = math.max(1, math.round(cells / points))

	local step = length / points
	local walked, at = 0, 1

	for index = 1, points do
		local want = (index - 0.5) * step

		while at < #marks - 1 and walked + (marks[at + 1] - marks[at]).Magnitude < want do
			walked += (marks[at + 1] - marks[at]).Magnitude
			at += 1
		end

		local from, to = marks[at], marks[at + 1]
		local run = (to - from).Magnitude
		local point = if run > 0.001 then from + (to - from).Unit * math.min(want - walked, run) else from

		local aim = point - eye
		aim = if aim.Magnitude > 0.001 then aim.Unit else Vector3.new(0, -1, 0)

		-- landed along the cut rather than once at its middle, the same way the slash
		-- does it, so the nudge runs the length of the line instead of bunching at the
		-- near end. barely any of it -- the cut releases what it severs and the
		-- connectivity pass drops it.
		self._debris:Shockwave(point, weapon.Shock, aim)

		-- only the first is loud. the rest carry the same dust and chips with the
		-- sound and the camera shake suppressed, or one cut would fire six of each.
		broadcast(
			self._effects,
			point,
			weapon.EffectRadius,
			material,
			aim,
			weapon.EjectaBias,
			nil,
			index > 1,
			share,
			nil,
			weapon.MaxEjecta,
			weapon.EjectaInert
		)
	end
end

-- the beam's half: one slab per stroke segment, as the cursor moves.
--
-- the aim is sent rather than derived from the character, because a direction that is
-- right from the CAMERA is not right from anywhere else -- the same third person drift
-- that made the punch land 52 degrees out before _pointer existed.
function VoxelDamageService:_requestCut(player: Player, from: Vector3, to: Vector3, aim: Vector3, normal: Vector3)
	local weapon = VoxelConfig.Weapons.Cutter
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	if not armed(character, "Cutter", weapon) then
		return
	end

	if aim.Magnitude < 0.001 then
		return
	end
	aim = aim.Unit

	-- reach grows with rank, and the level comes from the SERVER's own table rather
	-- than from anything the client said, so a client claiming a longer laser is
	-- refused by the same line that checks everyone else.
	local level = self._power:Level(self._score:CreditFor(player), "Cutter")
	local reach = weapon.Range + weapon.RangePerLevel * (level - 1)

	local limit = reach + REACH_SLACK
	if (root.Position - to).Magnitude > limit or (root.Position - from).Magnitude > limit then
		return
	end

	local now = os.clock()
	local fired = self._lastFire[player]
	if fired and fired.Cutter and now - fired.Cutter < weapon.Interval - COOLDOWN_SLACK then
		return
	end
	if not fired then
		fired = {}
		self._lastFire[player] = fired
	end
	fired.Cutter = now

	-- a cursor that crosses a silhouette edge lands on something fifty studs further
	-- away, and the segment between the two surfaces is not a stroke -- it is a bore
	-- through everything in between. clamped rather than rejected, so a fast drag still
	-- cuts what it can reach.
	local span = to - from
	if span.Magnitude > weapon.MaxStroke then
		from = to - span.Unit * weapon.MaxStroke
	end

	-- dry means the beam is out, not that the shot misses. spent BEFORE the carve so
	-- the last drop cannot pay for a full cut, and refused here rather than inside
	-- Cut so nothing downstream has to know about fuel.
	if not self:_spend(player, weapon, now) then
		return
	end

	self:Cut(from, to, aim, weapon, player, normal)
end

-- refills tanks and feeds the gauge. one loop rather than two, because the moments
-- the bar needs redrawing and the moments the tank is changing are the same moments.
--
-- the server OWNS the number and the client only draws it. the client could predict
-- it from the same numbers, and that is one more copy of a formula to drift from the
-- real one -- the size readout and the ability rating both did exactly that earlier.
-- a value pushed ten times a second is smooth enough for a bar.
--
-- a full tank is dropped from the table entirely: the gauge hides at full, so there
-- is nothing to send and nothing to keep. it comes back the moment the beam fires.
function VoxelDamageService:_fuelLoop()
	local rate = VoxelConfig.Vfx.LaserFuelSync or 0.1

	task.spawn(function()
		while true do
			task.wait(rate)

			local weapon = VoxelConfig.Weapons.Cutter
			local spec = weapon.Fuel
			if spec then
				local now = os.clock()

				for player, state in self._fuels do
					if player.Parent then
						local idle = now - (state.Fired or 0)

						-- RechargeDelay is measured from the last SHOT, so tapping the
						-- beam cannot keep topping it up between taps
						if idle > spec.RechargeDelay and state.Value < spec.Max then
							state.Value = math.min(state.Value + spec.Recharge * rate, spec.Max)
						end

						self._fuelRemote:FireClient(player, state.Value, spec.Max)

						if state.Value >= spec.Max and idle > spec.RechargeDelay then
							self._fuels[player] = nil
						end
					else
						self._fuels[player] = nil
					end
				end
			end
		end
	end)
end

-- the tank. returns false when it is empty and the shot should not happen.
--
-- charged for TIME rather than per tick, so the beam lasts the same number of
-- seconds whatever Interval is set to and whatever framerate the shooter is on. a
-- per-tick cost would quietly make the laser cheaper for anyone with a worse frame
-- time, which is the wrong way round.
--
-- it also burns on a miss. the beam is the thing being paid for, not the damage, so
-- pointing it at the sky costs exactly what pointing it at a wall costs.
function VoxelDamageService:_spend(player: Player, weapon, now: number): boolean
	local spec = weapon.Fuel
	if not spec then
		return true
	end

	local state = self._fuels[player]
	if not state then
		state = { Value = spec.Max, At = now }
		self._fuels[player] = state
	end

	-- only the stretch since the last shot is charged, and only if it was short
	-- enough to have been continuous fire. a longer gap is the beam having been off,
	-- and the recharge loop already accounted for it.
	local gap = now - state.At
	if gap <= weapon.Interval * 4 then
		state.Value = math.max(state.Value - spec.Drain * gap, 0)
	end

	state.At = now
	state.Fired = now

	return state.Value > 0
end

-- how much of its depth the beam currently earns, from Heat.Min cold to 1 hot.
--
-- the beam has to LINGER to cut deep. holding it on one spot builds heat, sweeping
-- it across a wall does not, so a pass with the cursor moving skims and a pass with
-- it planted bores. that is what stops one wipe opening a thick wall while leaving
-- a thin one openable, which a flat rate cannot express.
--
-- measured as aim SPEED rather than distance, because distance per tick depends on
-- framerate and speed does not -- a player on 144fps sends smaller steps more often
-- for exactly the same gesture, and the distance version would call them stiller.
--
-- lazily evaluated: there is no per-frame loop for this. each cut tick advances the
-- heat by the time since the last one, and a beam that is off simply is not calling
-- in, which the gap check below turns into cooling.
function VoxelDamageService:_heat(source: Player?, weapon, to: Vector3): number
	local spec = weapon.Heat
	if not (spec and source) then
		return 1
	end

	local now = os.clock()
	local state = self._heats[source]
	if not state then
		self._heats[source] = { Value = 0, At = now, Aim = to }
		return spec.Min
	end

	local gap = now - state.At
	state.At = now

	-- a gap far longer than the fire interval means the beam was OFF, not held
	-- perfectly still. without this an idle player who re-fires at the same point
	-- would be credited with the whole idle stretch as time spent holding.
	if gap > weapon.Interval * 4 then
		state.Value = math.clamp(state.Value - spec.Fall * gap, 0, 1)
		state.Aim = to
		return spec.Min + (1 - spec.Min) * state.Value
	end

	local speed = if gap > 0 then (to - state.Aim).Magnitude / gap else 0
	state.Aim = to

	local still = math.clamp(1 - speed / math.max(spec.SweepSpeed, 0.001), 0, 1)
	state.Value = math.clamp(state.Value + (spec.Rise * still - spec.Fall * (1 - still)) * gap, 0, 1)

	return spec.Min + (1 - spec.Min) * state.Value
end

function VoxelDamageService:Cut(from: Vector3, to: Vector3, aim: Vector3, weapon, source: Player?, normal: Vector3?): number
	local credit = self._score:CreditFor(source)
	local mid = (from + to) * 0.5
	local scale = self._power:ScaleAt(credit, "Cutter", mid)

	local depth = weapon.Depth * scale ^ weapon.DepthScale
	local kerf = weapon.Kerf * scale ^ weapon.KerfScale
	if depth <= 0 or kerf <= 0 then
		return 0
	end

	-- heat scales DEPTH and leaves kerf alone. depth is how far into a wall one pass
	-- reaches, so this is the axis that decides what a sweep can and cannot open --
	-- and kerf is aiming tolerance before it is damage, so narrowing it on a cold
	-- beam would punish the shot rather than weaken it.
	depth *= self:_heat(source, weapon, to)

	depth *= stretch(aim, normal, weapon.MaxStretch)

	local blade, half = slab(aim, from, to, kerf, depth, weapon.Overcut)

	local removed, cells = self._world:CarveBox(blade * CFrame.new(0, 0, -half.Z), half, weapon.MaxCells, weapon.Fringe)
	clamped(weapon, removed)

	-- CarveImpulse rather than Impulse: the same number was doing two jobs, shoving
	-- debris the cut passes through AND driving the world collapse, and the beam wants
	-- those set differently. absent, it falls back to Impulse as everything else does.
	local sliced, slicedMaterial =
		self._debris:SlashAt(blade, half, weapon.CarveImpulse or weapon.Impulse, credit)

	if sliced > 0 then
		self._score:Award(credit, "Cell", sliced, slicedMaterial, 0)
	end

	local material = if removed > 0 then dominantMaterial(cells) else slicedMaterial
	if removed > 0 then
		self._score:Award(credit, "Cell", removed, material, 0)
		self:_accumulate(source, cells, from, to, aim, depth, kerf, credit, weapon)
	end

	local total = removed + sliced
	if total > 0 then
		self:_cutFx(from, to, aim, material, total, weapon)
	end

	return total
end

-- the structural check does NOT run per segment.
--
-- this is the decision the beam rests on. it fires twenty five times a second, and
-- ResolveAround is the one operation already recorded as able to spike a frame on its
-- own -- running it per segment is twenty five floods a second over an area that has
-- mostly not finished being cut yet.
--
-- so the removed cells accumulate and one search runs when the stroke ends. it is also
-- the better result to watch: the building stays whole while the line is drawn across
-- it and falls when the cut is finished, rather than shedding as the cursor passes.
function VoxelDamageService:_accumulate(source, cells, from, to, aim, depth, kerf, credit, weapon)
	-- a server driven cut has no stroke to belong to and nothing to end it
	if not source then
		local reach = math.max((to - from).Magnitude, depth) * 0.5 + kerf
		self._structure:ResolveAround((from + to) * 0.5, reach, cells, weapon.Impulse, credit)
		return
	end

	local stroke = self._strokes[source]
	if not stroke then
		stroke = { Cells = {}, Count = 0, Impulse = weapon.Impulse }
		self._strokes[source] = stroke
	end

	local list = stroke.Cells
	local at = stroke.Count
	for index = 1, #cells do
		list[at + index] = cells[index]
	end
	stroke.Count = at + #cells
	stroke.Credit = credit
	stroke.Touched = os.clock()

	local far = aim * depth
	for _, point in { from, to, from + far, to + far } do
		if stroke.Min then
			stroke.Min = stroke.Min:Min(point)
			stroke.Max = stroke.Max:Max(point)
		else
			stroke.Min, stroke.Max = point, point
		end
	end

	-- a stroke long enough to hit this resolves where it stands and starts a fresh one,
	-- because every removed cell is held until it resolves. a memory bound as much as a
	-- frame one.
	if stroke.Count >= weapon.MaxStrokeCells then
		self:_resolveStroke(source)
	end
end

function VoxelDamageService:_resolveStroke(player: Player)
	local stroke = self._strokes[player]
	if not stroke then
		return
	end
	self._strokes[player] = nil

	if stroke.Count == 0 or not stroke.Min then
		return
	end

	local centre = (stroke.Min + stroke.Max) * 0.5
	local radius = (stroke.Max - stroke.Min).Magnitude * 0.5 + VoxelConfig.Weapons.Cutter.Kerf

	local collapsed = self._structure:ResolveAround(centre, radius, stroke.Cells, stroke.Impulse, stroke.Credit)

	self._log:Info(`{player.Name} cut {stroke.Count} cells in one stroke, {collapsed} collapsed`)
end

function VoxelDamageService:_cutFx(from: Vector3, to: Vector3, aim: Vector3, material: number, cells: number, weapon)
	local span = to - from
	local points = math.clamp(math.ceil(span.Magnitude / weapon.EffectSpacing), 1, weapon.MaxEffectPoints)
	local share = math.max(1, math.round(cells / points))

	-- a continuous weapon that reported every tick would fire twenty five sounds a
	-- second and hold the camera shake flat out. one segment in LoudEvery carries them;
	-- the rest are dust and chips, the same arrangement the fracture seam uses.
	self._cutVoice += 1
	local loud = self._cutVoice % weapon.LoudEvery == 0

	for index = 1, points do
		local along = (index - 0.5) / points
		local point = from + span * along

		-- the shove rides the same cadence as the sound rather than landing on every
		-- segment. even with the resulting speed capped in Shockwave, twenty five
		-- arrivals a second hold a light piece pinned at that ceiling for as long as
		-- the beam is on it, which reads as the laser carrying the debris away.
		if loud and index == 1 and weapon.Shock then
			self._debris:Shockwave(point, weapon.Shock, aim)
		end

		broadcast(
			self._effects,
			point,
			weapon.EffectRadius,
			material,
			aim,
			weapon.EjectaBias,
			nil,
			not (loud and index == 1),
			share,
			nil,
			weapon.MaxEjecta,
			weapon.EjectaInert
		)
	end
end

local STRIKE_STEP = 0.045

function VoxelDamageService:_extendHold(player: Player, contact: Vector3, heading: Vector3, strike, weapon)
	local now = os.clock()
	local job = self._holds[player]
	local fresh = not job or job.Name ~= strike.Label or now - job.Touched > 0.28
	if fresh then
		job = {
			Name = strike.Label,
			Heading = heading,
			End = contact,
			Origin = contact,
			Touched = now,
		}
		self._holds[player] = job
	end
	job.Touched = now

	local credit = self._score:CreditFor(player)
	local radius = (strike.Diameter or 4) * 0.5
	local impulse = weapon.Impulse

	if strike.HoldStyle == "Dash" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local flat = Vector3.new(heading.X, 0, heading.Z)
		if root and root:IsA("BasePart") and flat.Magnitude > 0.05 then
			flat = flat.Unit
			root.AssemblyLinearVelocity = Vector3.new(flat.X, 0, flat.Z) * (strike.Dash or 48)
				+ Vector3.yAxis * root.AssemblyLinearVelocity.Y
			local at = root.Position + flat * 3.5
			self:CarveWorld(at, radius, credit, impulse, fresh, flat, nil, nil, player.Name, flat * (strike.Bite or 16), nil)
		end
		return
	end

	local flat = Vector3.new(heading.X, 0, heading.Z)
	if flat.Magnitude < 0.05 then
		return
	end
	flat = flat.Unit
	if fresh then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local start = if root and root:IsA("BasePart") then root.Position + flat * 4 else contact
		job.Origin = start
		job.End = start
		job.Heading = flat
	end

	local step = strike.Step or 9
	local cap = strike.Travel or 70
	local nextEnd = job.End + job.Heading * step
	if (nextEnd - job.Origin).Magnitude > cap then
		return
	end

	local layers = strike.Layers or 3
	local gap = strike.LayerGap or 3.5
	for layer = 1, layers do
		local at = job.End + Vector3.yAxis * ((layer - 2) * gap)
		self:CarveWorld(at, radius, credit, impulse, fresh and layer == 2, job.Heading, nil, nil, player.Name, job.Heading * step, nil)
	end
	job.End = nextEnd
end

function VoxelDamageService:_shields()
	for _, player in Players:GetPlayers() do
		local name = self._strikes[player]
		local strike = name and VoxelConfig.Strikes[name]
		if not strike or not strike.Shield then
			continue
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			self._debris:Deflect(root.Position, strike.ShieldRadius or 12, strike.ShieldSpeed or 42)
		end
	end
end

function VoxelDamageService:_beginStrike(
	player: Player,
	contact: Vector3,
	heading: Vector3,
	strike,
	floor: number?,
	weapon
)
	if strike.Charge then
		strike = VoxelConfig.ChargedStrike(strike, tonumber(player:GetAttribute("StrikeCharge")) or 0.35)
	end
	if strike.Hold then
		self:_extendHold(player, contact, heading, strike, weapon)
		return
	end

	local duration = strike.Duration or strike.Grow or strike.SweepTime
	if not duration or duration <= 0 then
		local center, radius, travel = VoxelConfig.StrikePose(contact, heading, strike)
		self:Carve(
			center,
			radius,
			player,
			weapon.Impulse,
			true,
			heading,
			weapon.EjectaBias,
			weapon.Shock,
			travel,
			floor
		)
		return
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local origin = if root and root:IsA("BasePart") then root.Position else contact
	local job = {
		Player = player,
		Contact = contact,
		Heading = heading,
		Strike = strike,
		Floor = floor,
		Impulse = weapon.Impulse,
		Bias = weapon.EjectaBias,
		Shock = weapon.Shock,
		Started = os.clock(),
		Duration = duration,
		Credit = self._score:CreditFor(player),
		Points = if strike.Holes then VoxelConfig.HolePoints(origin, strike) else nil,
		Center = if strike.BlackHole then origin + Vector3.yAxis * (strike.Height or 12) else nil,
		Feet = if strike.BlackHole then origin.Y - 2.5 else nil,
		Origin = origin,
		Hand = if strike.Cast == "Slam" then origin + heading * 7 + Vector3.yAxis * 5 else nil,
	}
	table.insert(self._plays, job)
	self:_sampleStrike(job, 0)
	job.Next = os.clock() + STRIKE_STEP
end

-- A HERO CAST (anime skill / ultimate), started from outside the punch path.
--
-- the strike is a ready-made table -- HeroAbilityService has already scaled it for the
-- player's strength -- and it runs on exactly the machinery the debug strikes use, so
-- scoring, debris and the carve broadcast all behave as they do for any other hit.
-- the punch weapon lends its impulse, ejecta bias and shockwave.
function VoxelDamageService:CastStrike(player: Player, contact: Vector3, heading: Vector3, strike)
	if not (player and player.Parent and strike) then
		return
	end
	if heading.Magnitude < 0.001 then
		return
	end
	self:_beginStrike(player, contact, heading.Unit, strike, nil, VoxelConfig.Weapons.Punch)
end

-- A HERO CAST (E / R), started by HeroAbilityService.
--
-- the same job machinery the debug strikes run on: the strike table is a Strikes-shaped
-- entry built from Shared/Config/HeroKits and already scaled for the caster's power.
-- the punch is passed as the weapon only for its impulse, ejecta bias and shock --
-- nothing here reads its cooldown, so a cast never eats the punch's timer.
function VoxelDamageService:CastStrike(player: Player, contact: Vector3, heading: Vector3, strike)
	if not (player and player.Parent and strike) then
		return
	end
	if heading.Magnitude < 0.001 then
		return
	end
	self:_beginStrike(player, contact, heading.Unit, strike, nil, VoxelConfig.Weapons.Punch)
end

function VoxelDamageService:_sampleHoles(job, alpha: number)
	local strike = job.Strike
	local from = strike.GrowFrom or 0.18
	local scale = from + (1 - from) * alpha
	local radius = (strike.Diameter or 6.5) * 0.5 * scale
	local announce = job.Alpha == nil

	for index, point in job.Points do
		self:CarveWorld(
			point,
			radius,
			job.Credit,
			job.Impulse,
			announce and index == 1,
			Vector3.yAxis,
			nil,
			nil,
			job.Player.Name,
			nil,
			nil
		)
	end

	job.Alpha = alpha
end

function VoxelDamageService:_sampleBlackHole(job, alpha: number)
	local strike = job.Strike
	local full = math.min((strike.CoreDiameter or 32) * 0.5, VoxelConfig.MaxCarveRadius)
	local window = (strike.CarveTime or 1.2) / math.max(job.Duration, 0.01)
	local grown = math.clamp(alpha / window, 0, 1)
	local radius = full * (0.35 + 0.65 * grown)
	if radius >= full - 0.05 then
		radius = full
	end

	local previous = job.CarvedRadius or 0
	if radius >= full or previous == 0 or radius >= previous + 3.5 then
		self:CarveWorld(
			job.Center,
			radius,
			job.Credit,
			job.Impulse,
			previous == 0,
			Vector3.yAxis,
			nil,
			nil,
			job.Player.Name,
			nil,
			job.Feet
		)
		job.CarvedRadius = radius
	end

	job.Alpha = alpha
end

function VoxelDamageService:_sampleCast(job, alpha: number)
	local hits = VoxelConfig.StrikeCast(job.Strike, alpha, job.Alpha, job.Origin, job.Heading, job.Contact)
	local announce = job.Alpha == nil
	for index, hit in hits do
		if hit.Radius > 0 then
			self:CarveWorld(
				hit.At,
				hit.Radius,
				job.Credit,
				job.Impulse,
				announce and index == 1,
				job.Heading,
				nil,
				nil,
				job.Player.Name,
				hit.Sweep,
				nil
			)
		end
	end
	job.Alpha = alpha
end

function VoxelDamageService:_sampleStrike(job, alpha: number)
	local previous = job.Alpha
	if previous and alpha <= previous then
		return
	end

	local strike = job.Strike
	if strike.Holes and job.Points then
		self:_sampleHoles(job, alpha)
		return
	end
	if strike.BlackHole and job.Center then
		self:_sampleBlackHole(job, alpha)
		return
	end
	if strike.Cast and job.Origin then
		self:_sampleCast(job, alpha)
		return
	end

	local heading = job.Heading
	local announce = previous == nil

	if strike.Grow then
		local from = strike.GrowFrom or 0.35
		local scale = from + (1 - from) * alpha
		local center, radius = VoxelConfig.StrikePose(job.Contact, heading, {
			Shape = strike.Shape,
			Diameter = strike.Diameter * scale,
			Depth = (strike.Depth or 0) * scale,
			Travel = 0,
		})
		self:Carve(center, radius, job.Player, job.Impulse, announce, heading, job.Bias, if announce then job.Shock else nil, nil, job.Floor)
		job.Alpha = alpha
		return
	end

	local function carveAlong(ray: Vector3, shout: boolean)
		local center, radius, sweep = VoxelConfig.StrikePose(job.Contact, ray, strike)
		local from = if previous then sweep and sweep * previous or Vector3.zero else Vector3.zero
		local to = if sweep then sweep * alpha else Vector3.zero
		local delta = to - from
		self:Carve(
			center + from,
			radius,
			job.Player,
			job.Impulse,
			shout,
			ray,
			job.Bias,
			if shout then job.Shock else nil,
			if delta.Magnitude > 0.05 then delta else nil,
			job.Floor
		)
	end

	local rays = VoxelConfig.StrikeHeadings(heading, strike)
	for index, ray in rays do
		carveAlong(ray, announce and index == 1)
	end
	job.Alpha = alpha
end

-- THE STRIKE QUEUE, with a budget per frame.
--
-- every running strike asks to carve on its own clock, and a heavy ultimate asks for
-- a lot. left alone, several of them landing together put all of that into ONE frame
-- -- the hitch everyone on the server feels. so each frame gets a budget of carve
-- samples: what does not fit waits for the next frame. a cast samples from where it
-- last got to, so a late sample still covers the whole path; nothing is lost, it is
-- only spread out.
--
-- oldest first, so a long cast cannot be starved by a stream of new ones.
local FRAME_BUDGET = 6

local function sampleCost(strike): number
	local d = strike.Diameter or strike.CoreDiameter or 6
	local kind = strike.Cast
	if kind == "Pillars" or kind == "Grid" or kind == "Parallel" or kind == "Ring" or kind == "Wave" or strike.Fan then
		return 3
	end
	if d >= 20 then
		return 2
	end
	return 1
end

function VoxelDamageService:_advanceStrikes()
	if #self._plays == 0 then
		return
	end

	local now = os.clock()
	local budget = FRAME_BUDGET
	local finished = {}

	for index = 1, #self._plays do
		local job = self._plays[index]
		if not job.Player.Parent then
			finished[job] = true
			continue
		end

		local strike = job.Strike
		if strike.BlackHole and job.Center then
			self._debris:SplitNear(job.Center, strike.PullRadius or 42, 2)
			self._debris:Pull(job.Center, strike.PullRadius or 42, strike.PullSpeed or 16, strike.Eat or 8)
		end

		local alpha = math.clamp((now - job.Started) / job.Duration, 0, 1)
		if strike.Cast == "Slam" and job.Hand and alpha > 0.15 and alpha < 0.72 then
			self._debris:Pull(job.Hand, 18, 55, 0, true)
		elseif strike.Cast == "Slam" and alpha >= 0.72 and not job.Slammed then
			job.Slammed = true
			self._debris:Yank(job.Contact, 22, Vector3.yAxis * -80)
		end

		if alpha >= 1 or now >= (job.Next or 0) then
			local cost = sampleCost(strike)
			-- over budget: wait for the next frame (the first sample of a frame always
			-- goes, so one huge strike can never stall forever)
			if cost > budget and budget < FRAME_BUDGET then
				continue
			end
			budget -= cost

			self:_sampleStrike(job, alpha)
			local step = if strike.Cast == "Surge" then 0.08
				elseif strike.Cast == "Pillars" then 0.22
				elseif strike.Cast == "Parallel" then 0.1
				elseif strike.Cast == "Grid" or strike.Cast == "Slam" or strike.Cast == "Bloom" or strike.Cast == "Linger" or strike.Cast == "Ring" then 0.14
				elseif strike.BlackHole or strike.Holes or strike.Grow or strike.Cast == "Wave" or strike.Cast == "Stamp" then 0.12
				else STRIKE_STEP
			-- LONG casts carve less often: a second and more of strike does not need a
			-- sample every few frames, the swept shapes cover the gaps
			if job.Duration > 1 then
				step = math.max(step * 1.6, 0.14)
			end
			job.Next = now + step

			if alpha >= 1 then
				finished[job] = true
			end
		end
	end

	if next(finished) then
		for index = #self._plays, 1, -1 do
			local job = self._plays[index]
			if finished[job] then
				table.remove(self._plays, index)
			end
		end
	end
end

function VoxelDamageService:_requestCarve(player: Player, position: Vector3, weaponName: string)
	local weapon = VoxelConfig.Weapons[weaponName]
	if not weapon then
		return
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	if not armed(character, weaponName, weapon) then
		return
	end

	-- the same reach the client aimed with, from the same helper, so a grown
	-- character is not refused for connecting exactly where its fist is
	if (root.Position - position).Magnitude > VoxelConfig.ReachFor(weapon, character) + REACH_SLACK then
		return
	end

	-- a weapon whose damage fires on an animation marker does not deliver its carves at
	-- the spacing of its clicks.
	--
	-- the client gates the CLICK on Cooldown, but the carve goes when the swing reaches
	-- its Hit marker, and each animation carries that marker at a different offset into
	-- its own timeline. two clicks a clean Cooldown apart therefore arrive as carves
	-- Cooldown + (offsetB - offsetA) apart, which for an alternating pair is reliably
	-- SHORTER one way and longer the other. the short one was landing inside this gate
	-- and being dropped in silence: the second swing played and hit nothing, every
	-- time, unless the player happened to be late enough to cover the difference.
	--
	-- the server cannot know where a client's marker sits, so a strict minimum gap on
	-- ARRIVAL time is measuring the wrong quantity. HitGrace is how much closer than
	-- Cooldown carves are allowed to arrive, and it wants to be at least the spread
	-- between the animations' markers.
	--
	-- this is a secondary guard and can afford to be generous: the real spam limit is
	-- NetGuard's rate on the remote itself, and this weapon is melee with a six stud
	-- reach, so the worst a loose gate buys is a faster punch at arm's length.
	local grace = weapon.HitGrace or COOLDOWN_SLACK

	local now = os.clock()
	local fired = self._lastFire[player]
	local chosenNow = self._strikes[player] or VoxelConfig.DefaultStrike
	local heldStrike = VoxelConfig.Strikes[chosenNow]
	local holding = weaponName == "Punch" and heldStrike and heldStrike.Hold
	if not holding and fired and fired[weaponName] and now - fired[weaponName] < weapon.Cooldown - grace then
		return
	end

	if not fired then
		fired = {}
		self._lastFire[player] = fired
	end
	fired[weaponName] = now

	local aim = position - root.Position
	local heading = if aim.Magnitude > 0.001 then aim.Unit else nil

	-- the height the player is standing at, so the crater cannot dig out from under
	-- them. released when the swing tips downward past MaxDip, because aiming at the
	-- ground is a request to dig and the guard must not argue with it.
	local guard = VoxelConfig.CraterFloorGuard
	local floor = nil

	if guard.Enabled and heading and heading.Y > -guard.MaxDip then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local hip = if humanoid then humanoid.HipHeight else 0
		floor = root.Position.Y - root.Size.Y * 0.5 - hip - guard.Drop
	end

	-- a debug strike replaces the crater profile for the punch only. lasers, the
	-- slicer and the rocket still take the path below, and "Legacy" is that path too.
	local chosen = self._strikes[player] or VoxelConfig.DefaultStrike
	local strike = VoxelConfig.Strikes[chosen]
	if weaponName == "Punch" and strike and not strike.Legacy and heading then
		self:_beginStrike(player, position, heading, strike, floor, weapon)
		return
	end

	-- RadiusAt hands back the material it sampled as well as the radius. it was being
	-- dropped here, and the crit burst then had to invent a colour.
	local radius, surface = self._power:RadiusAt(self._score:CreditFor(player), weaponName, weapon.Radius, position)

	-- CRITS ARE DECIDED HERE, before the crater profile is applied, so the
	-- compensation and the sweep scale with the bigger radius the way they do with any
	-- other. multiplying after them would change the crater's SHAPE as well as its
	-- size.
	local crit = self:_crit(player, weaponName)
	if crit then
		local tuning = self:_critFor(player)
		radius *= tuning.Radius

		-- told to EVERYONE, with the puncher named. the crater and the effect are
		-- world events that everybody should see; the popup is feedback and the
		-- client decides it is theirs by that user id.
		--
		-- THE MATERIAL IS RESOLVED HERE, exactly as broadcast does it. VoxelPalette is
		-- server side on purpose, so a client cannot turn a material id into a colour
		-- -- send the colour and the material themselves or the fragments come out as
		-- whatever the client guessed, which was white stone off green grass.
		local entry = VoxelPalette.Get(surface)
		self._critFx:FireAllClients(position, radius, player.UserId, entry.Color, entry.Material, tuning.Ejecta, tuning.Shake)
	end

	-- THE ANIME BASIC ATTACK: a 4 hit chain, the last a finisher, and a crater SHAPE
	-- per hero. the radius above is untouched, so every other hit is worth exactly
	-- what the old punch was.
	local basic = if weaponName == "Punch" then HeroKits.BasicFor(Kit.Id(player)) else nil
	local chain, finisher = 0, false
	local impulse = weapon.Impulse
	local impact = position
	if basic then
		chain, finisher = self:_chain(player, now)
		if finisher then
			radius *= HeroKits.Basic.FinisherRadius
			impulse *= HeroKits.Basic.FinisherImpulse
		end
	end

	-- the crater profile. a weapon may override either, most override neither.
	local inset = weapon.CraterInset or VoxelConfig.CraterInset
	local sweep = weapon.CraterSweep or VoxelConfig.CraterSweep

	local travel = nil
	local drawnRadius = radius

	if heading then
		radius *= craterCompensation(inset) * sweepCompensation(sweep)

		position += heading * (radius * inset)

		if sweep > 0 then
			travel = heading * (radius * sweep)
			-- the capsule STRADDLES the impact point rather than driving inward from it.
			-- swept only forwards, every bit of the extra length lands inside the solid,
			-- so a hit took 82% more material than the sphere it replaced -- the free
			-- space volume maths assumes roughly half of the shape is in open air, the
			-- way a sphere on a surface is. centring it keeps that assumption true.
			position -= travel * 0.5
		end

		-- a SLASH swaps the swing-ward capsule for one ACROSS the aim: horizontal,
		-- vertical on the second hit, wide and horizontal on the finisher
		if basic and basic.Style == "Slash" then
			if travel then
				position += travel * 0.5
			end
			local frame = CFrame.lookAt(Vector3.zero, heading)
			local across = if chain == 2 then frame.UpVector else frame.RightVector
			local length = radius * (basic.SlashLength or 1.4)
			radius *= basic.SlashRadius or 0.75
			travel = across * length
			position -= travel * 0.5
		end
	end

	self:Carve(
		position,
		radius,
		player,
		impulse,
		true,
		heading,
		weapon.EjectaBias,
		weapon.Shock,
		travel,
		floor
	)

	if basic and heading then
		self._heroBasicFx:FireAllClients(player, Kit.Id(player), chain, finisher, impact, heading, drawnRadius)
	end
end

-- where this punch sits in the player's 4 hit chain, and whether it is the finisher.
-- the chain resets after HeroKits.Basic.Window seconds without a punch.
function VoxelDamageService:_chain(player: Player, now: number): (number, boolean)
	local spec = HeroKits.Basic
	local state = self._chains[player]
	if not state or now - state.Last > (spec.Window or 1.6) then
		state = { Count = 0, Last = now }
		self._chains[player] = state
	end
	state.Count += 1
	state.Last = now
	local length = spec.Chain or 4
	local index = (state.Count - 1) % length + 1
	return index, index == length
end

-- ONE PUNCH IN SIX TO EIGHT, re-rolled after every crit.
--
-- the target is re-drawn rather than fixed so the count cannot be learned exactly. a
-- Min equal to Max makes it fixed again with no code change, which is the whole reason
-- it is a range rather than a number.
function VoxelDamageService:_crit(player: Player, weaponName: string): boolean
	local spec = VoxelConfig.Crit
	if not spec or not spec.Enabled or weaponName ~= spec.Ability then
		return false
	end

	local count = (self._punches[player] or 0) + 1
	local target = self._critAt[player]

	if not target then
		target = self:_nextCrit()
		self._critAt[player] = target
	end

	if count < target then
		self._punches[player] = count
		return false
	end

	self._punches[player] = 0
	self._critAt[player] = self:_nextCrit()
	return true
end

-- the crit's numbers for THIS player, after any level band has had its say.
--
-- returns a table rather than three values because two of the three are consumed on
-- the client -- Ejecta and Shake are read there, not here -- so they have to travel
-- with the event. reading them out of config on the client instead would work right up
-- until a band changed one, and then the client would quietly use the base value.
function VoxelDamageService:_critFor(player: Player)
	local spec = VoxelConfig.Crit
	local out = {
		Radius = spec.Radius or 1,
		Ejecta = spec.Ejecta or 1,
		Shake = spec.Shake or 1,
	}

	local bands = spec.Bands
	if not bands or #bands == 0 then
		return out
	end

	local level = self._power:PlayerLevel(self._score:CreditFor(player))

	-- highest matching band wins, so the list can be written in any order
	local best
	for _, band in bands do
		if level >= (band.From or 0) and (not best or (band.From or 0) > (best.From or 0)) then
			best = band
		end
	end

	if best then
		out.Radius = best.Radius or out.Radius
		out.Ejecta = best.Ejecta or out.Ejecta
		out.Shake = best.Shake or out.Shake
	end

	return out
end

function VoxelDamageService:_nextCrit(): number
	local every = VoxelConfig.Crit.Every or {}
	local low = math.max(1, math.floor(every.Min or 7))
	local high = math.max(low, math.floor(every.Max or low))
	return math.random(low, high)
end

function VoxelDamageService:Announce(
	position: Vector3,
	radius: number,
	materialId: number,
	heading: Vector3?,
	bias: number?,
	sound: string?,
	quiet: boolean?,
	cells: number?,
	vfx: string?
)
	broadcast(self._effects, position, radius, materialId, heading, bias, sound, quiet, cells, vfx)
end

function VoxelDamageService:Carve(
	position: Vector3,
	radius: number,
	source: Player?,
	strength: number?,
	announce: boolean?,
	heading: Vector3?,
	bias: number?,
	shock: { [string]: any }?,
	sweep: Vector3?,
	floor: number?
): number
	local push = strength or 1
	local shout = announce ~= false
	local credit = self._score:CreditFor(source)
	local label = if source then source.Name else "server"

	local hitDebris, debrisMaterial = self._debris:CarveAt(position, radius, push, credit, sweep)
	if hitDebris > 0 then
		self._score:Award(credit, "Cell", hitDebris, debrisMaterial, 0)
		self._debris:Shockwave(position, shock, heading)
		if shout then
			broadcast(self._effects, position, radius, debrisMaterial, heading, bias, nil, nil, hitDebris)
		end
		if shout then
			self._log:Info(`{label} carved {hitDebris} cells off a fallen piece`)
		end
		return hitDebris
	end

	return self:CarveWorld(position, radius, credit, push, shout, heading, bias, shock, label, sweep, floor)
end

-- the world half on its own, skipping the debris pass entirely. a debris impact
-- cannot go through Carve: the piece that did the hitting is sitting at the
-- contact point, so CarveAt would find it and chew a hole in the mover instead of
-- in the thing it landed on.
function VoxelDamageService:CarveWorld(
	position: Vector3,
	radius: number,
	credit: number?,
	strength: number?,
	announce: boolean?,
	heading: Vector3?,
	bias: number?,
	shock: { [string]: any }?,
	label: string?,
	sweep: Vector3?,
	floor: number?
): number
	local removed, cells = self._world:Carve(position, radius, sweep, floor)
	return self:_resolve(position, radius, removed, cells, credit, strength, announce, heading, bias, shock, label)
end

-- a carve shaped like the thing that made it, for a piece of debris landing. a
-- sphere under a toppled wall reads as wrong at a glance: the wall is long and thin
-- and the hole it punched is round.
--
-- falls back to the sphere when the imprint takes nothing, which happens when the
-- piece came to rest just shy of the surface rather than into it.
function VoxelDamageService:Imprint(
	shape: { [string]: any },
	position: Vector3,
	radius: number,
	credit: number?,
	strength: number?,
	announce: boolean?,
	heading: Vector3?,
	bias: number?,
	shock: { [string]: any }?,
	label: string?
): number
	local removed, cells =
		self._world:CarveShape(shape.Cells, shape.Delta, shape.Low, shape.High, shape.Sweep, shape.Steps)
	if removed == 0 then
		return self:CarveWorld(position, radius, credit, strength, announce, heading, bias, shock, label)
	end

	return self:_resolve(position, radius, removed, cells, credit, strength, announce, heading, bias, shock, label)
end

-- a wide shallow dish in the floor, for something arriving on it from above.
--
-- the shape comes from a sphere that barely dips in rather than a small one buried:
-- radius (W^2 + D^2) / 2D, resting so exactly D of it is below the surface, leaves a
-- cap precisely W across. that keeps the whole existing carve path -- scoring,
-- ejecta, connectivity, material -- and needs no new geometry anywhere.
--
-- the position and radius handed to _resolve are the IMPACT and the visible width,
-- not the sphere's. those two only ever feed the effects, and announcing a radius of
-- fifteen centred ten studs above the player's head would have put a blast in the
-- air over a two stud dent.
function VoxelDamageService:Stomp(
	position: Vector3,
	width: number,
	depth: number,
	credit: number?,
	strength: number?,
	shock: { [string]: any }?,
	label: string?,
	normal: Vector3?,
	surfaceBounded: boolean?
): number
	if width <= 0 or depth <= 0 then
		return 0
	end

	local sphere = (width * width + depth * depth) / (2 * depth)
	local outward = normal or Vector3.yAxis
	local centre = position + outward * (sphere - depth)

	-- nothing below the dish is even scanned. the floor bound trims the sphere's
	-- lower half out of the loop, which is most of what a shape this shallow would
	-- otherwise walk through for nothing.
	local floor = if outward:Dot(Vector3.yAxis) > 0.999 then position.Y - depth else nil
	local removed, cells
	if surfaceBounded then
		removed, cells = self._world:CarveDish(position, width, depth, outward)
	else
		removed, cells = self._world:Carve(centre, sphere, nil, floor)
	end

	-- no heading, deliberately. a heading here would be straight down, and that is
	-- the one direction a ground slam must not shove loose pieces -- it should throw
	-- them outward, which is what the radial fallback does.
	return self:_resolve(position, width, removed, cells, credit, strength, true, if floor then nil else outward, nil, shock, label)
end

function VoxelDamageService:_resolve(
	position: Vector3,
	radius: number,
	removed: number,
	cells: { { number } },
	credit: number?,
	strength: number?,
	announce: boolean?,
	heading: Vector3?,
	bias: number?,
	shock: { [string]: any }?,
	label: string?
): number
	local push = strength or 1
	local shout = announce ~= false

	if removed == 0 then
		-- a miss on solid ground still rattles anything loose standing nearby
		self._debris:Shockwave(position, shock, heading)
		return 0
	end

	local material = dominantMaterial(cells)
	self._score:Award(credit, "Cell", removed, material, 0)

	local collapsed = self._structure:ResolveAround(position, radius, cells, push, credit)
	self._debris:Shockwave(position, shock, heading)
	if shout then
		broadcast(self._effects, position, radius, material, heading, bias, nil, nil, removed)
		self._log:Info(`{label or "server"} carved {removed} cells, {collapsed} collapsed`)
	end

	return removed
end

return VoxelDamageService
