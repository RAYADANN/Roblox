-- voxel tuning. all distances are studs...
local RunService = game:GetService("RunService")

local VoxelConfig = {
	-- name every generated part after its material.
	--
	-- a diagnostic, not a feature: nothing in the system reads these names, and the
	-- only name that is ever matched belongs to a SOURCE part (AnchorPartName). but
	-- every live investigation this system has been debugged through -- the floating
	-- piece hunt, the box churn counters, the material variant check -- identified
	-- parts by reading them, so they stay on where that happens.
	--
	-- in a live game it is one more string to assign and replicate per part, on both
	-- the create and the pooled-reuse paths.
	NamePartsByMaterial = RunService:IsStudio(),

	-- CELL EDGE LENGTH, AND THE ONLY DIAL FOR IT.
	--
	-- everything in this file measured in CELLS is rescaled from this at the bottom
	-- of the module, so changing this one number carries through. everything measured
	-- in STUDS is left alone, because a stud is a stud whatever the grid is.
	--
	-- 1 is what the whole system is tuned and measured against. 0.5 is supported and
	-- costs, measured: 8x the cells, 8x the carve and connectivity work per shot,
	-- 2.76x the parts once damaged, and 660 MB of store on the current map unless
	-- the buffer encoding lands first. intact geometry costs the SAME either way,
	-- because greedy meshing merges a solid slab identically however finely it is
	-- diced -- so the bill is entirely in damage, which is the whole game.
	--
	-- read §34 of Efficiency.md before changing it. ThinFill above is the cheap way
	-- to get occasional sub-stud detail; this is the expensive way to get it
	-- everywhere.
	CellSize = 1,

	-- cells per chunk edge. every carve re-emits a whole chunk, so this is the main
	-- performance dial: 8^3 is 512 cells per rebuild, 16^3 is 4096, 32^3 is 32768.
	--
	-- authored in CELLS at CellSize 1, so this is 16 studs of world. it is rescaled
	-- with CellSize to keep chunks the same physical size.
	--
	-- 8 and 32 have both been tried on the real map and both reverted. see §6 and
	-- §60 of Efficiency.md -- 32 halved the INTACT part count and gave it all back
	-- within a minute of carving, while making every carve eight times heavier.
	ChunkSize = 16,

	-- world position of the minimum corner of cell (0,0,0). the grid extends in both
	-- directions from here, so this only needs to be somewhere sane.
	Origin = Vector3.zero,

	-- workspace folder holding the studio-authored map. every BasePart under it is
	-- stamped into the grid at server start and then removed.
	SourceFolder = "VoxelSource",

	-- workspace folder the emitted voxel parts are parented to.
	RenderFolder = "VoxelWorld",

	-- whether emitted voxel geometry casts shadows. this place runs Unified
	-- lighting with soft shadows, which re-derives lighting for any part that
	-- appears, moves or resizes, and a carve does all three to dozens of parts.
	-- turning it off is the single cheapest thing to try against frame hitches.
	CastShadows = true,

	-- press this key in game to start and stop recording frame spikes. each spike
	-- is reported with what happened on that frame, so a hitch can be attributed
	-- to carve events or to instance churn rather than guessed at.
	SpikeLogging = true,
	SpikeLogKey = Enum.KeyCode.P,
	SpikeThreshold = 20,

	-- build the whole map in ONE frame, ignoring every budget below.
	--
	-- a testing tool, not a shipping setting. the server blocks solid for the whole
	-- build and every client is frozen with it -- and because meshing is SERVER side,
	-- this does not make a phone's share smaller, it makes the burst of ~10,500 part
	-- creations arrive all at once instead of spread out, which is worse for a phone
	-- rather than better.
	--
	-- prefer RenderBulkSeconds below. turn this off before judging performance or
	-- feel: every measurement in Efficiency.md §57 was taken with it off.
	InstantBuild = false,

	-- how long a WHOLE MAP should take to appear, in seconds.
	--
	-- a target, not a per frame budget. the renderer measures what a chunk actually
	-- costs, divides the work left by the frames left, and spends that much -- so
	-- Crossroad and Headquarters both aim for the same wall clock even though one is
	-- twice the other, and a slower machine spends more per frame to hit the same
	-- number rather than taking twice as long.
	--
	-- it is a TARGET and can be missed. the work has a floor -- about 3.8ms per
	-- non-empty chunk -- and RenderBulkMaxFrame stops it eating the whole frame
	-- trying to hit an impossible one. missing it degrades to "as fast as the cap
	-- allows" rather than to a stall.
	RenderBulkSeconds = 2,

	-- the most of one frame a bulk build may take, so the server still ticks while
	-- it works. 12ms of a 16.6ms frame is about a third of normal framerate --
	-- unpleasant, but during an intermission nobody is playing
	RenderBulkMaxFrame = 12 / 1000,

	-- seconds of chunk rebuilding allowed per heartbeat. dirty chunks past the
	-- budget wait for the next frame, so a wide carve costs frames, not a hitch.
	RenderBudget = 2 / 1000,

	-- the same budget, for when a WHOLE MAP is queued rather than a carve.
	--
	-- protecting frames matters when someone is playing. during a map build nobody
	-- is, so the trade runs the other way: spend the frames, finish sooner.
	--
	-- THERE IS A FLOOR, and it is worth knowing before turning this up expecting a
	-- one second build. measured on Headquarters: of 4,502 chunks only about 1,987
	-- hold anything, the rest are empty husks that cost nothing to skip, and a real
	-- one meshes in roughly 3.8ms. that is about SEVEN AND A HALF SECONDS of actual
	-- work, and no budget makes it less -- this dial only decides how much of each
	-- second is spent on it.
	--
	--   2ms  -> 63s   measured, and the map was still building all round
	--   8ms  -> ~16s
	--   12ms -> ~10s  finishes about as the round starts
	--   whole frame -> ~7.5s, the floor, at a framerate nobody wants
	--
	-- the 8 and 12 figures are arithmetic on the 2ms measurement, not separately
	-- measured. lowering the FLOOR is a different job -- see §30 in Efficiency.md,
	-- where a buffer store should make the mesher's hot loop contiguous reads.
	--
	-- note this is all SERVER meshing. a mobile client never meshes; it receives the
	-- ~10,500 parts this produces, so turning this up makes the replication burst
	-- tighter rather than smaller. that cost has not been measured yet.
	RenderBulkBudget = 12 / 1000,

	-- queued chunks above which the bulk budget applies. deliberately far above what
	-- any carve produces -- a wide one dirties a few hundred, a fresh map queues
	-- every chunk it has -- so gameplay never accidentally buys the bulk rate.
	RenderBulkThreshold = 1000,

	-- chunks within this of any player are re-meshed before anything further away.
	-- the budget decides how much re-meshing happens per frame; this decides which,
	-- so the crater a player is looking at is not queued behind one behind them.
	RenderNearRadius = 200,

	-- rebuilt chunks never exceed this many parts. a chunk that somehow meshes
	-- worse than this is emitted truncated and warned about rather than allowed
	-- to flood the place with instances.
	MaxPartsPerChunk = 512,

	-- hotbar weapons. the server owns every number here: a client only reports
	-- where it aimed and which tool it had equipped, and the server decides the
	-- radius, the reach and the rate.
	Weapons = {
		-- every weapon aims down the crosshair. a ray started at the character
		-- instead is parallel to the camera but offset from it, so it only agrees
		-- with the crosshair at point blank and drifts badly at range.
		Punch = {
			ToolName = "Punch",
			-- melee. the click only chooses a direction: the reach is measured from
			-- the character, so the crater always lands where the fist could
			-- actually get to rather than wherever the crosshair happened to touch.
			-- 6 became 6.7 when the crater profile moved to CraterInset. the punch used
			-- to drive its sphere 0.25 radii INTO the surface, which takes 1.37x the
			-- material a hemisphere would; the compensation is measured against a
			-- hemisphere, so the radius carries that 1.11x forward.
			--
			-- measured, that lands the punch within about 10% of the material it removed
			-- before rather than exactly on it. the residue is cell quantisation, not the
			-- arithmetic: a shallow wide dish has far more boundary per unit volume than
			-- a deep narrow one, and every boundary cell rounds outward. it errs generous.
			-- the punch's overall size, before power scales it. NOTE this is a radius,
			-- so what it removes falls with the CUBE of it -- 0.75 here is a crater
			-- three quarters as WIDE, holding 42% of the material.
			--
			-- 6.7 -> 4.36 was a 35% cut, then 4.36 -> 3.27 another 25% measured at
			-- level 30.
			--
			-- THIS is the lever for scaling the punch up or down everywhere. the
			-- endpoints in GameCache.Size.Punch cannot do it: Toughness.MinScale floors
			-- the bottom of that curve at 0.3, so the low end stops responding while
			-- the top is still moving, and the shape changes instead of the size.
			Radius = 3.27,
			Range = 6,
			-- measured from the HumanoidRootPart, which rides up as the character
			-- grows. a fixed 6 is an arm's length at level one and a stump at the
			-- cap, so this one grows with the body -- see VoxelConfig.ReachFor.
			--
			-- only the melee weapons want this. a 200 stud rocket does not reach
			-- further because the person firing it got taller.
			ScalesWithSize = true,

			-- AIMED DOWN THE CAMERA ON EVERY DEVICE, cursor or not.
			--
			-- a pad and a touchscreen already did this, since neither has a pointer to
			-- read. the mouse was the odd one out: on a keyboard the swing went wherever
			-- the cursor happened to be sitting, so the same camera and the same stance
			-- threw the punch somewhere different on pc than on a phone.
			--
			-- it still comes FROM the character. the camera decides the direction, and
			-- the direction is then re-measured from the root -- so what is punched is
			-- what the view is pointed at, from where the body actually stands, and not
			-- a line cast out of the camera itself.
			--
			-- the head tracker reads the same answer, so the character looks where the
			-- fist is going rather than where a cursor was left.
			CameraAim = true,
			-- THE TEMPO. seconds between punches, held or clicked, and the one dial
			-- that decides how fast this weapon throws.
			--
			-- it was 0.45, which is shorter than a swing animation, so the next punch
			-- cut the previous one off mid-motion and the pair read as a hurried 1-2
			-- rather than as two punches. slowed so each swing gets to finish.
			--
			-- this is the number a fire rate upgrade would scale, and it is deliberately
			-- the only one: the alternation is unconditional and has no window, so there
			-- is nothing else to keep in step with it.
			Cooldown = 0.7,

			-- holding keeps punching, paced by Cooldown, alternating through Combo.
			--
			-- it was false, so a punch only fired on the click itself and holding did
			-- nothing. the flag has exactly one consumer -- whether the update loop keeps
			-- calling _tryFire while the button is down -- and _tryFire already refuses
			-- anything inside the cooldown, so this changes the input model, not the rate.
			Hold = true,
			-- multiplier on CollapseImpulse. a punch shoves. cut 35% with the radius
			Impulse = 0.91,
			-- a punch drives material away from the fist rather than outward.
			EjectaBias = 0.5,

			-- a heavy shove that reaches well past the crater and is mostly
			-- directional, so a punched slab falls away from you.
			--
			-- Radius and Impulse cut 35%. Heading and Spin left alone -- they shape
			-- which way the blast throws things, not how hard it throws them.
			Shock = { Radius = 13, Impulse = 16900, Heading = 0.65, Spin = 1.1 },

			-- if nothing is within reach the swing still resolves, at this share of
			-- the reach straight ahead. there is usually nothing there to carve, so
			-- this exists to place the impact effects at the fist rather than to
			-- manufacture damage.
			FallbackReach = 0.9,

			-- the character turns to face the target before swinging.
			TurnToTarget = true,

			-- walk speed while a punch plays, and how long that lasts, so throwing
			-- a punch plants you instead of letting you stroll through it.
			CommitSpeed = 6,
			CommitTime = 0.35,

			-- swing animations, cycled one per punch. add a third and it cycles three.
			Combo = { 73870379904790, 73870379904790 },

			-- seconds since the last punch before the swing resets to the first.
			--
			-- punch again inside this and you get the follow up; pause longer and the
			-- next engagement opens on the first swing again. that is what makes the
			-- second animation read as a follow up rather than just the other hand.
			--
			-- MUST stay above Cooldown, or the second swing is unreachable: continuous
			-- punching is Cooldown apart, and if that is outside the window every punch
			-- resets and only the first animation ever plays. at 0.7 and 1.25 there is
			-- half a second of headroom, so a held punch alternates indefinitely and
			-- only a real pause resets it.
			--
			-- worth remembering if a fire rate upgrade ever moves Cooldown. faster is
			-- free; SLOWER walks into that floor.
			ComboWindow = 1.25,

			-- crossfade when one swing does have to cut another off. at the tempo above
			-- that should be rare, but a click landing exactly on the cooldown boundary
			-- can still catch the tail of the previous animation, and blending the two
			-- at full weight reads as lag.
			ComboBlend = 0.06,

			-- how much closer together than Cooldown two carves may arrive before the
			-- server treats it as spam.
			--
			-- it exists because damage fires on the animation marker rather than on the
			-- click, and the two swings carry that marker at different offsets. clicks a
			-- clean Cooldown apart therefore produce carves that are closer together one
			-- way and further apart the other, and the close one was being rejected --
			-- the second punch played its whole animation and hit nothing.
			--
			-- wants to be at least the spread between the two markers. too small and
			-- alternate punches are silently dropped; too large and it stops being a
			-- guard at all, which matters little here because NetGuard's rate limit on
			-- the remote is the real one and this weapon reaches six studs.
			HitGrace = 0.35,

			-- both animations carry a marker at the moment the fist lands. the
			-- carve and the impact effects fire on that marker rather than on the
			-- click, so the damage matches what is on screen.
			HitMarker = "Hit",

			-- effect templates and sounds for the swing and the landing.
			SwingVfx = "PunchSwing",
			SwingSound = "PunchSwing",
			ImpactVfx = "PunchImpact",
			ImpactSound = "PunchImpact",
		},
		-- a cutting beam that carves a slot along wherever the cursor is dragged.
		--
		-- the shape is the slicer's rather than the punch's -- CarveBox, a thin deep
		-- slab -- and what makes it a cutter rather than a slicer is that the depth is
		-- bounded and one slab is cut per stroke segment as the cursor moves. a wall
		-- thinner than Depth is severed by one pass and a thicker one takes several.
		--
		-- two things it learned from the pencil below and kept:
		--
		--   it records where the player AIMED, not where a raycast landed. a sample
		--   that hits nothing is projected to the last range that did, so the line
		--   stays continuous past a silhouette edge and around a corner. a miss used
		--   to break the stroke, which is what made corners need pixel hunting.
		--
		--   Overcut, so a segment whose two ends sit at different ranges still
		--   encloses both.
		--
		-- what it does NOT have any more is a trailing cutting head. the head moved at
		-- a capped speed so that cost could be bounded by it, and no setting of that
		-- speed ever felt right -- at every level the beam was visibly behind the hand,
		-- and a delay that comes from the ability struggling reads as lag however
		-- short it is. Interval, MaxStroke and MaxCells already bound the cost between
		-- them, so the cap was buying very little. the cut now goes exactly where the
		-- cursor is, on the frame it gets there.
		Cutter = {
			ToolName = "Laser Vision",
			Hold = true,
			-- Range, RangePerLevel, Depth, Kerf, Interval, DwellInterval, Heat and Fuel
			-- ARE NOT HERE. they are GameCache.Laser, written onto this table by
			-- Shared/Config/Laser at load, along with the reasoning behind each.
			--
			-- they moved because they decide how the laser PLAYS. what stayed decides
			-- how it RUNS: the cell caps, the stroke limits, the settle timer and the
			-- corrections that keep a cut's shape honest across a corner.
			--
			-- MaxCells and MaxStrokeCells below are the two to know about. they are
			-- frame budget, and cells removed grow as roughly Kerf squared times Depth
			-- -- so raising either of those far enough stops cutting more and starts
			-- clamping instead.

			-- studs the slab starts IN FRONT of the line, towards the eye.
			--
			-- the corner fix. two ends of one segment can sit at different ranges --
			-- that is what a corner is -- and the slab between them is a flat plane
			-- through both, so its near face can end up behind one of the two surfaces
			-- and miss it entirely. starting short of the line guarantees both ends are
			-- enclosed, and costs nothing: the extra depth is in open air.
			Overcut = 1.5,

			-- how hard the power curve drives each dial, as an exponent on the scale
			-- VoxelPowerService returns.
			--
			-- depth changes WHAT can be cut, width changes how forgiving the cut is to
			-- aim. both grow, on separate exponents, so neither has to be tuned around
			-- the other.
			--
			-- 0.35 was too flat to notice: 1.45 to 1.98 across ten ranks. at 0.7 the
			-- beam visibly fattens as it levels, against a Kerf base chosen so rank 1
			-- still lands on the width aiming needs:
			--
			--   L1   1.80 wide   2.7 deep
			--   L5   2.65 wide   4.9 deep
			--   L10  3.30 wide   6.6 deep
			--
			-- width costs material linearly, so a fat beam removes proportionally more
			-- cells per stroke. MaxCells is what stops that running away.
			DepthScale = 1,
			KerfScale = 0.7,

			-- studs the cursor must travel before a segment is cut. purely a floor on
			-- how small a slab is worth sending -- every cut still BRIDGES from where
			-- the last one ended, so there is no speed at which the line breaks.
			--
			-- it used to fall through to a bore at the current cursor point instead,
			-- which joins to nothing, and that was the dotted line: below this speed
			-- the beam laid down isolated holes spaced wider than the kerf.
			MinStroke = 1.2,

			-- longest single segment. a fast flick, or a cursor crossing a silhouette
			-- edge onto something fifty studs further away, would otherwise ask for one
			-- enormous slab through everything in between.
			MaxStroke = 24,

			-- Interval and DwellInterval moved to GameCache.Laser with the rest of the
			-- feel numbers. what they guard still matters here though: Interval is the
			-- floor on the gap between segments, and the client samples every frame, so
			-- without it a fast drag at high frame rate asks for sixty carves a second.
			-- together with MaxStroke above it bounds the cost -- at most one slab of
			-- that length per interval.

			-- seconds the cursor may rest before the stroke is considered finished and
			-- the structural check runs.
			SettleTime = 0.22,

			-- cells one segment may remove, and cells a whole stroke may accumulate
			-- before it is resolved early rather than waiting for the settle. the stroke
			-- ceiling is a memory bound as much as a frame one: every removed cell is
			-- held until the stroke resolves.
			MaxCells = 2200,
			MaxStrokeCells = 26000,

			-- barely any shove. the cut RELEASES what it severs and lets the
			-- connectivity pass drop it; a beam that also pushed would slide the
			-- building sideways over the length of a stroke.
			Impulse = 0.05,

			-- what a carve into DEBRIS shoves that debris by, separately from Impulse,
			-- which also feeds the world collapse and should stay where it is.
			--
			-- 0, and 0 makes _kick return before it touches anything. rubble already cut
			-- loose should be cut FURTHER by a beam, not driven around by it -- and a
			-- beam gets twenty five chances a second to drive it, which no impulse
			-- survives. gravity does the moving.
			CarveImpulse = 0,
			EjectaBias = 0.6,
			-- NO Shock, deliberately. the key is absent rather than zeroed, and the call
			-- site is guarded on it.
			--
			-- a beam gets many chances at the same body where every other weapon gets
			-- one, and there is no setting of an impulse that survives that: softened to
			-- a quarter, rate limited to one shove in eight and given its own speed
			-- ceiling, it was still too much. debris that has been mostly carved away has
			-- almost no mass left to resist, so the same beam throws an emptier piece
			-- harder -- which is exactly backwards.
			--
			-- nothing is lost. a cut RELEASES what it severs and the connectivity pass
			-- drops it; gravity is the force this ability wanted all along.
			--
			-- to put it back: Shock = { Radius = 8, Impulse = 260, Heading = 0.85,
			-- Spin = 0, MaxSpeed = 16 }.

			EffectSpacing = 4,
			MaxEffectPoints = 3,
			EffectRadius = 2.2,

			-- hard ceiling on fragments per announce, overriding the cells-removed
			-- curve entirely. the curve sizes a burst against how much was removed,
			-- which is right once and wrong twenty five times a second -- fragments
			-- pile up faster than they retire and the cost lands in the live part
			-- count, not in the carve.
			MaxEjecta = 1,

			-- fragments from a beam never collide with debris, not even during their
			-- flight.
			--
			-- everything else spawns colliding and drops out after EjectaCollideTime,
			-- which is right for a weapon that fires once. a beam is different in kind:
			-- it makes fragments ON the rubble it is cutting, twenty five times a
			-- second, and they land back on it and nudge it. the collision buys a
			-- glance off a falling slab that nobody watching a cut is looking at, and
			-- costs a piece of rubble that will not sit still.
			EjectaInert = true,

			-- one segment in this many carries sound and camera shake; the rest are
			-- dust and chips only. a continuous weapon that reported every tick would
			-- fire twenty five sounds a second and hold the camera shake flat out.
			LoudEvery = 8,

			-- the beam from the head to wherever the cursor is, drawn every frame while
			-- held whether or not there is anything under it. it is a laser: it should
			-- be visibly ON while aiming past an edge, not blink out.
			Beam = true,
			MarkColor = Color3.fromRGB(255, 92, 64),

			-- fired once when the beam comes on, at the head, pointed down the beam.
			-- how OFTEN it may fire is GameCache.Laser.ActivateVfxCooldown, with the
			-- rest of the laser's pacing.
			ActivateVfx = "LaserStart",

			-- held for as long as the beam is. 3D and parented to the head, so anyone
			-- nearby hears whoever is firing rather than only the shooter.
			LoopSound = "LaserLoop",

			-- finishing a cut that nearly went through.
			--
			-- what holds the two sides of a cut together is not a structural
			-- abstraction, it is literally the cells still solid where the cut just
			-- went -- so measuring it needs no flood and no graph, and at the cut site
			-- it is exact rather than an estimate.
			--
			-- Margin is studs the check looks past the slab, on WIDTH and KERF only.
			-- never depth: material surviving past the far face is Depth working, not a
			-- missed cut, and sweeping it would make Depth mean nothing.
			--
			-- Share is the leftover, as a fraction of what the cut itself removed, at or
			-- under which the leftover goes too. 0.18 means a bridge under a fifth of
			-- the cut is treated as a cut that nearly closed. Min lets a cut that barely
			-- grazed still clear a couple of stragglers.
			--
			-- raise Share and the cutter becomes generous about corners and starts
			-- eating material it was not aimed at. this is the forgiveness dial.
			Fringe = { Margin = 1.2, Share = 0.18, Min = 6 },

			-- how far the slab may be stretched along the beam to hold its depth into a
			-- surface seen at an angle.
			--
			-- Depth is measured along the BEAM, and a fixed distance along the beam is
			-- almost no distance INTO a surface you are looking at edge on: at 70 off
			-- normal, 5 studs of beam is 1.7 studs of wall, at 80 it is 0.87. sweeping
			-- towards a corner rotates the surface towards edge on, so the cut thinned
			-- out exactly where it needed to close -- which is why the misses were angle
			-- dependent and why cutting slower never helped.
			--
			-- the slab is lengthened by 1/cos of the angle between beam and surface
			-- normal, so what goes INTO the wall stays at Depth whatever the angle. this
			-- is a correction, not a bonus: square on it is exactly 1.
			--
			-- capped, because 1/cos runs away at the limit. 3 holds depth out to about
			-- 70 degrees and then lets it fall off, which is the point past which a
			-- surface is not really being aimed at any more.
			MaxStretch = 3,

		},

		-- DRAWING a cut rather than burning one.
		--
		-- the player drags a line, the line imprints on the surface as they draw, and a
		-- moment after they let go the whole thing cuts at once. same slab shape as the
		-- cutter above, one per drawn segment, all in a single batch.
		--
		-- kept as its own tool rather than as the cutter's implementation because the
		-- two are genuinely different weapons. the cutter is immediate and continuous
		-- and goes where you point; the pencil is deliberate, plans a whole cut before
		-- any of it lands, and pops. neither replaces the other.
		--
		-- it is also much the cheaper of the two: nothing reaches the server until
		-- commit, and commit is one remote, one re-mesh wave and one connectivity
		-- resolve, against the cutter's twenty five carves a second while held.
		Pencil = {
			ToolName = "Laser Pencil",
			Hold = true,

			-- same reasoning as the cutter: a line drawn across the map is not a cut,
			-- it is a screenshot. see Cutter.Range.
			Range = 60,

			Depth = 5,
			Kerf = 1.8,
			Overcut = 1.5,
			DepthScale = 1,
			KerfScale = 0.35,

			-- studs between recorded points on the drawn line. the resolution of the
			-- stroke: smaller follows a curve more closely and sends more points.
			MinStroke = 1.5,

			-- longest single segment between two recorded points. a segment longer than
			-- this is DROPPED rather than clamped, because at this length it is not a
			-- stroke -- it is the line jumping between two surfaces at very different
			-- ranges, and cutting it would open a slot through everything between them.
			-- the rest of the drawn line still cuts.
			MaxStroke = 24,

			-- studs of line the player may draw in one stroke, and how that grows.
			--
			-- this is the pencil's upgrade, and it is the right one for it: the dial
			-- that decides whether one gesture reaches all the way across a building.
			-- depth says what you can cut THROUGH, length says how much of it you can
			-- take at once.
			--
			--   L1    34 studs   a panel, a doorway
			--   L5    70 studs
			--   L10  115 studs   a swipe across the screen closes on most things
			MaxLength = 34,
			LengthPerLevel = 2.8,

			-- hard bound on points in one stroke, so the payload cannot grow without
			-- limit however long the player draws or however low MinStroke goes
			MaxMarks = 64,

			-- seconds between the line closing and the cut landing. the beat before the
			-- pop, and the only delay in the tool -- the drawing itself is instant.
			CommitDelay = 0.14,

			MaxCells = 2200,
			MaxStrokeCells = 26000,

			Impulse = 0.05,
			EjectaBias = 0.6,
			-- a lean on the wall, not a blow, and with its OWN ceiling well under the
			-- shared 70. a cutter that launches what it is cutting is not a cutter.
			--
			-- three things were stacking here. the shove landed on every segment, which
			-- for a hold weapon is twenty five a second; Shockwave capped each ARRIVAL
			-- rather than the resulting speed, so the cap did nothing against repeats;
			-- and debris that has been mostly carved away has almost no mass left to
			-- resist an impulse. all three are fixed, and the impulse comes down anyway
			-- because it was sized for a weapon that fires once.
			Shock = { Radius = 8, Impulse = 260, Heading = 0.85, Spin = 0, MaxSpeed = 16 },

			-- effects are placed along the whole drawn line at this spacing rather than
			-- once at its middle, capped so a long cut does not spray. only the first is
			-- loud; the rest carry dust and chips with sound and camera shake
			-- suppressed, the same arrangement the fracture seam uses.
			EffectSpacing = 6,
			MaxEffectPoints = 6,
			EffectRadius = 2.2,
			MaxEjecta = 1,

			Beam = true,

			-- the line as it is drawn, before it cuts. it brightens and swells out over
			-- CommitDelay, so the moment it goes is the moment the cut lands.
			MarkColor = Color3.fromRGB(255, 92, 64),
			MarkThickness = 0.32,

			-- finishing a cut that nearly went through.
			--
			-- what holds the two sides of a cut together is not a structural
			-- abstraction, it is literally the cells still solid where the cut just
			-- went -- so measuring it needs no flood and no graph, and at the cut site
			-- it is exact rather than an estimate.
			--
			-- Margin is studs the check looks past the slab, on WIDTH and KERF only.
			-- never depth: material surviving past the far face is Depth working, not a
			-- missed cut, and sweeping it would make Depth mean nothing.
			--
			-- Share is the leftover, as a fraction of what the cut itself removed, at or
			-- under which the leftover goes too. 0.18 means a bridge under a fifth of
			-- the cut is treated as a cut that nearly closed. Min lets a cut that barely
			-- grazed still clear a couple of stragglers.
			--
			-- raise Share and the cutter becomes generous about corners and starts
			-- eating material it was not aimed at. this is the forgiveness dial.
			Fringe = { Margin = 1.2, Share = 0.18, Min = 6 },

			-- how far the slab may be stretched along the beam to hold its depth into a
			-- surface seen at an angle.
			--
			-- Depth is measured along the BEAM, and a fixed distance along the beam is
			-- almost no distance INTO a surface you are looking at edge on: at 70 off
			-- normal, 5 studs of beam is 1.7 studs of wall, at 80 it is 0.87. sweeping
			-- towards a corner rotates the surface towards edge on, so the cut thinned
			-- out exactly where it needed to close -- which is why the misses were angle
			-- dependent and why cutting slower never helped.
			--
			-- the slab is lengthened by 1/cos of the angle between beam and surface
			-- normal, so what goes INTO the wall stays at Depth whatever the angle. this
			-- is a correction, not a bonus: square on it is exactly 1.
			--
			-- capped, because 1/cos runs away at the limit. 3 holds depth out to about
			-- 70 degrees and then lets it fall off, which is the point past which a
			-- surface is not really being aimed at any more.
			MaxStretch = 3,

		},
		-- a plane cut rather than a crater. the slash carves a thin, wide, very deep
		-- slab, so it shears straight through whatever it crosses no matter how
		-- thick that is. V switches between a horizontal and a vertical cut.
		Slicer = {
			ToolName = "Slicer",

			-- how far the cut reaches, how wide the blade is across the cut, and how
			-- thick the kerf is. depth is the range: it goes all the way through.
			Range = 140,
			Width = 44,
			Thickness = 2.5,

			Cooldown = 0.85,
			Hold = false,

			-- the cut releases whatever it severs rather than blasting it.
			Impulse = 0.5,
			EjectaBias = 0.7,

			-- landed at each of the EffectPoints rather than once, so the shove runs
			-- the length of the cut instead of bunching at the near end. mostly along
			-- the blade, and it tumbles hard, which is what sells a sword cut.
			Shock = { Radius = 22, Impulse = 16000, Heading = 0.5, Spin = 1.6 },

			-- cells one slash may remove. a blade this size through solid rock is
			-- the largest single carve in the game, so it gets its own ceiling.
			MaxCells = 60000,

			-- effects are announced at this many points spread along the cut, since
			-- one burst in the middle of a 140 stud slash would read as nothing.
			EffectPoints = 5,
			EffectRadius = 6,

			-- the blade itself, drawn on every client from a broadcast so other
			-- players see the cut rather than just its aftermath.
			BladeColor = Color3.fromRGB(120, 220, 255),
			BladeTransparency = 0.35,
			BladeLifetime = 0.28,
			BladeThickness = 0.6,
		},

		Rocket = {
			ToolName = "Rocket",
			Radius = 5,
			Range = 200,
			Cooldown = 0.15,
			Hold = true,
			Impulse = 1,
			-- a blast is genuinely radial, so barely any bias at all.
			EjectaBias = 0.15,

			-- the widest shockwave, almost entirely radial, and it lifts.
			Shock = { Radius = 34, Impulse = 42000, Heading = 0.15, Spin = 1.4 },
		},
	},

	-- tearing a piece of the map out, carrying it and throwing it.
	--
	-- almost none of this is new machinery. ripping is a carve whose removed cells
	-- are handed to the debris system instead of being thrown away, which is what
	-- a collapse already does. carrying is a weld. throwing is a velocity. the only
	-- genuinely new part is watching the thing in flight.
	Grab = {
		-- ON, and it is the SMASH HERO'S SPECIAL now rather than a key of its own.
		--
		-- this was off, from when the grab was unbound from E and stopped being used.
		-- it is Smash's Ability slot as of the kit layer, so leaving the flag down would
		-- have left that hero with a special that silently did nothing.
		--
		-- one flag still turns off both ends: the client stops offering it and
		-- VoxelGrabService refuses the remote regardless, so it is not merely unbound --
		-- it cannot be reached by sending the request directly either. that makes it a
		-- real kill switch, which is worth keeping now that WHICH hero gets it is
		-- decided by GameCache.Heroes rather than here.
		Enabled = true,

		-- NO LONGER A BINDING. the grab rides the shared Ability action like every other
		-- special, which is what gives it a button on a pad and a touchscreen -- listening
		-- for this key directly made it a keyboard-only feature. left here because the
		-- ability is still tuned around it being a quick tap, and because nothing is
		-- gained by deleting a value the next person would wonder about.
		Key = Enum.KeyCode.E,

		-- the rip is a sphere centred below the feet, which is why what comes away
		-- is a dome and the hole left behind matches it exactly.
		Radius = 7,

		-- how far below the surface that sphere sits, as a SHARE OF ITS OWN RADIUS.
		--
		--   0     an exact hemisphere: half the sphere is in open air, so what comes
		--         away is a clean dome the depth of the radius
		--   0.5   half a radius under, so most of the sphere is buried and the rip
		--         digs a pit rather than lifting a cap
		--
		-- it was 4 STUDS, and being an absolute distance is what made it wrong. the
		-- radius scales with power and four studs does not, so at level 1 -- radius
		-- 4.55 -- the offset was nearly the whole radius and the sphere sat almost
		-- entirely underground. the grab burrowed and came up with a buried ball. at
		-- level 30 the radius is 11.1 and the same four studs read as an easy dome.
		--
		-- as a fraction the shape is identical at every level, which is the point.
		Inset = 0,

		-- a rip is only allowed from something the player is standing on, and this
		-- is how far down it looks to decide that.
		Reach = 6,

		-- WHAT IS IN FRONT COMES FIRST, and the ground is the fallback.
		--
		-- the rip used to look straight down and nowhere else, so a player staring at a
		-- wall a stride away tore up the floor at their feet instead. aimed at something,
		-- the grab now takes THAT -- which is what makes Leap -> cling -> rip the wall
		-- out possible at all: clung to a wall there is nothing under you to grab.
		--
		-- studs ahead, scaled by the body like every other reach here. kept short on
		-- purpose: this is an arm's length rip, not a ranged pull, and a long reach would
		-- let a player strip a building from across the street.
		-- WHAT THE ABILITY BUTTON SAYS once something is in the player's hands.
		--
		-- the button GRABS and the punch THROWS, which is two different controls for one
		-- action and nothing on screen would otherwise say so. the label is the only
		-- place that can: a control which changes what it does without announcing it is
		-- a control nobody finds.
		HoldingCaption = "Punch to Throw!",

		ForwardReach = 14,

		-- how far DOWN the aim has to point before it counts as "I want the floor".
		-- the Y of a unit heading, so -0.5 is about thirty degrees below level -- look
		-- down at your feet and you get the ground, which is the only way to pick up what
		-- you are standing on once the forward probe exists.
		AimDownCutoff = 0.5,

		-- below this there was nothing worth tearing out and the rip is refused, so
		-- clipping the corner of a thin floor does not hand the player a pebble.
		-- there is no upper cap because Radius already is one: a sphere of radius 7
		-- is about 1,400 cells however solid what you are standing on happens to be.
		MinCells = 40,

		-- ceiling on a rip taken out of an ANGLED part. the world rip is bounded by
		-- CarveConnected's own radius; a rip out of a record floods that record's
		-- cells, so it needs its own stop before a player can pick up a whole pipe.
		MaxCells = 12000,

		Cooldown = 0.8,

		-- welded to the hand, not the torso. the throw animation swings the arm, and
		-- a piece welded to the root just hangs in the air while that happens, so
		-- the release reads as disconnected from the motion that caused it. R6 rigs
		-- fall back to "Right Arm" and then to the root.
		--
		-- the piece is gripped at the exact spot that was under the player's feet
		-- when they tore it out, and carried upside down. the rip takes a sphere
		-- from below, so the piece is flat across the top where they were standing
		-- and domed underneath; flipping it puts that flat face in the hands with
		-- the dome above, which is what the hold animation is shaped for.
		--
		-- because the grip is a real point on the piece rather than a bounding box
		-- guess, this offset stays small and does not depend on how big the piece
		-- is. it only lifts the flat face clear of the hands.
		HoldPart = "RightHand",
		HoldOffset = Vector3.new(0, 0.5, 0),

		-- off, because the hold animation already supplies the turn: its hands are
		-- palm up over the head, so the hand's own up vector points at the ground
		-- and gripping in that frame inverts the piece for free. switch this on if
		-- the hold pose is ever changed to one where the palms face up in the
		-- ordinary sense, which would leave the dome hanging under the hands.
		HoldFlip = false,

		-- deliberately slow enough to watch. a rock is heavy, and at the original
		-- 140 it left the hand faster than the throw could be read at all.
		ThrowSpeed = 55,
		ThrowSpin = 6,

		-- how much of the launch is aimed upward. this sets where the top of the
		-- arc is; ThrowGravity below sets how lazy the arc is getting there.
		-- raised about 20% from 0.42: the throw reads as a lob rather than a flat heave,
		-- and the extra height is what makes the arc legible at ThrowSpeed 55.
		ThrowLift = 0.5,

		-- share of gravity a thrown piece feels while in flight, cancelled by a
		-- constant upward force. roblox gravity is 196 studs per second squared,
		-- which is savage: at full strength a rock goes flat and then drops, with
		-- almost no middle to it, which is what makes the path unsatisfying.
		--
		-- halving it keeps a true parabola, just a longer and more readable one
		-- that can be led and anticipated. 1 restores normal weight.
		--
		-- it is dropped the moment the piece stops being a projectile, or a rock
		-- that timed out mid air would drift down at half weight forever.
		ThrowGravity = 0.5,

		-- the crater a thrown piece leaves is driven by how much mass it was, which
		-- is the whole reason ripping a bigger piece is worth doing. cells scale
		-- with volume, so the radius comes from their cube root: quadrupling the
		-- mass is only about a 60% wider hole, which keeps a huge rip from erasing
		-- half the map.
		--
		-- 0.62 is the value at which the crater radius exactly equals the radius of
		-- the piece that made it, since a sphere of N cells has radius 0.62 * N^(1/3).
		-- that reads as too small in play, because a crater in a flat surface only
		-- shows the part of the sphere that intersected it while the rock was fully
		-- visible. above 0.62 the hole is genuinely wider than the rock.
		CraterScale = 0.95,
		MinCrater = 4,
		MaxCrater = 22,

		-- how far into the surface the crater is centred, as a share of its radius.
		-- a sphere centred exactly on the contact point spends half of itself in
		-- open air, so the hole that actually appears is half the crater that was
		-- asked for. the punch solves this the same way with ImpactInset.
		CraterInset = 0.45,

		-- the thrower's own client simulates the rock in flight. a server owned
		-- fast mover is replicated at a throttled rate and interpolated, which
		-- reads as hitching along in a few steps instead of flying.
		--
		-- ownership goes across first and the CLIENT applies the launch, which is
		-- what makes this one model rather than a mixture. setting the velocity
		-- here and then handing ownership over does not work at all: the new owner
		-- simulates from the state it already has, which is the stationary rock it
		-- was holding, and the throw drops out of the air. holding the server's
		-- ownership for a moment first fixes the drop but leaves a stretch of
		-- server replicated stepping to stutter through and a snap when it changes
		-- hands. letting the owner launch it has neither.
		--
		-- turn this off for full server ownership instead: consistent for everyone,
		-- and choppy for the thrower.
		ThrowerOwns = true,

		-- frames the thrower keeps reapplying the launch. ownership can land a frame
		-- or two after the message does, and a write made before it arrives is
		-- discarded, so this has to be applied blind for a few frames rather than
		-- checked against the current velocity.
		LaunchFrames = 4,
		CraterImpulse = 1.6,
		CraterBias = 0.2,

		-- bursts of debris thrown up by the landing. a boulder should spray far
		-- more than a shot does, so the impact fires this many rather than one.
		--
		-- only the first is loud. every burst rides the same carve broadcast, which
		-- carries the sound and the camera shake as well as the debris, so three
		-- loud ones would be three sounds and three lots of stacked trauma.
		--
		-- they are scattered across the crater rather than stacked on one spot, and
		-- staggered because the smoke controller only starts SmokeVfx.PerFrame
		-- bursts in a frame and silently drops whatever else arrives with them.
		EjectaBursts = 3,
		EjectaStagger = 0.04,

		-- how far ahead of itself a thrown piece looks for what it is about to hit.
		-- a raycast down its own velocity each frame, rather than touch events on
		-- every part it is made of.
		FlightProbe = 1.35,
		FlightLife = 6,

		-- pickup, carry and throw. leaving any of them at 0 skips that animation and
		-- the action resolves immediately instead, so the mechanic still works.
		Animations = {
			Pickup = 128564666436628,
			Hold = 88882212869607,
			Throw = 81092697956166,
		},

		-- both animations carry a marker at the moment that matters, and the action
		-- fires on the marker rather than on the input. that is the same rule the
		-- punch follows: the rock leaves the hand when it looks like it leaves the
		-- hand, not when the button went down.
		--
		-- the pickup marker is also when the carve happens, so the crater appears
		-- as the hands reach it rather than before the animation has started.
		--
		-- if an animation fails to load or its marker never arrives, the action
		-- still resolves when the track stops. a missing marker must not be able to
		-- leave a player stuck holding nothing.
		PickupMarker = "Hit",
		ThrowMarker = "Throw",
	},

	-- hold movement to charge a leap; normal jump controls wall climbing.
	Leap = {
		Enabled = true,
		ToolName = "Leap",
		MovementAttribute = "SessionMovementAbility",
		AnimationFolder = "LeapAnimations",

		-- WHICH LAYER EACH CLIP PLAYS ON, by name. anything not listed sits at Action4.
		--
		-- Action4 is above everything the game plays, which is correct for the leap
		-- itself -- a launch should not be interrupted. it is WRONG for the cling, which
		-- is an IDLE the player sits in: punches and throws are Action2, so at Action4
		-- the cling simply outranked them and punching while stuck to a wall played no
		-- punch at all.
		--
		-- dropping it to Action lets the punch play over the cling and lets the cling
		-- come back by itself when the punch ends. that is what priority is for -- no
		-- timers, nothing to re-trigger, and it still sits above every default
		-- animation so a clung player never reverts to idle.
		AnimationPriority = { WallGrabIdle = "Action" },

		-- PLAYBACK RATE PER CLIP, and a NEGATIVE one runs it backwards.
		--
		-- the airborne clip reads better reversed -- the pose it ends on is the one the
		-- body should be holding on the way up. set it to 1 to put it back.
		--
		-- only clips with NO markers are safe to reverse: Step counts marker times
		-- forward, so a negative rate would walk away from them and they would never
		-- fire. Leaping has none, which is what makes this free. StartLeap and the two
		-- landings all drive real mechanics off their markers and must stay positive.
		-- FloorLand at 1.43 is the LANDING RECOVERY, cut ~30%. the clip's Ready marker is
		-- what ends the leap and hands control back, and Step counts marker times against
		-- this rate -- so ReadyTime 1.10 lands at 1.10 / 1.43 = 0.77s and the animation
		-- plays at the matching speed rather than finishing early and holding a pose.
		AnimationSpeed = { Leaping = -1, FloorLand = 1.43 },

		-- WHAT LAYER THE LEAP CLIPS DROP TO WHILE CARRYING SOMETHING.
		--
		-- carrying used to play no leap clip at all, so the grab's hold pose owned the
		-- body. but GrabHold does not key the LEGS, and Roblox's own Animate scales
		-- RunAnim by how fast the body is travelling -- measured at 8.33x mid leap. with
		-- nothing above it, that sprint came through underneath a still upper body.
		--
		-- clamping RunAnim's speed was tried and loses: Animate rewrites it every time
		-- the velocity changes, which in flight is every frame, so the clamp only landed
		-- on some ticks and the legs still flickered up to 7.87x.
		--
		-- Action sits ABOVE Core, so the leap clip wins the legs, and BELOW the grab's
		-- Action2, so the hold pose still wins the arms and the rock stays in the hands.
		-- priority is per joint, which is what makes one clip able to fill in only what
		-- the other leaves unkeyed. no timers, nothing to re-apply.
		AnimationCarryPriority = "Action",
		AnimationFade = 0.08,
		ChargeTimeout = 20,
		GroundTolerance = 1,
		SurfaceOffset = 1.906,
		ContactSkin = 0.08,
		ContactTimeout = 1.5,
		ImpactRadiusMultiplier = 1.4,
		MaxWallNormalY = 0.45,
		MinFloorNormalY = 0.55,
		ThinWallDepth = 6,
		SupportDepth = 4,
		ProbeDepth = 24,
		ProbeStep = 1,
		ProbeWidth = 0.6,
		MaxImpactRadius = 14,
		MaxImpactsPerLeap = 8,
		ImpactSpacing = 0.12,
		WallHoldTime = 1.2,
		WallSlideSpeed = 6,
		WallMaxTime = 15,
		WallJumpUp = 70,
		WallPullSpeed = 12,
		WallHopBoostTime = 0.2,
		WallPullLift = 12,
		WallPullCarry = 0.25,
		WallJumpPlaybackSpeed = 1.35,
		WallGrabStartTime = 0.25,
		WallGrabTimeout = 0.75,
		WallGrabValidationSlack = 4,
		WallJumpCooldown = 0.35,
		GrabRequestInterval = 0.1,
		MaxReplicatedStep = 60,
		RegrabReach = 1.2,
		MinRegrabHeight = 2,
		FloorCraterDepth = 2,

		-- seconds of holding to reach a full charge. everything below is read at
		-- whatever fraction of this was reached.
		ChargeTime = 0.77,

		-- ZERO, AND THE CLOCK IT GATES STARTS ON LANDING rather than on launch -- see
		-- VoxelLeapService, which stamps _lastLeap in the cleanup that ends a leap. so
		-- any value here is dead time AFTER touching down, and 0.9 was long enough that
		-- leap frogging across a roofline simply did not work: the charge had to be held
		-- through it with nothing on screen saying why the jump was being eaten.
		--
		-- nothing is lost by removing it. a leap costs a hold of ChargeTime to get any
		-- distance, so the charge IS the rate limit, and a bare tap only ever buys the
		-- minimum hop. WallJumpCooldown is a separate number and still applies.
		Cooldown = 0,

		-- the launch, from a standing hop at no charge to a building clearing leap
		-- at full. pitch is degrees above the direction being faced: a low charge
		-- throws the player forward, a high one throws them up and over.
		-- paced against the flight dash, which is the reference for how fast this
		-- character should be crossing ground.
		--
		-- there is a hard ceiling on this that has nothing to do with feel: the
		-- bore opens the tunnel BoreLead seconds ahead, and past a certain speed
		-- the player arrives before the hole does and simply hits the wall. that is
		-- the real reason a fast leap could not dig through anything. speed and
		-- BoreLead have to be raised together or not at all.
		MinSpeed = 40,
		MaxSpeed = 120,
		MinPitch = 14,
		MaxPitch = 58,

		-- gravity during a leap only, cancelled down from the character's normal
		-- weight by a force that lasts as long as the flight does.
		--
		-- this is the dial that stretches the arc without touching speed. range and
		-- height both scale with speed squared over gravity, so lightening the leap
		-- buys both at once, while raising speed buys them at the cost of outrunning
		-- the bore. at 105 against the character's 150 an arc goes about 40% further
		-- and 40% higher for exactly the same launch.
		Gravity = 105,

		-- the preview and the launch MUST come from the same numbers, which is why
		-- the arc is integrated from the same speed and pitch rather than drawn to
		-- look about right. a traversal move whose preview lies is worse than one
		-- with no preview at all.
		--
		-- the arc is also integrated against CharacterGravity rather than the
		-- world's, since that is what the player actually falls at.
		-- the samples spread across the whole flight rather than a fixed window, so
		-- the arc always reaches the landing however hard the leap was charged. a
		-- fixed step could not: a full charge outlasts any window short enough to
		-- keep a small hop readable.
		--
		-- how far DOWN to look for the ground the arc is going to meet. the guide solves
		-- for the moment the ballistic path reaches that height, so this is the deepest
		-- drop it can plan for -- past it the arc falls back to a fixed window.
		ArcProbeDepth = 260,

		-- THE CEILING ON HOW FAR AHEAD THE GUIDE WILL PROMISE, in seconds of flight.
		--
		-- without it, charging at the edge of the lobby finds the map two hundred studs
		-- below and honestly traces the whole plunge -- a correct arc that reads as "you
		-- can jump any distance", with only its climbing half visible and the rest
		-- clipped, which is why it looked like it went straight up.
		--
		-- past this the ribbon stops and the LANDING MARKER IS HIDDEN, because at that
		-- point nothing here knows where the player comes down. the leap's own cap is
		-- MaxAirTime and is far longer; this is about what can honestly be drawn.
		ArcMaxTime = 2.2,

		-- ArcSpan extends the estimate past the point where the arc returns to
		-- launch height, because the ground is usually lower than the launch.
		-- THE GUIDE IS A RIBBON, not a row of dots. thirty small neon balls read as a
		-- dotted line at arm's length and vanish entirely against a bright map -- a beam
		-- is a continuous surface, faces the camera, and carries its own light.
		--
		-- BeamWidth is studs across the ribbon. it TAPERS along the arc: wide at the feet
		-- where the player is looking and narrow at the landing point, which reads as
		-- distance without needing a second colour.
		-- WIDE. 1.1 studs was a hairline: the arc runs the better part of a hundred studs
		-- at full charge and the far half of it is tens of studs from the camera, where a
		-- one stud ribbon is a thread. it has to be legible at the LANDING end, which is
		-- the end furthest away.
		ArcBeamWidth = 3.4,
		ArcBeamFarWidth = 1.6,
		ArcBeamTransparency = 0.1,
		-- HOW MUCH THE RIBBON IGNORES THE WORLD'S LIGHT. at 1 it is pure emission and the
		-- colour ramp washes out to white -- bright, but it stops saying near from far.
		-- 0.55 keeps it glowing over a dark map while the green and the orange still read.
		ArcBeamGlow = 0.55,

		-- THE STREAK THAT RUNS ALONG IT, which is what turns a static ribbon into a
		-- direction. reused from the game's own SpeedTrail rather than a new upload --
		-- it is already a directional motion streak, and this is the same job.
		--
		-- STRETCH, one texture per segment, every segment scrolling at the same rate. the
		-- ribbon is built from ~30 short beams laid end to end, and tiling them by studs
		-- would let each one start its pattern wherever it happened to begin -- visible
		-- seams at every joint. one stretched streak per segment makes the whole thing
		-- read as a chain of dashes travelling toward the landing point.
		--
		-- positive speed runs AWAY from the player, which is the direction they are about
		-- to go. negative would point the motion back at them and read as a warning.
		-- BLANK, so the ribbon is a plain beam. the streak was tried and taken back out:
		-- a texture per segment reads as a chain of dashes rather than one clean line.
		-- the hook stays because a beam with no texture is simply a solid beam, so an id
		-- dropped in here starts scrolling with no code change.
		ArcTexture = "",
		ArcTextureSpeed = 2.5,
		-- the landing point, kept as a ball because that is the one place a marker beats
		-- a line: it answers "where do I come down", which the ribbon only implies.
		ArcMarkerSize = 1.8,

		ArcPoints = 34,
		-- MARGIN PAST THE PREDICTED LANDING, not a flight time any more.
		--
		-- the guide used to end after 2 x time-to-apex x this, which is a window derived
		-- from the LAUNCH and not from the world -- so at low charge it drew a 0.4 second
		-- stub that rose 0.45 studs over 15 and read as a straight angled line, ending in
		-- mid air with the landing marker floating in it. it now solves for when the path
		-- actually reaches the ground and traces that, so a small overshoot is all this
		-- needs to be: enough for the terrain raycast to have something to clip against.
		ArcSpan = 1.06,
		ArcThickness = 0.55,
		-- RED, because the skybox is white and pale blue. green and orange both sat in
		-- the sky's own value range and the ribbon washed straight into it; red is the
		-- one hue with nothing behind it to compete with.
		--
		-- near is hot, far is deep, so the ramp still says which end is which.
		ArcColor = Color3.fromRGB(170, 20, 22),
		ArcFarColor = Color3.fromRGB(85, 0, 8),

		-- bores through whatever it passes through, the same idea as the flight
		-- dash, so the leap goes through a building rather than stopping at it.
		-- these match the dash's pierce values, which are already measured and
		-- tuned: same radius, same cadence, same spacing.
		Bore = true,
		BoreRadius = 7,
		BoreInterval = 0.04,
		BoreSpacing = 1.6,
		BoreMinCharge = 0.35,

		-- seconds of travel to carve AHEAD of the player. this is the whole reason
		-- the dash feels predictive and this did not: carving only the ground
		-- already covered means arriving at a wall before it opens, because the
		-- tunnel is always one tick behind. leading it by where the player is about
		-- to be opens the wall before they reach it.
		BoreLead = 0.28,

		-- studs between carve spheres, and the single most important number here.
		-- spheres of radius R placed R*1.6 apart pinch to HALF width where they
		-- meet, and a player clips those joints: a radius 7 bore spaced 11.2 apart
		-- narrows to 8.4 studs at every gap. placed 3 apart the same spheres open a
		-- clean 13.7 wide corridor.
		--
		-- the dash never had to think about this: at its speed it only travels
		-- ~2.8 studs per tick, so its spheres come out dense whatever the spacing
		-- setting says. this has to be asked for explicitly.
		BoreStep = 3,

		-- a ceiling on how much one tick may carve, so a spike in speed or a
		-- hitched frame cannot turn a single tick into hundreds of spheres
		MaxStepsPerTick = 14,

		-- studs of HORIZONTAL tunnel one leap may cut. measured flat on purpose: the
		-- bore is meant to be a corridor punched through what is in the way, and
		-- counting the climb and the drop against that budget would spend most of it
		-- going up and down rather than through.
		MaxBoreDistance = 75,

		-- boring stops once the player has dropped this far below where they took
		-- off. the descent is a landing, not a dig, and the crater is what should
		-- meet the floor. without this the tunnel followed the arc straight down
		-- and dug a shaft into the ground at the end of every leap.
		BoreDropCutoff = 6,

		-- effects on a cadence rather than on every bore tick. the bore runs 25
		-- times a second, and a burst on each of those is a packet flood and reads
		-- as a solid wall of dust rather than as impacts.
		-- fallen pieces are bored through as well, and shoved aside rather than
		-- flung, since the leap is passing through rather than hitting them
		BoreImpulse = 0.2,

		BoreAnnounceEvery = 4,
		BoreEjectaBias = 0.85,
		BoreShock = { Radius = 14, Impulse = 9000, Heading = 0.9, Spin = 0.8 },

		-- share of the leap's speed still carried when physics takes back over, so a
		-- landing runs on instead of stopping dead the instant the drive lets go.
		LandKeep = 0.35,

		-- a leap is abandoned after this long even if a landing was never detected,
		-- so nothing can leave a player gliding forever.
		MaxAirTime = 6,

		-- and craters where it lands. this is the half that sells the weight, so it
		-- scales with how hard the leap was.
		Crater = true,
		MinCrater = 2,
		MaxCrater = 7,
		CraterImpulse = 1.4,
		CraterBias = 0.2,

		-- a leap is finished once the player has been back on the ground for this
		-- long, which is what stops the bore running while they walk away.
		LandGrace = 0.12,

		-- how long after release a player may still be standing before that counts
		-- as being on the ground. they take a frame or two to actually leave, and a
		-- leap into a low ceiling never leaves at all: without this the horizontal
		-- kept being forced every frame until MaxAirTime, which reads as sprinting
		-- off at leap speed.
		LaunchGrace = 0.25,
	},

	-- the character's own gravity, separate from the world's.
	--
	-- Workspace.Gravity is set low so debris arcs and falls the way it should, and
	-- that same lightness makes the player float. this pulls the character back to
	-- its own weight with a constant downward force, so the two can be tuned
	-- against each other instead of traded off.
	--
	-- Gravity is an absolute figure, not a multiplier: it is what the character
	-- falls at, whatever the world is doing. 196.2 is stock Roblox. set it equal to
	-- Workspace.Gravity, or turn Enabled off, to remove the effect entirely.
	--
	-- it corrects the jump as a side effect. jump velocity comes from JumpPower
	-- against the WORLD's gravity, so a light world launches you higher than
	-- intended; the extra pull brings the apex back without touching JumpPower.
	--
	-- flight overrides movement with far larger forces, so this does not fight it.
	CharacterGravity = {
		Enabled = true,
		Gravity = 150,

		-- a rig is still assembling on the frame it spawns, and accessories change
		-- its mass, so the force is matched again once it has settled.
		SettleDelay = 1,
	},

	-- default character animations to replace. the stock Animate script holds these
	-- as Animation instances, so swapping the id and restarting it is enough.
	CharacterAnimations = {
		run = { RunAnim = 114899639565896 },
		walk = { WalkAnim = 114899639565896 },
	},

	-- flight tool. deliberately not in Weapons: it carves through a boost rather
	-- than through aiming, so it has no radius or reach the damage path can use.
	Flight = {
		-- flight is a MODE, not a tool -- a weapon stays equipped and usable the
		-- whole time it is on.
		--
		-- it is toggled by the MovementAbility action alone (Q on a keyboard, RB on a
		-- pad), bound through VoxelInputController. the double tap on jump it also
		-- used to answer to is gone: it fought the leap's charge, which holds the
		-- same key, and having two ways in meant two things to keep in sync for no
		-- gain now that there is a dedicated binding.

		-- flight speed multiplier while a punch is committing.
		--
		-- the ground punch drops WalkSpeed to the weapon's CommitSpeed for
		-- CommitTime. flight owns movement itself and keeps WalkSpeed at zero, so
		-- the air punch had no slowdown at all and flying was simply the faster way
		-- to throw one. the window is the same CommitTime; only the size of the cut
		-- lives here, because flight speeds are an order above walking and the
		-- ground ratio would read as hitting a wall.
		CommitScale = 0.45,

		-- what walking is restored to if the saved value is missing or nonsense.
		-- flight zeroes WalkSpeed while it owns movement, so anything that samples
		-- the live value mid flight would otherwise save a zero and hand it back
		-- afterwards, leaving the player unable to walk.
		DefaultWalkSpeed = 16,
		DefaultJumpPower = 50,
		DefaultJumpHeight = 7.2,

		-- studs per second. the input vector is normalised before this is applied,
		-- so climbing diagonally is the same speed as flying flat.
		Speed = 45,
		BoostSpeed = 70,

		-- how quickly the current velocity chases the intended one. 1 is instant.
		Responsiveness = 0.25,

		-- occlusion mode to force while flying, or nil to leave the camera alone.
		-- Invisicam was tried here and rejected: it holds the camera still but
		-- raycasts every frame and writes transparency onto every part between the
		-- camera and the character, which inside a tunnel is hundreds of parts.
		CameraOcclusion = nil,

		-- hold the camera at its current distance for the length of a dash, rather
		-- than letting the default camera pull it in every time a tunnel wall
		-- passes between it and the character. only the dash is held: that is when
		-- geometry is being rewritten fast enough to make the camera hunt. normal
		-- flight leaves the camera completely stock.
		--
		-- the trade during a dash is that the camera may sit inside geometry rather
		-- than dodging it, which is the point. no transparency, no occlusion work.
		HoldCameraDistance = true,

		-- studs above the root the camera aims at.
		CameraFocusOffset = Vector3.new(0, 1.5, 0),

		-- seconds after a zoom input during which the held distance simply follows
		-- the default camera. zoom is left entirely to Roblox rather than being
		-- reimplemented, because keeping a private zoom value means it drifts from
		-- the camera module's own, and handing the camera back on landing then
		-- snaps to whatever Roblox thought the distance was.
		CameraZoomResync = 0.3,

		-- friction applied to the character while flying, and how strongly it wins
		-- against whatever it is touching. roblox averages the two surfaces by
		-- weight, so a weight of zero would just hand the decision to the wall.
		-- without this you stop dead against a surface instead of sliding along it.
		Friction = 0,
		FrictionWeight = 100,
		Elasticity = 0,
		ElasticityWeight = 100,

		-- studs per second squared the flight mover may apply, as a multiple of the
		-- character's mass. an unlimited mover fights a wall it cannot pass with
		-- unlimited force, and the solver resolves that by flinging the character.
		-- gravity is 196, so this is a few times bodyweight and nothing more.
		MaxAcceleration = 800,

		-- seconds of boost, and how long before it can be used again. without a
		-- cooldown the boost is just permanent flight that eats the map.
		BoostDuration = 2,
		BoostCooldown = 4,

		-- while boosting the player cuts a tunnel this wide around themselves.
		PierceRadius = 7,

		-- spacing between carve spheres along the path travelled, as a fraction of
		-- the radius. spheres overlap below 2.0, so this only has to stay under that
		-- to leave an unbroken tunnel, and every step under it is wasted work.
		PierceSpacing = 1.6,

		-- pierce ticks between connectivity passes. batching this makes the average
		-- cheaper but the spikes bigger, which is the opposite of what is wanted, so
		-- it stays at every tick and MaxResolveSeeds bounds the cost instead.
		PierceResolveEvery = 1,

		-- pierce ticks between effect bursts. this counts ticks rather than seconds,
		-- so shortening PierceInterval speeds the effects up with it: at 0.06s a
		-- burst landed every 0.24s, at 0.04s the same 4 ticks land one every 0.16s.
		-- raise this to 6 to put the original cadence back.
		PierceAnnounceEvery = 4,

		-- seconds between pierce carves. the server carves along the whole segment
		-- travelled since the last one, so this does not have to keep up with the
		-- boost speed to leave an unbroken tunnel.
		PierceInterval = 0.04,

		-- seconds of travel to carve ahead of the player. carving only the ground
		-- already covered means arriving at a wall before it opens, because the
		-- tunnel is always one tick behind. this leads the bore by where the player
		-- will be rather than where they have been.
		PierceLead = 0.2275,

		-- pierce should bore, not blast, so anything it frees barely moves.
		PierceImpulse = 0.15,

		-- the bore shoves loose pieces out of the tunnel mouth. this rides the same
		-- gate as the pierce effects rather than firing per sample: the bore takes
		-- several samples a tick and a spatial query on each one would cost more
		-- than the carving does.
		PierceShock = { Radius = 14, Impulse = 9000, Heading = 0.9, Spin = 0.8 },

		-- boring through a wall at speed should spray material down the tunnel
		-- ahead, not out to the sides, because the player is already going that way.
		EjectaBias = 0.85,

		-- flight animations. these play on the client, because a character's
		-- animation is simulated by whoever owns that character: a server side
		-- Play is only a request and can be dropped silently while the character
		-- is still assembling.
		Animations = {
			Idle = 116871153859435,
			Forward = 97575855510232,
			Back = 121016997181344,
			Left = 105637350599586,
			Right = 115323548543183,
			Dash = 75188193755494,
		},

		-- animations that play once instead of looping. the dash is a charge, so it
		-- runs for its own length and then hands back to whichever directional or
		-- idle animation matches the input, even if the boost is still going.
		OneShot = {
			Dash = true,
		},

		-- crossfade between flight animations, so changing direction blends rather
		-- than snapping.
		AnimationFade = 0.15,

		-- authored effect rig. these are cloned onto each character from the studio
		-- template, so the art stays a studio job. everything is built on the server
		-- so it replicates to every player without any client having to be told.
		-- the trail rig welds its own parts together, so it has to be placed and
		-- welded to the character while still anchored: unanchoring first lets those
		-- internal welds snap it back to where they were authored.
		EffectTemplate = "R15Template",
		TrailName = "SpeedTrail",
		BurstName = "SpeedBoost",

		-- Roblox's OWN character sounds, silenced for the length of a flight.
		--
		-- footsteps over open air were audible on every device. blocking the Running
		-- STATE does not stop them, and _enter already does: the core sound script
		-- drives that loop from the humanoid's velocity rather than from its state,
		-- so a flying character moving fast still reads as running to it.
		--
		-- these are the default names the core script creates under the
		-- HumanoidRootPart. a name that is not there is skipped, so trimming this
		-- list or adding to it is safe.
		MuteSounds = { "Running", "Climbing", "FreeFalling", "Landing" },

		-- how long the speed trail stays lit after a dash begins. deliberately
		-- separate from BoostDuration so the trail can outlast the dash or stop
		-- short of it without touching the ability.
		TrailDuration = 1.4,

		-- fallback burst size for an emitter with no EmitCount attribute. the
		-- authored ones all carry their own, which is where the number belongs.
		BurstCount = 6,

		-- names of Sound instances in the sound library. the asset id, volume and
		-- looping live on those instances so they can be auditioned and retuned in
		-- Studio without touching code. a sound with no asset set is skipped.
		Sfx = {
			-- loops for as long as flight mode is active
			Flight = "FlightLoop",
			-- one shot at the moment a dash is granted
			DashActivate = "DashActivate",
			-- loops for the length of the dash
			DashLoop = "DashLoop",
		},
	},

	-- fallback radius for a carve with no weapon behind it, e.g. from the console.
	CarveRadius = 5,

	-- server clamp on a requested carve radius, so a bad client cannot ask for a
	-- crater the size of the map.
	MaxCarveRadius = 16,

	-- CRATER PROFILE. where the carve sphere sits relative to the surface it hit, as a
	-- share of the carve radius. this is the shape dial, and it is a better one than
	-- squashing the sphere was (see Efficiency.md §48).
	--
	-- NEGATIVE pulls the centre back OUT of the wall, POSITIVE drives it in. what makes
	-- it the right lever is that the two do not move together: the hole's depth falls
	-- LINEARLY with the inset, while the opening radius falls as sqrt(1 - inset^2),
	-- which is almost flat near zero. so backing the sphere off buys shallowness for
	-- very little width. measured at radius 10 into a flat face:
	--
	--   inset  0.25  ->  12.0 deep, 9.8 opening   (what the punch used to do)
	--   inset  0     ->  10.0 deep, 10.0 opening
	--   inset -0.35  ->   6.5 deep, 9.4 opening
	--   inset -0.50  ->   5.0 deep, 8.6 opening
	--
	-- it is also exactly the shape a player already makes by punching from further
	-- back, which is why it reads as familiar rather than as a new kind of hole.
	--
	-- the carve radius is grown to hold the removed VOLUME roughly constant as this
	-- moves, so the dial changes how a crater looks far more than how much it takes.
	-- measured within about 10% at ability radii, erring generous -- a shallow wide dish
	-- has more boundary per unit volume than a deep narrow one and every boundary cell
	-- rounds outward. below about -0.6 the compensation gets steep and the crater starts
	-- reading as a scrape.
	--
	-- applied on the SERVER to every ability carve. it used to be a punch-only value
	-- applied on the client, which meant the rocket and the laser had no profile at all
	-- and the shape of a crater was a client's to decide.
	CraterInset = -0.35,

	-- how far the carve is SWEPT along the blow, as a share of the carve radius.
	--
	-- this is what makes an impact angle visible at all. a sphere meets a flat wall in a
	-- circle no matter which way it came from, so a 45 degree punch left the same round
	-- hole a square-on one did; only the position of that circle moved. sweeping gives
	-- the shape an axis, so the wall cuts it obliquely and the opening comes out
	-- elongated along the direction of the blow.
	--
	-- it is the shape the flight bore has always made -- a run of overlapping spheres
	-- down the flight path, which is a capsule -- and the reason its cuts read as angled
	-- while a punch's did not.
	--
	-- 0 is the old sphere and restores the previous behaviour exactly. around 0.6 reads
	-- as a directional hit without looking like a stab; past about 1.5 it stops being a
	-- crater and becomes a short tunnel.
	--
	-- the radius shrinks to compensate, but only approximately. the arithmetic assumes
	-- free space, and what is actually removed is the part inside the wall, which
	-- depends on the angle of the blow. measured against the same hit unswept: +25% of
	-- the material square on, +7% at 45 degrees, +5% at 60. the capsule is centred on
	-- the impact point rather than driven inward from it, which is what brought that
	-- down from +82%.
	--
	-- worth knowing before tuning it: a sphere already took 45% more material at 60
	-- degrees than square on, because an oblique cut through a sphere catches more of
	-- it. swept, that spread is 21%. so this is not only more directional, it is more
	-- CONSISTENT between a square hit and a glancing one than the sphere was.
	--
	-- if square-on parity matters more than the spread, trim the punch Radius by about
	-- 8% and the two meet in the middle.
	CraterSweep = 0.6,

	-- stop a crater digging out the ground the player is standing on.
	--
	-- a big crater is a sphere wider than the character is tall, centred at their chest.
	-- at level 30 the radius is 12.26 against a root six studs up even at double size,
	-- so punching a wall in front of you takes six studs out of the floor and drops you
	-- into the hole. aiming cannot avoid it; the sphere is simply bigger than you.
	--
	-- this is NOT the surface-normal clip that was built and reverted. that sampled a
	-- plane off the geometry, and every carved face here is a staircase, so it sampled a
	-- step -- and in a carved interior one plane cannot stand for the several surfaces a
	-- sphere spans. this plane comes from the PLAYER and from GRAVITY: always
	-- horizontal, never sampled, and it means the same thing in every scene.
	CraterFloorGuard = {
		Enabled = true,

		-- studs below the feet the guard sits. above zero a punch still scuffs the
		-- ground rather than stopping at a surgically flat line level with your soles.
		--
		-- ZERO for now: no floor is taken at all when punching a wall. the scuff is
		-- the nicer look, but it was digging further than it read as digging.
		Drop = 1.5,

		-- how far the swing may tip downward before the guard lets go. aiming DOWN is a
		-- request to dig, and the guard must not fight it -- at -0.5 anything steeper
		-- than about 30 degrees below horizontal carves normally.
		MaxDip = 0.5,
	},


	-- how far from the requesting character a carve may land. beyond this the
	-- request is dropped.
	MaxCarveRange = 150,

	-- carves a player may request per second before the rate limiter drops them.
	-- has to stay clear of the fastest weapon's rate or NetGuard silently drops
	-- shots with no error.
	--
	-- this covers VoxelCarve only, which is now the rocket and nothing else -- the
	-- cutter moved to its own remote and sets its own limit from Cutter.Interval,
	-- because a stroke weapon and a shot weapon do not want the same ceiling.
	CarveRate = 20,

	-- seconds a round runs before the map resets. this is a performance budget as
	-- much as a game loop: carving only ever grows the part count and nothing
	-- merges back, so the reset is what clears the accumulation.
	RoundDuration = 400,

	-- seconds between the reset and the next round starting, so a collapse in
	-- progress has a moment to settle before the rebuild.
	RoundIntermission = 5,

	-- destruction is scored in two separate currencies, which is what keeps credit
	-- fair without any per structure bookkeeping.
	--
	-- Cell pays for material actually removed, and is exact: the carve already
	-- knows precisely which cells went and who asked for it. someone who softens a
	-- tower over forty shots is paid for all forty.
	--
	-- Collapse pays for proving a region detached, and goes to whoever fired the
	-- shot that severed it. that is a last hit rule, and it is only fair because
	-- the other player already got paid by the cell.
	--
	-- MaterialValue multiplies both, keyed by Enum.Material name rather than the
	-- palette's own name, because a part with no VoxelMaterial attribute is
	-- registered under its own part name and would never match. anything missing
	-- here scores 1.
	--
	-- GenerationFalloff is indexed by generation + 1 and is the answer to how far
	-- credit should chain once debris starts breaking other debris. a player can
	-- see their shot topple a building, and can just about see that building crush
	-- something on landing. past that the link is real but invisible, and paying
	-- for it reads as a bug rather than a reward. running off the end of this
	-- table means no credit at all, so its length IS the generation cap.
	Scoring = {
		Cell = 1,
		Collapse = 0.5,

		MaterialValue = {
			Slate = 1.4,
			Brick = 1.2,
			Sand = 0.8,
			Ground = 0.6,
			Grass = 0.6,
			Wood = 0.5,
		},

		GenerationFalloff = { 1, 0.5, 0.25 },

		-- seconds between score broadcasts. this is the one place the system could
		-- get expensive: the cutter carves up to twenty five times a second, and a packet per
		-- carve per player would be pure waste when the client can predict its own
		-- number and only needs correcting occasionally.
		FlushInterval = 1,

		-- ROWS PER BROADCAST, and the reason this number exists at all.
		--
		-- the payload used to be every entry in the tally, and the tally was never
		-- pruned -- so a server that had seen a hundred players was serialising a
		-- hundred rows once a second. an UnreliableRemoteEvent caps at 900 bytes and
		-- DROPS anything over it whole rather than truncating, so past about a dozen
		-- accumulated players the scoreboard stopped updating entirely and said so
		-- once a second in the log.
		--
		-- MEASURED AGAINST THE 900 BYTE CAP, worst case, not guessed. with the rows
		-- packed positionally a 20-character name costs about 55 bytes, so sixteen is
		-- roughly 880 and fits with the names at their Roblox maximum. twenty did not
		-- -- it came to 1,091 and was dropped whole.
		--
		-- raise this and re-measure rather than reasoning about it: the wire cost of a
		-- row is not obvious, and going over does not truncate the list, it deletes
		-- the entire update.
		BroadcastMax = 16,

		-- mirror the tally into the stock player list. the VoxelScoreUI panel now
		-- shows the same three numbers off the broadcast, so this is off: two
		-- readouts of one tally is just clutter. worth flipping back on to check
		-- the panel against the server if they ever disagree.
		Leaderstats = false,
	},

	-- how hard each material is to remove. keyed by Enum.Material name rather than
	-- by the preset names in Materials, exactly like Scoring.MaterialValue above, so
	-- it also covers a part a builder authored with its own material and never
	-- tagged. the two tables are a pair: MaterialValue is what a cell is worth,
	-- Hardness is what it costs to take.
	--
	-- this is gameplay, not authoring. a builder never sets it and
	-- BuilderInstructions does not mention it, because a map should not have to be
	-- rebuilt when a punch is rebalanced.
	--
	-- 1 is the baseline. cells removed scales LINEARLY with power over hardness, so
	-- a material at 2 loses exactly half as many cells to the same hit. these read
	-- as "twice as tough" rather than as a curve that has to be felt out.
	--
	-- NORMALISED FOR NOW. every material is 1, so nothing here changes any outcome
	-- and the only thing deciding a crater is the player's power level. the system
	-- is fully wired and running underneath: MaterialAt still probes what was hit
	-- every carve, Hardness still resolves it, and both the ability path and the
	-- debris impact path still divide by it. flipping the numbers below is the
	-- entire switch, with no code change anywhere.
	--
	-- this game may never want per material toughness. a later one built on this
	-- engine might, and the expensive part is the plumbing, not the constants.
	--
	-- the tuned set, measured and working, if it is ever wanted back:
	--   Slate 1.5, Brick 1.25, Wood 0.7, Ground 0.55, Grass 0.5, Sand 0.35
	-- roughly "the same punch takes four times as much sand as stone".
	-- renamed from Strength. that word now belongs to the player facing XP currency,
	-- and this block is the opposite thing entirely -- how hard the WORLD is to
	-- break, not how hard the player hits. two meanings on one name in a game whose
	-- whole progression is called Strength is a bug waiting to be written.
	Toughness = {
		Enabled = true,

		Hardness = {
			Slate = 1,
			Brick = 1,
			Wood = 1,
			Ground = 1,
			Grass = 1,
			Sand = 1,
		},

		DefaultHardness = 1,

		-- below this share of hardness a hit does nothing at all, rather than
		-- leaving a crater too small to read. this is what lets a level 1 punch
		-- bounce off something it has no business breaking, instead of politely
		-- sanding it down.
		-- below this share of hardness a hit does nothing at all, rather than leaving a
		-- crater too small to read. this is what lets a level 1 ability bounce off
		-- something it has no business breaking.
		--
		-- 0.08 while the lowest rating in the game was 0.12. halving the opening levels
		-- puts the punch at 0.06, which would have fallen straight through this and
		-- dealt literally nothing at level 1, so the floor moves just under it.
		--
		-- it still bites the moment Hardness stops being normalised: the same level 1
		-- punch against a material at 2 halves the ratio to 0.03 and does bounce.
		MinRatio = 0.04,

		-- clamps on the radius multiplier. no combination of level and material can
		-- produce a pinprick, or a crater far outside what the render and
		-- connectivity budgets were sized against.
		-- clamps on the radius multiplier. no combination of level and material can
		-- produce a pinprick, or a crater far outside what the render and connectivity
		-- budgets were sized against.
		--
		-- unchanged: the new level 1 scales sit at 0.39 and above, comfortably clear.
		MinScale = 0.3,
		MaxScale = 2.2,

		-- how far MaterialAt looks for something solid when a shot lands just shy of
		-- a surface. cells, not studs.
		ProbeReach = 3,
	},

	-- per player ability strength. a crater is no longer a fixed number from the
	-- weapon: it is what that player's power can take out of what they actually hit.
	--
	-- levels are read from player attributes, so they can be set live in Studio
	-- during a playtest with no command and no UI. the attribute is the ability name
	-- plus Suffix, so PunchLevel on the Player.
	--
	-- Base is power at level 1, PerLevel is what each level after that adds. linear
	-- on purpose: cells removed is already linear in power, so level 10 taking ten
	-- times what level 1 takes is a statement that survives contact with tuning.
	--
	-- an ability with no entry uses Default and does not scale at all, so nothing
	-- silently changes behaviour just by existing.
	Power = {
		Enabled = true,
		DefaultLevel = 1,

		-- how long the wipe button stays armed after the first press, waiting for the
		-- second. long enough to mean it, short enough that it cannot be forgotten and
		-- then triggered by an unrelated click much later.
		WipeConfirmSeconds = 3,
		-- THIRTY ABILITY RANKS. structural, and not a balance number -- the ability
		-- curves, the panel rows and the rank art all assume it. changing the ladder
		-- LENGTH is done with PlayerLevel.Max below; the rank count stays 30 and the
		-- ranks compress or stretch to fit.
		MaxLevel = 30,
		Suffix = "Level",

		Default = { Base = 1, PerLevel = 0 },

		-- a chat command for setting levels mid playtest, because the obvious way
		-- does not work and fails silently.
		--
		-- Studio's Explorer shows the CLIENT datamodel during Play mode, and
		-- attributes only replicate server to client. so an attribute edited there
		-- never reaches the server, the server owns every damage number, and the
		-- level reads as 1 forever while the panel says 50. measured exactly that:
		-- client CutterLevel=50, server CutterLevel=1.
		--
		--   /power rocket 8      one ability
		--   /power all 10        every ability
		--   /power               report what the SERVER currently has
		--
		-- it sets the attribute server side, so the change replicates back down and
		-- the Explorer agrees with reality afterwards.
		--
		-- dev only. this is a client asking the server to make it stronger, which is
		-- exactly the thing NetGuard exists to refuse, so it comes out before
		-- anything ships.
		ChatCommand = true,
		CommandAlias = "/power",

		-- an on screen panel for the same thing, because reading a level back out of
		-- chat is worse than seeing six rows of them at once. built entirely in code
		-- rather than as a StarterGui template purely so it deletes with its two
		-- files and leaves nothing behind in the place.
		--
		-- reads are free: the server sets the attribute, and attributes replicate
		-- server to client on their own, so the panel needs no remote to stay in
		-- sync. only the write needs one.
		--
		-- dev only, same as ChatCommand. both come out together.
		-- OFF: THIS PANEL MOVED. ability ranks are now the Abilities tab of the admin
		-- panel, on the same ';' key -- leaving this on meant both opening at once.
		--
		-- the file is still here and still works. turning this back on gives the old
		-- standalone panel back, which is worth keeping while the new one is young.
		DevPanel = false,
		PanelKey = Enum.KeyCode.Semicolon,

		-- ONE player level that everything else is derived from.
		--
		-- ability rank steps every PerRank levels, so the thirty rank ladder above
		-- stretches across three hundred player levels:
		--
		--   player 1..10     rank 1
		--   player 30        rank 3
		--   player 300       rank 30
		--
		-- ability levels FOLLOW this, through Derive below. the panel's convert button
		-- does the same thing on demand, and the per ability rows still set anything for
		-- testing until the player level next moves.
		PlayerLevel = {
			Max = 300,

			-- levels per rank on a FLAT ladder. with Bands set it is only the average,
			-- since the bands decide where ranks bunch up
			PerRank = 10,

			-- where progress along the ladder speeds up or slows down.
			--
			-- Rate is RELATIVE growth speed, and the whole list is normalised, so rank
			-- 30 and max size are always reached exactly at Max however the rates are
			-- set. a dev cannot produce a ladder that overshoots or falls short -- the
			-- bands change the SHAPE, never the endpoints.
			--
			-- a single { From = 0, Rate = 1 } reproduces a plain straight line.
			--
			-- this changes WHEN a rank arrives, never what it is worth. the ability
			-- curves stay linear on purpose: XpBands already makes late levels
			-- expensive, and a second source of deceleration would multiply with it.
			Bands = {
				{ From = 0, Rate = 3 },
				{ From = 50, Rate = 1.2 },
				{ From = 150, Rate = 1 },
			},

			Attribute = "PlayerLevel",

			-- on, every change to the player level rewrites every ability level to
			-- match. off, the two are separate until the convert button is pressed.
			--
			-- THIS HAS TO BE ON. Convert is the only thing that ever raises an ability
			-- level, and with this off the only caller was a button on a dev panel that
			-- does not ship -- so a real player levelled to 300, grew to double size,
			-- and went on punching at rank 1 forever. size scales through a different
			-- path, which is what hid it: the character visibly grew while the damage
			-- did not move at all.
			--
			-- the cost is that the per ability rows on the panel are overwritten the
			-- next time the player level changes. set the player level first, then tune
			-- an individual ability, and they behave.
			Derive = true,
		},

		-- how big the character gets, as a multiple of its normal size.
		--
		-- SIZE IS STRICTLY DERIVED from the player level and cannot be set on its own.
		-- unlike ability rank it moves every single level rather than in steps of ten,
		-- so there is something visible for every level gained.
		--
		-- R15 only. the scale values are NumberValues under the Humanoid and R6 has
		-- none, so an R6 rig is left at normal size rather than half scaled.
		--
		-- reach is NOT scaled with it, and that is a decision rather than an oversight.
		-- Punch.Range is 6 studs measured from the HumanoidRootPart, which sits at the
		-- character's centre. a default R15 is about 5 studs tall, so at 2x it is 10 and
		-- the root is 5 from the ground -- 6 studs of reach still clears the body, but
		-- not by much. worth re-checking at the top of the ladder; if a maxed player
		-- punches and connects with nothing, this is why, and the fix is to multiply the
		-- melee reaches by the same scale so the fist stays at the end of the arm.
		-- HOW the character is resized. how BIG it gets is GameCache.Size, reached
		-- through Shared/Config/PlayerSize -- Enabled, Min, Max and the growth bands
		-- all live there now.
		--
		-- what is left here drives the rig rather than the balance: the attribute the
		-- scale is published on, the clamp on an avatar's own proportions, and the
		-- normalise switch. none of them decide how big anyone gets.
		Size = {
			-- where the applied scale is published on the character. the server
			-- writes it, attributes replicate outward, and both sides read it
			-- instead of each deriving size from the level themselves.
			--
			-- this in particular CANNOT move to GameCache: VoxelConfig.ReachFor reads
			-- it, and the engine requiring the game config is the one direction the
			-- whole split exists to prevent.
			Attribute = "PowerScale",

			-- the band an avatar's own build is allowed to sit in before the level scale
			-- multiplies it.
			--
			-- Roblox's own ranges are roughly width 0.7 to 1.0 and height 0.9 to 1.05,
			-- but a bundle or a hand written description can sit outside that, and
			-- whatever it starts as gets twice as extreme at the top of the ladder.
			-- this is a safety net on the input, not a look.
			BuildMin = 0.6,
			BuildMax = 1.2,

			-- every player the same HEIGHT at the same level, with their own build
			-- deciding shape rather than size.
			--
			-- off, the build is used as-is, so a slim avatar is permanently smaller than
			-- a default one at the same level: 2.10 wide against 3.00 at level 300. that
			-- is a smaller silhouette and a smaller hitbox, earned by picking a narrow
			-- avatar rather than by playing.
			--
			-- on, the build is divided through by its own height first, so height is
			-- exactly the level scale for everyone and only the RATIOS survive. a slim
			-- player still reads as slim -- same width to height as their real avatar --
			-- they just measure the same as everyone else at that level.
			Normalise = true,
		},

		-- rating per level, straight line: Base at level 1, plus PerLevel each level
		-- after. cells removed is LINEAR in rating, so the ratio between two levels
		-- here is the ratio of the craters they leave.
		--
		-- the ladder is 30 long and pinned at both ends:
		--
		--   level 1  is HALF what the old level 1 was, so the opening levels are
		--            meaningfully weak without being nothing
		--   level 30 lands about 10% above what the old level 20 was, so the top of
		--            the ladder is stronger than the old top
		--
		-- a straight line has exactly two degrees of freedom and those two ends spend
		-- both, so no bend or pivot is needed -- which is why DoubleAt is gone. one
		-- line, two anchors, nothing in between to reason about.
		--
		-- a geometric curve over 100 levels was tried and reverted: it put level 1 at a
		-- thousandth of the top, which pushed the bottom of the ladder under MinRatio
		-- and MinScale and flattened or killed the first third of it.
		--
		-- Axes is how many dimensions the scale spreads over, read here rather than
		-- passed at each call site so the dev panel and the damage path cannot disagree.
		-- 3 is a radius; 2 is a blade that grows in width and thickness with its length
		-- fixed. omitted means 3.
		Abilities = {
			-- FromSize takes this ability off the rank ladder: its power comes from the
			-- character's scale instead, and the numbers live in GameCache.Size.Punch.
			-- Base and PerLevel are kept as the fallback for when character size is
			-- turned off, and are what the size numbers were derived from.
			Punch = { Base = 0.06, PerLevel = 0.15, FromSize = true },
			Rocket = { Base = 0.3, PerLevel = 0.144 },

			Cutter = { Base = 0.15, PerLevel = 0.127, Axes = 2 },
			Pencil = { Base = 0.15, PerLevel = 0.127, Axes = 2 },
			Slicer = { Base = 0.2, PerLevel = 0.119, Axes = 2 },

			-- the leap crater. the bore is left alone: it is a traversal tunnel and a
			-- player who cannot fit through their own tunnel is stuck, which is a far
			-- worse outcome than a crater being the wrong size.
			Leap = { Base = 0.25, PerLevel = 0.139 },

			-- how much land a rip takes. scaled through the same curve so a stronger
			-- Hulk tears out a bigger piece.
			Grab = { Base = 0.275, PerLevel = 0.128 },
		},
	},

	-- load bearing failure. connectivity only ever asks whether a path to the
	-- ground still exists, so a fifty stud cube resting on a three stud stub is
	-- "supported" and stands there. this asks the second question: is what is left
	-- enough to hold what is on top of it.
	--
	-- it is evaluated only where damage lands, which is the whole reason it is
	-- affordable. a global load field over 1.5 million cells is not, and is not
	-- needed: players damage the thing they are looking at.
	--
	-- Strength is how many cells of material one surviving cell can carry, before
	-- the per material multiplier. this is the dial to turn. generous on purpose,
	-- because a threshold slightly too tight makes buildings dissolve when grazed,
	-- which reads as broken rather than as realistic.
	--
	-- MaxLoadNodes caps the upward flood that weighs what is resting on a section.
	-- past the cap the only question that matters is whether something thin can
	-- hold something very heavy, and the answer is already no.
	--
	-- MaxSectionCells is what keeps the whole thing cheap: a section wider than
	-- this is obviously fine and is never weighed at all, so the flood only runs
	-- where the support is already thin, which is the only place it can fail.
	--
	-- MaxSectionRadius bounds the horizontal search around a carve, and
	-- MaxFailuresPerFrame budgets the cascade, since one failure carves and can
	-- trigger the next.
	Structure = {
		-- OFF, parked deliberately rather than abandoned. it works for the case it
		-- models, a column under a mass, and both of those were measured. what it
		-- cannot see is a piece held sideways: it scans horizontal cross-sections
		-- looking for load running straight down, so a slab hanging off a three
		-- stud neck measures the slab, not the neck. covering that means scanning
		-- all three axes and defining load for a vertical plane, which is a bigger
		-- change than the rest of the system wants right now.
		--
		-- turning this on also turns Hinge back on in practice, since a hinge is
		-- only ever created by a support failing here.
		--
		-- see Efficiency.md section 14 before switching it back.
		Enabled = false,

		Strength = 220,
		MaterialStrength = {
			Slate = 1.3,
			Brick = 1.1,
			Wood = 0.8,
			Sand = 0.6,
			Ground = 0.5,
			Grass = 0.5,
		},

		MaxLoadNodes = 24000,
		MaxSectionCells = 140,
		MaxSectionRadius = 14,
		MaxLevels = 20,
		MaxFailuresPerFrame = 2,

		-- the test runs off the carve's frame under this budget, the same way
		-- parked connectivity searches do, and this many carves may be waiting.
		FrameBudget = 2 / 1000,
		MaxPendingStrains = 24,

		-- points along a wide carve that get tested. one test covers roughly
		-- MaxSectionRadius either side, so a long cut needs several or most of
		-- what it undermined is never inspected.
		MaxStrainPoints = 4,

		-- a section this small is treated as already broken rather than measured,
		-- so a single surviving cell never holds a tower up on a technicality.
		MinSection = 2,
	},

	-- cell y index at or below which a cell counts as anchored to the world. the
	-- authored floor sits at 0, so anything resting on it is grounded through it.
	AnchorLevel = 0,

	-- the three caps below are counted in cells, so they scale with CellSize cubed.
	-- halving CellSize means eight times the cells for the same building, and these
	-- have to be raised to match or every large structure refuses to fall.

	-- node cap for one connectivity search. past this the region is assumed
	-- supported and left standing: a missed collapse is invisible, a freeze is not.
	--
	-- this only bites when a search is doomed. carving material that rests on the
	-- ground finds an anchor in a few nodes. carving an overhang sends the search
	-- hunting sideways for a path down and it walks until something stops it.
	-- searches no longer block a frame, so this is a runaway backstop rather than
	-- a performance dial, and it has to sit ABOVE MaxDebrisCells. below that, a
	-- region small enough to legally become debris can still exhaust the search,
	-- get assumed supported, and hang in the air fully cut. that was measured: a
	-- severed region probed grounded after exactly 32769 nodes against a 32768 cap.
	--
	-- raised to clear the largest region a real map actually severs. slicing the
	-- big wall detached 185,477 cells, proven floating by an unbounded flood fill,
	-- and against the old 80,000 the search gave up and called it supported. the
	-- symptom is a slash reporting thousands of cells removed and 0 collapsed with
	-- no cap warning at all, because nothing ever got far enough to warn.
	ConnectivityLimit = 400000,

	-- nodes a search may walk on the frame the carve happened. a search that has
	-- not resolved by then is parked and finished over following frames instead of
	-- holding this one. measured on a 765k cell map, an overhang carve cost 334ms
	-- when it had to finish immediately.
	ConnectivityBudget = 256,

	-- nodes one carve may walk in total across every seed around its crater. the
	-- per search budget alone is not enough: a wide carve has hundreds of rim
	-- cells, and each starting its own search rebuilds the same spike out of small
	-- pieces. once this is spent the remaining seeds are parked or left for the
	-- next carve to notice.
	ConnectivityCarveBudget = 2048,

	-- seconds per frame spent finishing parked searches, and nodes per slice
	-- between clock checks. this is the same shape as RenderBudget: correctness is
	-- unchanged, the work is just spread.
	ConnectivityFrameBudget = 1.5 / 1000,
	ConnectivityStep = 256,

	-- how much of ConnectivityFrameBudget the PARKED SEARCHES may take before the
	-- queued carves get the rest of the frame.
	--
	-- the sweep used to run only on frames where nothing was parked, which never
	-- happens once more than one player is carving -- so the carve backlog was
	-- starved, overflowed, and dropped carves whose severed pieces then stayed
	-- standing. this is the split that stops one queue from taking the whole budget.
	--
	-- pending keeps the larger half: those searches are already part done and
	-- finishing one drops something now, where a swept carve only starts new searches.
	ConnectivityPendingShare = 0.6,

	-- parked searches allowed at once. past this the oldest is abandoned, which
	-- costs a missed collapse rather than an ever growing backlog.
	--
	-- 64 was measured with ONE player: MaxParkedPerCarve took the solo peak from 64
	-- down to 14, and 64 was the headroom over that. every concurrent carver adds its
	-- own inflow to the same queue, so three players put the peak back at the ceiling
	-- and a busy server sat there dropping.
	--
	-- a longer queue costs MEMORY AND NO FRAME TIME -- the drain is bounded by
	-- ConnectivityFrameBudget however long the queue is -- which is the same reasoning
	-- that took MaxBacklogCarves from 12 to 32.
	MaxPendingSearches = 192,

	-- searches one carve may park. every rim cell around a crater starts its own
	-- search, and under an overhang they all fail the same way, so without this a
	-- single carve fills the backlog by itself with redundant work.
	MaxParkedPerCarve = 2,

	-- WORK ABOUT AN AREA THAT HAS SINCE BEEN CARVED AGAIN, thrown away.
	--
	-- a parked search, a backlog entry or a half built piece is a question about cells
	-- as they were when it was queued. carve the same place again and most of those
	-- cells are gone -- the work either finds nothing, or re-derives what the new
	-- carve's own resolve is about to establish. holding a laser on one wall piles it
	-- up faster than it drains, and a continuous source like an aura would be worse.
	--
	-- OFF, BECAUSE THE TRADE CAME DUE IMMEDIATELY.
	--
	-- turned on, a severed house left its top half floating until it was punched again.
	-- the mechanism is the intended one working as designed: severing takes several
	-- carves, each cancels pending work whose origin is inside its own radius -- which
	-- for repeated carves in one spot is the PREVIOUS carve's parked search -- and that
	-- search was the one still working out that the top had lost its support. the new
	-- carve only seeds from its own removed cells, so nothing re-asks.
	--
	-- "a missed collapse is invisible" is true of one cell somewhere. half a house
	-- hanging in the air is not invisible, and that is the case this produces.
	--
	-- the machinery stays because an aura needs it: a continuous source re-carves the
	-- same spot every tick and would otherwise queue work faster than it drains. that
	-- is a case where the cancelled work really is superseded, rather than one where a
	-- verdict was still pending.
	Supersede = false,

	-- as a MULTIPLE OF THE CARVE'S OWN RADIUS, and 1 is deliberately conservative:
	-- only work whose origin lies inside the new carve's own footprint goes, which is
	-- work about cells this carve has just removed or destabilised and is about to
	-- resolve for itself. above 1 it starts discarding questions nobody re-asks.
	SupersedeRadius = 1,

	-- carves smaller than this do not bother looking. walking the queues costs more
	-- than a small carve can possibly save.
	SupersedeMinRadius = 4,

	-- ms per frame spent turning a collapsed region into an assembly. this was the
	-- last thing in the system that could block a frame outright: a 202,176 cell
	-- wall took 224ms in one step. budgeted it is 23.8ms worst, and the region
	-- still leaves the world immediately either way, so it cannot be hit twice
	-- while it builds and cannot start falling half assembled.
	--
	-- measured build times at this value: 200 cells 2 frames, 1,000 cells 2,
	-- 5,000 cells 4, 20,000 cells 11. ordinary collapses were already taking a
	-- frame plus a heartbeat before they unanchored, so nothing under about 5,000
	-- cells is any slower to appear than it was.
	--
	-- raising it shortens the gap between the geometry vanishing and the rubble
	-- appearing, at the cost of a worse frame: 5ms builds roughly twice as fast
	-- and measured 38.4ms worst on the same wall.
	DebrisBudget = 2 / 1000,

	-- a wide carve removes far more cells than one pass is allowed to inspect, so
	-- whatever it did not reach is queued and finished over the following frames.
	-- without this, anything severed away from a sampled seed is simply never
	-- checked and hangs in the air until something else happens to touch it.
	--
	-- overflowing this drops a carve outright, which is the floating chunk bug in
	-- its purest form. dropping is still the right behaviour at the very end, since
	-- the alternative is unbounded memory, but the entries reaching it are far
	-- smaller now (see BacklogFilterMin) so it takes much more to fill.
	MaxBacklogCarves = 32,

	-- a removed cell can only ever seed a search if something solid still touches
	-- it, so the interior of a crater is dead weight in the backlog. measured on
	-- the solid tower: a radius 7 pierce removes 1472 cells of which 456 can seed
	-- anything, so 69% of that queue was iteration that could never find a thing.
	--
	-- filtering is not extra work, it is the same six neighbour lookups the sweep
	-- already does per cell, paid once at queue time instead of once per cell in
	-- the sweep, and it shrinks what the backlog has to hold.
	--
	-- below this it is skipped, because small carves are nearly all surface: a
	-- radius 1.25 laser tick removes 8 cells and all 8 are boundary, so filtering
	-- one costs the lookups and saves nothing. that matters at ten ticks a second.
	BacklogFilterMin = 256,

	-- cells a single connectivity pass will seed searches from. a wide carve can
	-- remove thousands, and the cost of deciding what came loose scales with that
	-- rather than with the damage the player sees. past this the seeds are sampled
	-- evenly across the carve, so coverage stays spread out instead of clustering
	-- at one end. same trade as the node cap: a missed collapse is invisible.
	-- assemblies one carve may cut through at once. a bore travelling through a pile
	-- of rubble overlaps several, and cutting only the first is what left the rest
	-- standing for the player to hit. the cap exists because a dense pile can put a
	-- dozen inside one sphere and re-meshing all of them on one frame is the spike.
	MaxCarveRecords = 4,

	-- ONE query bound per assembly, instead of every rendered part of it.
	--
	-- attack queries used to return every part in range and deduplicate afterward.
	-- measured in a rubble field of 71 assemblies: a shockwave-radius query returned
	-- 480 parts to identify 36 assemblies, and MaxCarveRecords above wanted four of
	-- them. the Hub each assembly already carries is sized to cover it and put in its
	-- own collision group, so the broadphase answers with one part each.
	--
	-- registered from code at startup, never configured by hand in Studio. a group
	-- that lives in the place file works here and silently returns nothing in the next
	-- place, which is exactly the migration drift the whole project is arranged to
	-- avoid.
	QueryGroup = "VoxelAssemblyQuery",

	-- ejecta and debris are kept out of each other's way.
	--
	-- ejecta are cosmetic and client spawned, which sounds like it makes them harmless.
	-- it does not: debris is network owned by the nearest PLAYER, so a fragment wedged
	-- under a fallen slab is a real contact on the machine that is simulating that slab,
	-- and the jitter it causes is replicated back up as the slab's actual motion. a
	-- decoration ends up moving the thing it fell off.
	--
	-- both need naming because collision groups are pairwise: ejecta must still land on
	-- the WORLD, so it is not enough to put ejecta somewhere and exclude everything --
	-- debris has to leave Default too so it can be excluded on its own.
	--
	-- registered from code at startup with the query group, for the same reason: a group
	-- configured by hand in Studio works in this place and silently does nothing in the
	-- next one.
	DebrisGroup = "VoxelDebrisBody",
	EjectaGroup = "VoxelEjecta",

	-- where a fragment goes once it has stopped being interesting. collides with the
	-- world and with other ejecta exactly as before, and with debris never.
	EjectaRestGroup = "VoxelEjectaRest",

	-- fragments bounce off debris again.
	--
	-- the two are separable in time, which is what makes this worth another try. the
	-- part that was costing anything was a SETTLED fragment under a SETTLED slab: a
	-- permanent penetration the solver re-resolves every frame, on the machine that
	-- owns the slab, replicated back up as the slab's own motion. a fragment in
	-- flight glancing off a falling slab is none of those things and is most of what
	-- the collision was ever worth looking at.
	--
	-- so it is on for the flight and off afterwards, via EjectaCollideTime. false
	-- here restores the previous behaviour outright.
	EjectaHitsDebris = true,

	-- seconds a fragment collides with debris before it is moved to the resting
	-- group. it wants to cover the flight and nothing after it -- long enough that a
	-- fragment thrown across a room still bounces off what it meets, short enough
	-- that nothing is still colliding once the pile has settled.
	--
	-- 0 keeps a fragment colliding for its whole life, which is the version that was
	-- turned off. useful for seeing the failure again on purpose, not as a setting.
	EjectaCollideTime = 1.5,

	-- SECONDS A FRESH FRAGMENT DOES NOT COLLIDE AT ALL, TO KEEP THE CAMERA STILL.
	--
	-- Roblox's camera pulls itself in when something opaque crosses the line between
	-- it and the character, and a burst throws fragments straight through that line --
	-- so punching a wall snapped the view to the shoulder and back, repeatedly.
	--
	-- measured against the camera's own rule rather than guessed: it ignores a part
	-- when CanCollide is false OR transparency is 0.25 or over, and it does NOT
	-- respect CanQuery, which is why the fragments already having CanQuery off bought
	-- nothing. transparency is the other lever and it is worse -- rubble you can see
	-- through to fix a camera problem.
	--
	-- so collision is simply late. the window covers the moment a fragment is close
	-- enough to the camera to occlude it; after that it is out in the world and
	-- collides normally. what it costs is a fragment passing through geometry for the
	-- first fraction of a second, while it is travelling away from the surface it
	-- came out of and nobody is looking at it.
	--
	-- 0 disables this and restores the popping.
	EjectaNoCollideTime = 0.25,

	-- added to the query bound on every axis. the bound is already conservative; this
	-- covers a carve landing fractionally outside a span that has gone stale as the
	-- record was eaten away.
	QueryPadding = 1,

	MaxResolveSeeds = 500,

	-- a detached region bigger than this stays put rather than becoming a physics
	-- assembly. guards against dropping half the map as one body.
	--
	-- this used to be a frame time guard as much as a sanity one, because spawning
	-- the assembly meshed every chunk in a single step. DebrisBudget spreads that,
	-- so the cap can now be what it claims to be: a limit on how much of the map
	-- may become one rigid body, not a limit on what the frame can survive.
	MaxDebrisCells = 300000,

	-- bounding box volume a detached region may span before it is left alone. the
	-- mesher walks the whole box, so a long thin diagonal region is the bad case.
	MaxDebrisVolume = 1500000,

	-- a detached region this size or smaller is not worth simulating: the cells are
	-- simply removed instead of becoming a physics body. boring a tunnel severs
	-- hundreds of scraps and every one of them would otherwise cost a model, parts,
	-- welds and a solver body. the crater effects already sell the destruction.
	MinRubbleCells = 10,

	-- a collapsed assembly this size or smaller is rubble: it fades out shortly
	-- after it lands. anything bigger is a piece of the building and stays until
	-- the round reset clears it.
	MinDebrisCells = 24,

	-- the tier above that, and the one that was missing.
	--
	-- under MinDebrisCells is chips and they go quickly. above this is a piece of the
	-- building and it stays. what had nothing removing it at all was everything in
	-- between -- pieces a few studs across, too big to read as dust and too small to be
	-- worth keeping -- and carving at one spot for a while buries it in them. that was
	-- the level 1 laser and punch case: not one big cost, several hundred small ones.
	--
	-- cells, and CellSize is 1, so 400 is roughly a seven stud cube or a wider slab.
	MidDebrisCells = 400,

	-- and a much longer delay for that tier, because it is scenery while it lasts.
	-- rubble at the foot of a wall is the point of the whole system; it should sit
	-- there a good while before it goes, just not forever.
	MidFadeDelay = 20,

	-- seconds rubble sits before it starts fading, and how long the fade takes.
	DebrisFadeDelay = 4,
	DebrisFadeTime = 2,



	-- neither the world nor its debris had physical properties set, so everything ran
	-- on whatever elasticity its material defaults to. a concrete wall coming off a
	-- tower should not bounce, and the bounce is also what stops an impact reading as
	-- a crush: a piece that rebounds spent its energy going back up rather than into
	-- what it hit.
	--
	-- BOTH sides matter. contact elasticity is a blend of the two surfaces, so
	-- setting it on debris alone got about half the effect -- world parts were still
	-- reporting Slate's default 0.20.
	--
	-- density and friction weight come from the MATERIAL rather than from whatever
	-- the part currently reports. reading them back off the part looks equivalent and
	-- is not: parts are pooled and reused with a different material, and a part that
	-- has already been given custom properties reports those instead of the
	-- material's, so each reuse would compound the last one's values.
	--
	-- the world keeps its material friction. that is what the character walks on, and
	-- changing it changes how movement feels, which is not what this is for.
	WorldPhysics = {
		Elasticity = 0.05,
		ElasticityWeight = 100,
	},

	-- debris overrides friction too, so a landed piece stays where it fell rather
	-- than sliding. nothing walks on debris, so there is no movement feel to protect.
	DebrisPhysics = {
		Elasticity = 0.05,
		ElasticityWeight = 100,
		Friction = 0.75,
		FrictionWeight = 20,
	},

	-- fragments thrown out of a carve. these are cosmetic and spawned on each
	-- client, never on the server, so they cost nothing to replicate and no server
	-- physics. they are not the cells that were removed, they only look like them.
	-- counted off the cells actually REMOVED, not off the carve radius. radius was
	-- wrong in both directions at once: a laser tick that clipped a single cell
	-- still asked for a full sized burst and landed on the old floor of 3, while a
	-- collapse of fifteen thousand cells announced at a fixed small radius and got
	-- twelve.
	--
	-- cube root, because a burst is a surface effect while what was removed is a
	-- volume. 1 cell throws 1 fragment, a rocket's ~520 throws about 10, a large
	-- collapse throws 30ish rather than 12.
	--
	-- 1.3 -> 2.6 and the ceiling 40 -> 110, because a wall shedding ten studs of itself
	-- on landing was covering it with about twenty fragments and the material read as
	-- vanishing rather than as being knocked off.
	--
	-- these are the cheapest thing here to be generous with: cosmetic, client spawned,
	-- never replicated and never in the server's physics. the cost is client parts and
	-- nothing else, which is why the ceiling can move this far.
	--
	-- NOTE the cube root cuts both ways. it is right for a carve, where a burst is the
	-- surface of a hole -- but it also means a landing that removes 10,000 cells throws
	-- barely more than one removing 5,000 (28 against 22 at the old rate). if a big
	-- landing still does not read as bigger than a small one after this, that flatness
	-- is the reason and the fix is a steeper exponent for impacts alone, not a larger
	-- multiplier here.
	EjectaPerCell = 2.6,
	MinEjectaPerCarve = 1,
	MaxEjectaPerCarve = 110,

	-- fallback for events that look like damage but remove nothing, so there is no
	-- count to scale by. a fracture is the case: it splits a piece and takes no
	-- cells, so its seam dust keeps the old radius rule.
	EjectaPerCarve = 12,
	EjectaReferenceRadius = 5,

	-- fragment shapes, measured in CELLS. a voxel world breaks into voxel shaped
	-- pieces, so everything here is boxes: no spheres, no cylinders. what varies is
	-- the extent, and whether a fragment is one box or a few welded into a step or
	-- an L.
	--
	-- Offset and Size are in cell units relative to the fragment's own centre. a
	-- fragment costs one part per box, and a burst spends its budget in PARTS, so an
	-- L built from two boxes costs exactly what two loose cubes would. the shapes
	-- change, the instance count does not.
	--
	-- welding a multi box fragment is what keeps it honest: welded it is one body to
	-- the solver, where the same cells as loose cubes are two or three bodies
	-- colliding with each other.
	--
	-- Shape is optional and only Block or Wedge belong here. weights are relative.
	EjectaShapes = {
		{ Weight = 26, Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(1, 1, 1) } } },
		{ Weight = 18, Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(2, 1, 1) } } },
		{ Weight = 9, Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(3, 1, 1) } } },
		{ Weight = 8, Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(1, 2, 1) } } },
		{ Weight = 9, Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(2, 2, 1) } } },
		{ Weight = 5, Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(2, 1, 2) } } },

		{
			Weight = 6,
			Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(1, 1, 1), Shape = Enum.PartType.Wedge } },
		},
		{
			Weight = 4,
			Boxes = { { Offset = Vector3.new(0, 0, 0), Size = Vector3.new(2, 1, 1), Shape = Enum.PartType.Wedge } },
		},

		-- an L. the upright sits on the left end of the base, so the two boxes meet
		-- on a face and never overlap.
		{
			Weight = 8,
			Boxes = {
				{ Offset = Vector3.new(0, 0, 0), Size = Vector3.new(2, 1, 1) },
				{ Offset = Vector3.new(-0.5, 1, 0), Size = Vector3.new(1, 1, 1) },
			},
		},

		-- a T
		{
			Weight = 4,
			Boxes = {
				{ Offset = Vector3.new(0, 0, 0), Size = Vector3.new(3, 1, 1) },
				{ Offset = Vector3.new(0, 1, 0), Size = Vector3.new(1, 1, 1) },
			},
		},

		-- a step, two bars offset by one cell each way
		{
			Weight = 3,
			Boxes = {
				{ Offset = Vector3.new(0, 0, 0), Size = Vector3.new(2, 1, 1) },
				{ Offset = Vector3.new(1, 1, 0), Size = Vector3.new(2, 1, 1) },
			},
		},
	},

	-- fraction of the carve radius inside which nothing is thrown. the middle of a
	-- blast vaporises, the rim is what gets launched.
	EjectaInnerRatio = 0.55,

	-- floor on how far from the hit a fragment may spawn. without it a small carve
	-- spawns fragments inside the wall that is still there, and they squeeze out.
	EjectaMinOffset = 2,

	-- studs per second at the centre of the spread, and how much individual
	-- fragments vary from it.
	EjectaSpeed = 40,
	EjectaVariance = 0.45,

	-- share of the throw that points upward.
	EjectaLift = 0.45,

	-- how far fragments are turned from scattering outward toward the direction the
	-- damage came from. 0 is a pure radial burst, which reads as an explosion, and
	-- 1 throws everything the way the hit was travelling. each weapon sets its own,
	-- because a rocket really is radial while boring through a wall at speed should
	-- spray forward.
	EjectaBias = 0,

	-- seconds a fragment lives, and the tail of that spent fading out.
	EjectaLifetime = 2.5,
	EjectaFadeTime = 1,

	-- fragments that came to rest near the damage they came from are part of that
	-- damage and stay much longer. ones that bounced across the map are litter and
	-- go on the normal timer.
	--
	-- free to decide: ONE distance compare per fragment, taken once, at the moment
	-- the normal lifetime would have started fading it. nothing polls, nothing
	-- tracks position over time.
	--
	-- the cost is not the check, it is that a lingering fragment is a Part still
	-- alive. MaxLingeringEjecta is what bounds that: past the cap everything fades
	-- on the normal timer wherever it landed, so sustained destruction cannot grow
	-- the count without limit. lower it first if a long fight starts to drag.
	--
	-- deliberately NOT anchored when it settles. that would make the linger free in
	-- solver terms, and it is what §16 of Efficiency tried for debris assemblies,
	-- but an anchored fragment resting on ground that later gets carved away is left
	-- floating. Roblox sleeps a settled unanchored part on its own, which gets most
	-- of the same saving without that failure.
	EjectaLingerRadius = 14,
	-- 25 was far too long. a fragment that has come to rest is scenery, and scenery
	-- that outstays its welcome is just part count -- these are the ones sitting in the
	-- crater you are still working on.
	EjectaLingerTime = 13,
	MaxLingeringEjecta = 250,

	-- a cap on live fragments per patch of world, on top of the per-burst and global
	-- ones.
	--
	-- those two bound how much ONE carve spawns and how much is alive anywhere. neither
	-- bounds what happens when every carve lands in the same place, which is exactly
	-- what a player working at one wall does: each burst is within its limit, the total
	-- is within its limit, and the hole still fills up.
	--
	-- studs of grid the count is kept per, and fragments allowed in one of them. a
	-- burst that would overflow its cell is simply not spawned -- the carve still
	-- happens, it just stops decorating a spot that is already full.
	EjectaAreaSize = 12,
	MaxEjectaPerArea = 24,

	-- smoke thrown up where voxels are destroyed. spawned on each client off the
	-- same carve broadcast the ejecta and the sound use, so it costs nothing to
	-- replicate and every player sees every carve.
	--
	-- the budget here is overdraw, not instance count: smoke is large soft quads
	-- and the cost is how much of the screen they cover and how many layers deep
	-- they stack. that is why the guards below are about distance, screen presence
	-- and how many may start at once, rather than about particle counts.
	SmokeVfx = {
		-- authored template: an invisible part holding disabled emitters, each with
		-- an EmitCount attribute so burst size stays art rather than code.
		-- no Folder key. it used to name the fx folder a second time, drifted when
		-- the folder was renamed, and took every effect in the game down with it --
		-- the controller waited on a folder that no longer existed, gave up, and
		-- silently returned from every Play after that. FxFolder is the one name.
		Template = "VoxelSmoke",

		-- pooled hosts reused round robin. a hard ceiling on concurrent smoke.
		Pool = 8,

		-- pool size for any other named effect template played through this
		-- controller, such as the punch swing and impact.
		ExtraPool = 4,

		-- carves further away than this make no smoke. detail is unreadable at
		-- range, and this is most of the saving when several players are carving.
		MaxDistance = 120,

		-- bursts allowed to begin in one frame. a wide carve can land dozens at
		-- once and nobody can tell three puffs from twelve in the same instant.
		PerFrame = 3,

		-- emit counts come straight from the EmitCount attribute on each emitter in
		-- the template and are not scaled by anything. burst size is art.

		-- how strongly the destroyed material's colour tints the authored smoke.
		-- 0 keeps the art as authored, 1 uses the material colour outright. the
		-- carve broadcast already carries that colour, so this is per material
		-- smoke without any per material assets.
		Tint = 0.6,
	},

	-- sound played where voxels are destroyed. this rides the same client side
	-- carve broadcast the ejecta do, so every player hears every carve without any
	-- of it being replicated as instances.
	--
	-- the voice pool caps how many can overlap without ever dropping a break. the
	-- pool is walked round robin and the oldest voice is restarted when they are
	-- all busy, so every break is heard. skipping instead meant that once the pool
	-- filled you had to wait for a sample to finish before anything sounded again,
	-- which reads as the audio cutting out rather than as a limit.
	DestructionSfx = {
		Sound = "Destruction",
		Voices = 12,
		-- seconds before the pool may be triggered again. this only exists to stop
		-- several carves in a single frame from stacking into one loud transient,
		-- so it is small enough to be per break in practice.
		MinInterval = 0.02,
		-- pitch spread, so repeated hits do not sound like one looping sample.
		PitchRange = 0.1,
	},

	-- camera feel. applied after the camera has already been positioned, so it
	-- layers on top of whatever owns the camera that frame, including the flight
	-- distance hold.
	CameraJuice = {
		-- shake is trauma based: a hit adds trauma, trauma decays on its own, and
		-- the actual shake is trauma squared. squaring is what makes small hits
		-- barely register while a big one is decisive, instead of everything
		-- rattling equally.
		ShakeDecay = 2.2,

		-- rotation and translation at full trauma. shaking the camera position as
		-- well as its aim is most of what separates an impact from a wobble.
		ShakeAngle = 0.11,
		ShakeOffset = 0.9,

		-- how fast the noise is sampled. perlin noise is smooth by nature, so a low
		-- frequency reads as a slow drift rather than a shake. a second, faster
		-- octave is mixed in on top to give it grain.
		ShakeFrequency = 34,
		ShakeDetail = 0.55,

		-- additive field of view, in degrees. it ramps in quickly and releases
		-- slowly, which is what reads as speed rather than as a glitch.
		FovIn = 14,
		FovOut = 4,

		-- a directional shove, in camera space, that decays on its own. noise alone
		-- rumbles; a shove has a direction and is what actually reads as being hit.
		-- +Z is backwards, +Y is up.
		KickDecay = 11,

		-- per event. Hold is how long the field of view stays pushed before it
		-- starts easing back. Kick is the shove.
		Dash = { Fov = 16, Trauma = 0.5, Hold = 0.6, Kick = Vector3.new(0, 0.1, -1.1) },
		Punch = { Fov = 6, Trauma = 0.55, Hold = 0.06, Kick = Vector3.new(0, 0.35, 1.25) },

		-- destruction anywhere near the camera adds a little trauma, scaled by how
		-- big the carve was and how close it happened. this is what makes a rocket
		-- thump and a cutter tick not -- a cutter segment is announced quiet except
		-- the first point of a cut, and a quiet announce carries no trauma at all.
		Carve = { Trauma = 0.22, ReferenceRadius = 5, MaxDistance = 90 },

		-- the laser HOLDS its shake instead of striking it, so this is a level rather
		-- than a hit: it is topped up every frame the beam is live and decays out on
		-- its own when it stops.
		--
		-- deliberately small. the others fire once and are gone, where this one is on
		-- screen for as long as the trigger is held, and anything that would read as a
		-- good punch reads as a broken camera after six seconds of it.
		Laser = { Trauma = 0.12 },
	},

	-- a box carve walks the cells inside the box's axis aligned bounds, and a long
	-- thin blade held diagonally has bounds many times its own volume: measured at
	-- 69x, which cost 80ms per swing whether or not it hit anything. the cut is
	-- split into tiles roughly this many studs across so each piece's bounds stay
	-- close to its real volume. smaller tiles scan less and cost more overhead.
	SliceTile = 10,

	-- where the shared sound and effect templates live. templates are sorted into
	-- category folders inside and are found by name at any depth, so a template can
	-- be refiled in the explorer without anything being rewired
	FxFolder = "VFX",

	-- CRITICAL PUNCHES. every few punches lands as a much bigger one.
	--
	-- PUNCH ONLY, by name. the other abilities have their own rhythm and a crit on a
	-- laser that fires twenty times a second is not a moment, it is a flicker.
	Crit = {
		Enabled = true,
		Ability = "Punch",

		-- punches between crits, re-rolled after each one. set Min and Max the same
		-- for a fixed count -- random is the default because a player who can count
		-- to it exactly stops being surprised by it.
		Every = { Min = 8, Max = 15 },

		-- RADIUS, so remember the cube. this is 1.6x as wide and therefore about
		-- FOUR TIMES the material -- 2.0 here would be eight, which is a different
		-- game rather than a bigger punch.
		--
		-- it is a radius multiplier rather than "twice their size" because the punch
		-- reads the body through SizeRating, and that is clamped at PlayerSize.Max --
		-- a maxed player is already there, so doubling their size would buy them
		-- nothing at exactly the level they spend most of their time at.
		Radius = 1.5,

		-- extra fragments thrown ON TOP of the ones the carve already produces. the
		-- normal burst is drawn from cells removed and is capped, and a crit is
		-- already past that cap on its own -- so this is a second burst rather than a
		-- bigger one.
		Ejecta = 3,

		-- camera trauma is taken from the carve RADIUS and squared, so a crit already
		-- shakes harder for free. this is the extra on top, as a radius multiplier
		-- fed to the same path.
		Shake = 1.6,

		-- THE CRIT GETS WEAKER AS THE PLAYER GETS BIGGER.
		--
		-- the three numbers above are MULTIPLIERS on a punch that is already scaling
		-- with level, so a fixed 1.6 is not a fixed effect -- it is 1.6x of a crater
		-- that has itself been growing the whole way up. by the time a player is deep
		-- into the ladder that compounds into a crit several times the absolute size it
		-- was at level one, which is what this pulls back.
		--
		-- a band applies FROM its level upward and the HIGHEST matching one wins, so
		-- they can be listed in any order. no band matching leaves the three values
		-- above untouched -- delete the table and the whole idea is off.
		--
		-- every key is optional. a band naming only Radius pulls the size back and
		-- leaves Ejecta and Shake alone, so a smaller crater does not have to also mean
		-- a quieter moment.
		Bands = {
			{ From = 15, Radius = 1.3 },
			{ From = 30, Radius = 1.2 },
			{ From = 50, Radius = 1.1 },
		},

		-- played INSTEAD of nothing, on top of the ordinary dust. a name with no
		-- template behind it returns quietly, so an unwired hook costs nothing.
		Vfx = "PunchCritImpact",
		Sound = "PunchCrit",

		-- the "CRITICAL!" flash, shown ONLY to whoever landed it. everyone sees the
		-- crater and the effect; the readout is feedback, not scenery.
		Popup = {
			Gui = "CritUI",
			Label = "Flash",
			Image = "rbxassetid://77205204998759",

			-- THREE PHASES, not one fade. it was a single tween from solid to
			-- invisible, which has no moment in it -- the thing was leaving from the
			-- frame it arrived. snapping in, SITTING there, then leaving slowly is
			-- what makes it feel like it landed.
			In = 0.08,
			Hold = 0.55,
			Out = 0.85,

			-- OFF THE CHARACTER'S FACE. an offset from the centre of the screen, and
			-- it is mirrored left at random -- so it reads as 2 o'clock or 10 o'clock
			-- rather than always the same corner. the character stands in the middle,
			-- which is the one place this should not be.
			Anchor = Vector2.new(0.16, -0.14),

			-- and it keeps going that way as it fades, so it moves AWAY from the
			-- character rather than dying where it was born
			Drift = Vector2.new(0.10, -0.08),

			From = UDim2.fromScale(0.26, 0.13),
			To = UDim2.fromScale(0.36, 0.18),

			-- the tremble, in screen fractions and degrees. it DECAYS across the hold:
			-- full at the moment of impact and gone by the time it starts leaving,
			-- which is the difference between a hit and a wobble.
			Shake = 0.010,
			ShakeDegrees = 5,
		},
	},
	SoundFolder = "Sounds",


	-- how an effect is placed and aimed. this is the project wide contract, and
	-- authoring against anything else will look wrong the moment direction matters.
	--
	-- a template is an invisible anchored Part holding the emitters, and the PART'S
	-- FRONT FACE IS FORWARD. emitters are authored pointing along it. on spawn the
	-- part is rotated so that front face points down the ability's direction, and
	-- attachment offsets INSIDE the part do the fine placement -- moving an effect
	-- onto the hand is an attachment offset, never a change of the part's position.
	--
	-- a bare Attachment template is for effects with no meaningful direction. if
	-- direction matters, it belongs in a part.
	Vfx = {
		-- how often the laser's aim point is sent while the beam is live, in seconds.
		--
		-- the beam is redrawn every frame for everyone; this is only how often the far
		-- END of it is refreshed. the near end comes off the shooter's head locally,
		-- so a watcher's beam stays welded to the head at full framerate and only the
		-- point it lands on steps. that is the half nobody looks at closely.
		--
		-- lower is smoother and costs a message per shooter per interval.
		LaserSync = 0.08,

		-- how long a watcher keeps a beam alive with no update before dropping it.
		--
		-- the backstop for an "off" that never arrives: a disconnect mid stroke, a
		-- dropped packet. comfortably more than LaserSync, or ordinary jitter would
		-- make the beam flicker. a beam that ends a fraction late is nothing; one left
		-- hanging in the air pointing at nothing is very obvious.
		LaserHold = 0.4,

		-- how often the server pushes the laser's fuel level to its owner, in
		-- seconds. drives the gauge and nothing else, so it only has to be smooth to
		-- look at -- and it stops entirely once the tank is full.
		LaserFuelSync = 0.1,

		-- running the tank dry. the bar is already all red at this point, so the flash
		-- is what makes it register as an EVENT rather than as a bar that quietly
		-- stopped moving -- the beam cutting out is the other half of that.
		--
		-- a few quick blinks, not a long alarm: it fires every time the laser is held
		-- to empty, which is often, and anything slower would outstay its welcome.
		LaserEmptyFlashes = 3,
		LaserEmptyFlash = 0.1,

		-- 2D, because empty is a fact about YOUR laser and nobody else needs to hear
		-- it. blank SoundId until an asset is dropped in, which plays as silence.
		LaserEmptySound = "LaserEmpty",

		-- the pop when a reward pickup reaches the player, and the note under it.
		--
		-- INSIDE Vfx, which is where every controller looks for them. they were added
		-- next to FxFolder above, which sits one level up on VoxelConfig itself -- so
		-- Vfx.RewardCollectSound read nil, the guard around it skipped silently, and
		-- both the pop and the sound never fired however correct the assets were.
		--
		-- owner only, spawned by the client that earned them and never replicated --
		-- see GameCache.Rewards for why the pickups are personal.
		RewardCollect = "RewardCollect",

		-- two notes, one per half of the journey. Land is the pickup touching the
		-- player out in the world; Collect is the icon reaching its readout on the
		-- screen about a second later, and it is the one carrying the pitch ladder.
		RewardLandSound = "RewardLand",
		RewardCollectSound = "RewardCollect",

		-- THE TEMPLATE'S OWN ROTATION IS KEPT, AND COMPOSED ONTO THE AIM.
		--
		-- the host used to be assigned the aim frame outright, which threw away
		-- however the part had been rotated in the explorer. that is invisible on a
		-- template authored square, and a silent dead end on one that was not: the
		-- artist rotates the part, nothing changes, and there is nothing to read that
		-- says why.
		--
		-- composed rather than replaced, so the authored rotation is an OFFSET from
		-- forward rather than an absolute pose -- rotate the template 90 degrees and
		-- the effect sits 90 degrees off whatever direction it is fired down, which
		-- is what rotating it in the explorer looks like it should do.
		--
		-- false restores the old behaviour. of the templates that exist, seven are
		-- authored square and are unaffected either way; HeroLand, PunchSwing and
		-- PunchImpact carry a rotation and will change.
		UseTemplateRotation = true,

		-- a direction does not determine roll, and lookAt needs an up reference.
		-- world up keeps an impact ring visually upright wherever the camera is,
		-- which is what makes a template authored once read the same everywhere.
		Up = Vector3.yAxis,

		-- punching straight down and landing both aim near vertical, where world up
		-- and the direction are parallel and lookAt collapses -- the roll then flips
		-- unpredictably between frames. past this dot the fallback axis is used
		-- instead, which is stable and, being a roll about the view axis, invisible.
		VerticalDot = 0.999,
		FallbackUp = Vector3.zAxis,

		-- effects grow with the character that threw them. offsets authored on a
		-- level 1 body land on the hand of a level 300 one, and a giant hero throws
		-- a proportionally giant effect. author everything at 1x.
		ScaleWithCharacter = true,

		-- others see your effects. an effect is REQUESTED, never replicated as
		-- instances: the name, the frame and the scale go over the wire and every
		-- client spawns it from its own pooled template. sending parts would cost
		-- far more and would still arrive late.
		--
		-- pass local only at the call site for anything nobody else should see.
		Replicate = true,

		-- past this from the camera a replicated effect is dropped rather than
		-- pooled and hidden, since it was never going to be visible
		MaxDistance = 500,

		-- prints one line per Play: whether the template resolved, how many clones
		-- the pool holds, how many emitters were found in them and what scale was
		-- applied. an effect that does not appear is otherwise indistinguishable
		-- from one that was never asked for, which is the whole difficulty.
		Debug = true,

		-- seconds between debug lines FOR THE SAME EFFECT NAME, with however many
		-- were skipped named on the next one.
		--
		-- the line was written for effects that fire occasionally, where one print
		-- per Play is exactly right. reward pickups fire twenty times a second and
		-- buried everything else in the output -- including the lines somebody had
		-- turned Debug on to read. rate limiting keeps the tool useful instead of
		-- forcing a choice between all of it and none of it.
		--
		-- a name that fires once still prints instantly. set to 0 for the old
		-- behaviour of one line per Play.
		DebugInterval = 1,
	},

	-- every one shot sound is detuned by up to this either way, so repeats do not
	-- sound like the same sample being retriggered.
	PitchVariance = 0.1,

	-- switches the slicer between a horizontal and a vertical cut. a key rather
	-- than a second mouse button, because right click already drives the camera.
	SlashToggleKey = Enum.KeyCode.V,

	-- every binding in the game, in one table, plus where each one is advertised
	-- on screen. abilities used to be hotbar Tools, which meant the binding WAS
	-- the tool: nothing to rebind, nothing to show a prompt for, and no way to put
	-- two abilities on two buttons at once. these replace that.
	--
	-- an action is not an ability. Ability is a slot, and which power fills it is
	-- the hero's business -- Superman puts flight in MovementAbility and laser
	-- vision in Ability, and a different hero fills the same two slots with
	-- something else without a binding moving. Punch is universal.
	Controls = {
		-- the authored template. Screen holds one frame per input family and
		-- exactly one of them is shown at a time.
		Screen = "Controls",
		Desktop = "PCAndConsole",
		Touch = "Mobile",

		-- Roblox's own Backpack cycles hotbar slots on the shoulder buttons, and
		-- there is no way to take that one binding off it. UnbindCoreAction is
		-- RobloxScript only -- measured, it throws "lacking capability RobloxScript"
		-- even from a plugin, so a game script has no reach at all.
		--
		-- the hotbar goes away instead, and only while a pad is in use. what is left
		-- on it is admin tools that were never meant to be reachable from a console,
		-- and touching the mouse brings it straight back.
		--
		-- turn this off and the shoulder button goes back to cycling tools, so
		-- move MovementAbility to a free button first -- ButtonX and ButtonY are
		-- the two nothing else claims.
		HideBackpackOnGamepad = true,

		-- the analog half of a pad, which the Actions table above cannot describe:
		-- those are presses, and a stick is a position.
		--
		-- flight reads these. on a keyboard it walks on W/A/S/D and climbs on space
		-- and C, and none of those exist on a controller -- so entering flight on a
		-- pad left the player hovering with no way to move at all.
		Gamepad = {
			-- the left stick, already camera relative by the time flight uses it.
			Move = Enum.KeyCode.Thumbstick1,

			-- climb and dive. A and B rather than the triggers, which are the two
			-- abilities, or the shoulders, which are movement and the backpack.
			-- jump is dead while flying, so A carries no second meaning there.
			Up = Enum.KeyCode.ButtonA,
			Down = Enum.KeyCode.ButtonB,

			-- below this the stick reads as centred. it also gates whether stick
			-- movement counts as USING the pad, so a controller resting on a desk
			-- with a little drift cannot pull the on screen prompts away from
			-- somebody playing on the mouse.
			Deadzone = 0.15,
		},

		-- the aim point, drawn.
		--
		-- on a pad every ability aims down the camera's LookVector, and that projects
		-- to the exact centre of the viewport -- so a fixed centre mark is not an
		-- approximation of where the shot goes, it is the answer.
		--
		-- it lives in its OWN ScreenGui with IgnoreGuiInset on, and that is not
		-- tidiness. a normal ScreenGui starts below the top bar, so its centre sits
		-- about thirty pixels under the true centre of the viewport -- the reticle
		-- would have been drawn low of where the laser actually goes, by a margin
		-- small enough to look like an aiming bug rather than a layout one.
		--
		-- everything without a cursor, and on for as long as that device is
		-- driving. aim is camera facing on a pad and on a touchscreen whether or
		-- not shift lock is on, so the mark is true the whole time it is up.
		-- mouse aim has a cursor already and needs nothing.
		--
		-- ShiftLockOnly narrows it back to shift lock alone. it travels with the
		-- same flag on Shoulder below -- a reticle with no shoulder offset behind it
		-- puts the aim point on the character's own back.
		Reticle = {
			Screen = "ReticleUI",
			Frame = "Reticle",
			OnGamepad = true,
			OnKeyboard = false,
			-- touch aims down the camera exactly as a pad does, so it wants the same
			-- mark. it is not decoration there either: on a phone the laser leaves
			-- from behind the character and there is no cursor to say where it lands.
			OnTouch = true,
			ShiftLockOnly = false,
		},

		-- the on screen buttons, and the native controls they replace.
		--
		-- the buttons themselves are authored in the Mobile frame of the Controls
		-- screen; these are the names to bind to, so moving one in the explorer or
		-- renaming it is a config edit rather than a code edit.
		Mobile = {
			-- our own jump button, which is why the native one goes away. Roblox
			-- rebuilds its TouchGui on respawn and whenever the control mode
			-- changes, so hiding it once is not enough -- the controller watches
			-- for it coming back.
			HideNativeJump = true,
			JumpButton = "Jump",

			-- an action per button. the name is the button under the Mobile frame,
			-- found at any depth so the layout can be regrouped freely.
			Buttons = {
				Punch = "Punch",
				MovementAbility = "MovementAbility",
				Ability = "SpecialAbility",
				Skill = "Skill",
				-- the anime heroes' E skill. a tap, not a hold
				Skill = "Skill",
				ShiftLock = "ShiftLock",
			},

			-- the shift lock button while shift lock is ON, and only that one state.
			--
			-- THE OFF IMAGE IS NOT NAMED HERE, on purpose. it is whatever the button
			-- was authored with, taken once on the way in and put back when shift lock
			-- releases -- the same trick the desktop prompt rows use for their
			-- keyboard art. so the resting look stays a Studio decision and writing an
			-- id here could never quietly replace art nobody asked to change.
			--
			-- set to nil and the button simply never changes, which is what it did
			-- before this existed.
			ShiftLockOnImage = "rbxasset://textures/ui/mouseLock_on@2x.png",

			-- the buttons that hold rather than fire once. a held button on a
			-- touchscreen is a finger that stays down, and the action ends when it
			-- lifts -- including when it lifts somewhere else entirely.
			Hold = {
				Punch = true,
				Ability = true,
			},

			-- HOLD TO AIM.
			--
			-- the finger that turns the laser on is the same finger that aims it.
			-- that only works if the button does NOT swallow the touch: an Active
			-- GuiButton marks the input game-processed and Roblox's touch camera
			-- ignores it, so the player would be holding a button they cannot aim.
			--
			-- so these buttons are made INACTIVE and the press is found by asking
			-- the PlayerGui what is under the touch. the touch stays unprocessed,
			-- the stock camera rotates from it as it would anywhere else on screen,
			-- and nothing has to take the camera over.
			--
			-- this only applies in the Hold fire mode below. a toggled ability is
			-- not being aimed by the finger that started it, so its button takes
			-- the tap normally.
			-- the punch wants this every bit as much as the laser does. it aims down
			-- the camera too, so a thumb pinned to the button while the other hand
			-- turns is the same problem, and swinging at something above or below
			-- means aiming WHILE holding.
			HoldToAim = {
				Ability = true,
				Punch = true,
			},

			-- how a held ability is fired on a touchscreen.
			--
			-- "Hold" is the finger staying down for as long as it fires. "Toggle" is
			-- a tap on, a tap off, and the ability firing on its own in between.
			--
			-- toggle exists for reach rather than preference. holding the button
			-- pins one thumb in place, and aiming with what is left is a real
			-- barrier for a younger player -- a tap frees that hand to move the
			-- camera normally.
			--
			-- these are DEFAULTS, not the setting. a settings menu swaps them per
			-- player at runtime through VoxelTouchController:SetFireMode, and only
			-- an action named here can be swapped at all -- anything left out is
			-- Hold and stays Hold.
			FireMode = {
				Ability = "Toggle",
			},

			-- which buttons carry a state label, and what it says. same idea as
			-- Label on the desktop rows -- the state is the reason it is on screen.
			Toggle = {
				MovementAbility = "Fly",
				Ability = "Laser",
			},
			ToggleLabel = "Toggle",

			-- the state, said twice: in the word and in the colour.
			--
			-- the word alone is a poor signal on a phone. the label is small, it is at
			-- the edge of vision while the player is looking at the middle of the
			-- screen, and "On" and "Off" are close enough in shape to be read wrong at
			-- a glance. colour carries at that size where three letters do not.
			ToggleColor = {
				On = Color3.fromRGB(87, 226, 129),
				Off = Color3.fromRGB(236, 88, 88),
			},
		},

		-- over the shoulder while shift locked on a pad.
		--
		-- PC shift lock gets this from Roblox for free; the gamepad version is ours,
		-- and RotationType alone only turns the character, leaving the camera dead
		-- centre with the character in front of everything they are aiming at.
		--
		-- applied through Humanoid.CameraOffset rather than by driving the camera
		-- CFrame, so Roblox's own camera keeps its collision handling, its zoom and
		-- its smoothing instead of us reimplementing all three.
		--
		-- X is right of SCREEN, Y is up, Z is forward -- and getting that is work,
		-- because CameraOffset is not a screen space offset. the engine applies it
		-- relative to the HumanoidRootPart, so a fixed value rides the character's
		-- facing: turn ninety degrees and the shoulder swings to the left, fly with
		-- the root pitched down and it swings under the feet.
		--
		-- that was harmless while this only ran during shift lock, where the
		-- character is held facing the camera and the two spaces are the same. it
		-- stopped being harmless the moment the offset came on outside shift lock,
		-- so the controller converts a camera space offset into root space every
		-- frame instead of writing this straight in.
		Shoulder = {
			Enabled = true,
			-- on for a pad AND for touch. both aim down the camera with no cursor,
			-- so both need the character off the centre of the view -- without it
			-- the thing being aimed at is behind the player's own shoulder.
			--
			-- still off on keyboard: Roblox's shift lock already carries an offset
			-- there and ours would double it.
			OnTouch = true,
			Offset = Vector3.new(2, 0.5, 0),
			-- seconds to slide in and out. long enough not to snap, short enough
			-- that the aim is where it will settle before the player fires.
			Tween = 0.18,
			-- narrow it back to shift lock alone. travels with the same flag on
			-- Reticle above: an aim mark with no shoulder offset behind it puts the
			-- aim point on the character's own back.
			ShiftLockOnly = false,
		},

		-- keyboard and mouse count as one family. what flips the prompts is the
		-- family last USED, not the hardware present, so a controller plugged in
		-- and left alone does not take the prompts off a player still on the mouse.
		--
		-- connecting a pad is the one exception and switches immediately, because
		-- someone who just picked up a controller wants to see its buttons before
		-- pressing anything.
		--
		-- gamepad glyphs come from UserInputService:GetImageForKeyCode, which
		-- answers with the set for the console it is actually running on -- Xbox
		-- buttons on Xbox, the shapes on PlayStation -- so no image ids are listed
		-- here and none of them can go stale.
		--
		-- keyboard glyphs are the opposite case: they are authored art in the
		-- template, so they are read off the row on bind and put back on the way
		-- out rather than named here.
		Actions = {
			MovementAbility = {
				Row = "MovementAbility",
				Keyboard = Enum.KeyCode.Q,
				-- the shoulder, not a trigger. the triggers are the two abilities
				-- and those get held; movement is a toggle and wants a shorter throw.
				Gamepad = Enum.KeyCode.ButtonR1,
				Hold = false,
				-- the only label driven from code. it carries a state, and the state
				-- is the whole reason the row is on screen while flying.
				Label = "Fly",
			},

			Ability = {
				Row = "Special Ability",
				Keyboard = Enum.KeyCode.R,
				Gamepad = Enum.KeyCode.ButtonL2,
				Hold = true,
				-- the FALLBACK name for this row. what it actually says comes from
				-- whichever ability the equipped hero has in this slot -- see
				-- GameCache.Heroes.Abilities -- because the laser and the grab share
				-- this one button and must not share one word. this is what is shown
				-- if that lookup ever finds nothing.
				Label = "Laser",
				-- which entry in Weapons this slot fires. naming it here is what
				-- takes it off the hotbar: the weapon no longer needs a Tool to be
				-- reachable, and swapping a hero's special is one string.
				Weapon = "Cutter",
			},

			-- THE HERO SKILL (E). a press, cast once, on its own cooldown. whatever fills
			-- the kit's Skill slot answers it -- see Shared/Config/HeroKits.
			--
			-- L1 on a pad: the backpack that would otherwise own it is hidden while a pad
			-- is in use (HideBackpackOnGamepad).
			Skill = {
				Row = "Skill",
				Keyboard = Enum.KeyCode.E,
				Gamepad = Enum.KeyCode.ButtonL1,
				Hold = false,
				Label = "Skill",
			},

			Punch = {
				-- a UserInputType rather than a KeyCode, which is why bindings are
				-- matched on both fields rather than on KeyCode alone.
				Row = "Punch",
				Keyboard = Enum.UserInputType.MouseButton1,
				Gamepad = Enum.KeyCode.ButtonR2,
				Hold = true,
				-- the default in hand, not an override. an equipped Tool takes this
				-- button while it is out, so the admin tools still work off the
				-- hotbar and the punch comes back the moment one is put away.
				Weapon = "Punch",
			},

			-- THE HERO SKILL (E). what it does is whatever the equipped hero has in its
			-- Skill slot -- see Shared/Config/HeroKits. heroes with no skill ignore it.
			Skill = {
				Row = "Skill",
				Keyboard = Enum.KeyCode.E,
				Gamepad = Enum.KeyCode.ButtonL1,
				Hold = false,
				-- fallback caption; the hero's skill name replaces it
				Label = "Skill",
			},

			ShiftLock = {
				Row = "Shiftlock",
				-- on keyboard this is left alone: shift lock is Roblox's own, it is
				-- already on shift, and binding a second toggle to the same key would
				-- fight it. the row exists to ADVERTISE the key, not to own it.
				Keyboard = Enum.KeyCode.LeftShift,
				KeyboardNative = true,
				-- no native gamepad shift lock exists, so this one is ours.
				Gamepad = Enum.KeyCode.DPadDown,
				-- and none on a touchscreen either. spelled out rather than left to
				-- fall through, because the fallthrough used to land on KeyboardNative
				-- and quietly made the phone button a no-op.
				TouchNative = false,
				Hold = false,
			},
		},

		-- ACTIONS THAT CANNOT RUN AT THE SAME TIME.
		--
		-- while any member of a group is held, the others are refused AT THE INPUT --
		-- before a single handler runs, so nothing downstream has to learn the rule
		-- and no ability has to check what the others are doing.
		--
		-- refused rather than queued or interrupting: the press simply does not
		-- happen, so the action never begins and its release is a no-op. letting the
		-- newer one win would mean a held laser could be cut off by a punch and left
		-- with its beam owing a release nobody sent.
		--
		-- punch and the laser are the pair that matters. they carve from different
		-- origins -- the swing from the character, the beam down the camera -- so
		-- running both is two craters from one intent, and the swing animation fights
		-- the pose the beam is holding.
		Exclusive = {
			{ "Punch", "Ability" },
		},

	},

	-- the character looks where the player is aiming.
	--
	-- it exists for the eye beams. the laser leaves the head, and a head locked
	-- facing the walk direction meant the beam came out of the side of it -- so this
	-- is not decoration, it is the fiction of the ability holding together.
	--
	-- the turn is SPLIT between the neck and the waist, and that split is the whole
	-- of the "not an owl" problem. all of it in the neck reads as the head coming
	-- unscrewed; a share in the waist turns the shoulders with it and buys real
	-- range without the head going anywhere a head cannot go. the waist share also
	-- brings the arms round, which is what makes an aimed pose look aimed.
	Look = {
		Enabled = true,

		-- degrees, total across both joints. a human neck manages about 80 alone,
		-- and the waist is what makes it look like the whole body committed.
		MaxYaw = 76,
		MaxPitchUp = 42,
		MaxPitchDown = 36,

		-- fraction of the turn the waist takes. too high and the character swivels
		-- at the hips while walking; too low and the head detaches.
		WaistShare = 0.32,

		-- how fast the pose catches the aim, per second. this is a lerp rate, so
		-- larger is snappier and there is no value that overshoots.
		Responsiveness = 11,

		-- this game's characters are Roblox's PHYSICAL rig -- measured, not assumed.
		-- there is not a single Motor6D on them; Neck and Waist are
		-- AnimationConstraints over BallSocketConstraints, and the rest pose lives in
		-- Attachment0. the first build of this looked for Motor6D and so did exactly
		-- nothing, on every device, in every mode.
		--
		-- a side effect of that rig is worth knowing before deciding anything about
		-- replication: the pose is reached by PHYSICS, and the client owns its own
		-- character, so part positions may already carry to other players without a
		-- remote. that is untested. on the classic Motor6D rig it definitely would
		-- not have, which is what this flag was originally reserved for.
		Replicate = false,

		-- 1 because the rig turns out to be EXACT, and the reason this knob exists at
		-- all is a lesson worth keeping.
		--
		-- a first measurement had 25 degrees settling at 21.9, so this was set to
		-- 1.15 to pay back the shortfall. re-measured properly -- on the client,
		-- driven the way the controller drives it, given time to settle -- the ask
		-- and the result matched at 20, 40, 60 and 76, and the only thing off by
		-- 16 percent was the correction itself.
		--
		-- the first reading was taken 0.3 seconds after the write, mid settle. one
		-- sample of a system that moves is a reading of where it happened to be.
		Stiffness = 1,
	},

	-- the hero landing. a long fall takes a dive pose, and arriving cracks the floor.
	HeroFall = {
		Enabled = true,

		-- prints one line from the client at the moment of landing and one from the
		-- server after the carve. between them they say whether the request left,
		-- what it landed ON, and how much came out -- which is the whole of what
		-- three rounds of guessing at this failed to establish. turn off once the
		-- landing is behaving.
		Debug = true,

		-- how FAR the player has to have fallen, which is the thing "a long way down"
		-- actually means. Delay is only a stutter guard now.
		--
		-- it was 0.7 seconds of falling and nothing else, and that measured the wrong
		-- quantity. this world pulls at 196 plus another 150 on the character, so
		-- falls here are fast and short: measured, a plain jump falls quickly for
		-- 0.23s, a 20 stud drop for 0.39s and a FORTY stud drop for 0.59s -- a
		-- serious looking fall that still missed a 0.7s gate. it took roughly sixty
		-- studs to qualify, which is why it only ever fired from test heights.
		--
		-- distance holds up where time does not: it does not move when gravity is
		-- retuned, and it is the number a player is actually judging.
		-- EITHER gate opens the dive, whichever arrives first. one second in the air,
		-- or twenty five studs fallen. a slow drift down a shaft is a long fall by
		-- the clock and a short one by the ruler; a plunge under this gravity is the
		-- other way round, and both should read as a hero falling.
		--
		-- MinAir is neither of those, it is a stutter guard: a step off a kerb must
		-- not flicker the pose on for two frames.
		MinDrop = 25,
		Delay = 1,
		MinAir = 0.2,
		MinSpeed = 18,

		-- never while flying. flight already owns the pose and the character is not
		-- falling in any sense the player would recognise -- this is checked rather
		-- than assumed because leaving flight mid air is the normal way to start one
		-- of these, and the two states overlap for exactly that moment.
		DiveAnimation = 84208591396215,
		LandAnimation = 115652376543179,
		DiveFade = 0.25,
		LandFade = 0.08,

		-- the landing holds the player still until the animation reads as finished.
		-- short on purpose: long enough to feel like weight, not long enough to feel
		-- like being stunned.
		LockTime = 0.45,

		-- the crater. Width is a RADIUS, so 5 is a ten stud dish, and Depth is what
		-- the CraterFloorGuard normally forbids -- this is the one impact allowed to
		-- dig under the player, because it is the player arriving that made it.
		--
		-- it is cut as a big sphere barely dipped into the ground rather than as a
		-- small one buried in it. a sphere of radius (W^2 + D^2) / 2D resting D deep
		-- leaves a cap exactly W across, so the floor gets a wide shallow dish
		-- instead of a round bite, and it reuses the carve everything else uses --
		-- scoring, ejecta, connectivity and material all come free.
		Width = 5,
		Depth = 2,

		-- scaled by the character's own size, which is what player level drives, so
		-- a bigger hero leaves a bigger mark without a second curve to keep in step.
		ScaleWithSize = true,

		Impulse = 1.2,
		Shock = { Radius = 22, Impulse = 14000, Heading = 0, Spin = 0.6 },

		-- hooks. named here so the art can be dropped in later without this being
		-- touched; a missing template warns and the landing still lands.
		FallVfx = "HeroFall",
		FallSound = "HeroFall",
		LandVfx = "HeroLand",
		LandSound = "HeroLand",
	},

	-- a non destructive shove applied to every loose piece near an impact, whether
	-- or not the impact carved it. without this, punching the middle of a balanced
	-- slab breaks the middle and leaves the slab standing, because only the cells
	-- that were actually removed ever pushed anything.
	--
	-- Radius reaches past the crater on purpose: the blast is felt further than it
	-- damages. Falloff is the exponent on that reach, so 2 concentrates the force
	-- near the centre and 1 spreads it evenly.
	--
	-- Heading blends the direction between radial (out from the impact) and the
	-- direction the hit was travelling, so a punch drives things away from you
	-- rather than merely outward from the point it landed. that also covers the
	-- degenerate case of hitting something dead centre, where radial has no
	-- meaningful direction at all.
	--
	-- Flat drops the vertical component, which is the 2D version: useful when a
	-- shove should topple things rather than launch them.
	Shockwave = {
		Falloff = 2,
		MaxSpeed = 70,

		-- ABOVE THIS, A PIECE CANNOT BE SHOVED. it still falls, still collapses, still
		-- takes carve damage -- it simply stops reacting to blasts and to chips landing
		-- on it. a severed half-house should be taken apart where it lies, not punted.
		--
		-- CELLS, not mass and not part count: it matches every other budget in this
		-- file, and it does not move when materials change or when a re-mesh happens to
		-- merge differently.
		--
		-- 1000 rather than the 8000 this was ported from. that game runs CellSize 0.5
		-- and we run 1, so the same physical piece holds EIGHT TIMES fewer cells here
		-- -- volume goes with the cube of the cell. their severed half-house measured
		-- ~24,772 cells, which is a little over 3,000 of ours; ordinary rubble is in
		-- the tens here rather than the hundreds.
		MaxImpulseCells = 1000,

		-- studs on the piece's LONGEST side, above which it is also immune.
		--
		-- cells alone was not enough upstream, and the reason is that cells measure
		-- VOLUME: a long thin slab -- a wall, a roof beam -- has few cells and is still
		-- far too big to punt. in studs, so unlike the cell cap this needs no
		-- conversion between the two games.
		MaxImpulseSpan = 26,
	},


	-- a fallen piece breaking itself on landing. this is deliberately not a carve:
	-- it splits along a chunk boundary and hands the existing parts to a second
	-- assembly, so nothing is re-meshed and not one Part is created or destroyed.
	-- it is the only destruction here that does not grow the part count.
	--
	-- MinSpeedDrop is what counts as an impact, measured as the assembly losing
	-- that much speed across one frame. no Touched connections anywhere: a big
	-- piece is hundreds of parts and hundreds of contacts, and polling one vector
	-- per eligible assembly is far cheaper than being told about all of them.
	--
	-- MinCells keeps small rubble out of it entirely. splitting a piece that is
	-- about to fade is pure cost.
	--
	-- MaxGeneration is how many times a fragment may break again. this should
	-- match the length of Scoring.GenerationFalloff so breaking and paying stop
	-- at the same depth, otherwise pieces keep splitting for no credit.
	--
	-- Cooldown stops a piece that lands, bounces and lands again from splitting on
	-- every contact. it doubles as the anti farm gate for scoring.
	--
	-- MaxPerFrame is the budget. a collapse can put dozens of pieces on the ground
	-- in the same second and they all land together; a missed split is invisible.
	--
	-- ServerOwned takes network ownership of anything eligible. debris is normally
	-- handed to the nearest player, and a replicated velocity is smoothed enough
	-- that the speed drop goes mushy. only large pieces are ever eligible, so this
	-- is a handful of assemblies rather than all of them.
	Fracture = {
		-- the whole impact system: splitting, crumbling, crushing and scarring. off,
		-- nothing is polled for landing at all and debris simply lies where it falls.
		--
		-- off until it has been tested on mobile.
		Enabled = false,

		-- SPLITTING ON ITS OWN. off, a landing piece never breaks into smaller pieces,
		-- but everything else about impact carries on: it still crumbles into the
		-- ground, still crushes under sustained load, still scars what it lands on.
		--
		-- worth having separately because splitting is the expensive half. every split
		-- is a new assembly, a new model, a fresh mesh of both halves and another body
		-- for the solver, where crumbling and scarring only remove cells. this is the
		-- first dial to reach for if a collapse is costing more than it is worth.
		--
		-- eligibility for the impact poll does NOT depend on this. a piece that cannot
		-- split stays in the poll through the crumble clause in _eligible, which is why
		-- turning this off leaves the rest intact.
		-- back ON with ImpactBias below. it was turned off when a split was a tidy cut
		-- down the middle that cost two large assemblies and showed nothing about where
		-- the piece was struck. breaking at the impact instead makes the usual split a
		-- CHIP -- one small child off a nearly untouched parent -- which is both what the
		-- eye expects and the cheaper of the two.
		Split = true,

		MinSpeedDrop = 26,
		MinCells = 160,
		MinPieceCells = 48,

		-- how far the break is allowed to follow the impact, from the middle of the piece
		-- towards the point that hit. 0 always cuts down the middle, 1 cuts as near the
		-- contact as MinSplitShare permits.
		--
		-- the old behaviour was 0 in all but name: the impact chose a target and it was
		-- then clamped to the middle third, so a corner landing and a flat one broke the
		-- same way and nothing about where it hit survived into what came off.
		--
		-- high is the interesting setting. a wall landing on its corner losing that
		-- corner is both what the eye expects AND cheaper than halving it -- the child is
		-- small, so it is fewer parts, fewer welds and a smaller body, and the parent is
		-- left nearly intact.
		ImpactBias = 0.85,

		-- floor on how near an end a cut may land, as a share of the span, so a chip is
		-- still a piece rather than a single layer of cells. MinPieceCells is the other
		-- half of this and whichever is larger wins.
		MinSplitShare = 0.12,
		MaxGeneration = 2,
		Cooldown = 1.25,
		MaxPerFrame = 2,
		ServerOwned = true,

		-- seconds a new piece is exempt from impact detection. a piece must not be
		-- judged on its first moments alive.
		--
		-- the poll cannot tell a landing from any other sharp loss of speed, and a
		-- freshly spawned piece has an obvious source of one: a collapse emits debris
		-- where the world geometry still is, because removing those render parts is
		-- budgeted over the following frames (§13). physics shoves the new piece out
		-- of what has not been cleared yet, the speed spikes and then drops, and that
		-- is indistinguishable from hitting the ground.
		--
		-- 0.35 was too long and swallowed real landings. a piece dropping 8 studs at
		-- gravity 100 is airborne for 0.40s, and the build itself is budgeted over
		-- frames so the grace starts LATER than the spawn -- measured, that case
		-- produced zero crumbles, zero grinds and zero scars. at 0.12 the same drop
		-- gives 2 crumbles, 4 grinds and 684 cells off the wall.
		--
		-- the shove this exists to ignore resolves within a frame or two, so 0.12 is
		-- still several times what it needs.
		SpawnGrace = 0.12,

		-- how far apart the two halves are shoved once split, and how much they
		-- tumble. applied symmetrically as +push and -push around the velocity they
		-- already shared, so momentum is conserved and the pair does not gain energy
		-- from being broken.
		--
		-- this is a SPEED, split between the halves, so 10 is 5 studs/s each way. it
		-- was 6, which is 3 each way, and that is slow enough that two halves resting
		-- against each other never actually parted -- they ground against each other
		-- until something else moved them.
		-- split by mass rather than evenly: each half gets a share proportional to the
		-- OTHER half's cell count, so a small fragment leaves fast and a large one
		-- barely moves. that is what actually conserves momentum -- equal and opposite
		-- velocities only do so when the halves weigh the same, which a 90/10 break
		-- plainly does not.
		Separation = 20,
		Spin = 0.8,

		-- studs the far half is displaced along the cut the instant it splits.
		--
		-- this is the one that actually fixes the jostling, and it is positional
		-- rather than a force on purpose. the two halves are partitioned cells either
		-- side of one plane, so at the moment of the split their collision faces are
		-- EXACTLY coincident. a solver handed two boxes sharing a face resolves it as
		-- a stack of contacts and jitters, however much separating velocity it is
		-- given, because the velocity takes a frame to move anything and the contact
		-- is resolved first. moving them apart once breaks every one of those contacts
		-- in the same frame they were created.
		--
		-- applied to the far half only. splitting it between both would move the near
		-- half too, and that one is often resting on the ground or on whatever it just
		-- landed against.
		--
		-- small enough to be invisible: less than half a cell.
		Gap = 0.35,

		-- how vertical the cut has to be before the separation is turned sideways,
		-- as the up component of the cut normal. below this nothing changes.
		--
		-- this is the fix for breaks that showed a seam and then did nothing. a piece
		-- dropped vertically lands on its base, the impact bias puts the cut near the
		-- bottom, and the cut is therefore HORIZONTAL -- so the separation pointed
		-- straight down through the floor. the thin lower half took the large share of
		-- it (small piece, big velocity) and was fired into the ground it had just
		-- landed on, and the tall upper half got the small share upwards, which at
		-- gravity 100 is a three centimetre hop before it settles back down onto it.
		-- both halves were real separate assemblies the whole time. neither could move.
		--
		-- a corner landing never had the problem, which is why the tower broke up
		-- properly and the flat walls did not.
		--
		-- 0.35 is about 20 degrees above horizontal, so a cut that is merely tilted is
		-- left alone and only a genuinely flat one is redirected.
		UprightLimit = 0.35,

		-- how far a fully horizontal cut is turned into its own plane. 0 restores the
		-- old straight-along-the-normal behaviour, 1 is entirely sideways.
		--
		-- not 1. the two faces start exactly coincident, and sliding them past each
		-- other without parting them first grinds instead of separating -- some normal
		-- has to survive. Gap is applied along the normal regardless, which is the
		-- other half of the same job.
		UprightSlide = 0.85,

		-- chunks the seam may step by, either side of the chosen plane. a split on
		-- an exact plane is a knife cut, and reads as one no matter what effects
		-- are thrown at it. stepping the cut per column turns it into a ragged
		-- staircase instead, and costs nothing: the seam still lands on chunk
		-- boundaries, so no chunk is bisected and nothing is re-meshed.
		-- measured free at every value tried: 36 parts in, 36 parts out, and the
		-- same ~6ms, because the seam still lands on chunk boundaries. 2 buys a
		-- more broken looking step than 1 for nothing.
		SeamJitter = 2,

		-- cells the seam wanders WITHIN a chunk, on top of the chunk stepping above.
		--
		-- OFF, and it is off because it was measured rather than because it does not
		-- work. it works: seam depth variation went from 3 distinct levels to 16.
		-- the problem is what a ragged surface does to meshing. on one 48x40x8 wall,
		-- a single fracture:
		--
		--   roughness 0 ->  36 parts   (handed over whole, free)
		--   roughness 1 ->  91 parts   2.5x
		--   roughness 2 -> 166 parts   4.6x
		--   roughness 3 -> 202 parts   5.6x
		--
		-- gentler noise softens it (roughness 1 at scale 0.05 is 1.9x) but never
		-- makes it cheap, and a piece may fracture MaxGeneration times, so it
		-- compounds. part count is the thing this whole system pays for, so trading
		-- 2x to 5x of it for a rougher edge is the wrong way round.
		--
		-- raise it if a specific shot needs to look spectacular and you can afford
		-- the parts. SeamJitter above is the free way to get the same idea.
		SeamRoughness = 0,

		-- how quickly the seam wanders, per cell. lower is longer, lazier waves;
		-- higher gets ragged and eventually noisy. perlin rather than a hash on
		-- purpose, since per cell randomness reads as sandpaper rather than as a
		-- crack.
		SeamNoiseScale = 0.11,

		-- share of the tumble that hinges the halves apart about the seam rather
		-- than spinning them randomly. a break opens like a hinge before it comes
		-- apart, and pure random spin loses that entirely.
		SeamHinge = 0.7,

		-- a split moves no cells, so on its own it is silent and invisible: two
		-- halves simply start drifting apart. these ride the same carve broadcast
		-- the weapons use, so one packet per split buys ejecta, smoke, the sound
		-- and the camera shake at once, all of it client side.
		--
		-- Points spreads the burst along the seam rather than puffing once in the
		-- middle. a slab breaking across thirty studs needs the whole crack to go
		-- off, the same reason the slicer announces along its cut.
		--
		-- Bias is low because a break sprays out of the seam in every direction
		-- rather than along a heading. Sound is a separate template from the carve
		-- sample: a structural snap should not sound like material being removed,
		-- and nothing is being removed here.
		-- dust along the break. spaced by distance rather than split into a fixed
		-- count, so a short snap puffs once and a thirty stud tear runs the whole
		-- length. MaxPoints is the ceiling for a very long seam.
		--
		-- only the first burst is loud. every burst rides the same carve broadcast,
		-- which carries the sound and the camera shake as well as the dust, so
		-- firing ten of them would fire ten sounds and stack ten lots of trauma.
		-- the rest are marked quiet: same dust and ejecta, no sound, no shake.
		--
		-- Stagger is the gap between bursts, in seconds. the smoke controller only
		-- starts SmokeVfx.PerFrame bursts in a frame and silently drops the rest,
		-- so sending a whole seam at once means most of it never puffs: measured
		-- 6 of 8 arriving inside one client frame against a cap of 3.
		--
		-- this is a delay rather than a count of frames on purpose. server frames
		-- and client frames do not line up, and yielding per frame on the server
		-- still delivered six bursts into one frame on the client. a wall clock gap
		-- separates them whatever the two frame rates are doing.
		--
		-- it also reads better, since a break tears along its length rather than
		-- going off everywhere at once.
		--
		-- Scatter nudges each burst off the exact plane, because dust in a perfectly
		-- straight line looks like a ruler rather than a break.
		Fx = {
			Spacing = 6,
			MaxPoints = 10,
			Stagger = 0.035,
			Scatter = 1.4,
			Radius = 5,
			Bias = 0.2,
			Sound = "Fracture",
		},

		-- an impact damaging what it hit, rather than only itself.
		--
		-- the detection for this was already here: a piece losing MinSpeedDrop in a
		-- frame is how a landing is found, and _contact works out where it was struck
		-- from the heading it was travelling. what was missing is that the system knew
		-- a piece STOPPED and never asked what stopped it. that is one overlap query
		-- at the contact point, and impacts are already capped at MaxPerFrame, so it
		-- is at most that many small queries a frame no matter what is going on.
		--
		-- everything is measured in cells rather than in mass. cells are what both
		-- sides already store, what the score is paid in and what the budgets are
		-- written against, and AssemblyMass drags material density into a comparison
		-- that does not want it.
		--
		--   energy     = cells * speed lost^2 * EnergyScale
		--   resistance = cells of the target * its hardness
		--
		-- so a heavy slab at speed breaks a wall, and the same slab nudging it does
		-- nothing. the squared term is what makes speed matter more than size, which
		-- is the thing a player can actually feel.
		--
		-- the cascade is bounded by construction, not by a runtime check: a struck
		-- piece still has to pass _eligible, so MaxGeneration caps how deep a chain
		-- can go and MinCells keeps rubble out of it. MaxPerFrame caps the width. what
		-- grows here is not part count, since a fracture hands parts over rather than
		-- rebuilding them, but BODY count, and MaxGeneration is the dial for that.
		Transfer = {
			Enabled = true,

			-- debris breaking other debris, and debris scarring the world. separate
			-- flags because they fail differently: the first can cascade, the second
			-- cannot but does re-mesh chunks.
			ToDebris = true,
			ToWorld = true,

			-- its own bar, for the same reason Crumble has one. this was left on the
			-- fracture threshold of 26 deliberately when crumble was loosened, so that
			-- making crumble sensitive would not silently start cratering the ground.
			-- that was the right call then and the wrong number now: 26 studs/s lost in
			-- a single frame is a slam, and a wall coming down leaves no mark at all
			-- unless it arrives like one.
			MinSpeedDrop = 10,

			-- studs probed forward along the heading looking for something to scar,
			-- when the cell at the contact itself is empty. the contact is the piece's
			-- own leading face, so on the frame an impact registers it is still short
			-- of whatever stopped it and a symmetric probe finds only air.
			ProbeSteps = 4,

			EnergyScale = 0.001,

			-- how wide a net is cast at the contact point. small on purpose. the
			-- point is already the face that hit, so this only has to cover the
			-- couple of studs either side of it, and a wide box on a big pile
			-- returns hundreds of parts belonging to a handful of assemblies.
			QueryRadius = 4,

			-- assemblies one impact may break. a piece landing across a debris field
			-- touches several, and breaking all of them at once is both a body count
			-- spike and worse looking than breaking the one it hit hardest.
			MaxTargets = 2,

			-- ceiling on what the contact query returns. a pile can put hundreds of
			-- parts inside QueryRadius and they belong to a handful of assemblies, so
			-- the answer stops changing long before the parts run out.
			MaxQueryParts = 24,

			-- share of the energy that has to clear the target's resistance. above 1
			-- an impact has to comfortably beat what it hit rather than merely tie.
			Threshold = 1,

			-- the world side. below MinWorldEnergy nothing is carved at all, so a
			-- piece settling does not chew a dent into the floor every time it
			-- shifts. the radius is a cube root for the same reason everything else
			-- here is: it keeps cells removed linear in energy.
			-- lowered with MinSpeedDrop above. at 400 a 500 cell piece had to arrive at
			-- 28 studs/s to leave any mark; at 150 it marks from about 17, and a large
			-- wall marks from almost any real landing.
			MinWorldEnergy = 150,
			CraterScale = 0.5,
			MinCrater = 3,
			MaxCrater = 14,

			-- the hole should look like the thing that made it. a sphere under a
			-- toppled wall reads as wrong at a glance: the wall is long and thin and
			-- the crater it punched is round.
			--
			-- not a new system. every world cell under the piece's own footprint is
			-- asked whether the FALLING piece has a cell in the same place, which is
			-- the exact test CarveAt already does, walked the other way round. cost is
			-- the volume of the imprint rather than the size of the piece, so a 40
			-- stud wall landing flat runs about 1,300 cell tests -- fewer than the
			-- sphere it replaces.
			--
			-- Depth is how far the imprint reaches along the direction the piece was
			-- travelling. it is clamped on the dominant axis of that heading only, so
			-- a falling piece stamps down and a piece driven sideways stamps in.
			--
			-- MaxImprintCells bails back to the sphere if the footprint is enormous,
			-- so one huge slab landing flat cannot stall a frame. the sphere is also
			-- the fallback when the imprint takes nothing, which happens when a piece
			-- settles just shy of the surface rather than into it.
			ShapeImprint = true,
			ImprintDepth = 4,
			MaxImprintCells = 60000,

			-- multiplier on CollapseImpulse for the shove passed to whatever was
			-- struck. low: the impact already transferred its own momentum through
			-- the solver, and this is only the extra kick that reads as a hit.
			Impulse = 0.5,

			-- how much of the energy the mover keeps. a slab that shatters a wall
			-- should slow down doing it, and without this it ploughs through at full
			-- speed looking weightless.
			Retained = 0.55,

			EjectaBias = 0.25,
		},

		-- what an impact takes out of the piece that DID the hitting. a tall slab
		-- landing on its end should crumble at the end that landed, rather than touch
		-- down intact and then split cleanly somewhere in the middle.
		--
		-- it rides entirely on machinery that already exists. the impact is already
		-- detected by the same velocity poll, the contact point is already worked out
		-- by _contact, and CarveAt already cuts a record at a point. the only new
		-- idea is aiming it at the mover itself.
		--
		-- it runs BEFORE the fracture, on purpose: the bite comes out of the contact
		-- face, and then whatever is left splits as it always did. both happen on the
		-- same landing, which is the point.
		--
		-- the bite is sized off the same energy the Transfer block uses, so a heavy
		-- piece at speed loses a real chunk where a light one only scuffs. Scale is
		-- deliberately low enough that ordinary landings sit well under MaxLoss and
		-- only a genuinely hard one reaches it -- at 5,000 cells that is a 2.7 stud
		-- bite on a minimum impact and 5.7 on a heavy fall.
		--
		-- MaxLoss is the safety rail. a bite may never take more than this share of
		-- the piece, so nothing disintegrates itself out of existence on one landing
		-- however fast it arrived. a piece too small for MinRadius simply does not
		-- crumble rather than being clamped into vanishing.
		--
		-- carving cannot secretly multiply the body count: _settle only emits a new
		-- assembly when a carve DISCONNECTS the piece, which a bite out of one face
		-- does not. when it does disconnect something, that piece falling away on its
		-- own is the correct outcome anyway.
		-- it gets its OWN thresholds rather than sharing the fracture ones above.
		-- everything up there is sized for a split, which adds a body to the solver
		-- and so has to be rationed. a crumble adds none: it is a carve and a re-mesh
		-- of the chunks it touched. sharing one set of gates meant a crumble only
		-- happened on impacts violent enough to justify a fracture, which is why it
		-- read as intermittent.
		--
		-- MinSpeedDrop is the big one. fracture wants 26 studs/s lost in a SINGLE
		-- frame, which is a slam; plenty of real landings shed their speed over two
		-- or three frames and never show that in one. 12 catches those.
		--
		-- Cooldown is short so a piece sheds material on each bounce rather than once
		-- and then going quiet for over a second.
		--
		-- PastGeneration keeps a piece crumbling after it has fractured MaxGeneration
		-- times. it would otherwise leave the impact poll entirely and go permanently
		-- inert, which is exactly the rubble a collapse leaves lying around. this is
		-- the one setting here with a real cost: it grows the polled set, since those
		-- records used to be dropped from it.
		--
		-- MaxPerFrame is its own budget for the same reason. re-meshing is the actual
		-- expense, so this is the dial to pull back if a large collapse spikes.
		-- RETUNED when Fracture.Split was switched off. with splitting gone, crumbling is
		-- the only thing a landing does to the piece itself, so it has to carry weight it
		-- did not before.
		--
		-- deliberately compensated on the dials that make each crumble BIGGER rather than
		-- the ones that make crumbles more numerous. splitting was turned off to buy back
		-- frames, and MaxPerFrame and MinCells are exactly where the cost lives -- one
		-- caps re-meshes per frame, the other decides how many records are polled at all.
		-- raising either would hand the saving straight back. Scale, MaxLoss, MinSpeedDrop
		-- and Cooldown all cost nothing extra per event.
		Crumble = {
			-- OFF, by judgement of play rather than by measurement.
			--
			-- a landing eating into the piece costs a carve and a re-mesh of every chunk
			-- it touches, and for a fast, readable kids' game it was not buying enough to
			-- justify what it cost -- everything felt smoother without it. §48 records the
			-- four attempts at making it accordion and why none of them landed.
			--
			-- the replacement is presentation, not simulation: more ejecta and a heavier
			-- burst at the contact point read as impact without simulating one. faking it
			-- is often the better call for feel, and always the cheaper one.
			--
			-- everything below still works if this is switched back on.
			Enabled = false,

			-- the floor for shedding at all, in studs/s lost in one frame. low, because
			-- this is now a continuous process rather than an impact event: a piece being
			-- brought to a stop sheds on every frame of the deceleration, and the frames
			-- at the end of that are gentle ones.
			MinSpeedDrop = 3,

			-- KEPT ONLY FOR THE CRUSH PATH. crumbling no longer has a cooldown -- it was
			-- the single thing most responsible for a landing taking one bite and then
			-- going quiet while the piece bounced through the rest of its window.
			Cooldown = 0.15,

			-- studs of material shed per stud/s of speed lost. the whole conversion.
			--
			-- a wall arriving at 90 studs/s and stopping over a handful of frames sheds
			-- the sum of those frames, so height lost scales with how hard it arrived
			-- without any of it being scheduled. tune this if walls eat too much or too
			-- little; it is the one number that decides the trade.
			--
			-- SETTLED HERE, by play. 0.06 was the right shape and too little; 0.12 doubled
			-- it cleanly and was judged good. everything past that was worse: 0.6 had the
			-- piece eating itself and bouncing, 0.24 took about a fifth of a wall in one
			-- go, and scheduling the same total across several frames cost server time and
			-- came out lighter than the one-shot it replaced.
			--
			-- it knocks pieces and corners off, which is what it is for. read §49 of
			-- Efficiency.md before trying to make it accordion again.
			StudsPerSpeed = 0.12,

			-- both left alone on purpose. see above.
			MaxPerFrame = 4,
			PastGeneration = true,
			MinCells = 55,


			-- low enough that a 55 cell piece still clears its own MaxLoss ceiling, so
			-- small rubble grinds down instead of being exempt. the floor and MinCells
			-- have to move together: a piece under (4/3)pi*MinRadius^3 / MaxLoss cells
			-- can never take a bite, and setting MinCells below that just polls records
			-- every frame to reject them.
			-- these two now only bound the FX burst, not the bite. the bite is a slab
			-- shaved off the face that hit, so its size comes from MaxSlice and MaxLoss
			-- below -- there is no radius left to clamp.
			MinRadius = 1.4,
			MaxRadius = 20,

			-- STUDS off the contact face on the landing itself, and the reason a landing
			-- does not look like a deletion.
			--
			-- one impact is not the whole collapse. sized as a share of the piece instead,
			-- a wall hitting the ground lost half its height in a single frame, which
			-- reads as the wall being deleted rather than carved. this shaves a few studs
			-- and hands the rest to the crush accordion below, which continues at
			-- Crush.SliceThickness per step with each step gated on the piece dropping
			-- into the gap the last one left.
			--
			-- ceiling on a single landing, in studs off the contact face.
			MaxSlice = 6,

			-- named VFX template played at the contact point of every landing, on top of
			-- the ordinary dust puff. this is what masks the carve: a slab leaves in one
			-- frame and the eye reads that as popping unless something covers it.
			--
			-- author it as a Part in the SmokeVfx folder in ReplicatedStorage, named to
			-- match, holding disabled ParticleEmitters with an EmitCount attribute -- the
			-- same shape as every other template there. it is pooled on first use, so a
			-- name that does not exist costs one failed lookup and then nothing.
			--
			-- nil disables it and leaves only the generic puff.
			Vfx = "CrumbleSmoke",

			-- safety share, so a small piece cannot lose most of itself to one landing
			-- however hard it arrives. the accordion's own ceiling is Crush.MaxTotalLoss,
			-- and THAT is the dial for how much a whole collapse eats.
			MaxLoss = 0.25,

			-- sprayed back the way the piece came from, so a slab driving into the
			-- ground throws its debris up and out rather than further down. low,
			-- because an impact burst is mostly radial.
			EjectaBias = 0.3,
		},

		-- the accordion. a tall piece landing on its end should keep eating itself
		-- while the mass above is still driving down, not take one bite and rebound.
		--
		-- the mechanism was already right and nothing noticed: carving the bottom of
		-- an assembly does NOT move the assembly, so the remaining mass is left
		-- hanging with a gap under it and gravity drops it again. repeated bites
		-- therefore sink on their own. what prevented it was the crumble cooldown
		-- refusing a second bite for 0.3s, and debris bouncing on a default
		-- elasticity nobody had set (see DebrisPhysics).
		--
		--
		-- it ends when the piece stops driving into what it hit, which happens on its
		-- own as it shortens and the ground takes the weight. MaxSteps, MaxTime and
		-- MaxTotalLoss are backstops, not the intended exit.
		--
		-- COST: this is the one feature here that multiplies re-meshing. each step is
		-- a carve and a re-mesh of the chunks it touched, so a crush is up to MaxSteps
		-- times the cost of a single bite. Interval is the dial that matters -- every
		-- frame would be far too many. lower MaxSteps or MaxPerFrame first if a
		-- collapse spikes.
		Crush = {
			-- OFF, superseded. crumbling is continuous now -- it sheds on every frame a
			-- piece is being stopped -- which is the accordion this was built to fake by
			-- scheduling slices and waiting for the piece to fall into each gap.
			--
			-- running both would carve the same face twice and pay for it twice. turn it
			-- back on only if the continuous version turns out not to cover the sustained
			-- case, a piece pinned under something heavy that is not itself decelerating.
			Enabled = false,

			-- cells taken off the contact face per step, across the piece's WHOLE
			-- cross section. a slice, not a sphere.
			--
			-- this is the part that took two attempts. a sphere bite takes a divot out
			-- of the middle of a wall's base and leaves it standing on the rest, so it
			-- never falls into its own gap and the crush stalls after one step.
			-- removing the entire layer is what actually shortens the piece.
			SliceThickness = 2,

			-- the valve for a piece large enough that six passes over it would be felt.
			MaxSliceCells = 40000,

			-- cells above which a slice culls whole chunks against the slab before
			-- touching any cell, instead of walking the record's cell table.
			--
			-- there IS a crossover and it is not near zero. culling visits a chunk's
			-- entire cell range, so a handful of surviving chunks is already thousands
			-- of probes -- on a 1,600 cell piece that is 8 chunks, 4,096 probes, and it
			-- comes out SLOWER than walking 1,600 cells directly. measured:
			--
			--    1,600 cells   0.145 ms walk   0.257 ms cull   0.6x  (worse)
			--    7,200 cells   0.641 ms walk   0.384 ms cull   1.7x
			--   19,200 cells   1.780 ms walk   0.566 ms cull   3.1x
			--   40,000 cells   3.662 ms walk   0.771 ms cull   4.7x
			--
			-- so both paths are kept and the size picks one. the win grows with piece
			-- size, which is exactly where it was needed.
			CullMinCells = 4000,

			-- the burst that rides each slice. quiet, because a crush is one continuous
			-- event and six sounds plus six camera shakes would be a mess.
			FxRadius = 5,

			Interval = 0.07,
			MaxSteps = 6,

			-- 2 -> 6. this was the reason a crush stopped at about 5% of a wall.
			--
			-- a step is gated on the piece falling back into the gap the last one left,
			-- so six steps need roughly 1.5s of falling even in the best case -- and a
			-- piece that BOUNCES spends most of the window travelling away from what it
			-- hit and back. skipped steps do not end the crush, but they do not stop the
			-- clock either, so the window closed after one or two slices.
			--
			-- this is a backstop now rather than a race. the intended exit is still the
			-- piece stopping driving into what it hit, or MaxTotalLoss.
			MaxTime = 6,

			-- 5 -> 1.5. speed still going INTO the contact, below which a step is
			-- SKIPPED rather than the crush ended.
			--
			-- 5 studs/s is a brisk fall, not a settle. a wall that has bounced, come back
			-- down and is now sinking under its own weight is exactly the piece that
			-- should still be eating itself, and it was being skipped.
			MinSpeed = 1.5,

			-- ceiling on what one whole crush may consume, measured against the piece
			-- at the moment it started
			MaxTotalLoss = 0.4,

			MaxPerFrame = 2,
		},
	},

	-- what a piece does between giving way and being loose. without this a bridge
	-- whose support fails at one end drops straight down, which is the single most
	-- unnatural thing the system does: it should pivot about what is still holding
	-- it, rotate into the fall, and tear free once it has swung far enough.
	--
	-- the hinge is real, a physics constraint at the section that failed, so the
	-- arc costs nothing to compute. what is faked is the stress: rather than
	-- measuring load on the joint, the piece tears free once it has rotated past
	-- BreakAngle. a bridge that has swung 35 degrees has torn its remaining end,
	-- and comparing two CFrames is free where measuring joint reaction is not.
	--
	-- MaxHold releases anything that has not rotated, because a piece that gives
	-- way and then rests on something below it would otherwise hang forever.
	--
	-- the size window exists because the solver is what actually swings this. too
	-- small and the pivot is invisible, too heavy and a constrained body of that
	-- mass jitters against its pin.
	Hinge = {
		Enabled = true,
		BreakAngle = math.rad(35),

		-- a bridge that pivots down onto the ground stops rotating well before it
		-- reaches BreakAngle. measured swinging to 27.8 degrees before it grounded
		-- out, so without this it hangs on the pin until MaxHold expires.
		MinSwing = math.rad(8),
		SettleSpin = 0.25,

		MaxHold = 4,
		MinCells = 200,
		MaxCells = 120000,

		-- the pin is its own anchored part on purpose. the obvious alternative is
		-- to attach to whatever world part is at the joint, and that silently
		-- breaks: render parts are destroyed and recreated whenever their chunk
		-- re-meshes, which takes the constraint with them.
		PinSize = 0.2,
	},

	-- how much a collapse topples toward its own heavy side rather than simply away
	-- from the carve that freed it. a piece whose mass sits off to one side should
	-- go that way, and pushing everything away from the shot is why things tended
	-- to fall away from the player instead of the way they were actually loaded.
	--
	-- the signal is free: BaseCFrame is already the centroid of the piece's cells,
	-- and the centre of its bounding box falls out of the same min and max the
	-- spawn already computes. the offset between the two IS the heavy side, with no
	-- extra pass and no physics query.
	CollapseHeavyBias = 0.65,

	-- push applied to a collapse, away from the carve that caused it. this is an
	-- impulse rather than a speed, so it is divided by the assembly's mass: a small
	-- fragment is thrown, a whole building only leans. that is the behaviour we
	-- want, and it falls out of the physics rather than needing special cases.
	CollapseImpulse = 9000,

	-- share of the push that points upward, so pieces lift clear instead of
	-- grinding into the ground on the first frame.
	CollapseLift = 0.3,

	-- ceiling on the resulting speed, studs per second. without it a single voxel
	-- with almost no mass leaves the map.
	MaxCollapseSpeed = 55,

	-- spin applied about the axis perpendicular to the push, radians per second at
	-- full speed. this is what makes a tall structure topple rather than slide.
	CollapseSpin = 1.6,

	-- floor on the spin fraction. spin otherwise scales with speed, which means a
	-- heavy building gets almost none precisely where a topple reads best, so it
	-- drops flat instead of tipping. this keeps a nudge on the heavy cases.
	MinCollapseSpin = 0.2,

	-- workspace folder fallen assemblies are parented to.
	DebrisFolder = "VoxelDebris",

	-- cells per chunk edge inside a fallen assembly. shooting a fallen piece
	-- re-meshes only the chunks the hit touched, same as the world does. smaller
	-- than the world's chunks because these bodies are smaller and a hit should
	-- touch as little of one as possible.
	DebrisChunkSize = 8,

	-- optional attribute naming one of the presets below, e.g. "Wood". a part
	-- without it keeps its own Color and Material, so a builder can just build.
	MaterialAttribute = "VoxelMaterial",
	DefaultMaterial = "Stone",

	-- rescuing parts the builder made thinner than a cell.
	--
	-- the solidity test is normally one question at the cell's centre: is this point
	-- inside your part. a part thinner than the spacing between those questions is
	-- therefore caught all or nothing -- measured on a toolbox house, 328 of 616
	-- parts produced no cells at all and simply vanished.
	--
	-- below Threshold a part is instead tested by whether its box OVERLAPS the cell
	-- at any point, which cannot miss. the part comes out one cell thick rather than
	-- its authored thickness, so it looks chunkier than designed -- but it is there.
	--
	-- ONLY sub-threshold parts get this, and that is the whole point. applied to
	-- everything it inflates properly built geometry by 40-80%, because it fills any
	-- cell the box merely grazes: a 3 stud BlueWall goes 4,680 -> 8,405 cells and a
	-- 2 stud slab always comes out 3 cells thick. a correct map has no parts under
	-- the threshold, so this costs it exactly nothing.
	--
	-- Threshold is in CELLS, not studs, so it tracks CellSize without needing to be
	-- rescaled. it sits at one cell because that is the vanishing boundary and the
	-- only thing this cures. raising it to 2 to steady the 1-2 stud wobble does not
	-- work: overlap turns a 1.5 stud part into 2-or-3 cells, still a coin flip, just
	-- shifted up. nothing fixes wobble except authoring in whole studs.
	ThinFill = {
		Enabled = true,
		Threshold = 1,
	},

	-- angled geometry that keeps its shape.
	--
	-- a part rotated off the world axes has to be sampled against a grid it does not
	-- line up with, and every face becomes a staircase. measured on a 40x20x3 wall:
	-- 6 parts axis aligned, 64 at 30 degrees, 72 at 45 -- so the stairstep and a 12x
	-- part count are the same problem wearing two faces.
	--
	-- such a part is instead voxelised in ITS OWN frame, where its faces ARE axis
	-- aligned, and rendered through its own transform. that is exactly what a debris
	-- record already is, so the machinery is not new: cells in creation space, a
	-- BaseCFrame, its own chunks, and CarveAt already transforming world carves into
	-- the record's local space.
	--
	-- NOTHING IS TAGGED. the rotation is the tag. a part whose faces still point down
	-- world axes -- any combination of 0, 90, 180, 270 -- goes into the shared world
	-- grid as before. anything else gets its own. a builder who rotates a wall 45
	-- degrees has already said everything the system needs to know.
	--
	-- MaxAligned is a guard rather than a tuning value. a map built to spec produces
	-- a handful of these; an imported marketplace model produces hundreds, and that is
	-- a broken import rather than an art direction. past the cap the rest fall back to
	-- the world grid and it is logged loudly.
	Aligned = {
		Enabled = true,
		MaxAligned = 64,

		-- how far out of square a part may be before it counts as angled. a rotation
		-- authored by hand lands on exact multiples; this only absorbs float error.
		Tolerance = 0.001,

		-- seconds after the last angled part appears before any of them may be judged
		-- unsupported.
		--
		-- they are built one at a time through the budgeted queue, so for a moment a
		-- structure made of angled parts is half there. an upper face of a hexagonal
		-- pipe has no world contact of its own and no neighbours yet -- the faces that
		-- hold it have not been built -- so it was found unsupported and dropped
		-- before its own structure existed. that is the pipe shedding its top and
		-- right sections.
		--
		-- only support checks wait. a part knocked loose by an actual collapse still
		-- falls immediately.
		SettleTime = 3,

		-- searches seeded when an angled part comes loose, spread across the world
		-- cells it was holding on to. they share a Grounded cache, so the first to
		-- reach the ground answers for the rest -- one per contact is hundreds of
		-- searches for a single event, and they crowd out the ones caused by damage.
		WakeSeeds = 12,
	},

	-- distinct colour and material combinations the palette will hold. every
	-- unique pair a map uses costs one entry; past this everything falls back to
	-- the default rather than growing without limit.
	MaxPaletteEntries = 4096,

	-- attribute marking a part as foundation: its cells anchor the world no matter
	-- how high they sit. a part with this name counts too, so a builder can drop in
	-- a slab called VoxelBasePlate and build on top of it.
	AnchorAttribute = "VoxelAnchor",
	AnchorPartName = "VoxelBasePlate",

	-- cells one source part may cover before it is skipped. this only exists to
	-- catch a part so large it was clearly a mistake.
	MaxCellsPerPart = 4000000,

	-- materials by name. Id is what the grid stores, 0 is always empty and must not
	-- be reused.
	--
	-- Variant is optional and names a MaterialVariant under MaterialService whose
	-- BaseMaterial matches Material. builder-authored parts carry their own variant
	-- through voxelisation without appearing here; this is only for the presets that
	-- the VoxelMaterial attribute selects. an unknown name renders as the plain base
	-- material with no error, so it is worth checking the spelling against the
	-- Material Manager.
	Materials = {
		Stone = { Id = 1, Color = Color3.fromRGB(146, 146, 146), Material = Enum.Material.Slate },
		Dirt = { Id = 2, Color = Color3.fromRGB(117, 84, 55), Material = Enum.Material.Ground },
		Grass = { Id = 3, Color = Color3.fromRGB(93, 152, 72), Material = Enum.Material.Grass },
		Wood = { Id = 4, Color = Color3.fromRGB(159, 111, 62), Material = Enum.Material.Wood },
		Brick = { Id = 5, Color = Color3.fromRGB(166, 78, 63), Material = Enum.Material.Brick },
		Sand = { Id = 6, Color = Color3.fromRGB(214, 191, 133), Material = Enum.Material.Sand },
	},
}

-- === BALANCE VARIANT OVERLAY ===
--
-- this file is the ENGINE. most of it decides how the game RUNS, and a wrong number
-- here costs a broken game rather than a bad economy -- so unlike GameCache it does
-- not open itself wholesale.
--
-- only the blocks listed below can be patched. a variant reaching for anything else
-- -- ChunkSize, RenderBudget, ConnectivityLimit, CellSize -- is refused and named in
-- the output. that is a property of the loader, not a rule somebody has to remember.
--
-- APPLIED BEFORE THE DERIVATION BELOW, deliberately. Toughness.ProbeReach,
-- Weapons.Slicer.MaxCells and Grab.MinCells are all tunable AND rescaled by
-- CellSize; patching after the rescale would leave a tuned value in the wrong unit.
-- it is a no-op at CellSize 1, which is exactly why it would go unnoticed.
local TUNABLE = {
	Weapons = true,
	Power = true,
	Scoring = true,
	Toughness = true,
	Leap = true,
	Grab = true,
	Flight = true,
	HeroFall = true,
	Shockwave = true,
}

require(script.Parent.Parent.Util.Variant).Apply(VoxelConfig, "VoxelConfig", TUNABLE)

-- === CELL SIZE DERIVATION ===
--
-- every value above that counts CELLS is authored for CellSize 1 and rescaled here,
-- so CellSize is genuinely a single dial. values in STUDS are untouched.
--
-- the lists are explicit rather than pattern-matched on purpose. getting one of
-- these wrong does not error -- it silently mis-tunes the system, and the symptom
-- turns up days later as "collapses feel wrong". an explicit list can be audited
-- against the config by eye; a clever rule cannot.
--
-- three exponents, and the difference matters:
--   LENGTH  a run of cells along one axis      x (1/CellSize)
--   AREA    a cross-section counted in cells   x (1/CellSize)^2
--   VOLUME  a count of cells in a solid        x (1/CellSize)^3
local perStud = 1 / VoxelConfig.CellSize

if perStud ~= 1 then
	local function rescale(list, power)
		local factor = perStud ^ power
		for _, entry in list do
			local holder, key = entry[1], entry[2]
			holder[key] = math.max(1, math.round(holder[key] * factor))
		end
	end

	local W = VoxelConfig.Weapons
	local F = VoxelConfig.Fracture

	-- runs of cells along an axis
	rescale({
		{ VoxelConfig, "ChunkSize" },
		{ VoxelConfig, "DebrisChunkSize" },
		{ VoxelConfig.Toughness, "ProbeReach" },
		{ F.Crush, "SliceThickness" },
	}, 1)

	-- cross-sections measured in cells
	rescale({
		{ VoxelConfig.Structure, "MaxSectionCells" },
	}, 2)

	-- counts of cells filling a volume.
	--
	-- WORK BUDGETS ARE DELIBERATELY ABSENT FROM THIS LIST. ConnectivityBudget,
	-- ConnectivityCarveBudget, ConnectivityStep and MaxResolveSeeds all look like
	-- cell counts and are not -- they are "how much may be done on one frame", and a
	-- frame is a frame whatever the grid resolution is. scaling them x8 told every
	-- carve to do eight times more work on its own frame, which is exactly what the
	-- budgets exist to prevent: measured at CellSize 0.5, a single radius-5 carve
	-- spent 49.82 ms of its 51.64 ms inside connectivity. leaving them fixed is what
	-- makes a finer grid cost more FRAMES rather than longer ones.
	rescale({
		{ VoxelConfig, "MaxDebrisCells" },
		{ VoxelConfig, "MaxDebrisVolume" },
		{ VoxelConfig, "MinRubbleCells" },
		{ VoxelConfig, "MinDebrisCells" },
		{ VoxelConfig, "MaxCellsPerPart" },
		{ VoxelConfig, "ConnectivityLimit" },
		{ VoxelConfig, "BacklogFilterMin" },
		{ W.Slicer, "MaxCells" },
		{ VoxelConfig.Grab, "MinCells" },
		{ VoxelConfig.Structure, "MaxLoadNodes" },
		{ F, "MinCells" },
		{ F, "MinPieceCells" },
		{ F.Transfer, "MaxImprintCells" },
		{ F.Crumble, "MinCells" },
		{ F.Crush, "MaxSliceCells" },
		{ VoxelConfig.Hinge, "MinCells" },
		{ VoxelConfig.Hinge, "MaxCells" },
	}, 3)

	-- ejecta is counted off the cube root of cells removed, so holding the burst size
	-- steady across cell sizes means dividing by that same cube root
	VoxelConfig.EjectaPerCell = VoxelConfig.EjectaPerCell / perStud
end

-- id -> material entry, built once so lookups during a rebuild are a plain index.
VoxelConfig.MaterialsById = {}
for name, entry in VoxelConfig.Materials do
	entry.Name = name
	VoxelConfig.MaterialsById[entry.Id] = entry
end

-- how far a weapon reaches for THIS character.
--
-- lives here rather than on either side because the server validates the hit
-- against the same number the client aimed with. two implementations would
-- disagree the moment the size bands are retuned, and the symptom is the worst
-- kind: punches that connect on the client and are silently refused by the
-- server, only for players far enough up the ladder to have grown.
--
-- the scale is READ OFF THE CHARACTER, not recomputed from the level. the server
-- writes it as an attribute when it resizes, attributes replicate server to
-- client, and so there is exactly one place the number is ever decided.
--
-- absent attribute means 1, which is also what an R6 rig and a character mid
-- spawn both get -- unscaled reach, never zero reach.
function VoxelConfig.ReachFor(weapon, character: Model?): number
	local range = weapon.Range or 0
	if not (weapon.ScalesWithSize and character) then
		return range
	end

	local scale = character:GetAttribute(VoxelConfig.Power.Size.Attribute)
	if type(scale) ~= "number" or scale <= 0 then
		return range
	end

	return range * scale
end

-- a hero's strike, in studs. the server carves this shape; nothing in it is a
-- physical part, because a part and the cells it is supposed to remove drift
-- apart the moment either one moves.
--
-- Diameter is the sphere. Depth is how far past the surface that sphere reaches,
-- so a depth equal to the radius is a hemisphere and a larger one is buried.
-- Travel drags that same sphere forward along the aim. Shape "Capsule" is the
-- travel centred on the contact instead of starting there, which is the old
-- crater and is kept so it still has somewhere to live.
--
-- Legacy is the punch that was already shipping: power, crits and the crater
-- profile. it is the debug button that puts the old hit back.
VoxelConfig.DefaultStrike = "Legacy"

VoxelConfig.Strikes = {
	Legacy = {
		Label = "Как сейчас",
		Order = 1,
		Legacy = true,
	},
	Sphere = {
		Label = "Сфера",
		Order = 2,
		Shape = "Sphere",
		Diameter = 6.5,
		Travel = 0,
		Depth = 3.25,
	},
	Wide = {
		Label = "Gojo",
		Hero = "Gojo",
		Order = 3,
		Shape = "Sphere",
		Diameter = 24,
		Travel = 0,
		Depth = 12,
		-- opens from this share of the diameter up to the full one. the depth scales
		-- with it, so the bite stays a hemisphere while it grows.
		Grow = 0.9,
		GrowFrom = 0.35,
		-- while this strike is selected, loose pieces are pushed off him.
		Shield = true,
		ShieldRadius = 12,
		ShieldSpeed = 42,
	},
	Forward = {
		Label = "Вперёд",
		Order = 4,
		Shape = "Sphere",
		Diameter = 6.5,
		Travel = 40,
		Depth = 3.25,
		SweepTime = 1.1,
	},
	Fan = {
		Label = "Веер",
		Order = 5,
		Shape = "Sphere",
		Diameter = 6.5,
		Travel = 20,
		Depth = 3.25,
		SweepTime = 1.1,
		-- how many rays, and the full angle between the outer two, in degrees.
		-- the length is half of Forward. the rays leave the same point and spread
		-- left and right of the aim.
		Fan = 5,
		FanSpread = 80,
	},
	Deep = {
		Label = "Глубже",
		Order = 6,
		Shape = "Sphere",
		Diameter = 6.5,
		Travel = 0,
		Depth = 8,
	},
	Capsule = {
		Label = "Капсула",
		Order = 7,
		Shape = "Capsule",
		Diameter = 6.5,
		Travel = 8,
		Depth = 3.25,
	},
	Holes = {
		Label = "Дыры",
		Order = 8,
		-- scattered around the player, not along the aim. each one grows to the
		-- same diameter as Sphere.
		Holes = 10,
		HoleRadius = 6.5,
		HoleAbove = 6,
		HoleBelow = 1.5,
		Diameter = 6.5,
		Grow = 0.9,
		GrowFrom = 0.18,
	},
	BlackHole = {
		Label = "Чёрная дыра",
		Order = 9,
		BlackHole = true,
		-- the void and the carve are the same sphere. height is where its centre
		-- sits above the root; the diameter is what it actually removes.
		Height = 12,
		CoreDiameter = 32,
		CarveTime = 1.2,
		Duration = 8,
		PullSpeed = 16,
		PullRadius = 42,
		Eat = 8,
	},
	Tanjiro = {
		Label = "Тандзиро",
		Blurb = "кольцо и сфера",
		Tier = "Старт",
		Order = 10,
		Cast = "Ring",
		RingCount = 12,
		RingRadius = 8,
		Height = -2.2,
		Diameter = 6,
		AuraDiameter = 11,
		AuraHeight = 1,
		Duration = 0.8,
		Color = { 230, 90, 40 },
	},
	Deku = {
		Label = "Деку",
		Blurb = "волна в землю",
		Tier = "Старт",
		Order = 11,
		Cast = "Wave",
		WaveRadius = 18,
		RingCount = 8,
		Diameter = 5,
		Duration = 0.5,
		Color = { 70, 190, 90 },
	},
	Zoro = {
		Label = "Зоро",
		Blurb = "высокие разрезы",
		Tier = "Старт",
		Order = 12,
		Cast = "Parallel",
		Parallel = 3,
		ParallelGap = 7,
		Layers = 4,
		LayerGap = 4,
		Diameter = 4.8,
		Travel = 34,
		Depth = 2,
		Duration = 0.9,
		Color = { 40, 170, 90 },
	},
	Naruto = {
		Label = "Наруто",
		Blurb = "сверло и клоны",
		Tier = "Старт",
		Order = 13,
		Cast = "Drill",
		Clones = 2,
		CloneGap = 6,
		Diameter = 5,
		Travel = 16,
		Duration = 0.85,
		Color = { 255, 160, 40 },
	},
	Denji = {
		Label = "Дэндзи",
		Blurb = "держи — пилит",
		Tier = "Старт",
		Order = 14,
		Hold = true,
		HoldStyle = "Dash",
		Diameter = 5.5,
		Dash = 52,
		Color = { 190, 50, 40 },
	},
	Killua = {
		Label = "Киллуа",
		Blurb = "три вспышки",
		Tier = "Старт",
		Order = 15,
		Cast = "Chain",
		Chain = 3,
		Diameter = 8,
		Travel = 22,
		Duration = 0.55,
		Color = { 120, 210, 255 },
	},
	Sasuke = {
		Label = "Саске",
		Blurb = "сфера из земли",
		Tier = "Средние",
		Order = 16,
		Cast = "Bloom",
		Diameter = 11,
		GrowFrom = 0.4,
		Duration = 0.8,
		Color = { 90, 140, 255 },
	},
	Luffy = {
		Label = "Луффи",
		Blurb = "хватает и бьёт",
		Tier = "Средние",
		Order = 17,
		Cast = "Slam",
		Diameter = 7,
		SlamDiameter = 26,
		Duration = 2.6,
		Color = { 220, 60, 60 },
	},
	Ichigo = {
		Label = "Ичиго",
		Blurb = "полумесяц",
		Tier = "Средние",
		Order = 18,
		Cast = "Crescent",
		Crescent = 6,
		Width = 22,
		Bow = 3,
		Diameter = 4.5,
		Travel = 28,
		Duration = 0.6,
		Color = { 170, 20, 30 },
	},
	Levi = {
		Label = "Леви",
		Blurb = "сфера Годжо",
		Tier = "Средние",
		Order = 19,
		Shape = "Sphere",
		Diameter = 24,
		Travel = 0,
		Depth = 12,
		Grow = 0.9,
		GrowFrom = 0.35,
		Shield = true,
		ShieldRadius = 12,
		ShieldSpeed = 42,
		Color = { 170, 120, 255 },
	},
	Itachi = {
		Label = "Итачи",
		Blurb = "доедает",
		Tier = "Средние",
		Order = 20,
		Cast = "Linger",
		Diameter = 16,
		GrowFrom = 0.35,
		Duration = 2.2,
		Color = { 50, 0, 40 },
	},
	Vegeta = {
		Label = "Вегета",
		Blurb = "большой веер",
		Tier = "Средние",
		Order = 21,
		Charge = true,
		ChargeTime = 1.4,
		Shape = "Sphere",
		Diameter = 8,
		Travel = 24,
		Depth = 4,
		SweepTime = 1.1,
		Fan = 5,
		FanSpread = 80,
		Color = { 70, 140, 255 },
	},
	Goku = {
		Label = "Гоку",
		Blurb = "столб вперёд",
		Tier = "Легенды",
		Order = 22,
		Hold = true,
		HoldStyle = "Beam",
		Diameter = 8,
		Travel = 70,
		Step = 9,
		Layers = 3,
		LayerGap = 3.5,
		Color = { 80, 170, 255 },
	},
	Sukuna = {
		Label = "Сукуна",
		Blurb = "сетка едет",
		Tier = "Легенды",
		Order = 23,
		Cast = "Grid",
		GridCols = 5,
		GridRows = 3,
		GridDistance = 3,
		GridHeight = 16,
		GridRadius = 2.6,
		Width = 28,
		ArrowDiameter = 10,
		ArrowTravel = 34,
		Travel = 30,
		Duration = 1.15,
		Color = { 140, 20, 30 },
	},
	Saitama = {
		Label = "Сайтама",
		Blurb = "растёт",
		Tier = "Легенды",
		Order = 24,
		Cast = "Surge",
		Diameter = 32,
		GrowFrom = 0.08,
		Travel = 70,
		Duration = 2.6,
		Cooldown = 4,
		Color = { 255, 210, 70 },
	},
	Eren = {
		Label = "Эрен",
		Blurb = "стопа",
		Tier = "Легенды",
		Order = 25,
		Cast = "Stamp",
		StampRadius = 16,
		BiteDiameter = 24,
		Duration = 1.5,
		Color = { 150, 90, 55 },
	},
	Jinwoo = {
		Label = "Джин-Ву",
		Blurb = "клоны кружат",
		Tier = "Легенды",
		Order = 26,
		Cast = "Pillars",
		RingCount = 8,
		RingRadius = 13,
		PillarHeight = 18,
		Spins = 1,
		Diameter = 7,
		Duration = 3.2,
		Color = { 80, 40, 130 },
	},
}

-- half the voids sit above the shoulders, half below the waist, on two rings
-- so a lower one is never directly under an upper one or under the player.
function VoxelConfig.HolePoints(origin: Vector3, strike): { Vector3 }
	local count = strike.Holes or 10
	local ring = strike.HoleRadius or 6.5
	local above = strike.HoleAbove or 6
	local below = strike.HoleBelow or 1.5
	local points = table.create(count)
	local upperCount = math.ceil(count / 2)
	local lowerCount = count - upperCount

	for index = 1, count do
		local upper = index <= upperCount
		local slot = if upper then index else index - upperCount
		local group = if upper then upperCount else lowerCount
		local angle = (slot - 1) / math.max(group, 1) * math.pi * 2
		if not upper then
			angle += math.pi / math.max(group, 1)
		end
		local y = if upper then above else -below
		points[index] = origin + Vector3.new(math.cos(angle) * ring, y, math.sin(angle) * ring)
	end

	return points
end

-- a band around the caster, low enough to take the footing out from under a wall.
-- the middle stays solid so the player is not standing in the cut.
function VoxelConfig.StrikePose(contact: Vector3, heading: Vector3, strike): (Vector3, number, Vector3?)
	local radius = math.clamp((strike.Diameter or 1) * 0.5, 0.25, VoxelConfig.MaxCarveRadius)
	local depth = math.clamp(strike.Depth or 0, 0, VoxelConfig.MaxCarveRadius)
	-- travel is a length, not a radius, so the carve cap on a sphere does not apply.
	-- 40 studs of Gojo's lane has to fit; a radius that large still cannot.
	local forward = math.clamp(strike.Travel or 0, 0, strike.MaxTravel or 80)

	local center = contact + heading * (depth - radius)
	local sweep = nil
	if forward > 0 then
		sweep = heading * forward
		if strike.Shape == "Capsule" then
			center -= sweep * 0.5
		end
	end

	return center, radius, sweep
end

-- one heading, or a fan of them. the spread is around the aim, so looking up
-- still throws the rays left and right of where the punch is pointed.
function VoxelConfig.StrikeHeadings(heading: Vector3, strike): { Vector3 }
	local count = math.floor(strike.Fan or 1)
	if count < 2 then
		return { heading }
	end

	local spread = math.rad(strike.FanSpread or 80)
	local basis = CFrame.lookAt(Vector3.zero, heading)
	local rays = table.create(count)
	for index = 1, count do
		local across = (index - 1) / (count - 1) * 2 - 1
		rays[index] = (basis * CFrame.Angles(0, across * spread * 0.5, 0)).LookVector
	end
	return rays
end

function VoxelConfig.ChargedStrike(strike, power: number)
	local scaled = table.clone(strike)
	scaled.Charge = nil
	local p = math.clamp(power, 0.15, 1)
	scaled.Diameter = (strike.Diameter or 6) * (0.8 + 0.55 * p)
	scaled.FanSpread = (strike.FanSpread or 80) * (0.9 + 0.4 * p)
	scaled.Travel = (strike.Travel or 20) * (0.85 + 0.45 * p)
	return scaled
end

local function flatHeading(heading: Vector3): Vector3
	local flat = Vector3.new(heading.X, 0, heading.Z)
	if flat.Magnitude < 0.05 then
		return Vector3.zAxis
	end
	return flat.Unit
end

local function rightOf(heading: Vector3): Vector3
	return CFrame.lookAt(Vector3.zero, heading).RightVector
end

function VoxelConfig.PillarBase(origin: Vector3, strike, index: number, alpha: number): (Vector3, number)
	local count = strike.RingCount or 8
	local ring = strike.RingRadius or 13
	local angle = (index - 1) / count * math.pi * 2 + alpha * math.pi * 2 * (strike.Spins or 1)
	return origin + Vector3.new(math.cos(angle) * ring, -2.2, math.sin(angle) * ring), angle
end

-- spheres for one slice of a cast strike. previous is the last alpha already
-- carved; nil means this is the first sample. old strikes do not come through here.
function VoxelConfig.StrikeCast(strike, alpha: number, previous: number?, origin: Vector3, heading: Vector3, contact: Vector3)
	local kind = strike.Cast
	local from = previous or 0
	if alpha < from then
		return {}
	end

	local hits = {}
	local radius = (strike.Diameter or 4) * 0.5
	local function add(at: Vector3, rad: number?, sweep: Vector3?)
		table.insert(hits, { At = at, Radius = rad or radius, Sweep = sweep })
	end

	if kind == "Ring" then
		if not previous then
			local count = strike.RingCount or 12
			local ring = strike.RingRadius or 8
			local y = strike.Height or 1
			for index = 1, count do
				local angle = (index - 1) / count * math.pi * 2
				add(origin + Vector3.new(math.cos(angle) * ring, y, math.sin(angle) * ring))
			end
		end
		if strike.AuraDiameter then
			local startAt = 0.3
			local grown = startAt + (1 - startAt) * alpha
			add(origin + Vector3.yAxis * (strike.AuraHeight or 1), strike.AuraDiameter * 0.5 * grown)
		end
		return hits
	end

	if kind == "Wave" then
		local reach = (strike.WaveRadius or 16) * math.max(alpha, 0.12)
		local count = strike.RingCount or 8
		local y = math.min(contact.Y, origin.Y - 2)
		for index = 1, count do
			local angle = (index - 1) / count * math.pi * 2 + alpha * 2
			add(Vector3.new(contact.X + math.cos(angle) * reach, y, contact.Z + math.sin(angle) * reach))
		end
		return hits
	end

	if kind == "Parallel" or kind == "Tunnel" or kind == "Line" then
		local count = if kind == "Parallel" then (strike.Parallel or 3) else 1
		local gap = strike.ParallelGap or 5
		local travel = strike.Travel or 30
		local depth = strike.Depth or radius
		local layers = strike.Layers or 1
		local layerGap = strike.LayerGap or 4
		local right = rightOf(heading)
		local base = contact + heading * math.max(depth - radius, 0)
		for index = 1, count do
			local across = (index - (count + 1) * 0.5) * gap
			for layer = 1, layers do
				local lift = (layer - (layers + 1) * 0.5) * layerGap
				local start = base + right * across + Vector3.yAxis * lift
				local a = start + heading * travel * from
				local b = start + heading * travel * alpha
				local delta = b - a
				add(a, radius, if delta.Magnitude > 0.05 then delta else nil)
			end
		end
		return hits
	end

	if kind == "Drill" then
		local travel = strike.Travel or 16
		local a = contact + heading * travel * from
		local b = contact + heading * travel * alpha
		local delta = b - a
		add(a, radius, if delta.Magnitude > 0.05 then delta else nil)

		local clones = strike.Clones or 2
		local gap = strike.CloneGap or 6
		local right = rightOf(heading)
		local cloneTravel = travel * 0.65
		local cloneFrom = math.clamp((from - 0.2) / 0.8, 0, 1)
		local cloneTo = math.clamp((alpha - 0.2) / 0.8, 0, 1)
		if cloneTo > cloneFrom then
			for index = 1, clones do
				local side = if index % 2 == 1 then 1 else -1
				local lane = math.ceil(index / 2)
				local start = contact + right * side * gap * lane + heading * 2
				local ca = start + heading * cloneTravel * cloneFrom
				local cb = start + heading * cloneTravel * cloneTo
				local cd = cb - ca
				add(ca, radius * 0.85, if cd.Magnitude > 0.05 then cd else nil)
			end
		end
		return hits
	end

	if kind == "Chain" then
		local count = strike.Chain or 6
		local travel = strike.Travel or 22
		local first = if previous then math.floor(from * count) + 1 else 1
		local last = math.max(first, math.ceil(alpha * count))
		for index = first, math.min(last, count) do
			local t = (index - 0.5) / count
			add(contact + heading * travel * t)
		end
		return hits
	end

	if kind == "Crescent" then
		local count = strike.Crescent or 6
		local width = strike.Width or 22
		local travel = strike.Travel or 26
		local flat = flatHeading(heading)
		local right = rightOf(flat)
		for index = 1, count do
			local across = if count == 1 then 0 else (index - 1) / (count - 1) * 2 - 1
			local bow = (1 - across * across) * (strike.Bow or 3)
			local start = contact + right * across * width * 0.5 + flat * bow
			local a = start + flat * travel * from
			local b = start + flat * travel * alpha
			local delta = b - a
			add(a, radius, if delta.Magnitude > 0.05 then delta else nil)
		end
		return hits
	end

	if kind == "Arc" then
		local flat = flatHeading(heading)
		local reach = strike.Travel or 20
		local rise = strike.ArcHeight or 14
		local function point(t: number): Vector3
			return origin + flat * (t * reach) + Vector3.yAxis * (math.sin(t * math.pi * 0.85) * rise - 1.5)
		end
		local a = point(from)
		local b = point(math.max(alpha, from + 0.001))
		local delta = b - a
		add(a, radius, if delta.Magnitude > 0.05 then delta else nil)
		return hits
	end

	if kind == "Bloom" then
		local y = math.min(contact.Y, origin.Y - 2.2)
		local startAt = strike.GrowFrom or 0.4
		local grown = startAt + (1 - startAt) * alpha
		local rad = radius * grown
		add(Vector3.new(contact.X, y, contact.Z) + Vector3.yAxis * (rad * 0.35), rad)
		return hits
	end

	if kind == "Linger" then
		local startAt = strike.GrowFrom or 0.45
		local grown = startAt + (1 - startAt) * alpha
		add(contact, radius * grown)
		return hits
	end

	if kind == "Grid" then
		local flat = flatHeading(heading)
		local right = rightOf(flat)
		local travel = strike.Travel or 30
		local cols = strike.GridCols or 5
		local rows = strike.GridRows or 3
		local w = strike.Width or 28
		local h = strike.GridHeight or 16
		local thin = strike.GridRadius or 2.6
		local plane = contact + flat * (strike.GridDistance or 3)
		for col = 1, cols do
			local x = (col - (cols + 1) * 0.5) * (w / math.max(cols - 1, 1))
			for row = 1, rows do
				local y = (row - (rows + 1) * 0.5) * (h / math.max(rows - 1, 1))
				local start = plane + right * x + Vector3.yAxis * y
				local a = start + flat * travel * from
				local b = start + flat * travel * alpha
				local delta = b - a
				add(a, thin, if delta.Magnitude > 0.05 then delta else nil)
			end
		end
		if (previous or 0) < 0.72 and alpha >= 0.72 then
			add(contact, (strike.ArrowDiameter or 10) * 0.5, flat * (strike.ArrowTravel or travel))
		end
		return hits
	end

	if kind == "Stamp" then
		if (previous or 0) < 0.62 and alpha >= 0.62 then
			local bite = math.min((strike.BiteDiameter or 24) * 0.5, VoxelConfig.MaxCarveRadius)
			local ground = Vector3.new(contact.X, math.min(contact.Y, origin.Y - 2), contact.Z)
			local reach = strike.StampRadius or 16
			add(ground, bite)
			for index = 1, 6 do
				local angle = (index - 1) / 6 * math.pi * 2
				add(ground + Vector3.new(math.cos(angle) * reach, -1, math.sin(angle) * reach), bite)
			end
		end
		return hits
	end

	if kind == "Pillars" then
		local count = strike.RingCount or 8
		local height = strike.PillarHeight or 18
		local grow = math.clamp(alpha / 0.4, 0, 1)
		for index = 1, count do
			local base = VoxelConfig.PillarBase(origin, strike, index, alpha)
			local rad = radius * (0.55 + 0.45 * grow)
			local rise = height * grow
			add(base + Vector3.yAxis * -1.2, rad * 1.55)
			add(base + Vector3.yAxis * math.max(rise * 0.65, 1.2), rad)
		end
		return hits
	end

	if kind == "Slam" then
		local grown = 0.35 + 0.65 * math.clamp(alpha / 0.5, 0, 1)
		add(contact, radius * grown)
		if alpha >= 0.72 then
			local slamT = math.clamp((alpha - 0.72) / 0.28, 0, 1)
			local bite = math.min((strike.SlamDiameter or 18) * 0.5, VoxelConfig.MaxCarveRadius) * (0.35 + 0.65 * slamT)
			local ground = Vector3.new(contact.X, origin.Y - 2.5, contact.Z)
			local reach = (strike.SlamSpread or 12) * slamT
			add(ground, math.max(bite * 0.5, 1.5))
			if reach > 3 then
				for index = 1, 6 do
					local angle = (index - 1) / 6 * math.pi * 2
					add(ground + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach), math.max(bite * 0.4, 1.5))
				end
			end
		end
		return hits
	end

	if kind == "Surge" then
		local full = math.min((strike.Diameter or 32) * 0.5, VoxelConfig.MaxCarveRadius)
		local small = strike.GrowFrom or 0.08
		local flat = flatHeading(heading)
		local travel = strike.Travel or 70
		local at = contact + Vector3.yAxis * 2 + flat * travel * alpha
		add(at, full * (small + (1 - small) * alpha))
		return hits
	end

	return hits
end

return VoxelConfig
