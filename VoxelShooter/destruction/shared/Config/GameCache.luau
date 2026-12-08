-- every number this GAME is tuned by. one place to retune it...
-- 
-- the split from VoxelConfig is the whole point of this file, and the test is one
-- question: would this number still exist if the game were not about superheroes?
--
-- chunk size, render budget, crater compensation, ejecta caps, connectivity limits
-- are all yes -- they belong to the destruction engine and live in VoxelConfig.
-- cash rates, rebirth, upgrade tracks, punching bags and lobby layout are all no,
-- and they live here.
--
-- the rule that keeps that split worth having: NOTHING under Server/Voxel and
-- nothing in the carve path ever requires this file. game numbers reach the engine
-- as arguments, or through a mapping module, never by a require reaching downward.
--
-- the point of the direction is BLAST RADIUS. every number in here decides how the
-- game plays, so a wrong one costs a bad economy. VoxelConfig holds numbers that
-- decide how the game runs, where a wrong one costs a broken game. keeping them in
-- separate files is what makes it safe to hand this one to somebody else.
--
-- other config modules never hold numbers of their own. they either map this into
-- the shape a service wants, or forward a section verbatim. services require those,
-- so a number can move without a service being touched.

local GameCache = {
	Announcements = {
		Enabled = true,
		Scope = "Global",
		Topic = "SuperheroDestructionAnnounce",
		DedupeSeconds = 2.5,
		Purchase = "🛒 {player} just bought {item}!",
	},
	DailyLogin = {
		Enabled = true,
		-- eligibility runs from the first visit, then from each successful claim
		IntervalSeconds = 24 * 60 * 60,
		-- time after eligibility before an existing streak resets
		GraceSeconds = 24 * 60 * 60,
		DurationSeconds = 15 * 60,
		-- percentage points per claimed day; these remain provisional balance
		EarlyDays = 7,
		EarlyBonusPercent = 25,
		LaterBonusPercent = 15,
		PopupDelay = 3,
		TickSeconds = 1,
		TopbarIcon = "rbxassetid://92997935679068",
		TopbarOrder = 4,
		TopbarCaption = "Login Bonus",
		Panel = "LoginStreak",
		BoostRow = "DailyLoginBoost",
		BillboardTemplate = "DailyStreaksTemplate",
		ClaimSound = "DailyLoginClaim",
		ClaimSwell = 1.045,
		SwellSeconds = 0.65,
		StreakPunch = 1.25,
		ClaimCloseDelay = 0.7,
	},

	-- where profiles are saved. bumping Version starts every player from a brand
	-- new profile, so it is a wipe, not a migration -- reach for Shared/Data/
	-- Migrations first and only bump this when the old data is genuinely worthless
	DataStore = {
		Name = "SuperheroDestruction",
		Version = 1,
	},

	-- what destruction is worth.
	--
	-- the voxel system reports what came out of the world -- how many cells, of
	-- which material -- and stops there. it has no idea what a cell is worth,
	-- deliberately: that is the seam that lets the same engine sit under a game
	-- with a completely different economy.
	--
	-- VoxelConfig.Scoring owns the per material weighting. these turn the score it
	-- produces into this game's two currencies.
	Economy = {
		-- cash and strength per point of score. strength is the slower of the two
		-- on purpose: cash buys upgrades within a rebirth, strength is the number
		-- that carries the power curve
		CashPerScore = 0.2,
		StrengthPerScore = 0.15,

		-- server wide multipliers. set CashMultiplier to 2 for a double cash
		-- weekend and put it back afterwards; nothing else has to change
		CashMultiplier = 1,
		StrengthMultiplier = 1,

		-- the smallest award worth showing. anything under this is still banked,
		-- it just does not spawn a floating number, or a wide carve buries the
		-- screen in +1s
		MinFloatingText = 5,
	},

	-- the pickups that fly out of a carve and into the player.
	--
	-- they exist because the numbers used to change silently in a corner. the
	-- destruction is the loudest thing on screen and the reward for it was the
	-- quietest, so the two never connected.
	--
	-- OWNER ONLY, per the effects rule -- the request goes to the player who earned
	-- it and nobody else. eight players lasering with everyone's pickups visible is
	-- noise, and it costs the one thing a pickup is for: this is YOURS.
	Rewards = {
		Enabled = true,

		-- AWARDS ARE COALESCED BEFORE ANY OF THIS.
		--
		-- Award fires per carve and the laser carves continuously, so one pickup per
		-- award is hundreds of parts a second per player. awards are banked for this
		-- long and then spawned as one burst.
		--
		-- it also reads better batched: the burst size becomes a signal of how big
		-- the hit was, which per-award spawning cannot express at all.
		BatchWindow = 0.15,

		-- how many pickups a burst is worth, by the SIZE of the batch rather than
		-- how many awards went into it. everything between scales on a log so the
		-- top end cannot run away.
		--
		-- this is a BUDGET, not a spawn count. the ejecta decides how many of it
		-- actually come out and where -- see EjectaShare.
		MinPickups = 2,
		MaxPickups = 14,
		-- score at which a burst earns its second pickup, doubling per pickup after
		-- -- so 5 pickups needs sixteen times the score of 2, not five times
		ScalePerPickup = 25,

		-- PICKUPS RIDE THE EJECTA.
		--
		-- they come out of the same burst, from the same point, at this share of the
		-- fragment count -- so a punch throws rubble and half as many pickups with
		-- it, and the two read as one event rather than as a reward arriving after
		-- the fact.
		--
		-- the ejecta already carries the material colour, which is why the pickups
		-- do not: the rubble says what was hit, the icon says what was earned, and
		-- tinting both says neither clearly.
		EjectaShare = 0.5,

		-- a carve too small to throw ejecta still pays. anything left in the budget
		-- this long after the award spawns at the player instead, so a chip of a hit
		-- is quieter but never silent.
		FallbackDelay = 0.2,

		-- under this a burst pays out silently. chip damage from a glancing laser
		-- should not litter the screen
		MinScore = 3,

		-- the ceiling on live pickups for one player. past it the oldest are
		-- collected early rather than new ones being dropped -- a missing pickup is
		-- invisible, a pickup that never arrives is a bug the player can see
		MaxLive = 90,

		-- THE COLLECT SOUND CLIMBS.
		--
		-- consecutive pickups each play a step higher, which is what turns a stream
		-- of collections into one rising phrase instead of the same click fourteen
		-- times. it is the oldest trick in the genre and it works because the ear
		-- hears a ladder as a single event with a shape.
		Pitch = {
			-- a RATIO per step, not an addition. pitch is logarithmic, so adding a
			-- fixed amount makes every step sound smaller than the one before it and
			-- the ladder flattens out as it climbs.
			--
			-- 1.03 is about half a semitone. it was a full one, which climbed far too
			-- fast under a laser: that floods nodes, and a semitone each meant the
			-- ceiling arrived in well under a second and everything after it was
			-- flat.
			Step = 1.03,

			-- the ceiling, in steps. THE LIMIT, and it tops out at x1.60 rather than
			-- the octave it used to -- high enough to read as a climb, low enough
			-- that a long burst does not run the sample up into a squeak.
			--
			-- MORE steps than before despite the lower ceiling, which is the point:
			-- the climb is longer and gentler rather than short and steep.
			Steps = 16,

			-- the smallest gap between two AUDIBLE notes. a flood arrives faster than
			-- a note can register as a note, so one plays per window and the pickups
			-- in between collect silently.
			--
			-- it gates the STEP as well as the sound, so the ladder stays contiguous
			-- -- every note heard is one step above the last one heard. advancing the
			-- streak on silent pickups instead would make the audible notes jump in
			-- twos and threes, which sounds like the ladder is broken rather than
			-- like it is being thinned.
			-- 0.07 was above GatherStagger and silenced roughly every other pickup,
			-- which thinned the flood back into something sparse. this sits just
			-- under it: a burst plays every note, and what it still catches is two
			-- landing in the same frame -- the case where the second is not a note
			-- at all, only a doubled transient that sounds like a click.
			MinGap = 0.035,

			-- seconds without a collection before the ladder drops back to the
			-- bottom. comfortably longer than GatherStagger so one burst climbs as a
			-- phrase, comfortably shorter than a walk to the next building so a
			-- fresh engagement opens low
			Reset = 0.6,
		},

		-- voices on the collect sound. a burst arrives faster than the sample ends,
		-- so too few and the ladder eats its own notes -- each step has to still be
		-- audible when the next one starts or there is no phrase to hear
		CollectVoices = 10,

		-- TWO SOUNDS, ONE FOR EACH HALF OF THE JOURNEY.
		--
		-- the landing note is the pickup touching the player, in the world. the
		-- collect note above is the number moving, on the screen, a second later.
		-- they were one sound doing both jobs badly -- it fired at the landing and
		-- announced a value that had not changed yet.
		--
		-- the landing wants to be the quieter of the two and it wants to stay out of
		-- the ladder's way: a soft tick under a rising phrase reads as texture, a
		-- second melody on top of it reads as noise. keep the sample short and dry.
		LandVoices = 6,

		-- and debounced harder than the collect note, because this one fires per
		-- pickup with no ladder thinning it -- a burst is up to fourteen landings
		LandGap = 0.06,

		-- ONE AUTHORED BODY PER CURRENCY, in ReplicatedStorage.VFX, found by name at
		-- any depth.
		--
		-- these were one shared body with the icon written on at spawn, which meant
		-- everything else about a pickup had to be identical too -- the same size,
		-- the same text colour, the same trail. two templates puts all of it back in
		-- the explorer: cash and power can differ in every respect an artist cares
		-- about, and nothing here has to learn about it.
		--
		-- a burst carries BOTH, alternating, because one carve pays both currencies
		-- from the same score. showing only one would make half the payment
		-- invisible, and showing them in separate bursts would imply they came from
		-- separate hits.
		--
		-- each template may carry its own Trail; one that does not falls back to the
		-- shared Trail named below. both need TrailA and TrailB attachments, whose
		-- SPACING is the ribbon width.
		Templates = {
			Cash = "RewardPickupCash",
			Power = "RewardPickupPower",
		},

		-- what goes in front of the number on each. currency is read from the symbol
		-- as much as from the icon, and the icon is small at a distance.
		Prefix = {
			Cash = "$",
			Power = "+",
		},

		-- AND THE SECOND LEG, ON THE SCREEN.
		--
		-- reaching the player is only half of it. a pickup that lands on the chest and
		-- vanishes still leaves the number in the corner changing on its own, which is
		-- the disconnect this whole system exists to close -- it just moves it later.
		--
		-- so the icon pops back out INSIDE THE GUI and flies to the readout it belongs
		-- to: cash to the cash counter, strength to the strength total. the number
		-- changes when something visibly arrives at it.
		-- three phases, and the middle one is the whole reason this exists.
		--
		-- POP out of the body, HANG long enough to be read, then SHOOT to the readout.
		-- a straight flight is over before the eye has found it, so the amount may as
		-- well not be written on it -- the hang is what turns the icon from decoration
		-- into a figure the player actually takes in.
		--
		-- the shoot is deliberately the shortest of the three: once it has been read
		-- there is nothing left to look at, and a slow arrival just delays the number
		-- changing.
		Flight = {
			Pop = 0.22,

			-- EVERY DISTANCE HERE IS A SHARE OF VIEWPORT HEIGHT, never pixels.
			--
			-- height rather than width because viewports vary far more in width: a
			-- desktop and a phone in landscape share a height budget much more
			-- closely, so measuring against it keeps the throw the same physical
			-- gesture on both. the template is sized off height for the same reason.
			--
			-- as pixels this was 145 -- a fifth of a desktop screen and well over a
			-- third of a phone's, which on a phone threw the icons clean off the edge.

			-- thrown well clear of the character before it hangs. it used to stop
			-- barely off the body, so the readable pause happened directly over the
			-- player and over whatever they were punching -- the icons were doing
			-- their job and blocking the thing they were rewarding.
			--
			-- SIDEWAYS AND VERTICAL ARE SEPARATE, and that is the point of two numbers
			-- rather than one distance along a diagonal. the sideways clearance is
			-- about not covering the character; the vertical offset is about pointing
			-- at the right bar. pushing them together means widening the gap also
			-- shoves cash up into the top bar and strength down into the bottom one,
			-- so the two have to move independently.
			--
			-- sideways lives on each LANE below, because the two are not symmetrical:
			-- strength has further to go before it is clear of the character and of
			-- the buttons stacked down the left, so it is thrown wider than cash.
			PopLift = 0.14,

			-- and it CURVES out rather than sliding out straight, so the path away
			-- from the body reads as a throw. a share of the distance, so it bows
			-- proportionally however far the kick goes.
			PopArc = 0.35,

			-- EACH CURRENCY GETS ITS OWN LANE, and it is always the same one.
			--
			-- the throw used to pick a side at random, which made every burst a
			-- different shape -- readable one at a time, unreadable as a habit. a
			-- fixed lane per currency means the eye learns where to look: cash is
			-- always the right, strength is always the left, and a glance at one side
			-- answers one question without reading anything.
			--
			-- Rise is which way it drifts during the hang, and it points at the
			-- READOUT rather than just looking pleasant. cash climbs because map
			-- earnings is on the top bar; strength sinks because the strength total is
			-- on the bottom one. by the time each shoots off it is already travelling
			-- the way it needs to go, so the flight reads as one continuous move
			-- instead of a drift and then a correction.
			-- Spin is which way round the ring each new icon is placed. clockwise for
			-- cash, counter clockwise for strength -- opposite directions so the two
			-- lanes never read as the same motion mirrored.
			-- Out is how far to the side that lane throws, and it is per lane on
			-- purpose. strength is thrown wider than cash: it has the whole left
			-- column of buttons to clear where cash only has open sky.
			--
			-- EVERY NUMBER IN THIS BLOCK IS A SHARE OF VIEWPORT HEIGHT, including the
			-- sideways ones. height for both axes, so a ring stays a ring rather than
			-- an ellipse that stretches with the window -- scale X and scale Y measure
			-- against different edges, and treating them as interchangeable is what
			-- turns a circle into an oval on a wide screen.
			Lanes = {
				Cash = { Side = 1, Rise = 1, Spin = 1, Out = 0.44 },
				Power = { Side = -1, Rise = -1, Spin = -1, Out = 0.61 },
			},

			-- and the whole ring is kept ON SCREEN regardless.
			--
			-- the throw is measured from the CHARACTER, who is not reliably in the
			-- middle of the view -- the shoulder offset pushes them off centre, and
			-- flying or standing near an edge moves them further. at these distances a
			-- fixed push is enough to put a ring off the side of a phone entirely, and
			-- an icon that is never seen is worse than one thrown a little short.
			--
			-- the margin has to clear the ring's own radius plus half an icon, or the
			-- centre sits inside the screen while the icons on the outside of the ring
			-- hang past the edge.
			EdgeMargin = 0.17,

			-- EACH LANE STACKS ITS ICONS AROUND A RING RATHER THAN PILING THEM UP.
			--
			-- scattered, a burst puts several numbers in roughly the same place and
			-- they cover each other -- the amounts are all there and none of them are
			-- readable. stepping round a ring means each new one lands beside the last
			-- rather than on it, and the overlap is consistent instead of random.
			--
			-- it also gives the burst a direction to read along, which is what makes a
			-- run of them scan as a sequence rather than as a cloud.
			CircleRadius = 0.075,

			-- radians between consecutive icons. about 50 degrees, so seven fill the
			-- ring before it wraps and each sits partly over the one before it --
			-- deliberately overlapping, not spaced out.
			CircleStep = 0.9,

			-- the readable pause. it drifts rather than freezing -- a frozen icon
			-- reads as the game hitching, a drifting one reads as hanging in the air.
			Hang = 0.85,
			HangDrift = 0.03,

			Time = 0.32,

			-- what the icon shrinks to as it reaches the readout. not zero: it should
			-- read as being absorbed into the number, and something that vanishes to
			-- nothing reads as having been deleted instead.
			ShrinkTo = 0.25,

			-- how far it bows off the straight line, as a share of the distance. a
			-- screen space beeline reads as a glitch; an arc reads as a thing thrown.
			Arc = 0.28,
		},


		-- the trail template in ReplicatedStorage.VFX, cloned onto every pickup and
		-- pointed at the two attachments the pickup body carries.
		--
		-- authored rather than built in code so it can be tuned in Studio without a
		-- sync: the whole look of it -- width curve, transparency ramp, lifetime,
		-- colour -- is on that instance. delete the template and pickups simply fly
		-- without trails, so it is safe to remove if it reads as mess.
		Trail = "RewardTrail",

		-- PHASE 1, the scatter. thrown out of the carve and allowed to fall.
		ScatterTime = 0.3,
		ScatterSpeed = 14,
		ScatterLift = 18,
		ScatterGravity = 60,

		-- PHASE 2, the gather. a quadratic bezier to the chest, arcing out and up
		-- rather than beelining -- a straight line reads as a teleport with extra
		-- steps
		GatherTime = 0.45,
		GatherArc = 9,

		-- the stagger between pickups starting their gather. this is most of the
		-- feel: without it a burst arrives as one clump and reads as a single event,
		-- with it they stream in and the collection has a length to it
		GatherStagger = 0.045,

		-- where on the TORSO the pickups land, as a share of the torso part's own
		-- height from its centre. 0 is the middle of the chest, which is where they
		-- should read as being absorbed.
		--
		-- measured against the torso rather than the whole body on purpose: the part
		-- resizes with the character, so this stays put across every size band without
		-- anything having to rescale it.
		--
		-- it was 0.6 of the WHOLE body height added on top of the root -- and the root
		-- already sits at the torso, so the pickups arrived at the head and took the
		-- collect effect up there with them.
		CollectHeight = 0,

		-- pickups that outlive this are collected wherever they are. a safety net
		-- for a character that dies or teleports mid flight, so nothing is orphaned
		Lifetime = 3,
	},

	-- the freeze on a heavy landing.
	--
	-- a couple of frames where the world stops dead is the cheapest weight a hit can
	-- be given -- the swing keeps its speed, the impact gets its pause, and the brain
	-- reads the gap as force. it is the one piece of juice that costs nothing to run.
	--
	-- done by SCALING TIME, not by yielding: the animation, the particles and the
	-- camera all slow together, so nothing desyncs from anything else. a yield would
	-- freeze only whatever happened to be waiting on it.
	HitStop = {
		Enabled = true,

		-- how far time is squeezed at the moment of impact. not zero -- a full stop
		-- reads as a frame drop, and a hitch is what this is meant to look like
		-- deliberate rather than broken
		Scale = 0.08,

		-- seconds of REAL time the squeeze lasts. this is the whole dial, and it is
		-- small on purpose: past about a tenth of a second it stops reading as impact
		-- and starts reading as lag
		Duration = 0.07,

		-- how quickly time returns to normal afterwards, as a share of the gap per
		-- second. a hard snap back is as noticeable as the freeze itself
		Recover = 12,

		-- the smallest carve worth freezing for, in cells. chip damage from a
		-- glancing laser must never stutter the game -- this is for a punch that
		-- lands, not for every cell that leaves
		MinCells = 12,

		-- the shortest gap between freezes. held punching and a continuous laser
		-- would otherwise stack them into permanent slow motion
		Cooldown = 0.35,
	},

	-- HOW MULTIPLIERS COMBINE, per category.
	--
	--   "Multiply"  every source multiplies the last. x2 and x5 make x10.
	--   "Add"       every source contributes what it is ABOVE one, and those are
	--               summed. x2 and x5 make x6 -- one plus one plus four.
	--   "Sum"       every source is added whole. x2 and x5 make x7.
	--
	-- SUM IS WHAT PLAYERS EXPECT AND IT HAS A CLIFF IN IT. read this before moving a
	-- category onto it.
	--
	-- "I have x2 cash and x2.7 upgrade so I should have x4.7" is Sum, and it is the
	-- intuitive reading -- the numbers on screen add up to the number on screen. Add
	-- gives x3.7 for the same pair and is the one that is hard to explain.
	--
	-- the cliff: a source only counts once it is above one, so the moment a new one
	-- comes online it adds its WHOLE value rather than its bonus. buying the very
	-- first upgrade level takes cash from x2 to x3.1 -- a fifty five percent jump for
	-- a ten percent upgrade -- and every later level after that adds only 0.1. the
	-- first point in any track is worth more than the next ten put together.
	--
	-- there is no arrangement that gives x4.7 without that: Sum and Add differ by
	-- exactly the number of live sources, so the cliff IS the difference.
	--
	-- cash is ADDITIVE and strength is not, and that asymmetry is deliberate.
	--
	-- cash has six sources that can be live at once -- an upgrade track to x4, a
	-- gamepass, the friend boost, the golden map, an event and a potion. multiplied
	-- together that is nearly x100, and the whole economy has to be priced against a
	-- number almost nobody has while everyone else earns a hundredth of it. adding
	-- them lands the same stack near x10, so the gap between a new player and a fully
	-- stacked one stays something upgrade costs can span.
	--
	-- strength stays multiplicative because it is the PROGRESSION curve. rebirth
	-- multiplying into upgrades is what makes a rebirth feel like it changed the
	-- game rather than added a little, and its stack is short by comparison.
	--
	-- Add, not Sum: each source contributes what it is above one, so an aura at
	-- x1.2 is +20% rather than a whole extra x1.2 on the stack. Sum was fine while
	-- every cash source was x2 or more, and stopped being fine the moment auras
	-- arrived with fractional bonuses -- under Sum a x1.2 next to a lone x2 read as
	-- +60%. the stack lands a little lower than it did (x4, x2 and x2 make x7, not
	-- x8) and every label in the game now says what the maths does.
	--
	-- a category with no entry here multiplies, which is the behaviour everything had
	-- before this existed.
	MultiplierStacking = {
		Cash = "Add",
		Strength = "Multiply",
	},

	-- how each MULTIPLIER SOURCE is written on the hud.
	--
	-- the totals answer "how much"; these rows answer "from what", which is the half
	-- a player can act on. a row saying Gamepass is something they can buy, a row
	-- saying Rebirth is something they can go and do, and a single x15 says neither.
	--
	-- the KEY is the name the source registers under in MultiplierService, so this is
	-- also the list of everything that can contribute.
	--
	-- GROUP IS THE ALLOW LIST. a source shows on the hud only if it names one, and
	-- three do:
	--
	--   Personal  earned by this hero and permanent to it. rebirths and upgrades,
	--             and nothing else -- the two things a player grows on purpose.
	--   Server    everyone in this server is running it and nobody here switched it
	--             on. the robux server boost, and nothing else.
	--
	-- EVERYTHING ELSE IS DELIBERATELY SILENT -- gamepasses, tiers, potions, the
	-- friend boost, the golden map, an event. they all still APPLY, and they are all
	-- still in the totals at the top of the hud; they simply do not get a row of
	-- their own. the friend boost has its own readout in the ActiveBoosts strip
	-- instead, and the potions already have theirs.
	--
	-- this is an inversion, and it is worth being honest about the cost. an unlisted
	-- source used to show under its raw key on the grounds that a multiplier nobody
	-- can see is worse than one that is badly labelled -- which is still true. the
	-- trade is deliberate: the two columns are now a short, fixed, readable pair
	-- rather than a live census, and a source added later stays quiet until somebody
	-- gives it a Group on purpose.
	--
	-- so the rest keep their Label, Style and Order. they are one key away from
	-- coming back and nothing has to be re-derived to do it.
	MultiplierSources = {
		-- Percent reads "+24%", Multiply reads "x2". a bonus built as 1 + n*rate is
		-- a percentage in the player's head however it is stored, and writing the
		-- friend boost as x1.24 hides how close the next friend takes them.
		--
		-- ORDER IS PER GROUP. ties break alphabetically by key, which reads as rows
		-- shuffling for no reason a player can see.
		Rebirth = { Label = "Rebirth", Style = "Multiply", Group = "Personal", Order = 1 },
		-- Multiply, to match the upgrade PANEL. the track is stored as a rate per
		-- level and reads naturally as a percentage, but the panel already shows it
		-- as x3 -> x3.1 when buying -- so a hud row calling the same thing +200%
		-- makes the player do the conversion to check the two agree.
		Upgrade = { Label = "Upgrade", Style = "Multiply", Group = "Personal", Order = 2 },
		-- the experience event follow bonus. Personal, so it sits with Rebirth and
		-- Upgrade on the right rather than in the server column.
		Event = { Label = "Event", Style = "Multiply", Group = "Personal", Order = 3 },

		ServerBoost = { Label = "Server Boost", Style = "Multiply", Group = "Server", Order = 1 },

		-- GRANTED FROM THE ADMIN PANEL, to everyone, for a set time.
		--
		-- server wide rather than written into profiles. it is one record with an end
		-- timestamp, applied with MultiplierService:SetGlobal -- so a player who was
		-- offline when it was granted simply has it the moment they next join, and there
		-- is nothing to migrate and nothing that can half-apply across thousands of saves.
		-- "Admin", not "Admin Multiplier": this row carries a countdown, so the label
		-- leads and reads "Admin x2 Strength | 00:30:00". the longer name pushed the
		-- clock off the end of the bar.
		AdminBoost = { Label = "Admin", Style = "Multiply", Group = "Server", Order = 2 },

		-- the worn aura. Personal, beside Rebirth and Upgrade -- it is something the
		-- player went and rolled for, and this row is what tells them it is doing
		-- anything. the cash column lists server rows only, so an aura's cash bonus
		-- shows in that total rather than as a line of its own.
		Aura = { Label = "Aura", Style = "Multiply", Group = "Personal", Order = 4 },

		-- one per hero OWNED past the first. Personal, beside Rebirth and Upgrade --
		-- it is something the player went and bought, and this row is what tells them
		-- it is doing anything.
		Heroes = { Label = "Heroes", Style = "Multiply", Group = "Personal", Order = 5 },
		Combo = { Label = "Combo", Style = "Multiply", Group = "Personal", Order = 6 },

		-- hidden: no Group. add one to bring the row back.
		DoubleCash = { Label = "Gamepass", Style = "Multiply", Order = 3 },
		DoubleStrength = { Label = "Gamepass", Style = "Multiply", Order = 3 },
		StrengthTier = { Label = "Tier", Style = "Multiply", Order = 4 },
		Potion = { Label = "Potion", Style = "Multiply", Order = 5 },
		Friends = { Label = "Friend Boost", Style = "Percent", Order = 6 },
		Economy = { Label = "Event", Style = "Multiply", Order = 7 },
		GoldenMap = { Label = "Golden Map", Style = "Multiply", Order = 8 },
	},

	-- the mailbox in the lobby, which opens ROBLOX'S OWN feedback dialog.
	--
	-- SocialService:PromptFeedbackSubmissionAsync puts submissions straight into the
	-- creator dashboard, so there is nothing to store, filter or moderate on our side
	-- -- which is the whole reason to use it over a text box of our own. Roblox owns
	-- the text, the filtering and the abuse handling.
	--
	-- CLIENT ONLY. it takes no player, because the client that calls it is the player
	-- -- there is no server path and nothing needs a remote.
	--
	-- Roblox allows ONE submission per player per day per experience, enforced on
	-- their side. that is why the prompt is worth leaving always available rather
	-- than gating it behind a cooldown of ours: theirs is the real limit and a second
	-- one on top would only ever be wrong.
	Feedback = {
		Enabled = true,

		-- the model in the lobby holding the ProximityPrompt. the prompt is found
		-- inside it at any depth, so the mailbox can be rebuilt or reparented
		-- without this being touched.
		Model = "MailBox",

		-- said when Roblox refuses -- almost always because they have already sent
		-- one today. worded as a limit rather than an error, because it is not one.
		Refused = "You can send feedback once a day. Thanks!",
	},

	-- one track per map, named after it.
	--
	-- the map is the only thing on screen for a whole round, so the music belongs to
	-- it rather than to the round or the mode. naming the Sound after the map is what
	-- keeps that obvious from the explorer: Neighborhood plays Neighborhood_BGM, and
	-- adding a map means adding one Sound with a matching name and nothing else.
	Music = {
		-- the DEFAULT, not the setting. a music toggle will override this per player
		-- at runtime through VoxelMusicController:SetEnabled, the same way the touch
		-- fire mode is swapped -- so nothing here needs to know a menu exists.
		Enabled = true,

		-- folder under ReplicatedStorage.VFX, found by name at any depth
		Folder = "Music",

		-- ONE TRACK, ALL THE TIME. named in the folder above.
		--
		-- it used to be per map -- <map name> .. "_BGM" -- which meant the music cut
		-- and restarted on every rotation. one bed plays from join to leave and never
		-- restarts, so a map swap is silent as far as the music is concerned.
		--
		-- the four per-map Sounds are still sitting in VFX.Music unused. they are left
		-- there rather than deleted so going back is dropping a suffix in here again.
		Track = "BGM",

		Volume = 0.35,

		-- seconds to fade in on starting, and out when the toggle turns it off.
		--
		-- nothing crossfades any more. with one track there is no second track to
		-- fade into -- these now only cover the start of a session and the music
		-- setting being switched, which are the only two times it moves.
		FadeOut = 0.6,
		FadeIn = 1.2,

		-- OUR BED STEPS ASIDE FOR A WEATHER EVENT.
		--
		-- the weather kit plays its own track out of SoundService and knows nothing
		-- about this one, so with both running a player hears two pieces of music at
		-- once. this watches the kit's own replicated weather state and pauses ours
		-- while an event is up -- one direction only, so the kit needs no knowledge
		-- of us and nothing in it had to be edited.
		--
		-- PAUSED rather than stopped, so the bed resumes where it left off instead of
		-- restarting a track the player was part way through.
		DuckOnWeather = true,
		DuckFade = 0.8,
	},

	-- how the hud REACTS, as opposed to what it says.
	Hud = {
		-- the pop on a pickup landing. one hump over the decay rather than a
		-- bounce -- pickups arrive in a stream, and a bouncing label under a
		-- stream stops reading as a pop and turns into a vibration
		PopScale = 0.18,
		PopDecay = 6,

		-- how fast the cash number climbs toward the pushed value. a share of the
		-- remaining gap per second, so it always eases in rather than ticking at a
		-- fixed rate a big number would never finish
		ClimbRate = 9,

		-- past this share of a change the number snaps instead of climbing.
		-- a rebirth, a purchase or joining a server in progress are step changes,
		-- and watching a counter grind through a million is not juice, it is a wait
		SnapShare = 0.5,
	},

	-- strength is XP and nothing else. it is never spent and it is not a power stat
	-- -- punch power, laser range and every other ability number come from Level,
	-- which VoxelConfig.Power already ranks every 10 levels across 1 to 300.
	Progression = {
		-- strength to clear level 1. the on screen bar reads out of this
		XpBase = 3,

		-- THE LEVEL A HERO MUST REACH BEFORE THEIR NEXT REBIRTH.
		--
		-- this is a gate, NOT a cap. levels are uncapped -- a player who has met the
		-- requirement and chooses not to rebirth keeps levelling and keeps getting
		-- stronger, all the way to MaxLevel. rebirth is optional from here: what it
		-- buys is the multiplier and the upgrades it unlocks, not permission to carry
		-- on playing.
		--
		-- that is the whole change from the old LevelCapPerRebirth, which was a wall:
		-- hitting it froze the level and rebirth was the only way past. a wall makes
		-- rebirth compulsory and turns the moment before it into dead time, where a
		-- gate lets the player choose between a bigger multiplier now and a longer
		-- run at their current one.
		--
		-- Overrides is indexed by WHICH rebirth is being bought -- [1] is the level
		-- needed to reach rebirth 1, [2] to reach rebirth 2. past the end of the list
		-- each rebirth costs Step more levels than the one before it:
		--
		--   R1 20   R2 40   R3 80   R4 120   R5 160 ...
		--
		-- the first two are named outright because the opening curve is not the same
		-- shape as the rest of it: the first rebirth has to arrive early enough to
		-- teach what rebirth IS, and the second doubles rather than steps so the
		-- pattern only starts once the player has seen one.
		--
		-- A LIST, so it is REPLACED WHOLE by a balance variant rather than merged --
		-- adding an override in a variant means copying every earlier one with it.
		RebirthLevels = {
			Overrides = {10, 30,  },
			Step = 20,
		},

		-- THE CEILING for the same rebirth, read exactly like RebirthLevels above --
		-- same Overrides-then-Step shape, same indexing, so the two ladders are read
		-- side by side and tuned the same way.
		--
		-- these are the two halves of one design and they are NOT the same number:
		--
		--   RebirthLevels  the level rebirth becomes AVAILABLE at -- an invitation
		--   MaxLevels      the level the hero STOPS at -- a wall
		--
		-- so at rebirth 0 a player reaches 10, is offered the rebirth, and may ignore
		-- it and keep climbing to 20 before levelling ends. rebirthing raises both.
		-- the gap between them is how long a player gets to choose, and closing it to
		-- zero makes rebirth compulsory again, which is the thing the split exists to
		-- avoid.
		--
		-- EVERY RUNG MUST BE AT OR ABOVE ITS REBIRTHLEVELS RUNG. a max under the
		-- requirement is a soft lock -- the player stops levelling before rebirth is
		-- ever offered and has no way forward at all. StrengthService checks this at
		-- load and warns rather than letting it ship quietly.
		--
		-- PLACEHOLDERS past the first. 20 is the number from the brief; the rest want
		-- a real pass against the xp curve.
		--
		-- A LIST, so a balance variant REPLACES it whole rather than merging.
		MaxLevels = {
			Overrides = {20, 40,  },
			Step = 20,
		},

		-- NOTIFICATIONS NOW, not a label that sits on screen forever.
		--
		-- these used to be a permanent red line above the xp bar. a message that never
		-- goes away stops being read within about a minute -- it becomes part of the
		-- furniture, so the moment it actually starts applying is the one moment
		-- nobody notices. said once, when it becomes true, it is an event.
		--
		-- the BAR still reads MAX at the ceiling, which is the right place for a
		-- permanent statement: it is describing the bar, not announcing anything.
		--
		-- fired on the EDGE, so a rebirth that makes it available again says so again.
		-- that is correct rather than repetition: it is a new rebirth being offered.
		RebirthText = {
			Available = "Rebirth Available!",
			AvailableStyle = "Good",

			-- gold, like the ability unlocks. hitting the ceiling for a rebirth is a
			-- milestone rather than a refusal, and it is rarer than the invitation
			Capped = "Max Level!",
			CappedStyle = "Special",
		},

		-- each band owns the levels from its From up to the next band's, and every
		-- level inside costs Ratio times the last. the boundaries stay continuous,
		-- so a band can be moved or added without putting a price cliff in the curve.
		--
		-- this is the early / mid / late dial, and it exists so that tuning those
		-- three phases costs no extra multipliers. a Ratio of 1 is NOT neutral -- it
		-- makes every level in the band cost what the last one did.
		-- these ratios are what put the game in the billions and beyond, and that is
		-- deliberate -- the audience wants big whole numbers, not decimals.
		--
		-- 300 levels of compounding is what generates the scale, so small changes
		-- here move the endgame enormously: the late ratio alone is the difference
		-- between billions and quintillions. move one band at a time.
		XpBands = {
			-- the first rebirth cycle. steep enough to feel like progress, short
			-- enough that the first rebirth arrives early
			{ From = 0, Ratio = 1.5 },
			-- the long middle, where most rebirths happen
			{ From = 10, Ratio = 1.3 },
			-- eased off late, or the last hundred levels run away past anything the
			-- economy could pay for
			{ From = 25, Ratio = 1.1 },
		},

		-- DERIVED from VoxelConfig.Power.PlayerLevel.Max at the bottom of this file.
		-- that block owns what a level DOES; this one owns what a level costs, and
		-- both have to span the same ladder.
		--
		-- the value here is a placeholder so nothing reads nil. change PlayerLevel.Max.
		MaxLevel = 300,

		-- the two progression stings, by name in VFX.Sounds.
		--
		-- both are 2D. a level up is not something that happened at a POINT in the
		-- world -- it happened to the player -- and a positional source would pan it
		-- to wherever they were standing and roll it off when they flew away from it.
		--
		-- a rebirth REPLACES the level up rather than layering with it. rebirthing
		-- resets the level, so the same snapshot that reports the rebirth also
		-- reports level 1, and playing both would put a small sting under the big
		-- one at the exact moment the big one is supposed to land alone.
		--
		-- THE LEVEL UP BANNER.
		--
		-- it POPS ONCE AND COUNTS. a second level while it is still up does not replay
		-- the animation -- the number on it climbs and the timer resets. levelling
		-- twice inside a second is normal in this game (one big collapse can do it),
		-- and a banner that restarts its pop each time stutters and reads as broken
		-- rather than as excitement.
		--
		-- Frame is found BY NAME AT ANY DEPTH under MainUI, so it can be refiled in the
		-- explorer freely -- it sits directly under MainUI today rather than under HUD,
		-- which is where it looks like it lives. the Level label is the number that
		-- counts; the Title above it is authored and never touched.
		LevelUp = {
			Enabled = true,
			Frame = "LevelUp",
			Label = "Level",
			Format = "Level {level}",

			-- seconds it stays after the LAST level gained, so a run of them holds it
			-- open rather than each one queueing its own showing
			Hold = 1.6,

			-- how long the number takes to catch up to the level actually reached.
			-- short: it is a tick, not a slot machine, and it has to finish before
			-- Hold runs out or the banner would leave mid-count
			CountTime = 0.25,
		},

		-- set either name to nil to silence that one. a blank SoundId on the
		-- template is silent too, so the hook costs nothing until an id is in it.
		Audio = {
			LevelUpSound = "LevelUp",
			RebirthSound = "Rebirth",

			-- one voice each. neither can legitimately overlap itself -- two levels
			-- cannot arrive in the same frame -- so more voices would only ever be
			-- used by a bug, and one voice makes that bug audible as a cut off
			-- rather than hiding it as a chord.
			LevelUpVoices = 1,
			RebirthVoices = 1,
		},

		-- ABILITIES GATED BEHIND A LEVEL.
		--
		-- keyed by the ACTION name from VoxelConfig.Controls.Actions rather than by
		-- the weapon or the controller, because the action is the one name every
		-- input path already shares -- a key, a gamepad button and an on-screen
		-- button all arrive at the same string, so one entry here covers every
		-- device and there is no way to add a fourth input that misses the gate.
		--
		-- Name is what the PLAYER is told they unlocked, and it is written out here
		-- rather than derived from the action because "MovementAbility" is an
		-- engineering name. the player knows it as Flight.
		--
		-- AN ACTION WITH NO ENTRY IS UNGATED. deleting a line unlocks that ability
		-- for everyone, which is the safe direction for this to fail in -- a typo in
		-- a key here opens an ability early rather than locking one out forever.
		-- SLOT is what makes the name follow the hero. the action is the same button for
		-- everyone, but what is behind it is not -- so a Smash player crossing level ten
		-- is told they unlocked Leap and a flying one is told Flight, from one entry.
		--
		-- Name is the FALLBACK only, for a slot whose ability names nothing. it used to
		-- be the whole answer, which is why every hero was congratulated on Flight and
		-- refused with "Laser Vision unlocks at Level 20" whatever they were carrying.
		AbilityUnlocks = {
			MovementAbility = { Level = 10, Slot = "Movement", Name = "Flight" },
			Ability = { Level = 20, Slot = "Ability", Name = "Laser Vision" },
		},

		-- {name} and {level} are substituted. shown as a Deny notification, which is
		-- what that colour is for -- the player asked for something specific and did
		-- not get it, unlike standing in the spawn zone.
		LockedMessage = "{name} unlocks at Level {level}!",

		-- and the other side of it, the moment they earn it. {name} is substituted.
		--
		-- SPECIAL, which is the gold. it is the one style the balance dev's own
		-- reference sheet uses for exactly this sentence -- "You have unlocked the
		-- Golden Trainer" is gold there, where every ordinary success is green -- so
		-- an ability unlock reads as an event rather than as a louder Upgraded!.
		UnlockedMessage = "You've unlocked {name}!",
		UnlockedStyle = "Special",
	},

	-- the opening tutorial.
	--
	-- five beats, in order, and the player is never blocked from doing anything else
	-- while it runs. the ONE exception is the free upgrade at the end -- see Free
	-- below, which is the only thing here that changes a rule rather than a caption.
	--
	-- the server owns which step a player is on and persists it, because four of the
	-- five milestones are things the server watches anyway and the last step hands out
	-- something worth cash.
	Tutorial = {
		Enabled = true,

		-- a profile that has already made progress never sees it. levels and upgrades
		-- both count, because either one means the player found their way without it.
		--
		-- this is what makes the tutorial safe to add to a live game: nobody
		-- mid-progression is suddenly told to jump down a hole, and nobody who has
		-- already bought an upgrade is refused the next one by the Free gate below.
		SkipIfLevelAbove = 1,
		SkipIfAnyUpgrade = true,

		-- THE FIRST STRENGTH UPGRADE IS FREE, and it is the only one that can be.
		--
		-- Track is refused entirely until the player reaches the BuyUpgrade step, so
		-- their first purchase is guaranteed to be the free one rather than whichever
		-- they happened to afford first. the other three tracks need rebirths, so in
		-- practice this gates the whole panel during the tutorial -- which is the
		-- intent, not a side effect.
		--
		-- THIS TRACK MUST BE THE ONE WITH RequiresRebirth = 0, and that is the whole
		-- constraint on it. it was CashMultiplier until that track was retuned to
		-- need 3 rebirths, which broke the tutorial outright: Buy checks the rebirth
		-- lock BEFORE the free path, so the last beat answered "Needs 3 Rebirths!" and
		-- could never be finished. UpgradeService warns at startup if this happens
		-- again, because nothing else about it looks wrong.
		--
		-- Targets.UpgradeRow below points the arrow at the same row and has to move
		-- with it.
		--
		-- Level 0 means only the very first level is free. buying it advances the
		-- step, so there is no second one.
		Free = { Track = "StrengthMultiplier", Level = 0, Price = "FREE" },

		-- Text is either a string or a table keyed by device, for the beat that has to
		-- name a control. the keys are VoxelInputController's own device names, so a
		-- fourth device would show the Keyboard line rather than nothing.
		--
		-- {level} and {count} are substituted. Point names an entry in Targets below;
		-- a step with no Point shows no arrow.
		Steps = {
			{
				Id = "JumpDown",
				Text = "Jump down the hole!",
			},
			{
				Id = "Punch",
				Text = {
					Keyboard = "Left click to punch!",
					Gamepad = "Press the punch button!",
					Touch = "Tap the attack button!",
				},
			},
			{
				Id = "Reach10",
				Text = "Reach Level {level}!  ({count}/{level})",
				Level = 10,
			},
			-- ClientReported marks a beat the SERVER CANNOT SEE. opening a panel is a
			-- local thing with no remote behind it, so the client says "the current
			-- beat is done" and nothing more -- see TutorialService, which only ever
			-- advances the step already in progress and only when it carries this.
			{
				Id = "OpenUpgrades",
				Text = "Open your Upgrades!",
				Point = "UpgradesButton",
				ClientReported = true,
				-- the frame under HUD.Frames whose Visible completes this beat
				Panel = "Upgrade",
			},
			{
				Id = "BuyUpgrade",
				Text = "Grab your first upgrade - it's free!",
				Point = "UpgradeRow",
			},

			-- REBIRTH, and the timing is free. rebirth 0 unlocks at level 10, which is
			-- the Reach10 beat above -- so by the time they have taken the free upgrade
			-- they are already eligible and nothing extra has to be ground out.
			{
				Id = "OpenRebirth",
				Text = "Now open Rebirth!",
				Point = "RebirthButton",
				ClientReported = true,
				Panel = "Rebirth",
			},
			{
				Id = "DoRebirth",
				Text = "Rebirth to grow permanently stronger!",
				Point = "RebirthConfirm",
			},
			-- APPEND ONLY, NEVER INSERT. the profile stores this list's INDEX at
			-- Tutorial.Step, so a beat added in the middle moves every player who is
			-- mid-tutorial onto a different one than the one they were looking at.
		},

		-- the arrow in the WORLD, over the hole, for the beat that asks the player to
		-- jump down. nothing to do with the on screen one below.
		--
		-- shown and bobbed ENTIRELY ON THE CLIENT: each player sees it for exactly as
		-- long as they are on that beat, and one player finishing the tutorial does
		-- not take it away from everybody else stood in the lobby.
		--
		-- Rise is studs either side of where it was authored and Seconds is one full
		-- up-and-down. the model is put back where it started when it hides.
		WorldArrow = {
			Model = "TutorialArrow",
			Step = "JumpDown",
			Transparency = 0,
			Rise = 1.5,
			Seconds = 1.4,
		},

		-- what the arrow points at, as a path under MainUI.
		--
		-- a PATH rather than a recursive name search, because these are specific
		-- instances rather than templates -- there is exactly one UpgradesButton and
		-- pointing at the wrong same-named thing would be worse than pointing at
		-- nothing. a path that does not resolve hides the arrow and warns.
		-- an entry is either a bare path, or { Path = ..., Else = "AnotherTarget" }.
		--
		-- ELSE IS FOR A TARGET INSIDE A PANEL. the last two live in panels the player can
		-- close, and a hidden row is still Visible in its own right -- it is the PANEL
		-- that is not -- so the arrow used to point confidently at where the row would
		-- have been and the spotlight cut its hole over nothing. any rejoin onto
		-- BuyUpgrade or DoRebirth landed exactly there, and a hole in an empty screen is
		-- indistinguishable from a broken tutorial.
		--
		-- so a target that is not actually on screen hands off to one that is, and the
		-- arrow points at the button that OPENS the panel instead. it is re-picked every
		-- frame, so it follows the panel open and closed.
		Targets = {
			UpgradesButton = { "HUD", "LeftSide", "BottomButtons", "UpgradesButton" },
			-- the row the FREE track lives on. moves with Tutorial.Free.Track above --
			-- pointing the arrow at a row the player is not allowed to buy is the
			-- same bug wearing a different hat.
			UpgradeRow = {
				Path = { "HUD", "Frames", "Upgrade", "Scrolling", "StrengthMultiplier" },
				Else = "UpgradesButton",
			},
			RebirthButton = { "HUD", "LeftSide", "BottomButtons", "RebirthButton" },
			-- the confirm INSIDE the panel, not the button that opened it. they are
			-- both called Rebirth, which is exactly why this is a path
			RebirthConfirm = {
				Path = { "HUD", "Frames", "Rebirth", "Rebirth" },
				Else = "RebirthButton",
			},
		},

		-- THE SPOTLIGHT. a hole cut in a screenful of stroke, over whatever the arrow
		-- is pointing at.
		--
		-- it is one Frame with an enormous UIStroke: the stroke draws OUTWARD from the
		-- frame's edges, so a thickness bigger than the screen floods everything except
		-- the frame's own rect, which stays clear. the hole tracks the target every
		-- frame on the arrow's existing loop, because UpgradeRow lives in a scrolling
		-- frame and moves.
		--
		-- PURELY VISUAL. a GuiObject is hit-tested on its rectangle and never on its
		-- stroke, so nothing outside the hole is blocked and the player keeps full use
		-- of their UI. that is deliberate: a beat whose target failed to resolve can
		-- then never lock anyone out of the game.
		--
		-- Thickness is derived from the VIEWPORT rather than fixed, so the coverage is
		-- exact on a phone and on a monitor. Padding grows the hole past the target so
		-- the button is not clipped by its own outline.
		Spotlight = {
			Enabled = true,
			Screen = "TutorialSpotlightUI",
			Frame = "Hole",
			Color = Color3.fromRGB(0, 0, 0),
			Transparency = 0.45,
			Padding = 6,
			Corner = 12,
			-- multiplied by the larger viewport axis
			Spread = 2,
		},

		-- ROBLOX'S OWN FAVOURITE DIALOG, opened once when the tutorial finishes.
		--
		-- AvatarEditorService:PromptSetFavorite, called with game.PlaceId and
		-- AvatarItemType.Asset. the documentation describes that call as taking an
		-- avatar catalog item, which reads as though an experience cannot be
		-- favourited from inside itself -- it can, because a place IS an asset, and
		-- this is the same call Turret Evolution ships.
		--
		-- NOT A TUTORIAL BEAT. nothing reports back whether they actually favourited,
		-- and every other beat here is one the server can observe -- a beat that can
		-- never complete would hold the tutorial open forever. so it is fired once and
		-- the tutorial is already finished by then.
		--
		-- shown ONCE EVER, tracked on the profile at Tutorial.Favourited, because a
		-- prompt that reappears every session reads as nagging rather than as asking.
		Favourite = {
			Enabled = true,
			-- seconds after the last beat, so the dialog does not cover the rebirth it
			-- is congratulating them for
			Delay = 2.5,
		},

		-- NOBODY IS EVER HARD STUCK IN THIS, and that is what this block is for.
		--
		-- it is a backstop, not a timer the player is racing -- none of it should ever
		-- fire, and every time it does it WARNS with the beat's name. a net that quietly
		-- catches people is how a real stall stops being reported and never gets fixed,
		-- so this is deliberately loud in the logs and silent on screen.
		--
		-- it matters more than a tutorial usually would because a stalled beat does not
		-- just stop the captions: UpgradeService holds the free track until the player
		-- reaches BuyUpgrade, and the other three tracks want rebirths -- so a player
		-- stuck anywhere before that beat has the whole upgrade panel refusing them.
		Backstop = {
			Enabled = true,

			-- seconds one beat may stay current before it is completed FOR the player.
			-- one beat, not the whole tutorial: somebody rescued from a stuck beat still
			-- gets the rest of it, and still gets their free upgrade.
			Seconds = 300,

			-- by beat id, wherever the default is the wrong shape. these are budgets for
			-- "something is broken", not estimates of how long the beat takes -- Reach10
			-- is a genuine grind and DoRebirth waits on one, so both sit far past any
			-- honest play time. a beat missing from here uses Seconds.
			Per = {
				JumpDown = 600,
				Punch = 600,
				Reach10 = 2700,
				BuyUpgrade = 600,
				DoRebirth = 900,
			},

			-- how often the sweep runs. it is a loop over the players mid-tutorial and
			-- nothing else, so it is cheap enough that this only sets how sharp the
			-- backstop is
			Interval = 20,

			-- a player at this level has plainly found their own way, whatever beat the
			-- tutorial believes they are on -- so it ends outright rather than advancing
			-- one beat.
			--
			-- MUST STAY WELL CLEAR OF THE Reach10 RUNG. the load-time skip above fires
			-- past level 1, which is no use here: the tutorial itself tells them to reach
			-- ten, so anything near that would finish it for a player doing exactly as
			-- they were asked.
			Level = 40,
		},

		-- THE ARROW POINTS WITH ITS TOP LEFT, and these are the two numbers that make
		-- it land where it looks like it is pointing. they are separate on purpose --
		-- one is about the TARGET, the other is about the ARTWORK -- and collapsing
		-- them into a single fudge is what made it miss by a third of its own width.
		Arrow = {
			-- WHERE ON THE TARGET the visible point should sit, as a fraction of the
			-- target's size out from its centre. 0,0 is dead centre.
			--
			-- nudged down and right rather than centred so the cursor rests on the
			-- corner of a button instead of covering its icon. in fractions of the
			-- TARGET, so it sits the same way on a small square button as on a wide
			-- panel row rather than crowding one and floating off the other.
			Aim = { X = 0.18, Y = 0.18 },

			-- WHERE THE POINT IS INSIDE THE IMAGE, as a fraction of the arrow's own
			-- size in from its top left corner.
			--
			-- the cursor is drawn with a starburst around its tip, so the point of it
			-- is well inside the picture rather than at the corner of the box. placed
			-- by the box the whole thing reads as aiming low and right by about a
			-- third of its width, which is exactly what it was doing.
			--
			-- THIS IS THE ONE TO NUDGE if it still looks off, and it is measured from
			-- the top left: raise X to move the arrow left, raise Y to move it up.
			TipInset = { X = 0.3, Y = 0.27 },

			-- the wait animation. a scale pulse rather than a move, because a moving
			-- arrow reads as pointing somewhere slightly different every frame.
			PulseFrom = 0.9,
			PulseTo = 1.12,
			PulseTime = 0.55,
		},
	},

	-- ============================================================================
	-- TEST HARNESS. NOT A FEATURE. TURN OFF BEFORE ANYTHING SHIPS.
	-- ============================================================================
	--
	-- IdleRejoin bounces the player back into the SAME server once Roblox itself calls
	-- them idle. it exists to reproduce disconnect behaviour on the real client -- the
	-- bag return, and whatever else only misbehaves after a rejoin -- without sitting
	-- around waiting for a genuine drop.
	--
	-- IT RIDES Player.Idled, THE ENGINE'S OWN CLASSIFIER, rather than watching input.
	-- that is deliberate: the thing being chased may well BE Roblox's idea of idle,
	-- and the 20 minute AFK disconnect is driven by the same classifier -- so testing
	-- against it tests the real mechanism instead of an approximation of it.
	--
	-- it teleports. that means it does nothing in Studio, which has no TeleportService
	-- -- the whole point is that it runs in the Roblox Player.
	--
	-- Enabled = false is the only thing standing between this and a live game that
	-- throws idle players out. it is loud in the output for exactly that reason.
	-- ROBLOX FUNNELS. two of them, and they are deliberately unrelated to each other.
	--
	-- an experience gets TEN unique funnel names, for good, and a funnel's shape is
	-- fixed the moment data starts landing in it -- changing Every or a Name later
	-- does not re-file what was already recorded, it starts a differently-shaped
	-- series in the same chart. treat both blocks as settled.
	--
	-- STEPS ARE 1..100, engine limit. Levels uses 60 of them and Rebirths uses all
	-- 100; anything past those is simply not reported.
	--
	-- ONE SESSION PER PLAYER FOR LIFE, the user id. these are not recurring funnels:
	-- the question each answers is "how far did this player ever get", asked once.
	-- levels reset on rebirth, and a step already reported is ignored by Roblox, so
	-- the Levels funnel settles on the highest milestone the player ever crossed
	-- rather than counting every re-climb.
	--
	-- NOT a second use of the onboarding funnel. that single slot is the tutorial,
	-- owned by MetricService: one step per beat, and Finished when they clear it.
	-- visits, session length, Robux purchases, upgrades, gacha and the daily claim
	-- are custom events on the same service. none of this is recorded from Studio.
	Analytics = {
		Enabled = true,

		Levels = {
			Name = "Levels",
			-- a step every this many levels. 5 across a 300 level ceiling is 60 steps
			Every = 5,
			MaxStep = 60,
			StepName = "Level %d",
		},

		Rebirths = {
			Name = "Rebirths",
			-- one step per rebirth, as asked. rebirths are uncapped in the game, so
			-- this is where reporting stops rather than where rebirthing does
			MaxStep = 100,
			StepName = "Rebirth %d",
		},
	},

	-- WHO THE DEV TOOLS ANSWER TO. every one of them is refused for anybody not on
	-- this list, and the refusal is on the SERVER for the ones that matter -- the
	-- /power command and the VoxelPowerSet remote both let a client ask to be made
	-- stronger, so hiding their buttons would only hide them from honest players.
	--
	-- an empty list means nobody, not everybody. that is the safe way round: a typo
	-- here locks the devs out rather than opening the game up.
	Admins = { 768997053, 4017039746, 7730669503 },

	-- THE ADMIN PANEL. opens on Key for anyone in Admins, and nobody else.
	--
	-- there is almost nothing here on purpose. what the panel can set is read from the
	-- config that already describes those things -- upgrade tracks from Upgrades,
	-- capes from Capes.Catalogue, potions from Boosts, perks from the profile template
	-- -- so adding an upgrade track adds a row and no one has to remember to.
	--
	-- THE CLIENT GATE ONLY HIDES THE UI. every verb is checked again on the server
	-- against the same list, and the target is resolved there from a user id, so a
	-- hand-fired remote reaches nothing a real admin could not.
	Admin = {
		Enabled = true,
		Key = Enum.KeyCode.Semicolon,
		Gui = "AdminUI",

		-- A RESET KICKS, and it is not optional.
		--
		-- ProfileStore holds a session lock, and every live service is holding state
		-- read from the profile as it was -- multipliers, the worn cape, the hud, the
		-- level. wiping underneath all of that leaves them pointing at data that no
		-- longer exists, and the wipe is then half-undone the moment anything saves.
		-- rejoining is what makes it take.
		KickMessage = "Your save was reset by an admin. Rejoin to continue.",

		-- seconds granted per potion press
		PotionSeconds = 30 * 60,
	},

	Debug = {
		IdleRejoin = {
			Enabled = true,

			-- TOTAL idle seconds before the rejoin fires.
			--
			-- THE FLOOR IS ABOUT 120 AND CANNOT GO LOWER. Player.Idled does not fire
			-- at all until roughly two minutes after the engine classifies the player
			-- as idle, so anything under that simply fires on the first event and is
			-- the same as 120.
			--
			-- ABOVE it the granularity is 30 SECONDS, because that is how often the
			-- event repeats while they stay idle -- 150, 180, 210 and so on are the
			-- values that actually mean anything.
			Seconds = 600,

			-- log every Idled tick, so the ladder up to the threshold is visible
			-- rather than the game appearing to crash at the end of it
			Warn = false,
		},
	},

	-- HOW ROBLOX'S OWN CAMERA BEHAVES. applied per player by CameraService.
	--
	--   Classic     never moves unless the player moves it
	--   Follow      slowly yaws toward the direction of movement
	--   Orbital     fixed pitch, orbits the character
	--   UserChoice  whatever the player picked in Roblox's settings
	--
	-- ONLY WHILE SHIFT LOCK IS ON, and only on touch and gamepad.
	--
	-- Follow drifts the camera round behind you when you walk without touching it.
	-- that is helpful in a game where the camera is only a view, and harmful under
	-- shift lock, which points the CHARACTER where the camera points -- so a camera
	-- that turns on its own aims on its own and the punch goes with it.
	--
	-- with shift lock OFF that reasoning disappears entirely: the camera is just a
	-- view again and Follow is a genuine convenience, so it is handed straight back.
	-- Locked and Free below are the two states, applied as shift lock flips.
	--
	-- keyboard is never touched. our shift lock does not run there -- Roblox's own
	-- does -- so a PC player keeps whatever they chose in their settings, which is why
	-- forcing Classic outright was the wrong shape.
	Camera = {
		Locked = "Classic",
		Free = "UserChoice",
	},

	-- SHOWING THE INVISIBLE WALLS as a player approaches them.
	--
	-- driven by the DistanceFade module, which lives at ReplicatedStorage.DistanceFade
	-- -- outside all three of Argon's mapped paths, like topbarplus and VFX, because it
	-- is vendor code we do not edit.
	--
	-- ENTIRELY CLIENT SIDE. the module measures to the LOCAL character, so the glow
	-- follows each player's own approach and nothing crosses the wire.
	InvisWall = {
		Enabled = true,

		-- every part with this name, anywhere in Workspace, at any depth
		Name = "InvisWall",

		-- EVERY FACE, in every direction.
		--
		-- this started as the single side facing the lobby, which was right while the
		-- only walls were the ring around the lobby itself. it stopped being right the
		-- moment walls went up around the playable map: "inward" is measured against
		-- LobbyBox, and a wall out at the edge of the map has no meaningful inward --
		-- it would have lit whichever side happened to point back at the lobby, which
		-- is not the side anyone approaches it from.
		--
		-- all six rather than the four vertical ones because flight exists out there.
		-- a player can come at a map boundary from above, and Top is the face they
		-- meet when they do. Bottom is underground on every wall we have and will
		-- simply never be seen -- it is included for the sake of "all directions"
		-- meaning what it says rather than being a list somebody has to maintain.
		Faces = { "Front", "Back", "Left", "Right", "Top", "Bottom" },

		-- what "inward" points at. the part whose centre counts as the middle of the
		-- lobby -- the same box the lobby already uses to decide who is inside it.
		Centre = "LobbyBox",

		-- true narrows each wall to the single face pointing at Centre above.
		--
		-- OFF, because it only ever made sense for the lobby ring. it is kept because
		-- the geometry it does is not obvious to rebuild, and because a future ring
		-- that genuinely only faces one way can switch it back on in a line.
		--
		-- MEASURED before switching it off rather than assumed: 32 faces cost 0.268 ms
		-- a frame against 0.139 for 8, so the extra sides are a fraction of a 16.7 ms
		-- frame. it scales linearly with face count -- see Efficiency.md §61, and
		-- re-measure if the wall count grows a lot from here.
		InwardOnly = false,

		-- copied verbatim from the Hexagon demo so the look is identical
		Settings = {
			EdgeDistanceCalculations = true,
			Texture = "rbxassetid://18852900044",
			TextureTransparency = 0.25,
			BackgroundTransparency = 0.95,
			TextureColor = Color3.fromRGB(115, 248, 255),
			BackgroundColor = Color3.fromRGB(0, 153, 255),
			TextureSize = Vector2.new(6, 5.5),
			TextureOffset = Vector2.new(0, 0.5),
			Brightness = 3,
		},

		-- the scrolling texture. the demo tweens a Vector3Value over this many seconds
		-- and feeds its Y into TextureOffset -- the travel matches TextureSize so the
		-- loop is seamless rather than snapping back.
		ScrollSeconds = 6,
	},

	-- the roblox topbar buttons, via TopbarPlus.
	--
	-- TOPBARPLUS LIVES IN THE PLACE, NOT THE REPO. it sits at ReplicatedStorage
	-- .topbarplus, which is outside all three of Argon's mapped paths -- the same
	-- place VFX and Balance already live -- so Argon has no file for it and nothing
	-- to fight over. it is vendor code we do not edit; carried across from Turret
	-- Evolution as an rbxm so it is byte for byte the version proven there.
	Topbar = {
		Invite = {
			Enabled = true,
			Icon = "rbxassetid://117559463571386",
			Caption = "Invite Friends",

			-- where it sits along the right hand side. lower is further out; leaving
			-- gaps means another button can be slotted in later without renumbering
			-- this one.
			Order = 3,
		},
	},

	-- the sound a ROBUX purchase makes when it actually goes through.
	--
	-- three different moments, and only the middle one was wired before:
	--
	--   the prompt OPENS   Prompted, played from Client/UI/Purchase
	--   a CASH upgrade     UIPurchase, played off the button by ButtonJuice
	--   robux MONEY LANDS  this, which had nothing
	--
	-- its own name rather than reusing UIPurchase. that one fires on every upgrade
	-- click and is small by design; somebody spending real money should not get the
	-- same noise as somebody spending in-game cash, or the biggest thing a player
	-- does all session sounds identical to the cheapest.
	--
	-- Cancelled is deliberately empty. backing out of a purchase is not a failure and
	-- does not want a buzzer -- most prompts that open are closed again, and a game
	-- that goes "nope" at you for changing your mind is worse than one that says
	-- nothing. it exists as a name so the decision is visible rather than forgotten.
	Purchase = {
		Sound = "RobuxPurchase",
		Cancelled = nil,

		-- said on every completed robux purchase, whatever was bought.
		--
		-- GENERIC ON PURPOSE. the specific grants already say their own piece --
		-- "Upgraded!", the boost announcement, the strength pack -- and this is the
		-- thanks, not the receipt. naming the product here would either duplicate
		-- those or need a line per product kept in step with the shop forever.
		Message = "Thank you for purchasing!",
		MessageStyle = "Special",

		-- THE CELEBRATION, on the UI layer rather than in the world.
		--
		-- a purchase almost always happens with a panel open, so a particle burst at
		-- the character would go off BEHIND the shop the player is looking at. this
		-- sits on its own ScreenGui above everything.
		--
		-- Roblox has no screen space particles, so these are pooled ImageLabels moved
		-- by the controller. the template is authored in ConfettiUI.Pieces.Piece and
		-- ships with a blank Image, which renders as a plain rectangle -- correct for
		-- confetti as-is, and it takes a texture the moment one is dropped in.
		Confetti = {
			Enabled = true,
			Screen = "ConfettiUI",
			Template = "Piece",

			-- pieces per burst, split between the two bottom corners
			Count = 56,

			-- EVERYTHING BELOW IS IN HEIGHT UNITS, converted to scale once when it is
			-- written. measuring both axes against the screen's HEIGHT is what keeps a
			-- piece square and its arc the same shape on a phone and an ultrawide --
			-- scale on both axes would squash the whole burst horizontally.
			Size = { 0.012, 0.026 },
			Speed = { 1.1, 1.9 },
			Gravity = 2.6,

			-- degrees off straight up. fired from the bottom corners INWARD, which is
			-- the party popper shape rather than a fountain
			Spread = 42,

			Life = { 1.5, 2.4 },
			Spin = { -540, 540 },

			-- the last share of a piece's life spent fading out, so nothing vanishes
			-- mid air
			Fade = 0.35,

			Colors = {
				Color3.fromRGB(255, 214, 0),
				Color3.fromRGB(255, 92, 92),
				Color3.fromRGB(92, 200, 255),
				Color3.fromRGB(126, 240, 120),
				Color3.fromRGB(220, 130, 255),
			},
		},
	},

	-- THE LOBBY LEADERBOARDS, global and across every server.
	--
	-- Path reads the value out of the profile, StoreKey names the OrderedDataStore,
	-- Model finds the board in the lobby, Header is what the sign over it says.
	--
	-- ENCODE IS THE ONE THAT MATTERS. an OrderedDataStore value is an INT64, so a
	-- score above 2^63-1 does not fail -- it SATURATES, at 9,223,372,036,854,775,807.
	-- that is where a leaderboard whose whole top ten reads 9.2Qi comes from: every
	-- one of them is pinned to the same ceiling and their real order is gone.
	--
	--   raw  store floor(value). exact, and correct for anything that cannot get near
	--        the ceiling. robux spent will never see a thousandth of it.
	--
	--   log  store floor(log10(value) * LogScale). MONOTONIC, so the ordering is
	--        identical, but a value of 1e300 becomes a key of 3e14 -- which is not
	--        just inside int64, it is inside the range a double still represents
	--        exactly (2^53). the displayed number is read back with 10^(key/LogScale).
	--
	-- strength reaches quintillions and beyond here, so it MUST be log. an encoding
	-- cannot be changed without invalidating the store, which is why StoreKey carries
	-- a version -- bump it if one ever has to change.
	Leaderboards = {
		TopCount = 50,

		-- how often a server pushes its own players up, and how often it pulls the
		-- global list back down. both are web calls with quotas, so neither wants to
		-- be fast -- a leaderboard that is a minute stale is indistinguishable from a
		-- live one to anybody reading it.
		PublishSeconds = 90,
		RefreshSeconds = 60,

		-- log10 multiplied by this before flooring. 1e12 keeps twelve decimal places
		-- of the exponent, which is far more ordering precision than any two real
		-- scores need, while the largest possible key stays tiny
		LogScale = 1e12,

		Boards = {
			{
				Id = "Strength",
				Model = "TopStrengthLeaderboard",
				Header = "Top Power",
				Path = { "Stats", "TotalStrength" },
				StoreKey = "TopTotalStrength_v1",
				Encode = "log",
				Format = "abbreviate",
			},
			{
				Id = "Cash",
				Model = "TopCashLeaderboard",
				Header = "Top Cash",
				Path = { "Cash" },
				StoreKey = "TopCash_v1",

				-- LOG, like strength, even though cash is the smaller of the two.
				--
				-- cash is never reset -- not by rebirth, not by a round -- and it is
				-- earned as a multiple of the same score strength is, so it climbs the
				-- same curve a step behind. a raw board would look fine for months and
				-- then quietly pin its whole top ten to 9.2Qi, which is the exact
				-- failure this encoding exists to avoid and the one nobody notices
				-- until the players do.
				Encode = "log",
				Format = "abbreviate",
			},

			-- a robux-spent board is Stats.RobuxSpent with Encode "raw" -- it is
			-- already tracked, so it is a block like the ones above and nothing else.
			-- left out because the lobby has two signs and the author named them.
		},
	},

	-- every player's face on the destruction bar, placed by how much of the map they
	-- personally took out.
	--
	-- a progress race: the bar already reads how much of the map is gone, and this
	-- puts each player at their own share of it. they WILL overlap and they will bunch
	-- up at the left -- a whole server flattening buildings for a round is a few
	-- percent of a million cell map, so a single player clearing MinShare of it is a
	-- long way into the round. that is understood and it is built as asked.
	MapProgress = {
		Enabled = true,

		-- a face only appears once its owner has taken this much of the MAP -- not
		-- this much of what was destroyed. at 0.01 that is one percent of every cell
		-- in the world, which is a high bar; lower it to see more faces.
		MinShare = 0.01,

		-- THE ICON'S SIZE IS NOT HERE. it is whatever HUD.TopBar.PlayerIcon is
		-- authored as, in scale, and the controller clones that untouched -- so it is
		-- resized in Studio like every other piece of this ui rather than by a number
		-- in a config file that has to be kept in step with the art.

		-- the engine's own thumbnail url. resolved by the image loader rather than
		-- fetched with GetUserThumbnailAsync, which yields, can fail, and leaves the
		-- template's mock face up when it does -- the round over panel learned that
		-- one the hard way. {id} is substituted.
		Thumb = "rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150",
	},

	-- the lobby's punching bags.
	--
	-- these exist so a player who does not want to fly out to the map still has a
	-- way to gain strength, and so the first minute of the game has something to
	-- hit. the bag swings itself and plays the punch animation on a loop, so this
	-- is an idle source, not a click source
	-- how big the character gets as it levels.
	--
	-- the NUMBERS are here; the machinery that applies them stays in
	-- VoxelConfig.Power.Size -- the attribute the scale is published on, the clamp on
	-- an avatar's own proportions, and the normalise switch. those decide how the rig
	-- is driven rather than how big anyone gets, and moving them here would put rig
	-- handling in the balance file for nothing.
	--
	-- reaches the engine through Shared/Config/PlayerSize, never by the engine
	-- requiring this file.
	Size = {
		Enabled = true,

		-- scale at level 1, and at the level cap
		Min = 0.5,
		Max = 2,

		-- where growth speeds up or slows down, shaped exactly like the rank bands in
		-- VoxelConfig.Power.PlayerLevel and normalised the same way: Max is reached at
		-- the level cap whatever the rates are. these change the FEEL of growing
		-- without ever changing how big anyone ends up.
		--
		-- separate from the rank bands on purpose, so growth can front-load harder
		-- than power does. DELETE this list to make size follow the rank bands
		-- instead, which keeps the two visually in step.
		--
		-- a list, so a variant patching it REPLACES it whole rather than merging.
		Bands = {
			{ From = 0, Rate = 6 },
			{ From = 50, Rate = 2 },
			{ From = 150, Rate = 1.5 },
		},

		-- everyone is the same size in the lobby, whatever their level.
		--
		-- the lobby is where players stand next to each other, and a level 300 at 2x
		-- among level 1s turns a shared space into a wall. it also keeps the bags,
		-- doors and spawn pad sized against one body instead of a range of them.
		--
		-- LobbyScale of 1 is normal size. set it to 0 to switch the whole thing off
		-- and let people be their real size everywhere.
		LobbyScale = 1,

		-- seconds to grow into full size on leaving the lobby, and to shrink back on
		-- returning. it is a transition rather than a snap because the change can be
		-- a doubling, and arriving already huge reads as a glitch where growing into
		-- it reads as the point of the level.
		GrowTime = 0.6,

		-- HOW HARD THE PUNCH HITS, read off the body instead of the ability rank.
		--
		-- the punch is the one ability that does not climb the rank ladder any more.
		-- it is worth AtMinSize at Min size above and AtMaxSize at Max, straight line
		-- between, so a bigger character hits harder and nothing else changes it.
		--
		-- these are POWER, not radius. power is divided by the material's hardness and
		-- the cube root of that is the radius, which means the number below tracks how
		-- much MATERIAL comes out: double it and the crater holds twice the volume, not
		-- twice the width. that is the honest way to read it and the reason it is not
		-- expressed as a multiplier on the radius.
		--
		-- the defaults are exactly what ranks 1 and 30 produced before the switch, so
		-- day one plays identically and only what DRIVES it has changed.
		--
		-- a hardness 1 material needs about 0.04 before anything comes out at all, so
		-- AtMinSize below that gives a punch that does nothing at small sizes.
		Punch = {
			AtMinSize = 0.06,
			AtMaxSize = 4.41,
		},
	},

	-- laser vision.
	--
	-- these are written INTO VoxelConfig.Weapons.Cutter by Shared/Config/Laser at
	-- load. they live here because they are how the laser PLAYS; the caps and stroke
	-- limits that stayed behind in VoxelConfig are how it runs.
	Laser = {
		-- how far the beam reaches, and what each ability rank adds
		Range = 60,
		RangePerLevel = 2.2,

		-- the cut itself. Kerf is how WIDE the slot is, Depth how far INTO the surface
		-- a pass reaches. cells removed grow roughly as Kerf squared times Depth, so
		-- these two compound -- see the clamp note below before doubling either.
		--
		-- Depth carries the power cut, and Kerf deliberately does NOT. kerf is aiming
		-- tolerance before it is damage: a cut only severs if the stroke closes, and
		-- nobody drags a straight line freehand, so narrowing it makes the laser
		-- fiddly rather than weak. reach for Depth and the intervals instead.
		Kerf = 2.7,
		Depth = 3.5,

		-- seconds between carves while the beam is sweeping, and while it is held
		-- still. the beam is DRAWN every frame regardless; these only decide how often
		-- it bites, so raising them makes it eat slower without looking any different.
		Interval = 0.057,
		DwellInterval = 0.17,

		-- shortest gap between two firings of the beam's activate effect, in seconds.
		-- the trigger can be tapped far faster than the effect reads, so this is what
		-- stops a player flicking it and standing in a strobe of their own making.
		--
		-- it gates only the flourish. tapping still fires the laser and still cuts,
		-- the beam just stops re-announcing itself every time it comes on.
		ActivateVfxCooldown = 0.6,

		-- holding the beam on one spot builds heat, and heat scales how DEEP the cut
		-- reaches. a moving beam stays cold and skims; a held beam bores.
		--
		-- this is what stops a single sweep opening a thick wall. depth at zero heat
		-- is Depth * Min, so a cold pass still breaks through something thin -- tune
		-- Min against the thinnest wall a sweep should be able to open.
		Heat = {
			-- share of Depth a completely cold beam gets. 1 disables heat entirely
			Min = 0.25,
			-- heat gained per second held still, and lost per second while sweeping
			-- or not firing. full range is 0 to 1, so Rise = 1.6 reaches hot in about
			-- half a second and Fall = 2.4 cools in under half of that.
			Rise = 1.6,
			Fall = 2.4,
			-- aim travel, in studs per second, at which the beam counts as fully
			-- sweeping and gains no heat at all. below it, heat builds proportionally
			SweepSpeed = 12,
		},

		-- how long the beam can be held, and how fast the tank comes back.
		--
		-- Max is in SECONDS of continuous fire, because that is the thing being
		-- limited -- Drain is per second, so Max 6 with Drain 1 is six seconds.
		-- separating them leaves room for a drain that is not one to one later.
		Fuel = {
			Max = 6,
			Drain = 1,
			Recharge = 0.7,
			-- idle seconds before the tank starts refilling, so tapping the beam does
			-- not top it up between shots
			RechargeDelay = 0.8,
		},
	},

	Bags = {
		-- seconds between ticks while the player is in range of a bag. THIS is the
		-- payout rate, and the PunchRate upgrade shortens it. it does not touch the
		-- player's own punch in the map, which runs on Weapons.Punch.Cooldown
		Interval = 0.6,

		-- how fast the swing animation plays, as a multiple of its authored speed.
		-- purely a look. the payout runs on Interval above and does not move with
		-- this, so the two can be tuned without watching each other.
		--
		-- the swing chain is driven by each animation ENDING, so 0 would stop the
		-- animation and with it every punch after it. it is clamped to a floor in
		-- the controller rather than trusted, but there is no reason to go near it
		AnimationSpeed = 1,
		-- THE PAD. a model inside each bag, found BY NAME AT ANY DEPTH, whose parts
		-- are the floor a player stands on to train at that bag.
		--
		-- this replaces standing anywhere within Range of the bag, and it answers a
		-- question a radius cannot: the bags are close together, so "nearest" was
		-- always a guess between two of them -- which is why the golden bag used to
		-- prompt while the player was squarely in front of a starter one. a foot on a
		-- pad is unambiguous, and it is also the thing the balance dev can SEE and
		-- move without touching config.
		--
		-- the same pad drives all three: the payout, the robux prompt on a bag they
		-- do not own, and the panel on a task-gated one.
		--
		-- A BAG WITH NO PAD FALLS BACK TO Range, deliberately, so bags keep working
		-- while the models are being built and each one switches over the moment its
		-- pad appears. once every bag has one, Range is dead.
		Stand = nil,

		-- how far down to look for the pad, from the ROOT -- which sits about three
		-- studs above the feet. enough to survive a small hop on the spot without
		-- catching somebody on a walkway above it.
		StandProbe = 8,

		-- how close the player has to stand, for bags with no pad yet
		Range = 4.5,

		-- players come back on the spawn pad. remembering the bag they logged out at
		-- put them wherever they had stopped, which is not where a join should land.
		ReturnOnJoin = false,

		-- how far in front of the bag to stand them, in studs. inside Range above or
		-- they arrive out of reach of the thing they were put there for.
		ReturnDistance = 4,

		-- how close you have to get before a LOCKED bag offers its panel.
		--
		-- deliberately tighter than Range. that one is generous so standing loosely
		-- near a bag still pays you, and the prompt inherited it -- which meant a
		-- golden bag eleven studs away kept opening the gift panel while the player
		-- was squarely in front of a starter bag punching it.
		--
		-- the gesture being detected is walking UP to the locked bag, not passing near
		-- it. a bag they are actually training at also outranks this entirely,
		-- whatever the distances -- see BagService._prompt.
		LockedPromptRange = 4.5,

		-- how far ABOVE OR BELOW a bag still counts as being at it.
		--
		-- Range and LockedPromptRange are both measured HORIZONTALLY now, because a
		-- bag's position is its model pivot and that sits several studs up the rig --
		-- more on a tall model than a short one. counted as a straight line, that
		-- height was charged against the player, so the Hacker bag read 7.2 studs from
		-- somebody stood directly underneath it and fell outside a 6 stud radius.
		--
		-- this stops "ignore the height" becoming "ignore it entirely", which would
		-- make the check an infinite column reaching up out of the lobby.
		--
		-- not about flight -- Lobby.BlockedActions refuses that in here -- but about
		-- being launched by a shockwave or a leap, and about the shape of the test
		-- being right in the first place.
		--
		-- generous, because the honest case already spends most of it: the pivot sits
		-- several studs up the rig while the player stands on the floor.
		MaxHeight = 15,

		-- seconds before walking up to a locked bag offers it again. ZERO IS OFF.
		--
		-- with it off, EVERY arrival prompts. the prompt is still edge triggered --
		-- it fires on arriving at a different locked bag, never every tick -- so
		-- standing at one does not repeat. what it does mean is that stepping out of
		-- range and back in offers again immediately, with nothing damping it.
		--
		-- raise it if walking the row of bags ever starts feeling like being sold to.
		LockedPromptCooldown = 0,

		-- WHAT ONE HIT IS WORTH, as a share of a real punch in the map.
		--
		-- 1 is exact parity: one bag hit pays what punching a wall would have paid.
		-- 0.35 is roughly a third of it, which is what the lobby was worth before and
		-- is kept for the same reason -- training is a floor under a bad round, not a
		-- replacement for playing one.
		--
		-- this replaces StrengthPerHit and PowerShare, which were a flat award that
		-- never moved. measured against map punching that came out at 52% at level 1,
		-- 1.4% at the middle of the ladder and 0.7% at the cap -- because a map punch
		-- scales linearly with power and a constant does not. a trainer that decays to
		-- nothing is worse than no trainer, because the lobby still LOOKS like a place
		-- to train and a new player cannot tell it stopped paying.
		--
		-- the bag now asks what this player's own punch would take out of a wall and
		-- pays a share of that, so it tracks the map forever. THIS IS THE ONLY DIAL --
		-- Punch.Radius, Size.Punch and StrengthPerScore all carry the bags with them
		-- now, and none of them need this touched afterwards.
		--
		-- per HIT, not per second. bags tick every Interval and a punch runs on
		-- Weapons.Punch.Cooldown, so at 0.6 against 0.7 the lobby earns about 17% more
		-- often than the map does -- a share of 0.35 is nearer 0.41 of the rate. that
		-- is deliberate and it is what Interval is for; it just is not this number.
		BiteShare = 1.2,

		-- what a bag counts as being MADE of, by Enum.Material name, priced out of
		-- VoxelConfig.Scoring.MaterialValue exactly like a real cell is.
		--
		-- Brick because that is what most walls in the maps are, so "the same as
		-- punching a wall" means the same wall a player would actually go and find.
		-- a name with no entry in that table prices at 1 rather than at nothing.
		Material = "Brick",

		-- how the bag reacts. purely feel, and purely client side -- a bag is shared,
		-- so everyone swinging at it drives their own copy of the reaction rather
		-- than the server arbitrating whose punch moved it
		Recoil = 12,
		RecoilTime = 0.18,

		-- where the bags live and what a bag is made of. the service finds them by
		-- walking this folder rather than by a fixed path, so rearranging the lobby
		-- does not need a code change
		Folder = "Bench",
		-- inside each bag: BoxingBag holds the swinging Bag and the Hinge it turns
		-- about. every part is anchored, which is exactly why the swing can be
		-- client side -- moving an anchored part locally never reaches the server,
		-- so each viewer drives their own copy of a bag everyone shares
		Rig = "BoxingBag",
		Bag = "Bag",
		Hinge = "Hinge",

		-- degrees the bag kicks over on a hit, and how long it takes to settle back
		SwingAngle = 22,
		SwingIn = 0.08,
		SwingOut = 0.45,

		-- hooks, one per hit. the sfx fires on the animation's Hit marker so the
		-- sound lands with the glove rather than with the tick
		HitVfx = "BagHit",
		HitSound = "BagHit",

		-- the ladder, keyed by the model name in the folder. Multiplier scales the
		-- strength a tick awards.
		--
		-- Pass is a gamepass id and 0 means not for sale yet -- a bag with no id is
		-- LOCKED rather than free, so an unfinished tier cannot be farmed. the
		-- starter bags are free by carrying neither Pass nor Task.
		--
		-- Task is the free gift ladder rather than robux: the x2 unlocks
		-- permanently once its tasks are done, which is why it is not a pass.
		-- names read off the lobby, not invented. there are THREE StarterBag models
		-- and that is deliberate -- a tier matches every model of its name, so the
		-- three red bags are one tier standing in three places and no queue forms
		-- at the free one.
		Tiers = {
			{ Model = "Standart", Display = "Starter", Multiplier = 1 },
			-- Panel is what walking up to it opens WHILE IT IS STILL LOCKED, named as
			-- it is registered in VoxelPanelController.
			--
			-- a locked bench otherwise does nothing whatsoever -- it is skipped before
			-- the payout, so the player stands there and no animation plays and no
			-- number moves. that is better than paying nothing silently, but it still
			-- leaves them with no idea the bench exists to be earned. this points them
			-- at the tasks that unlock it.
			--
			-- A PASS-GATED BENCH NEEDS NO PANEL. one with a Pass and no Panel prompts
			-- that gamepass directly when walked up to. Panel is for a bench gated on
			-- something that has to be EXPLAINED rather than bought, and it wins when
			-- a tier has both -- the explanation before the sale.
			{ Model = "Gold", Display = "Free", Multiplier = 2, Task = "FreeGift", Panel = "Gift" },
			{ Model = "Diamond", Display = "Diamond", Multiplier = 3, Pass = 0 }, -- Pass = 1942302456
			{ Model = "Crimson", Display = "Crimson", Multiplier = 10, Pass = 0 }, -- Pass = 1941096456
			{ Model = "Galaxy", Display = "Galaxy", Multiplier = 25, Pass = 0 }, -- Pass = 1940778463
			{ Model = "Hacker", Display = "Hacker", Multiplier = 100, Pass = 0 }, -- Pass = 1940352476
			-- no product yet. Pass 0 stays locked instead of becoming a free farm.
			{ Model = "Admin", Display = "Admin", Multiplier = 100, Pass = 0 },
		},
	},

	-- permanent upgrades bought with cash. effect adds per level, cost is BaseCost
	-- times CostGrowth to the level, every track caps at Max.
	--
	-- keep Max reachable. cost grows geometrically, so a large Max is not extra
	-- content, it is an invisible wall the player can never afford
	-- RequiresRebirth is how many rebirths a hero needs before the track can be
	-- bought at all. 0 or absent means available from level one. the row still
	-- shows, with its requirement over it, so a locked track reads as something
	-- to work towards rather than a button that does nothing.
	-- COST CURVES.
	--
	-- a level costs BaseCost * CostGrowth ^ (levels already owned), so CostGrowth is
	-- the whole shape of the track: 1.2 doubles the price every four levels, 1.4 every
	-- two.
	--
	-- Bands bend that curve partway up. each entry applies FROM its level in the TRACK
	-- -- how many of THAT upgrade they own, not the player's level, which is what the
	-- crit bands key on -- and the highest matching one wins.
	--
	-- THE CURVE STAYS CONTINUOUS ACROSS A BAND. each stretch of levels compounds at
	-- whatever growth was in force for that stretch, rather than the new rate being
	-- applied to the whole exponent -- that would make the price COLLAPSE at the
	-- boundary. 1.25^30 is 80,779x and 1.15^30 is 6,621x, so a naive swap at level 30
	-- would make level 31 twelve times cheaper than level 30.
	--
	-- so a band changes how fast the price climbs FROM THERE ON, which is the thing
	-- worth tuning, and never the price of what has already been bought.
	Upgrades = {
		-- multiplies all cash earned
		CashMultiplier = {
			EffectPerLevel = 0.2,
			BaseCost = 500,
			CostGrowth = 1.2,
			Max = 200,
			RequiresRebirth = 2,

			-- the shape of the example: 1.25 compounding over a hundred levels is
			-- astronomical, so it eases off once the track is deep. delete Bands and
			-- the track is a plain geometric curve again.
			Bands = {
				{ From = 20, CostGrowth = 1.1 },
				{ From = 35, CostGrowth = 1.05 },
			},
		},
		
		-- multiplies all strength earned, from the world and from bags alike
		StrengthMultiplier = {
			EffectPerLevel = 0.1,
			BaseCost = 100,
			CostGrowth = 1.2,
			Max = 100,
			RequiresRebirth = 0,

			-- the shape of the example: 1.25 compounding over a hundred levels is
			-- astronomical, so it eases off once the track is deep. delete Bands and
			-- the track is a plain geometric curve again.
			Bands = {
				{ From = 20, CostGrowth = 1.1 },
				{ From = 35, CostGrowth = 1.05 },
			},
		},
		-- walkspeed on the ground. flight speed is a hero stat and is not this
		Speed = { EffectPerLevel = 2, BaseCost = 25000, CostGrowth = 1.3, Max = 14, RequiresRebirth = 5 },
		-- shortens the punch cooldown. it bottoms out against the animation, so
		-- Max is low on purpose -- past a point the swing cannot physically keep up
		PunchRate = { EffectPerLevel = 0.06, BaseCost = 350000, CostGrowth = 1.4, Max = 8, RequiresRebirth = 10 },
	},

	-- rebirth resets this hero's strength and level for a permanent multiplier and
	-- one more rank of level cap.
	--
	-- it has NO PRICE. it used to cost strength, which was wrong twice over -- once
	-- because strength is experience and rebirth already resets it, and once
	-- because the number was 25,000 while level 50 needed hundreds of millions, so
	-- it was free anyway. hitting the cap is the whole requirement.
	Rebirth = {
		-- added per rebirth, so the total multiplier is 1 plus this times the count.
		-- this is the main dial for how much a rebirth is worth, and it is
		-- deliberately the only multiplier rebirth grants
		MultPerRebirth = 1,
	},

	-- heroes are a KIT, not a character. each one names which power fills which
	-- input slot, and the slots themselves are fixed -- see VoxelConfig.Controls.
	--
	-- Punch is deliberately not listed. it is universal and every hero has it
	Heroes = {
		-- the anime roster is the default now. Laser and Smash stay in the catalogue so
		-- saved progression filed under them keeps resolving.
		Default = "Tanjiro",
		Order = { "Tanjiro", "Deku", "Naruto", "Zoro", "Killua", "Denji", "Sasuke", "Luffy", "Ichigo", "Levi", "Itachi", "Vegeta", "Goku", "Gojo", "Sukuna", "Saitama", "Eren", "Jinwoo" },

		-- TEST BUILD: every hero is owned. turn off once heroes are sold or summoned.
		TestUnlockAll = false,
		-- every hero owned while playing in STUDIO only. a published server never sees
		-- this, so it is safe to leave on while testing kits.
		StudioUnlockAll = false,

		-- the equipped hero id, mirrored onto the player by HeroService so the client
		-- can answer "which ability fills this slot" without a remote. server written,
		-- so it replicates on its own.
		Attribute = "EquippedHero",
		Panel = "Heroes",

		-- EVERY HERO PAST THE FIRST IS WORTH A MULTIPLIER, on cash AND strength.
		--
		-- the starter is free and everybody has it, so owning only that one is worth
		-- nothing -- the bonus starts at the SECOND hero. owning two is x2, three is x3,
		-- and so on, which is PerHero added per extra hero rather than compounded.
		--
		-- OWNERSHIP, NOT WHICH ONE IS EQUIPPED. a player who bought Smash keeps the
		-- bonus while wearing the flying hero; they paid for the roster, not the pose.
		--
		-- Source must match a MultiplierSources key or the hud row will not appear.
		Bonus = {
			Source = "Heroes",
			-- what each owned hero past the starter adds, BY RARITY (see Summon.Rarities
			-- Bonus). PerHero is only the fallback for a hero with no rarity at all.
			PerHero = 0.1,
			ByRarity = true,
		},

		-- THE SUMMON BANNER: the only way to get the anime heroes.
		--
		-- paid with CASH or with Robux TICKETS (a ticket is one roll, used before cash).
		-- a hero already owned is refunded in cash instead.
		Summon = {
			Enabled = true,

			-- cash for one roll and for ten. ten is priced as nine.
			Cost = 10000,
			TenCost = 90000,
			-- the price grows with the player's FURTHEST rebirth, so it stays a decision
			-- late in the game: price * (1 + RebirthScale * rebirths)
			RebirthScale = 0.75,

			-- a player's very FIRST single roll is free, so every new player sees the
			-- cinematic and leaves the first session with a hero
			FirstRollFree = true,

			-- in Studio rolls are free, so the banner can be tested on a fresh save
			StudioFree = false,

			-- Chance is a weight. Refund is a duplicate's cash, as a share of ONE roll's
			-- price. Bonus is what owning the hero adds to the roster multiplier.
			Rarities = {
				Rare = { Chance = 70, Order = 1, Refund = 0.4, Bonus = 0.1, Color = Color3.fromRGB(100, 160, 255) },
				Epic = { Chance = 24, Order = 2, Refund = 0.8, Bonus = 0.25, Color = Color3.fromRGB(170, 100, 255) },
				Legendary = { Chance = 5, Order = 3, Refund = 2, Bonus = 0.5, Color = Color3.fromRGB(255, 200, 50) },
				Mythic = { Chance = 1, Order = 4, Refund = 4, Bonus = 1, Color = Color3.fromRGB(255, 60, 150) },
			},

			-- who can come out, and how rare they are
			Pool = {
				Tanjiro = "Rare", Deku = "Rare", Naruto = "Rare", Zoro = "Rare", Killua = "Rare", Denji = "Rare",
				Sasuke = "Epic", Luffy = "Epic", Ichigo = "Epic", Levi = "Epic", Itachi = "Epic", Vegeta = "Epic",
				Goku = "Legendary", Gojo = "Legendary", Sukuna = "Legendary",
				Saitama = "Mythic", Eren = "Mythic", Jinwoo = "Mythic",
			},
			-- the old heroes are not summoned, but still count for the roster bonus
			Legacy = { Smash = "Epic" },

			-- PITY. an Epic or better at least every EpicPity rolls, and a Legendary or
			-- better at LegendPity -- and THAT one is always the featured hero.
			EpicPity = 10,
			LegendPity = 60,

			-- THE FEATURED HERO, one per week, in this order and looping. when a roll
			-- lands on the featured hero's rarity it is the featured hero Share of the
			-- time. weeks start at Epoch (a Monday, 00:00 UTC).
			Featured = {
				Rotation = { "Gojo", "Saitama", "Sukuna", "Jinwoo", "Goku", "Eren" },
				Epoch = 1767571200, -- Mon 5 Jan 2026 00:00 UTC
				Week = 7 * 24 * 60 * 60,
				Share = 0.5,
			},

			-- ROBUX TICKETS. Id 0 is a product not created yet -- its button says so
			-- instead of opening a purchase. create the developer products and paste
			-- their ids here.
			-- prices are set on the products in Roblox: 1 = R$49, 10 = R$449, 50 = R$1999
			Products = {
				{ Id = 0, Rolls = 1, Price = 49 },
				{ Id = 0, Rolls = 10, Price = 449 },
				{ Id = 0, Rolls = 50, Price = 1999 },
			},

			-- the altar in the lobby that opens the banner
			Altar = { Model = "SummonAltar", Prompt = "SummonPrompt", Wait = 30 },

			-- the pose the summoned hero holds on the altar (an ANIMATION id). OFF: the
			-- copy is a physical rig, and an animation playing on it flings it off the
			-- altar. nil means it stands still, which is stable.
			Pose = nil,
		},

		-- THE EQUIPPED BUTTON TURNS RED, so a glance down the list says which hero is
		-- being worn without reading any of it. the same treatment the cape panel uses,
		-- and deliberately the same colours -- two panels that mean "this one is on"
		-- differently is worse than either choice.
		--
		-- ONLY THE EQUIPPED LOOK IS NAMED HERE. what it goes back to is the AUTHORED
		-- gradient and stroke, read off each button the first time it is drawn -- so
		-- restyling the green in Studio needs no config edit, and this file cannot end
		-- up disagreeing with the template about what normal looks like.
		Equipped = {
			Stroke = Color3.fromRGB(39, 0, 0),
			Gradient = { Color3.fromRGB(255, 46, 46), Color3.fromRGB(255, 138, 0) },
		},

		-- HOW A HERO FEELS, as multipliers over the engine's own numbers.
		--
		-- these are GAME balance -- how strong this hero is -- while the mechanism they
		-- scale stays in VoxelConfig. the arrow is the usual one: Shared/Config/HeroTuning
		-- reads this and writes it onto the engine's tables, exactly as Laser does for the
		-- cutter. VoxelConfig never learns any of it exists.
		Tuning = {
			-- WALL CLIMBING, OFF.
			--
			-- the cling-and-hop chain was too unpredictable to keep: the pose stuck, the
			-- regrab window fought the fall, and the whole thing read as unresponsive.
			-- Smash gets a stronger ordinary jump instead, below.
			--
			-- turning this back on restores the mechanic exactly as it was -- none of it
			-- was deleted. a leap that meets a wall with this off simply ends there and
			-- the player falls, still carving what it hit on the way in.
			WallJump = false,

			-- per hero movement, against whatever the engine gives everybody. 1 is
			-- unchanged, and a hero with no entry here is 1 on both.
			Movement = {
				Smash = { Jump = 1.2, Speed = 1.2 },
				Deku = { Jump = 1.2, Speed = 1.1 },
				Tanjiro = { Speed = 1.1 },
				Naruto = { Speed = 1.15 },
				Luffy = { Jump = 1.25, Speed = 1.1 },
				Saitama = { Jump = 1.3, Speed = 1.15 },
				Eren = { Jump = 1.2 },
				Killua = { Speed = 1.2 },
				Levi = { Speed = 1.15, Jump = 1.1 },
				Gojo = { Speed = 1.1 },
			},

			-- EVERY hero's basic attack carve, as a multiplier on the punch's RADIUS.
			--
			-- READ THE CUBE WARNING BEFORE TUNING THIS. VoxelConfig.Weapons.Punch says it
			-- outright: the radius is a radius, so what it removes goes with the CUBE of
			-- it. 1.2 here is a crater 20% WIDER, which holds about 1.73x the material --
			-- not 1.2x.
			--
			-- if the intent is ever 20% more MATERIAL rather than a 20% wider hole, the
			-- number is 1.063 (the cube root of 1.2) and not this one.
			PunchCarve = 1.2,

			-- and the grab's rip, the same way. 0.7 is a 30% narrower dome, measured
			-- against how it read at level 20 -- it already scaled with the power curve,
			-- it was simply starting too wide.
			GrabCarve = 0.7,

			-- THE LEAP'S IMPACT CRATER, both ways at once.
			--
			-- RADIUS ALONE WOULD NOT DO IT. the crater is a dish cut into the surface it
			-- hits, and how far it reaches THROUGH that surface is its depth -- a wider
			-- but equally shallow dish still stops dead against anything thicker than it.
			-- going through a wall is a depth question, so this scales both.
			--
			-- the hero fall landing is left alone: it shares the base numbers but passes
			-- no multiplier, so only the leap moves.
			LeapCarve = 1.5,

			-- THE THROW AIMS DOWN THE CAMERA, like the punch, which already carries
			-- CameraAim. it used to follow the MOUSE, so on a desktop the rock went
			-- wherever the cursor happened to be sitting rather than where the player was
			-- looking -- and the two are only the same under shift lock.
			--
			-- degrees ABOVE the centre line. players aim low at a target on the ground
			-- and a thrown rock falls on the way, so a few degrees of lift is the
			-- difference between landing on the thing and landing short of it. 0 aims
			-- dead centre.
			ThrowAimPitch = 4,

			-- PUNCHING WHILE CLUNG PUSHES YOU INTO WHAT YOU JUST BROKE.
			--
			-- a clung player who punches carves a pocket in the wall they are holding and
			-- then hangs in front of it, which reads as the hit not having landed. this
			-- moves them into it: far enough to settle in the pocket, and through it
			-- entirely when the punch went all the way.
			--
			-- going through is not a special case -- the cling drops on its own the moment
			-- the support behind them is gone, which is exactly the hole they just made.
			--
			--   Delay   seconds after the swing, so the carve has happened first
			--   Speed   studs per second, along the wall's inward normal
			--   Time    how long it pushes. Speed x Time is the distance, and about half
			--           the punch's crater radius is enough to sit inside it
			WallPunchNudge = { Delay = 0.12, Speed = 14, Time = 0.18 },
		},

		-- THE WAY IN. the panel has no hud button of its own -- walking up to the shop
		-- in the lobby and pressing the prompt is the entry point, the same shape the
		-- cape stand and the aura pad use.
		--
		-- the prompt is authored on the model's PrimaryPart and found BY NAME AT ANY
		-- DEPTH, so the shop can be rebuilt or reparented in the explorer without this
		-- being touched. the model is Persistent so it never streams out and takes the
		-- binding with it.
		Prompt = {
			Model = "Shop",
			Name = "HeroPrompt",
			-- seconds to wait for the lobby to replicate. controllers start before it
			-- has finished arriving and a single lookup loses that race every time.
			Wait = 30,
		},

		-- WHAT EACH ABILITY CALLS ITSELF ON A BUTTON, and whether that button is held.
		--
		-- the prompt row and the touch button both need these, and both used to get them
		-- by hardcoding "is it leap" -- the same branch written twice, in two files,
		-- neither of which would grow a third case without being edited. an ability
		-- naming itself here is what stops that happening again.
		--
		-- an ability missing from this table falls back to the action's own label, which
		-- is what the button said before any of this existed.
		-- Hold and Toggle are the two shapes a button can have, and an ability with
		-- NEITHER is the third: a press with a consequence and no state to report.
		-- flight is the only real toggle here -- the row exists to say whether you are
		-- flying -- while the laser and the leap are held, and saying "Off" about a
		-- button nobody is pressing is noise. the grab is just the grab.
		-- ICON is the picture on the TOUCH button, and only the abilities that need to
		-- replace one carry it. flight and the laser are the art the button was authored
		-- with, so they name nothing here and fall back to it -- which is what makes
		-- switching back to the flying hero restore its own icon without this file
		-- holding a second copy of an id that already lives on the button.
		--
		-- the desktop rows are NOT affected: their image is the KEY glyph, which is the
		-- same key whichever hero is holding it.
		--
		-- LABEL IS THE BUTTON, TITLE IS THE SENTENCE, and they are different words on
		-- purpose: a button is read at the edge of vision and wants the short one, while
		-- "you've unlocked Fly!" reads as a typo where "Flight" does not. Title falls
		-- back to Label, so an ability whose two names agree only writes one.
		Abilities = {
			Punch = { Label = "Punch" },
			Flight = { Label = "Fly", Title = "Flight", Toggle = true },
			Leap = { Label = "Leap", Hold = true, Icon = "rbxassetid://76382913543058" },
			Cutter = { Label = "Laser", Title = "Laser Vision", Hold = true },
			Grab = { Label = "Grab", Title = "Chunk Grab", Icon = "rbxassetid://93373255907969" },

			-- anime kits. the numbers live in Shared/Config/HeroKits, these are names only
			FlowDash = { Label = "Flow Dash", Title = "Water Flow" },
			Shunshin = { Label = "Shunshin", Title = "Body Flicker" },
			WaterWheel = { Label = "Water Wheel" },
			HinokamiKagura = { Label = "Hinokami Kagura" },
			ManchesterSmash = { Label = "Manchester Smash" },
			DetroitSmash = { Label = "Detroit Smash" },
			Rasengan = { Label = "Rasengan" },
			Rasenshuriken = { Label = "Rasenshuriken" },
			SwordDash = { Label = "Sword Dash" },
			OniGiri = { Label = "Oni Giri" },
			Asura = { Label = "Asura" },
			Godspeed = { Label = "Godspeed" },
			Thunderbolt = { Label = "Thunderbolt" },
			Whirlwind = { Label = "Godspeed: Whirlwind" },
			ChainsawDash = { Label = "Chainsaw Dash" },
			ChainsawRush = { Label = "Chainsaw Rush" },
			ChainsawMan = { Label = "Chainsaw Man" },
			FlashBlink = { Label = "Flash Blink" },
			Chidori = { Label = "Chidori" },
			Kirin = { Label = "Kirin" },
			Gatling = { Label = "Gum-Gum Gatling" },
			BajrangGun = { Label = "Bajrang Gun" },
			Shunpo = { Label = "Shunpo" },
			Getsuga = { Label = "Getsuga Tensho" },
			FinalGetsuga = { Label = "Final Getsuga Tensho" },
			ODMDash = { Label = "ODMDash" },
			SpinSlash = { Label = "Spinning Slash" },
			TitanHunter = { Label = "Titan Hunter" },
			CrowBlink = { Label = "Crow Blink" },
			Amaterasu = { Label = "Amaterasu" },
			Susanoo = { Label = "Susanoo" },
			GalickGun = { Label = "Galick Gun" },
			FinalFlash = { Label = "Final Flash" },
			Kamehameha = { Label = "Kamehameha" },
			SpiritBomb = { Label = "Spirit Bomb" },
			InfinityBlink = { Label = "Infinity Blink" },
			LapseBlue = { Label = "Lapse: Blue" },
			HollowPurple = { Label = "Hollow Purple" },
			CurseDash = { Label = "Curse Dash" },
			Dismantle = { Label = "Dismantle" },
			MalevolentShrine = { Label = "Malevolent Shrine" },
			NormalPunches = { Label = "Consecutive Normal Punches" },
			SeriousPunch = { Label = "Serious Punch" },
			TitanStomp = { Label = "Titan Stomp" },
			FoundingTitan = { Label = "The Rumbling" },
			ShadowStep = { Label = "Shadow Step" },
			ShadowExtraction = { Label = "Shadow Extraction" },
			Arise = { Label = "Arise" },
		},

		-- THREE SLOTS, AND BASIC IS ONE OF THEM.
		--
		-- this block used to say Punch was universal and left it out. it is not: a later
		-- ranged hero swaps the basic attack for an energy shot, and that is precisely
		-- what "universal" cannot express. it holds Punch for both heroes today, which
		-- is why listing it costs nothing now and would cost a refactor later.
		--
		-- an ability NAMES a controller that self-gates on its own slot -- Flight asks
		-- whether it is the Movement ability before it does anything. so a fourth
		-- ability is a new file and a row here, and the input, prompt and touch layers
		-- never learn it exists.
		--
		-- THE KEYS ARE THE PANEL'S ROW NAMES. HUD.Frames.Heroes.Scrolling holds a Laser
		-- row and a Smash row and the panel binds by name, the same way capes do -- and
		-- the key is also what a player's saved progression is filed under, so renaming
		-- one takes their level and rebirths with it. Superman was renamed to Laser once,
		-- which needed a migration; see Shared/Data/Migrations.
		Catalogue = {
			-- THE ANIME KITS. Skill is the E button, Ability is R (the ultimate).
			Tanjiro = {
				Name = "Tanjiro",
				Basic = "Punch",
				Skill = "WaterWheel",
				Ability = "HinokamiKagura",
				Cost = 0,
			},
			Deku = {
				Name = "Deku",
				Basic = "Punch",
				Skill = "ManchesterSmash",
				Ability = "DetroitSmash",
				Cost = 0,
			},
			Naruto = {
				Name = "Naruto",
				Basic = "Punch",
				Skill = "Rasengan",
				Ability = "Rasenshuriken",
				Cost = 0,
			},

			Zoro = {
				Name = "Zoro",
				Basic = "Punch",
				Skill = "OniGiri",
				Ability = "Asura",
				Cost = 0,
			},
			Killua = {
				Name = "Killua",
				Basic = "Punch",
				Skill = "Thunderbolt",
				Ability = "Whirlwind",
				Cost = 0,
			},
			Denji = {
				Name = "Denji",
				Basic = "Punch",
				Skill = "ChainsawRush",
				Ability = "ChainsawMan",
				Cost = 0,
			},
			Sasuke = {
				Name = "Sasuke",
				Basic = "Punch",
				Skill = "Chidori",
				Ability = "Kirin",
				Cost = 0,
			},
			Luffy = {
				Name = "Luffy",
				Basic = "Punch",
				Skill = "Gatling",
				Ability = "BajrangGun",
				Cost = 0,
			},
			Ichigo = {
				Name = "Ichigo",
				Basic = "Punch",
				Skill = "Getsuga",
				Ability = "FinalGetsuga",
				Cost = 0,
			},
			Levi = {
				Name = "Levi",
				Basic = "Punch",
				Skill = "SpinSlash",
				Ability = "TitanHunter",
				Cost = 0,
			},
			Itachi = {
				Name = "Itachi",
				Basic = "Punch",
				Skill = "Amaterasu",
				Ability = "Susanoo",
				Cost = 0,
			},
			Vegeta = {
				Name = "Vegeta",
				Basic = "Punch",
				Skill = "GalickGun",
				Ability = "FinalFlash",
				Cost = 0,
			},
			Goku = {
				Name = "Goku",
				Basic = "Punch",
				Skill = "Kamehameha",
				Ability = "SpiritBomb",
				Cost = 0,
			},
			Gojo = {
				Name = "Gojo",
				Basic = "Punch",
				Skill = "LapseBlue",
				Ability = "HollowPurple",
				Cost = 0,
			},
			Sukuna = {
				Name = "Sukuna",
				Basic = "Punch",
				Skill = "Dismantle",
				Ability = "MalevolentShrine",
				Cost = 0,
			},
			Saitama = {
				Name = "Saitama",
				Basic = "Punch",
				Skill = "NormalPunches",
				Ability = "SeriousPunch",
				Cost = 0,
			},
			Eren = {
				Name = "Eren",
				Basic = "Punch",
				Skill = "TitanStomp",
				Ability = "FoundingTitan",
				Cost = 0,
			},
			Jinwoo = {
				Name = "Sung Jinwoo",
				Basic = "Punch",
				Skill = "ShadowExtraction",
				Ability = "Arise",
				Cost = 0,
			},

			Laser = {
				Name = "Flying Hero",
				Basic = "Punch",
				Movement = "Flight",
				Ability = "Cutter",
				-- the starter. free, and unlocked in the profile template rather than
				-- bought, so there is no path where a player owns no hero at all
				Cost = 0,
			},

			Smash = {
				Name = "Smash Hero",
				Basic = "Punch",
				Movement = "Leap",
				Ability = "Grab",

				-- CASH OR ROBUX, as alternatives -- which is where this differs from a
				-- cape, whose Pass REPLACES its price. both buttons are authored on the
				-- Smash row and either one unlocks it.
				--
				Cost = 200000,
				Pass = 0, -- Pass = 1986182425

				-- REBIRTHS BEFORE CASH WILL BUY IT, and the Robux button deliberately
				-- ignores this -- that is what "Unlock Early" means on the row.
				--
				-- measured against the player's FURTHEST rebirth across every hero, not
				-- the equipped one: a requirement that un-meets itself the moment you
				-- switch hero is not a requirement.
				--
				-- the row's locked overlay was authored reading 10; the requirement is 3.
				-- the number on screen is written from HERE at runtime, so the two cannot
				-- drift -- there is nothing to change in the UI when this moves.
				RequiresRebirth = 3,
			},
		},
	},

	-- the lobby sits far above the voxelised world so a player can drop into it,
	-- which is also the first hero landing most players will ever do
	Lobby = {
		-- studs above the world's anchor level
		Height = 900,
		-- how long the load screen holds after the world is ready. it is not a
		-- fake wait, it is a floor -- a screen that flashes past reads as a bug
		LoadScreenMin = 1.5,

		-- everything below is found by name under Workspace.Lobby.Functional.
		--
		-- LobbyBox is the volume that defines "in the lobby", and it answers TWO
		-- questions from one test: whether powers are allowed, and which side of the
		-- hole the player is on. one volume rather than two rules that could disagree.
		Box = "LobbyBox",

		-- the drop into the map. solid and faintly visible during an intermission,
		-- open during a round -- but ONE WAY: it stays solid to anyone underneath it,
		-- so the only route back up is the Back To Lobby button.
		Hole = "LockHole",
		HoleClosedTransparency = 0.15,

		-- THE SIGN OVER THE HOLE while it is shut.
		--
		-- {time} is the seconds left, formatted the same way the round timer is.
		--
		-- two lines because there are genuinely two states. the intermission is a
		-- known length so it can be counted down, but the map has to VOXELISE before
		-- the hole opens and that takes as long as it takes -- on a big map it runs
		-- past the intermission entirely. counting down to zero and then sitting there
		-- reads as frozen, so the moment the estimate runs out the sign stops claiming
		-- to know and just says it is loading.
		HoleText = {
			Countdown = "Map loading... {time}",
			Loading = "Map loading...",
		},

		-- how often a player's lobby state is re-tested. this drives a collision
		-- group swap, so it wants to be responsive without being per-frame -- a
		-- quarter second is faster than anyone falls through a one stud plate
		CheckInterval = 0.25,

		-- input actions refused inside the box, by the name they carry in
		-- VoxelConfig.Controls.Actions.
		--
		-- only the PRESS is refused, never the release. a laser started outside and
		-- carried in has to be allowed to finish, or its end never fires and the beam
		-- stays on -- the same reason VoxelCutEnd is not gated server side.
		--
		-- ShiftLock is deliberately absent: it is a camera mode, not a power.
		BlockedActions = {
			Punch = true,
			Ability = true,
			MovementAbility = true,
		},

		-- what the player is told when one of the above is refused in the spawn zone.
		--
		-- states the RULE, not the player's location. the old wording was "Not in the
		-- lobby!", which fires precisely when they are in the lobby -- so it asserted
		-- the one thing that was false and never mentioned why the punch did nothing.
		RefusedMessage = "You can't attack in the spawn zone!",

	},

	-- the round loop. the timer is a performance budget as much as a game loop:
	-- part count only grows as damage accumulates and the reset is what clears it
	Round = {
		-- seconds after a profile loads before an UNCLAIMED round summary is put back
		-- in front of them. the panel is a client controller and it has to be up to be
		-- told; firing on the same frame the profile lands races that.
		RestoreDelay = 3,

		-- five minutes, from the design doc. everyone is sent to spawn when it ends
		-- and the next map builds during the intermission, so the intermission is
		-- also the window the voxeliser gets to work in
		-- THREE minutes: shorter rounds pay out and rotate maps twice as often as the
		-- design doc's five. if maps are routinely left mostly standing at the bell,
		-- this is too short; if they are nearly cleared, 2:30 is worth trying.
		Length = 60 * 3,

		-- ten rather than the three in the design doc, and deliberately generous.
		-- the map is TORN DOWN and rebuilt in here: anyone still on the old
		-- geometry when it goes is standing on nothing, so this has to cover
		-- getting everybody to the lobby, the restore itself, and a moment to
		-- settle. tighten it once the restore has been measured, not before.
		Intermission = 10,

		-- players are lifted to the lobby before anything is torn down, and this is
		-- how long that is given to land. the swap waits for it.
		LiftTime = 1.5,

		-- how far inside the spawn pad's edge people are placed when lifted.
		--
		-- the area comes from the PAD'S OWN SIZE, so a bigger pad spreads a fuller
		-- server out by itself and nothing here needs retuning when it is resized.
		-- this is only the border kept clear so nobody lands half off the lip.
		LiftMargin = 4,

		-- studs above the pad's top face. a short drop, purely so a character is
		-- never resolved inside the pad itself
		LiftHeight = 5,

		-- cash earned in a round is BANKED, not paid. it is only real once the round
		-- ends and the player claims it.
		--
		-- leaving before the end forfeits the bank; once the round over panel is up
		-- the money is theirs and leaving with it open still pays. that is the whole
		-- tension of a round -- there is no way to farm a map and duck out with it
		ForfeitOnLeave = true,

		-- the developer product on the round over panel
		DoubleClaimMult = 2,
	},

	-- the map rotation. no unlocks and no hardness scaling in this phase -- maps
	-- rotate like stages and every one is breakable at the same rate
	Maps = {
		-- models live in ServerStorage so they never replicate to clients and never
		-- render. exactly one is cloned into the source folder at a time and they
		-- all voxelise to the SAME origin, so they replace each other rather than
		-- coexisting -- which is what keeps the store to one map's worth of memory
		-- no matter how many ship. measured, a map is about 115 MB of snapshot.
		Folder = "Maps",

		-- played in this order, looping. a name with no model in the folder is
		-- skipped with a warning rather than stalling the rotation
		Order = { "Neighborhood", "RobloxHQ", "Crossroad", "Downtown", },

		-- repeating the same map restores from its snapshot instead of voxelising
		-- again, which is the difference between milliseconds and seconds. set false
		-- to force a full rebuild every round if a map ever fails to restore cleanly
		ReuseSnapshot = true,

		-- the golden map. one map in the rotation turns fully gold and pays five
		-- times on BOTH currencies, which is why it gets its own timer on the hud
		-- rather than being a quiet bonus
		Golden = {
			CashMultiplier = 5,
			StrengthMultiplier = 5,

			-- how often a golden map comes round, in SECONDS of wall clock.
			--
			-- a clock rather than a round count, because rounds are not a unit players
			-- can feel -- "3 rounds" means nothing until you know how long a round is,
			-- and it means something different on a map that builds slowly.
			--
			-- the clock ARMS a flag rather than picking a round. when it expires the
			-- next map built comes up gold, whenever that happens to be. so it can run
			-- out halfway through a round and nothing is out of sync -- the countdown
			-- is an estimate of when the gold arrives, and being a few seconds off at
			-- the end is invisible. a round-indexed version has to be exactly right or
			-- it visibly lies.
			EverySeconds = 30 * 60,

			-- the map is not remade in gold, it is RESKINNED.
			--
			-- voxelising collapses a map into about thirty palette entries, and the
			-- rendered chunks take their colour from there -- so a gold map is the
			-- same map with thirty colours remapped. no second model, no extra
			-- memory, and it works on any map ever added without art doing anything.
			--
			-- each colour keeps its own brightness and only its hue changes, which is
			-- what stops the map turning into a flat gold silhouette: the darkest
			-- material stays the darkest, the lightest stays the lightest.
			Dark = Color3.fromRGB(46, 30, 4),
			Light = Color3.fromRGB(255, 226, 132),

			-- below 1 lifts the midtones. most building materials sit between 0.3 and
			-- 0.6 brightness, and left alone they all land in the same muddy brown
			Contrast = 0.85,
		},
	},

	-- multipliers that belong to the SERVER rather than to a player. each one shows
	-- up as its own row in the ServerMultipliers frame
	Server = {
		-- the shop's strength boost. EVERYONE in the server gets it, which is the
		-- whole pitch -- "help everyone in the server".
		--
		-- buying it again does not extend the same multiplier, it moves UP THE
		-- LADDER, and every purchase adds Minutes to the clock. so a server that
		-- keeps buying keeps climbing, and the button always shows the step it would
		-- move to rather than the one already running.
		--
		-- strength only, deliberately. it is the progression currency, and the shop
		-- label already says "Boost Server Strength".
		Boost = {
			-- ONE PRODUCT PER STEP, so each rung carries its own price.
			--
			-- it was one id for the whole ladder at a flat price, which meant the
			-- sixteenth multiplier cost what the second did. tiering it lets the
			-- price climb with what is being bought, and the button always offers the
			-- rung above wherever the server currently is.
			--
			-- a step with Product 0 still shows and still counts as part of the
			-- ladder -- it simply cannot be bought yet, and the button says so rather
			-- than skipping the rung.
			Steps = {
				{ Mult = 2, Product = 0 }, -- Product = 3639076313
				{ Mult = 4, Product = 0 }, -- Product = 3639079610
				{ Mult = 8, Product = 0 }, -- Product = 3639083145
				{ Mult = 16, Product = 0 }, -- Product = 3639087355
			},
			Minutes = 15,

			-- the authored row and the parts inside it, all found BY NAME AT ANY DEPTH
			-- under the Shop frame -- so the row can be regrouped, restyled or moved
			-- between scrolling frames without any of this being touched.
			--
			-- every other purchasable named its button here from the start; this one
			-- did not, so nothing on the client ever bound it. the product id being 0
			-- hid that completely: an unbound button and an unsold one fail
			-- identically from the outside.
			--
			-- Row is the whole card and Button is the clickable inside it, which are
			-- different instances -- binding the card would catch no clicks, and
			-- searching the whole Shop for "Upgrade" would find other rows' buttons.
			Ui = {
				Row = "ServerBoost",
				Button = "Upgrade",
				-- the price sits INSIDE the button
				Price = "Buy",
				-- the pair either side of the arrow: where the server is, and where
				-- this purchase would take it
				Now = "Now",
				After = "After",
				-- the countdown, hidden while nothing is running
				Ends = "Ends",
				EndsText = "Ends in: %s",
			},

			-- lives in server memory, not on a profile. it belongs to the SERVER --
			-- it must not follow the buyer to their next one, and everyone already
			-- here keeps it whether or not the buyer stays
			Announce = "%s boosted server strength to x%d!",
		},
	},

	-- friends in the server. always shown even at zero, because a boost the player
	-- can see themselves earning is the point of it
	FriendBoost = {
		PerFriend = 0.1,
		Applies = { "Cash", "Strength" },

		-- the standing row in the ActiveBoosts strip, found by name at any depth.
		--
		-- ALWAYS VISIBLE, unlike the potion rows beside it, which appear only while
		-- their potion runs. this one reads 0% with nobody around and that is the
		-- point of it -- a row that vanishes at zero cannot tell a player there is
		-- something here to earn.
		--
		-- read as a PERCENT off the Friends multiplier rather than counting friends
		-- again on the client. the server already worked it out, and a second count
		-- of its own would be a number that can disagree with the one being paid.
		Row = "FriendBoost",
		Text = "Friend Boost: %s%%",
	},

	-- the permanent strength multiplier ladder, sold as DEV PRODUCTS rather than a
	-- gamepass -- a gamepass can only be bought once, and this is meant to be bought
	-- nine times.
	--
	-- buying a tier REPLACES the one below it, so x512 is 512x total and not the
	-- product of every tier bought on the way up. only the highest owned is saved,
	-- on the profile at Boosts.StrengthTier, and SetTier refuses to move downward --
	-- so a late receipt for a lower tier arriving out of order cannot demote anyone.
	--
	-- the button always offers tier owned + 1 and hides itself at the top, which is
	-- why this is an ordered list and not a dictionary.
	--
	-- prices are NOT here. each tier's robux price is set on the dashboard against
	-- its own product id and read live -- that is what makes the ladder's pricing
	-- curve tunable without a code push.
	StrengthTiers = {
		{ Mult = 1.5, Id = 0 }, -- Id = 3712353043
		{ Mult = 2, Id = 0 }, -- Id = 3639017041
		{ Mult = 4, Id = 0 }, -- Id = 3639020071
		{ Mult = 8, Id = 0 }, -- Id = 3639022386
		{ Mult = 16, Id = 0 }, -- Id = 3639024829
		{ Mult = 32, Id = 0 }, -- Id = 3639033975
		{ Mult = 64, Id = 0 }, -- Id = 3639037768
		{ Mult = 128, Id = 0 }, -- Id = 3639041463
		{ Mult = 256, Id = 0 }, -- Id = 3639049620
		{ Mult = 512, Id = 0 }, -- Id = 3639054030
	},

	-- the ladder button once every rung is owned.
	--
	-- IT STAYS ON SCREEN. it used to hide itself at the top, on the reasoning that a
	-- button which cannot do anything is worse than no button -- but the player who
	-- reaches the top is the one who paid for all nine rungs, and having their button
	-- silently disappear reads as something breaking rather than as an achievement.
	-- it says MAX instead.
	--
	-- Title takes the multiplier they ended on, so it shows what they OWN rather than
	-- the rung it would sell next -- there isn't one.
	StrengthTierMax = {
		Title = "x%d Power",
		Price = "MAX",
	},

	-- gamepasses and developer products.
	--
	-- ids go in from the creator dashboard when they exist. a zero id is treated as
	-- UNSOLD: the button hides itself rather than opening a prompt that errors, and
	-- nothing on the server registers a handler for it. so this whole block is safe
	-- to leave at zero, and each id can be filled in one at a time as it is created.
	--
	-- prices are NOT here. they are read live from the dashboard with GetProductInfo
	-- so a price change never needs a code push, and a second copy of the number here
	-- could only ever disagree with the real one.
	Products = {
		-- Button is the TextButton's name under HUD, so the shop controller can find
		-- its own buttons without a second mapping table.
		--
		-- Double STRENGTH is not here. it became the StrengthTiers ladder above --
		-- a gamepass can only be bought once and the ladder is meant to be bought
		-- nine times, so it has to be dev products.
		Passes = {
			DoubleCash = { Id = 0, Name = "Double Cash", Mult = 2, Button = "DoubleCash" }, -- Id = 1940448452
		},

		-- the four hotbar buttons, in the order they sit on screen.
		--
		-- Base is what the pack pays at level 0, BEFORE the level scaling in the
		-- StrengthPacks block further down multiplies it. what a given player
		-- actually receives is Shared/Config/StrengthPacks.Amount(level, Base).
		--
		-- the button no longer has to agree with this by hand. it used to -- Amount
		-- here was meant to match the authored "+20K" on the face of the button --
		-- and the two had ALREADY drifted apart: 3Pack read +200K against 40M in
		-- config, 4Pack read +1M against 100M. the label is now written from this
		-- number at the player's own level, so the screen cannot lie about the grant
		-- and nobody has to remember to update two places.
		--
		-- still the template's mock numbers. strength is the level currency, so these
		-- want a real balance pass against the XP curve before any go on sale.
		StrengthPacks = {
			{ Button = "1Pack", Id = 0, Base = 10000 }, -- Id = 3639362918
			{ Button = "2Pack", Id = 0, Base = 50000 }, -- Id = 3639367087
			{ Button = "3Pack", Id = 0, Base = 200000 }, -- Id = 3639374360
			{ Button = "4Pack", Id = 0, Base = 1000000 }, -- Id = 3639377727
		},

		-- the round over panel's x2. bought AFTER the round, against money already
		-- banked, so the grant is "double the pending claim" rather than a multiplier
		-- that has to be live before anything is earned
		RoundDouble = { Id = 0, Name = "Double Round Earnings", Button = "Double" }, -- Id = 3639402412

		-- BUY A REBIRTH WITHOUT PAYING FOR IT IN PROGRESS.
		--
		-- a normal rebirth wipes this hero's strength and level for the multiplier;
		-- this grants the rebirth and wipes NOTHING, which is what the button's
		-- "Lose nothing!" is promising. it is not a discount on the requirement, it is
		-- the requirement removed -- so it can be bought at any level, including
		-- before the first rebirth is even offered.
		--
		-- THE PRICE CLIMBS WITH HOW MANY YOU ALREADY HAVE. the highest tier whose
		-- MinRebirth the player has reached is the one prompted, so a rebirth 0 player
		-- is offered tier 1 and a rebirth 60 player tier 5. that shape is Turret
		-- Evolution's, breakpoints included -- the same dev tunes both and the two
		-- ladders should read the same way.
		--
		-- MinRebirth is the tunable. the Ids are set on the roblox dashboard and the
		-- prices live there, never here -- a second copy of a price could only ever
		-- disagree with the real one.
		SkipRebirth = {
			Tiers = {
				{ MinRebirth = 0,  Id = 0 }, -- Id = 3639419832
				{ MinRebirth = 3,  Id = 0 }, -- Id = 3639421393
				{ MinRebirth = 5, Id = 0 }, -- Id = 3639425621
				{ MinRebirth = 7, Id = 0 }, -- Id = 3639429607
				{ MinRebirth = 10, Id = 0 }, -- Id = 3639432539
			},
		},
	},

	-- HOW THE ROBUX STRENGTH PACKS SCALE WITH THE BUYER'S LEVEL.
	--
	-- every entry in LevelSteps is a level where the payout multiplies by Step again.
	-- with the entries below and a Step of 10, a pack pays Base under level 10, ten
	-- times Base from 10, a hundred times from 25 and so on. put the entries wherever
	-- the jumps should land -- they do not have to be evenly spaced, which is the
	-- whole reason this is a list rather than an interval.
	--
	-- SCALING STOPS AT THE LAST ENTRY. past it every level pays the same. that is a
	-- deliberate ceiling: the price on the dashboard cannot keep multiplying, so
	-- neither can the pack.
	--
	-- ported from Turret Evolution's PowerPacks, knob for knob, so tuning one game
	-- teaches the other. the VALUES are not ported and could not be -- that ladder
	-- resets level to 0 on rebirth and caps at CapPerRebirth, where ours resets to 1
	-- and runs uncapped to MaxLevel, so its entries at 43-120 would sit in a
	-- completely different part of our curve.
	--
	-- PLACEHOLDERS, pending a real balance pass. they are shaped against our rebirth
	-- ladder -- the requirement is level 10, then 30, then +20 each -- so the first
	-- two jumps land inside the opening cycle where a new player can actually see
	-- them, and the later ones sit where only a rebirthed player reaches. entries
	-- above MaxLevel would simply never fire.
	--
	-- clear LevelSteps to fall back to the evenly spaced formula instead: a step
	-- every LevelsPerStep levels up to LevelsPerStepThreshold, then every
	-- LevelsPerStepLate levels after it, forever.
	--
	-- NOT called StrengthPacks, deliberately, even though Turret's equivalent is
	-- called PowerPacks and that would have been the matching name. Products already
	-- has a StrengthPacks -- the list of the four buttons -- and two different tables
	-- sharing one name is the single mistake this project keeps making: the lookup
	-- resolves to the wrong one, returns nil for the key being read, and the guard
	-- around it skips exactly like a feature that was switched off.
	StrengthPackScaling = {
		LevelSteps = { 55, 79, 104, 152, 176, 199, 224, 248, 272, 297},
		Step = 10,
		LevelsPerStep = 25,
		LevelsPerStepThreshold = 10,
		LevelsPerStepLate = 20,
	},

	-- timed boosts bought with robux.
	--
	-- DURATION STACKS, the multiplier does not. buying a second x2 Cash while one is
	-- running makes it twenty minutes of x2, never x4 -- otherwise the cheap ten
	-- minute one is always the efficient buy and the ceiling is whatever somebody is
	-- willing to spend.
	--
	-- expiry is a UNIX TIMESTAMP on the profile, not a countdown in memory, so an
	-- hour bought with robux survives a rejoin or a server hop. a paid boost lost to
	-- a disconnect is a refund request.
	Potions = {
		Mult = 2,

		-- Row is the frame under HUD.ActiveBoosts that lights up while it runs
		Categories = {
			Cash = { Row = "CashBoost", Label = "Cash Potion" },
			Strength = { Row = "StrengthBoost", Label = "Power Potion" },
			Speed = { Row = "SpeedBoost", Label = "Speed Potion" },
		},

		-- "Everything" is not a category of its own, it is all three at once. it
		-- grants each one separately, so a player who already had cash time keeps it
		-- and simply gains the other two
		Everything = { "Cash", "Strength", "Speed" },

		Minutes = { 10, 30, 60 },

		-- one dev product per button, named <Category><Minutes> to match the buttons
		-- in the shop. zero means not on sale and the button hides
		Products = {
			Cash10 = 3639107200, Cash30 = 3639109635, Cash60 = 3639126882,
			Strength10 = 3639135834, Strength30 = 3639139421, Strength60 = 3639143661,
			Speed10 = 3639151004, Speed30 = 3639155589, Speed60 = 3639165331,
			Everything10 = 3639221409, Everything30 = 3639224717, Everything60 = 3639227190,
		},
	},

	-- the free reward panel. three tasks, all of which have to be done before Claim
	-- pays out -- there is no partial credit, which is what makes it a goal rather
	-- than a drip.
	--
	-- the reward is the GOLDEN BAG, unlocked by writing Perks.FreeGift. that key name
	-- is the contract: Bags.Tiers[2].Task is "FreeGift" and BagService reads
	-- Perks[tier.Task] directly, so renaming one without the other silently locks the
	-- bag forever.
	-- CAPES. cloth simulated by SmartBone, worn on the back, unlocked and equipped.
	--
	-- NOT AN ACCESSORY. the source project wore it through Humanoid:AddAccessory, which
	-- meant a Handle part, a BodyBackAttachment on it, an OriginalSize, an
	-- AvatarPartScaleType and a Motor6D -- five things that all had to agree, and three
	-- of them silently misplace the cape the moment it is resized. all of that existed
	-- to compute one number: where the cape sits relative to the back of the torso.
	--
	-- so the number is stored here instead and the cape is welded straight on.
	--
	-- Offset is measured from the character's OWN BodyBackAttachment, not from the
	-- torso's centre -- Roblox defines that attachment on every R15 rig and moves it
	-- when the torso scales, so the same number lands correctly on any build. to author
	-- a new cape: sit it on an R15 rig how you want it and bake
	--   UpperTorso.BodyBackAttachment.WorldCFrame:ToObjectSpace(Cape.CFrame)
	--
	-- R15 ONLY. R6 has no UpperTorso and no BodyBackAttachment, and a character without
	-- them is skipped rather than guessed at.
	-- THE EXPERIENCE EVENT advertised on the board in the lobby. following it pays a
	-- strength bonus, and the bonus stops the moment the event begins.
	Event = {
		Enabled = true,

		-- A STRING, NEVER A NUMBER. event ids are random 64 bit ints and the large
		-- ones cannot be held in a lua number without losing digits. passing this as
		-- a number does not error -- the api just returns nil, which reads exactly
		-- like "no such event" and sends you looking in the wrong place.
		Id = "7041862860292620938",

		-- WHEN IT STARTS, UTC, AND THIS IS THE SERVER'S OWN COPY.
		--
		-- the whole events api is CLIENT ONLY. the server cannot read the event at
		-- all -- not the rsvp, not the title, not even the start time -- so without a
		-- figure here it would have no idea when to take the bonus away and would be
		-- taking the client's word for that as well as for the rsvp.
		--
		-- IT HAS TO BE KEPT IN STEP BY HAND. reschedule the event on the dashboard
		-- and this has to change with it. the client reports what the real api says
		-- and the server warns when the two disagree, so drift turns up in the log
		-- rather than quietly paying a bonus into an event that already started.
		-- "new hero???", start time verified through the experience event api
		-- event id 7041862860292620938
		StartsUtc = { Year = 2026, Month = 9, Day = 19, Hour = 18, Minute = 0, Second = 24 },

		-- while signed up and before it starts. Source must match a MultiplierSources
		-- key or the hud row will not appear.
		Multiplier = 2,
		Source = "Event",

		-- how long a client may go without confirming it is still signed up before
		-- the server drops the bonus. the client re-reports on a timer, so this only
		-- bites if that stops happening.
		Heartbeat = 90,

		Sign = {
			Model = "EventSign",
			Timer = "Timer",
			Boost = "BoostText",
			Prompt = "ProximityPrompt",
			-- seconds to wait for the board to replicate before giving up. it is a
			-- WAIT and not a snapshot because the billboard arrives before the part
			-- holding the prompt does, and the one pass version lost that race every
			-- single time -- leaving the authored text sat on the sign like a clock
			-- that had stopped.
			Wait = 30,

			-- the only thing the prompt ever offers. once a player is following the
			-- event it is DISABLED rather than switched to an unfollow -- there is
			-- nothing left to ask them, and a prompt that keeps appearing reads as
			-- one that did not take. unfollowing lives on the event page.
			JoinAction = "Join Event!",

			-- the sign's line above the clock. the not-signed-up wording is the
			-- AUTHORED text, read off the label rather than named here, so it can be
			-- rewritten in Studio without a config edit.
			SignedUpText = "You're in! x2 Power until it starts",
			LiveText = "The event is live!",
			EndedText = "Event over",
		},

		-- THE SAME PROMPT THE BOARD OFFERS, BROUGHT TO THEM.
		--
		-- the board is opt in and most players never walk up to it, so this asks once
		-- a session. it is the ONLY automatic half of this feature -- the board stays
		-- exactly as manual as it was.
		--
		-- ONLY OF SOMEBODY NOT ALREADY SIGNED UP, and the check is made again at the
		-- moment it fires rather than trusted from three minutes earlier: they may have
		-- used the board in the meantime, or followed on the website with the game open.
		-- Roblox's dialog for a player who is already going is a dead end with nothing
		-- in it to accept, which reads as the game being broken.
		--
		-- CLIENT SIDE like the rest of this block. PromptRsvpToEventAsync answers for
		-- the local player and refuses to run anywhere else.
		Nudge = {
			Enabled = true,

			-- seconds in the game before it asks. long enough to land on somebody who
			-- has decided to stay rather than on top of a loading screen.
			Delay = 180,

			-- the message strip, shown just ahead of the dialog so the player reads WHY
			-- it opened. a system prompt with no explanation in front of it gets
			-- dismissed on reflex.
			--
			-- Kind is the strip's COLOUR, against Notifications.Styles.
			Text = "Sign up for free x2 boost",
			Kind = "Special",

			-- seconds between the strip appearing and the dialog opening. it only has
			-- to be long enough to read.
			Lead = 1.5,
		},
	},
	-- auras. rolled for on a pad in the lobby, one worn at a time, and the rarer the
	-- roll the bigger the strength multiplier it grants. some grant cash as well.
	--
	-- one aura, no inventory. rolling again replaces what is worn, and that is the
	-- gamble: a strong aura can be rolled away for a weaker one. deliberate, and what
	-- makes a good roll worth something.
	--
	-- Chance is "1 in N". the roll walks the catalogue rarest first, giving each aura
	-- its 1 in N before moving on, and lands on the commonest if nothing hit -- so the
	-- rare ones are exactly as rare as their number says and the commonest is the
	-- floor. luck divides N: a x2 luck roll turns 1 in 256 into 1 in 128.
	--
	-- Template is the model in ReplicatedStorage.Auras, authored on an R15 rig at 1x
	-- and found by name at any depth. the key is the row's name in the panel, the
	-- same way capes are matched; a row with no entry is hidden and an entry with no
	-- row is cloned from the first authored one.
	--
	-- the numbers here are placeholder balance, laddered off the parkour rarities
	-- the templates came over with. the shape is what matters: the harder it is to
	-- get, the more it is worth.
	Auras = {
		Enabled = true,

		Folder = "Auras",
		Panel = "Auras",

		-- what a roll costs in cash. a lucky roll is spent instead whenever the
		-- player has one -- free, and at Luck.LuckyRoll times the luck
		RollCost = 10000,

		Luck = {
			Base = 1,
			LuckyRoll = 2,
		},

		-- the multiplier source name in MultiplierService. one name for both
		-- categories, replaced rather than stacked, which is what makes "one aura"
		-- true in the maths and not only in the profile. it takes the Aura hud row.
		Source = "Aura",

		-- the reveal. standing in the trigger pad's hitbox moves the player, on their
		-- own client only, onto the destination pad -- centred on Stand, facing the
		-- camera, look system and abilities off, root anchored -- and opens the panel.
		-- closing the panel puts them back where they stepped on.
		--
		-- client sided on purpose: every player is sent to the same spot, so it has to
		-- be each client's own camera and own character, not a scene the server runs.
		--
		-- the camera sits CameraDistance in front of the stand along the destination
		-- model's facing, CameraHeight up, looking at CameraLookHeight above the feet.
		-- all three scale with the body. a part named CameraPart inside the destination
		-- model overrides that placement outright, for when this wants dressing up.
		--
		-- models are found by name at any depth under Workspace, so they can be moved
		-- or refiled without touching this
		Reveal = {
			Trigger = "Aura",
			Hitbox = "HitBox",
			Destination = "AuraDestination",
			Stand = "InnerPad",
			CameraPart = "Camera",
			CameraDistance = 9,
			CameraHeight = 2.5,
			CameraLookHeight = 2.5,
			-- A FADE, NOT A CAMERA MOVE. the camera used to fly to the stand, which
			-- meant watching the lobby slide past for most of a second every time --
			-- and the flight started before the character had been placed, so the trip
			-- was toward an empty pad. black, move everything, back.
			FadeSeconds = 0.22,
			FadeHold = 0.06,

			-- studs BEYOND THE EDGE of the trigger to put the player down on the way
			-- out. they set it off by standing in it, so returning them to the exact
			-- spot returns them into it -- and the pad fires again the moment anything
			-- clears the flag holding it back.
			ReturnClearance = 4,
			FadeGui = "FadeUI",
			FadeFrame = "Overlay",
			Wait = 30,

			-- switched off for the reveal alongside the hud. these are ScreenGuis in
			-- PlayerGui rather than frames under HUD, so they are named separately --
			-- Controls carries both the touch buttons and the keyboard hints.
			HideGuis = { "Controls" },

			-- the rest of the hud is hidden for the reveal so nothing competes with it.
			-- these children of MainUI.HUD are the ones left showing -- Frames holds the
			-- aura panel itself. only what was visible on the way in is shown again on
			-- the way out
			KeepVisible = { "Frames" },
		},

		-- seconds the equip flourish plays when a template has no BootDuration
		-- attribute of its own
		BootDuration = 1,

		-- THE REEL, driven by hand rather than by a tween.
		--
		-- a tween cannot say WHICH title is under the marker at any moment, and that is
		-- what the tick sound needs -- so the reel is stepped every frame instead, and
		-- the tick fires when the centred item changes.
		--
		-- Seconds is the whole spin. it runs at a CONSTANT speed for all but the last
		-- Slow seconds, then decelerates evenly to a stop on the winning title. an
		-- ease over the whole length reads as slowing down from the first frame, which
		-- is the opposite of a reel: a reel is fast, and then it is not.
		--
		-- Length is how many titles are on the strip. it sets the tick RATE as much as
		-- the look -- 48 over 8 seconds is a fast ratchet that spaces out as it lands.
		--
		-- Lag is the extra the server waits on top of Seconds before it swaps the aura
		-- on the body, so the new one appears as the reel lands rather than while it is
		-- still spinning.
		Reel = { Length = 48, Seconds = 4, Slow = 1, Lag = 0.2 },

		-- rolling until told to stop, on cash or on lucky rolls.
		--
		-- StopPercent is the whole point of it: auto-rolling past something rare is the
		-- one thing a player cannot undo, so anything at or under this chance halts the
		-- loop and asks. 2% catches roughly the top seven of the catalogue.
		--
		-- Gap is the pause after a spin lands before the next roll starts. without it
		-- the next roll's request cancels the previous one's pending body swap, and the
		-- aura just won on is never actually worn -- see AuraService:_wear.
		AutoRoll = {
			StopPercent = 2,
			Gap = 0.75,
		},

		-- THE RIG ON THE PAD, modelling every aura in turn.
		--
		-- built client side from the VIEWER'S OWN avatar, so each player sees themselves
		-- wearing what they are about to roll for. the rig authored in the lobby is one
		-- person and would be a statue of a stranger to everyone else; it stays as the
		-- mark for where and how big, and is hidden once ours is standing there.
		--
		-- GAP IS NOT DECORATION. particles outlive the emitter that made them, so
		-- swapping straight from one aura to the next leaves the last one's smoke hanging
		-- inside the new one for the length of its lifetime.
		--
		-- Animation is a CATALOGUE EMOTE asset id. an ordinary animation must belong to
		-- the game's owner or it refuses to load -- emotes are the exception, which is
		-- how the catalogue avatar games play them.
		Showcase = {
			Enabled = true,
			Model = "Aura",

			-- A MARKER, NOT A RIG. this was an authored R15 character, which brought a
			-- pivot somebody had moved in Studio -- it sat at the feet rather than the
			-- root, and a stud off centre horizontally -- so lining our rig up against
			-- it meant unpicking two offsets that had nothing to do with the feature.
			--
			-- an empty part says the whole of it: WHERE IT STANDS is the part's
			-- position, WHICH WAY IT FACES is its LookVector. move or rotate it in the
			-- explorer and the rig follows.
			Rig = "RigStand",
			Hold = 3,
			Gap = 0.5,
			Animation = 101573394483995,
			Wait = 30,
		},

		-- named in VFX.Sounds. Tick fires per title passing the marker, Reveal once on
		-- landing. both are blank hooks until the ids are filled in, and a blank
		-- SoundId is silent rather than an error
		Sounds = { Tick = "RollTick", Reveal = "Reveal" },

		Rarities = {
			Rare = { Colour = Color3.fromRGB(100, 150, 255), Order = 1 },
			Epic = { Colour = Color3.fromRGB(150, 100, 255), Order = 2 },
			Legendary = { Colour = Color3.fromRGB(255, 200, 50), Order = 3 },
			Mythic = { Colour = Color3.fromRGB(255, 50, 150), Order = 4 },
			Secret = { Colour = Color3.fromRGB(255, 255, 255), Order = 5 },
		},

		-- Cash is optional; an aura without one grants strength only.
		--
		-- Gradient is the two stops the name is painted with on a row the panel has to
		-- build itself. a row you authored by hand keeps its own art and never reads
		-- this -- the authored row is the truth for anything that has one.
		--
		-- an entry whose Template is not in the folder yet is listed here but is not
		-- live: it will not roll and its row stays hidden, and the server says which
		-- ones at startup. drop the model in and it joins on the next start
		Catalogue = {
			Sparkle = { Name = "Sparkle Aura", Template = "SparkleAura", Rarity = "Rare", Chance = 2, Cash = 1.10, Strength = 1.1, Gradient = { Color3.fromRGB(255, 240, 150), Color3.fromRGB(255, 200, 60) } },
			Party = { Name = "Party Aura", Template = "PartyAura", Rarity = "Rare", Chance = 3, Cash = 1.2, Strength = 1.1, Gradient = { Color3.fromRGB(255, 120, 220), Color3.fromRGB(255, 220, 80) } },
			Glitch = { Name = "Glitch Aura", Template = "GlitchAura", Rarity = "Rare", Chance = 5, Cash = 1.25, Strength = 1.15, Gradient = { Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 255, 120) } },
			Sky = { Name = "Sky Aura", Template = "SkyAura", Rarity = "Rare", Chance = 7, Cash = 1.3, Strength = 1.2, Gradient = { Color3.fromRGB(170, 225, 255), Color3.fromRGB(70, 160, 255) } },
			Flame = { Name = "Flame Aura", Template = "FlameAura", Rarity = "Rare", Chance = 10, Cash = 1.35, Strength = 1.3, Gradient = { Color3.fromRGB(255, 162, 0), Color3.fromRGB(255, 38, 0) } },
			Light = { Name = "Light Aura", Template = "LightAura", Rarity = "Rare", Chance = 20, Cash = 1.5, Strength = 1.4, Gradient = { Color3.fromRGB(255, 255, 210), Color3.fromRGB(255, 230, 120) } },
			Dark = { Name = "Dark Aura", Template = "DarkAura", Rarity = "Rare", Chance = 30, Cash = 1.55, Strength = 1.45, Gradient = { Color3.fromRGB(140, 140, 150), Color3.fromRGB(50, 50, 60) } },
			Lovely = { Name = "Lovely Aura", Template = "LovelyAura", Rarity = "Rare", Chance = 45, Cash = 1.55, Strength = 1.55, Gradient = { Color3.fromRGB(255, 130, 200), Color3.fromRGB(255, 60, 120) } },
			Cosmic = { Name = "Cosmic Aura", Template = "CosmicAura", Rarity = "Epic", Chance = 70, Cash = 1.7, Strength = 1.75, Gradient = { Color3.fromRGB(190, 130, 255), Color3.fromRGB(90, 80, 220) } },
			Gravity = { Name = "Gravity Aura", Template = "GravityAura", Rarity = "Epic", Chance = 100, Cash = 1.9, Strength = 1.85, Gradient = { Color3.fromRGB(120, 160, 255), Color3.fromRGB(60, 90, 220) } },
			Radiant = { Name = "Radiant Aura", Template = "RadiantAura", Rarity = "Epic", Chance = 150, Cash = 2.25, Strength = 2, Gradient = { Color3.fromRGB(255, 235, 150), Color3.fromRGB(255, 170, 40) } },
			Tectonic = { Name = "Tectonic Aura", Template = "TectonicAura", Rarity = "Epic", Chance = 200, Cash = 2.5, Strength = 2.3, Gradient = { Color3.fromRGB(255, 170, 90), Color3.fromRGB(150, 80, 40) } },
			Stealth = { Name = "Stealth Aura", Template = "StealthAura", Rarity = "Legendary", Chance = 240, Cash = 2.8, Strength = 2.65, Gradient = { Color3.fromRGB(170, 170, 190), Color3.fromRGB(70, 70, 90) } },
			Lightning = { Name = "Lightning Aura", Template = "LightningAura", Rarity = "Legendary", Chance = 280, Cash = 3.5, Strength = 3, Gradient = { Color3.fromRGB(255, 250, 150), Color3.fromRGB(255, 190, 40) } },
			Diamond = { Name = "Diamond Aura", Template = "DiamondAura", Rarity = "Legendary", Chance = 350, Cash = 3.8, Strength = 3.5, Gradient = { Color3.fromRGB(0, 229, 255), Color3.fromRGB(128, 215, 255) } },
			Frost = { Name = "Frost Aura", Template = "FrostAura", Rarity = "Mythic", Chance = 450, Cash = 4.2, Strength = 3.8, Gradient = { Color3.fromRGB(200, 240, 255), Color3.fromRGB(80, 170, 255) } },
			Hacker = { Name = "Hacker Aura", Template = "HackerAura", Rarity = "Mythic", Chance = 650, Cash = 4.5, Strength = 4.3, Gradient = { Color3.fromRGB(45, 207, 0), Color3.fromRGB(98, 255, 0) } },
			Pursuit = { Name = "Pursuit Aura", Template = "PursuitAura", Rarity = "Mythic", Chance = 1200, Cash = 5, Strength = 4.8, Gradient = { Color3.fromRGB(255, 120, 120), Color3.fromRGB(180, 30, 60) } },
		},

		-- lucky rolls sold for robux. an Id of 0 registers nothing and hides the
		-- row, so these are safe to leave until the products exist -- see
		-- ProductIds.md. Button is the row's name in the panel's product list
		LuckyRollProducts = {
			{ Button = "Product1", Id = 0, Amount = 1 }, -- Id = 3709981014
			{ Button = "Product2", Id = 0, Amount = 3 }, -- Id = 3709981080
			{ Button = "Product3", Id = 0, Amount = 10 }, -- Id = 3709981128
			{ Button = "Product4", Id = 0, Amount = 50 }, -- Id = 3709981219
			{ Button = "Product5", Id = 0, Amount = 100 }, -- Id = 3709981258
		},
	},


	Capes = {
		Enabled = true,

		-- where the templates live. server side, so the meshes are not handed to every
		-- client -- a worn cape replicates on its own because it is parented to the
		-- character
		Folder = "Capes",
		-- WHAT THE CAPE HANGS OFF. the resting pose is measured off the rig through
		-- these two names, so both halves move together if they are ever changed.
		--
		-- LowerTorso WAS TRIED, to get the cape out from under the look system -- the
		-- waist pitches up to eleven degrees to face where the player is looking, and
		-- anchored above that joint the camera swings the cape's mounting point. hanging
		-- it below the waist stops that completely, and it looked worse: the cape stops
		-- answering the upper body at all and reads as detached from it. steadier is not
		-- the same as better, and this is the wrong trade.
		Torso = "UpperTorso",
		Attachment = "BodyBackAttachment",
		-- the part inside a cape model that is the cape itself. everything else in
		-- there is the rig it was posed against
		Mesh = "Cape",

		-- SCALE FOLLOWS THE CHARACTER, and it has to: Size runs 0.5x at level one to 2x
		-- at the cap, so a cape baked at one size is wrong over a fourfold range.
		--
		-- read off the humanoid's own BodyHeightScale rather than the PowerScale
		-- attribute, because that value is the avatar's build TIMES the level scale --
		-- the whole answer rather than half of it.
		--
		-- BONES DO NOT SCALE WITH A MESHPART. measured: doubling Size left the bone rig
		-- exactly where it was, so the mesh renders twice as big around a rig that has
		-- not moved. CapeService scales both, and that is the only reason resizing one
		-- of these is not a one liner.
		ScaleWithCharacter = true,

		-- seconds after the size stops moving before the cape is rebuilt for the cloth
		-- simulation. growth is a tween, so this waits for it to settle rather than
		-- re-cloning the cape on every frame of it -- see CapeService._rebuild.
		RebuildDelay = 0.35,

		-- the player's OWN back items, removed so ours is the only cape on the body.
		--
		-- ONLY WHILE WEARING ONE OF OURS. a player who has not equipped a cape keeps
		-- everything they turned up in -- deleting somebody's avatar for a feature they
		-- are not using is not ours to do. taking one off puts nothing back, because
		-- the character is rebuilt from their description on the next respawn anyway.
		--
		-- Enum.AccessoryType names. Back is the category Roblox files both capes and
		-- backpacks under, which is exactly the pair that clash with this.
		--
		-- WATCHED, not swept once: accessories stream in after the character exists, so
		-- a single pass on spawn races them and usually loses.
		StripAccessories = { "Back" },

		-- WHAT THE CAPE COLLIDES WITH, and how much room it keeps.
		--
		-- Shape is what SmartBone models the limb as. legs are capsules and the torso
		-- is a box: a capsule takes its radius from the SMALLER of a part's width and
		-- depth, so modelling a torso as one would make the chest a narrow pole and
		-- leave the wide back -- the surface a cape actually lies on -- uncovered.
		--
		-- Scale and Offset are FRACTIONS OF THE LIMB'S OWN SIZE, not studs. that is
		-- what makes them safe: they keep following the character through every level
		-- up and every avatar build without a second thought.
		--
		-- Scale 1.3 on Z is a torso a third deeper than the real one, which is the
		-- standoff the cloth rests against. this is the dial to turn if the cape clips
		-- into the back -- raise it a little at a time, because too much reads as the
		-- cape floating off the body.
		--
		-- ScaleY DOES NOTHING ON A BOX. smartbone's own box test reads the height out
		-- of size.X, so a box is always as tall as the part is wide and the Y figure is
		-- never looked at. LowerTorso is 0.4 studs tall and is therefore treated as a
		-- 2 stud one, which is why it already covers most of the back -- leave that
		-- alone rather than "fixing" it, because the coverage is doing real work.
		-- capsules read every axis properly.
		Colliders = {
			-- ONE TORSO BOX, AND A BIG ONE. two were tried and fought each other:
			-- smartbone resolves a bone against each collider in turn and OVERWRITES the
			-- answer rather than combining them, so a bone inside both was placed by
			-- whichever ran last -- which could be straight into the other. that is why it
			-- stuck in the torso and almost never in the legs, which are four capsules
			-- that never overlap.
			--
			-- dropping to LowerTorso alone was worse still and looked like a fix: the box
			-- is barely a stud tall and sits at the waist, so the whole upper back had
			-- nothing to collide with. the cape stopped being thrown round the front
			-- because nothing was pushing it anywhere at all.
			--
			-- THE BOX SITS IN FRONT OF THE CAPE, NOT AROUND IT, and that is the whole
			-- idea. it is not a bigger shield -- it is the same shield moved so the cloth
			-- is never inside it.
			--
			-- a bone inside a box is pushed out through the NEAREST FACE. the cape hangs
			-- off an attachment sitting on the torso's own back face, so every attempt to
			-- make the box bigger put more of the cape inside it -- and a bone near the top
			-- back corner then leaves through the TOP, which throws the cape up and over
			-- the shoulder. enlarging it was making that worse, not better.
			--
			-- so the depth runs FORWARD instead. OffsetZ of 0.5 - ScaleZ/2 puts the back
			-- face exactly on the torso's back face whatever ScaleZ is, and the body is
			-- what fills the rest. the cape rests behind that plane, outside the box, and
			-- can only ever be pushed back the way it came -- there is no inside for it to
			-- be ejected from in the wrong direction.
			--
			-- ScaleZ 2.0 -> OffsetZ -0.5. change one and the other has to follow.
			--
			-- HEIGHT IS WHAT WAS MISSING. the three bone chains start well ABOVE the
			-- attachment the cape hangs from -- the topmost free bone sits 1.33 studs over
			-- it -- while the box only reached 0.83. the bones most able to swing were the
			-- ones with nothing above them to swing against, which is the whole
			-- over-the-shoulder route, and no amount of depth touches it.
			--
			-- ScaleY only works because of a PATCH TO SMARTBONE ITSELF. its box test read
			-- a box's height out of size.X -- plainly a typo, with size.Y and size.Z used
			-- correctly on the lines either side -- which welded height to width and made
			-- a tall box mean a wide one. that edit lives in the place file, NOT in this
			-- repo: Utilities is not one of the modules argon maps, so it survives a sync
			-- but would be lost if smartbone were ever reinstalled from source.
			-- ReplicatedStorage.SmartBone.Dependencies.Utilities, ClosestPointInBox.
			--
			-- so the three axes finally do three different jobs:
			--   X 1.3  WIDER THAN THE TORSO, to cover the shoulder line. it was 1.0 while
			--          arm capsules covered the sides -- taking those out brought a little
			--          torso clipping back, which is what proved they had been earning
			--          their place once BoneRadius went up. widening the box buys the same
			--          cover with ONE collider instead of five, and overlapping colliders
			--          are what this solver handles worst.
			--   Y 1.9  with OffsetY LIFTING it rather than lowering it. the height is
			--          spent upward, where the swinging bones are, instead of downward
			--          into the leg capsules -- two colliders overlapping is the thing
			--          that fights itself, so the box stops before it reaches them.
			--   Z 2.0  depth running FORWARD, with OffsetZ of 0.5 - ScaleZ/2 putting the
			--          back face on the torso's own back face. the cape rests behind that
			--          plane, outside the box, so it can only ever be pushed back the way
			--          it came -- there is no inside for it to be ejected from in the
			--          wrong direction, which is what threw it over the shoulder before.
			UpperTorso = {
				Shape = "Box",
				Scale = Vector3.new(1.3, 1.9, 2.0),
				Offset = Vector3.new(0, 0.19, -0.5),
			},
			-- NO ARMS, DELIBERATELY. they were added and did nothing measurable: the
			-- closest any bone ever came to an arm surface was 0.59 studs, so at the
			-- radius of the time they were never touched.
			--
			-- what changed is BoneRadius going to 0.5. that is most of the 0.59, so arms
			-- that used to be out of reach are now in it -- and they overlap the top of
			-- the torso box, which is the arrangement this solver handles worst. two
			-- colliders on one bone means the last one wins rather than both being
			-- respected.
			--
			-- so they went from doing nothing to fighting the box for the cape's shoulders.
			LeftUpperLeg = { Shape = "Capsule" },
			LeftLowerLeg = { Shape = "Capsule" },
			RightUpperLeg = { Shape = "Capsule" },
			RightLowerLeg = { Shape = "Capsule" },
		},

		-- the cloth itself. every key here is a smartbone attribute, written onto the
		-- cape on the way out -- so these are its numbers rather than something baked
		-- into the template, and changing one needs no visit to Studio.
		--
		-- BoneRadius is the thickness the solver gives each bone, and the second dial
		-- for clipping: it is how far the cloth is held off EVERYTHING, where the
		-- collider Scale above only fattens one limb. it goes on each bone rather than
		-- on the cape, which is why it is listed apart from Object.
		--
		-- Object is set straight onto the cape part. anything left out keeps
		-- smartbone's own default.
		-- TUNED HEAVY. smartbone moves a bone by
		--     Position += Velocity * (1 - Damping) + Gravity + Force
		-- so all three of these read off that one line, and the defaults it ships with
		-- are a light silk thing that keeps swinging long after a jump has landed.
		--
		--   Damping     how much momentum is THROWN AWAY each step. the big one. at
		--               smartbone's own 0.1 a bone keeps ninety percent of its speed
		--               every frame, which is why one jump rings on and on. raise it
		--               to settle sooner, lower it for a floatier cape.
		--   Gravity     the downward pull, and NOT roblox's -- it is smartbone's own
		--               figure added straight to the position, so -2 is simply twice
		--               as eager as -1 rather than any real acceleration.
		--   Force       a constant on top of gravity, pointing UP by default. it is
		--               the billow -- what holds a cape out rather than letting it
		--               hang -- and it fights every increase in weight, so it comes
		--               down as gravity goes up.
		--   Stiffness   how hard it pulls back to the pose it was authored in.
		--               LEFT ALONE deliberately: this is the knob that makes a cape
		--               feel heavy by making it stop moving at all, which reads as a
		--               painted board rather than a heavy cloth.
		--   Inertia     how much of the CHARACTER'S acceleration is pushed into the
		--               bones. zero, and it should stay zero -- raising it makes
		--               jumping throw the cape around MORE, which is backwards.
		--   Elasticity  how hard it resists being stretched
		--   ActivationDistance  studs before it stops simulating for a viewer. the
		--                       single biggest cost of a crowded server -- a cape
		--                       nobody can make out is still solving every frame.
		--
		-- no wind figures here on purpose. smartbone follows Workspace.GlobalWind,
		-- which is zero, so wind adds nothing to the cape today -- but the day anybody
		-- sets that for the weather, every cape in the game starts flapping and
		-- WindInfluence is the dial that answers for it.
		Physics = {
			-- NO FORWARD LIMIT HERE, AND THAT IS THE ANSWER RATHER THAN AN OMISSION.
			--
			-- smartbone can hard clamp a bone's position on an axis, which looked like the
			-- clean cure for a cape ending up on the chest -- a limit cannot be tunnelled
			-- through the way a collider can. it was tried and it was WORSE.
			--
			-- the clamp is measured in the CAPE'S OWN frame, and that frame is welded to
			-- UpperTorso, which the look system pitches by about eleven degrees at a full
			-- look down. gravity is not in that frame. tilt it and a bone hanging perfectly
			-- naturally three studs down reads six tenths of a stud "forward" without
			-- having moved at all -- so the clamp fires on the whole lower half of the cape
			-- every time the player looks at their feet, and hauls it inwards.
			--
			-- an axis limit is only sound if the root stays upright. this one never does.
			-- BIG ENOUGH THAT THE SPHERES TOUCH, which is the whole reason for the number.
			--
			-- collision happens at bone POINTS and nowhere else -- this library never tests
			-- the cloth surface at all. the rings of bones that actually simulate sit about
			-- 0.95 studs apart vertically, so at the old 0.3 each bone was a small sphere
			-- with half a stud of open air below it, and the mesh stretched across that gap
			-- went through the body untouched. no collider shape fixes that; there were
			-- simply not enough points to cover the cape.
			--
			-- 0.5 against 0.95 spacing, less the character's build, leaves the spheres just
			-- about meeting -- a continuous sausage down each chain rather than beads on a
			-- string.
			--
			-- THE COST IS A CAPE THAT SITS FURTHER OFF THE BACK, because this is also the
			-- distance every bone is held away from whatever it touches. if it starts
			-- looking like it is floating rather than resting, this is the number that did
			-- it, and the gaps come back as it comes down.
			BoneRadius = 0.5,

			-- HOW FAR EACH LINK MAY BEND against the one above it, in degrees.
			--
			-- this is what stops the cape ending up down the front, and it took a long
			-- time to find because it is not a collision problem at all. measured, walking
			-- backwards in shift lock: the bones reach three and a half studs in FRONT of
			-- the torso centre while never being more than a twentieth of a stud inside it.
			-- the cloth is not passing through the body -- it swings up and over the
			-- shoulders and hangs down the other side, and there is no surface between
			-- behind you and in front of you for a collider to be put on.
			--
			-- a chain that cannot fold that far cannot get there. smartbone treats 180 as
			-- off, which is what it was.
			--
			-- it is a stiffness of SHAPE rather than of motion: the cape still swings
			-- freely, it just cannot curl back on itself. too low and it goes to a plank.
			RotationLimit = 35,

			-- NO WIND BLOCK, so capes follow Workspace.GlobalWind like everything else.
			-- that is the setting, not an omission: world wind blowing upward lifts the
			-- hem, which turned out to be what stops the bottom of the cape bunching.
			--
			-- per-character wind is BUILT AND WORKING if it is ever wanted -- a wind that
			-- always crosses left to right however the player turns, rather than one fixed
			-- to the world. put this back to switch it on, nothing else:
			--
			--   Wind = {
			--     Local = Vector3.new(1, 0, 0),  -- character axes: +X right, +Y up, +Z behind
			--     Speed = 5,                     -- how far each gust pushes
			--     Strength = 2,                  -- how fast the gusts come
			--     Influence = 1,
			--     Type = "Hybrid",               -- "Sine" regular, "Noise" random, "Hybrid" both
			--   },
			--
			-- CapeService cuts the cape off from world wind and VoxelCapeController aims
			-- it every frame, both only while that block exists. it also needs the
			-- BoneTree patch that is already in the place file -- stock smartbone rewrote
			-- WindDirection from a global source every frame, so a per cape direction
			-- never survived to be used.

			-- THE CAPE IS TOLD WHERE ITS BACK IS, every frame, off the torso's own facing.
			--
			-- this is what actually keeps it off the chest. a collider fixes a clip after
			-- it has happened and loses the race when a body reverses into the cloth; a
			-- position clamp has no frame to work in that the look system does not tilt.
			-- a world space force has neither problem, and acts before the cloth is
			-- anywhere near the body rather than after.
			--
			-- NOT DRAG. real drag pushes a cape toward the front of anyone running
			-- backwards, which is the whole bug. this is a bias: back is back regardless
			-- of which way the player is travelling.
			--
			--   Base     the push while standing still. keep it small -- this is the
			--            number that decides whether a still cape hangs or floats.
			--   PerStud  added per stud per second of speed, so walking trails a little
			--            and flying streams.
			--   Max      the ceiling. against Gravity of 1.7, a Max of 0.9 leans the cape
			--            about twenty five degrees off vertical at full speed -- past
			--            roughly 1.7 it would be flying straight out behind.
			--
			-- VoxelCapeController writes it, on each client, for every cape close enough
			-- to be simulating. removing this block turns the whole thing off.
			Backward = {
				Base = 0.25,
				PerStud = 0.04,
				-- per radian per second of TURNING. a body rotating sweeps the collider
				-- through the cloth, which no static shape can catch, so this is the only
				-- thing answering for it. 180 degrees a second is about 3.1 radians.
				PerRadian = 0.12,
				-- the ceiling MATTERS more than it looks. at 1.8 this was saturating during
				-- ordinary walking and jumping -- a backward shove the size of gravity --
				-- and the cape measured WORSE than at 1.5, not better. a push hard enough to
				-- fling the cloth out is a push hard enough to fling it round.
				Max = 1.5,
			},
			Object = {
				Damping = 0.24,
				Gravity = Vector3.new(0, -1.7, 0),
				Force = Vector3.new(0, 0.1, 0),
				Stiffness = 0.2,
				Elasticity = 3,
				Inertia = 0,
				-- BOTH OF THESE, and they have to move together.
				--
				-- smartbone runs the cloth at full rate only inside ThrottleDistance,
				-- then ramps the step rate LINEARLY DOWN TO ZERO between there and
				-- ActivationDistance, and stops past it. so the cape does not simply
				-- switch off at the far number -- it gets progressively coarser from
				-- the near one, which is what reads as "it stops simulating cleanly
				-- when I zoom out a bit" long before it is out of range.
				--
				-- raising only ActivationDistance would have made that worse, not
				-- better: it lengthens the ramp, so the cape degrades more gently over
				-- a longer stretch instead of staying crisp.
				--
				-- 45 keeps it at full rate out past a normal zoomed-out camera, and 60
				-- is where it gives up. the cost is real -- every cape inside 45 studs
				-- solves every frame for every viewer -- so this is the pair to come
				-- back to if a crowded lobby ever costs frames.
				ActivationDistance = 60,
				ThrottleDistance = 45,
			},
		},

		-- the shop. no button on the hud -- it opens by walking into the stand in the
		-- lobby, so the model IS the button and the balance dev can move it freely.
		-- STANDING ON A PAD OPENS ROBLOX'S OWN PURCHASE WINDOW.
		--
		-- one entry per pad. Cape must be a Catalogue key and that cape must have a
		-- Pass, because a pad is a shortcut to one purchase rather than a shop.
		--
		-- the billboard on the pad is filled from the same two sources the shop row
		-- uses -- the live store price and the catalogue multiplier -- so a repriced
		-- pass or a retuned cape needs nothing done to the model.
		Pads = {
			{
				Model = "RainbowCapePurchase",
				Cape = "Rainbow",
				Hitbox = "HitBox",
				Gui = "GUI",
				-- seconds to wait for the model to replicate before giving up.
				-- controllers start before the lobby has finished arriving, and a
				-- single lookup loses that race every time.
				Wait = 30,
				Price = "Price",
				Multiplier = "Multiplier",
			},
			{
				Model = "SixSevenCapePurchase",
				Cape = "SixSeven",
				Hitbox = "HitBox",
				Gui = "GUI",
				Wait = 30,
				Price = "Price",
				Multiplier = "Multiplier",
			},
			-- the pad models carry a third label the billboard fills in by hand --
			-- "Only 378 Left!" -- which nothing here writes and nothing here reads. it
			-- is authored copy on the sign, not a stock count, so leave it in the model
			-- rather than adding a field for a number that does not exist.
		},

		-- NOBODY IS GIVEN A CAPE. there is no starter cape and no grant on join --
		-- every cape in the game is bought, and the whole feature is unreleased, so
		-- an account that has one has been given it by hand.
		--
		-- this was briefly a Starter key naming White, granted on first join. it and
		-- the code behind it are gone rather than switched off, because a disabled
		-- grant is still a grant waiting for somebody to flip it by accident.

		Shop = {
			Panel = "Capes",
			Model = "CapeShop",
			Hitbox = "HitBox",
			-- NO ROW TEMPLATE ANY MORE. every cape has its own authored row in the
			-- panel, carrying its own art and its own name, and this binds to them
			-- BY NAME -- a row is matched to the catalogue key that shares its name.
			-- cloning a template over the top of those would wipe the art the panel
			-- was built to hold.
			--
			-- a row with no catalogue entry is hidden, and an entry with no row warns.
			-- NO RANGE. the hitbox part IS the trigger volume -- the player is either
			-- inside it or not -- so how far the shop reaches is set by resizing that
			-- part in Studio rather than by a number here.
			--
			-- it was a horizontal distance, which is an infinite column with no
			-- vertical bound: standing in the map underneath the lobby opened it.
			-- NO COOLDOWN EITHER. opening is a pure edge trigger -- it fires on the
			-- frame the player steps into the hitbox and is not touched again until
			-- they step out -- so closing the shop while stood on the stand stays
			-- closed, and walking off and back is what brings it up.

			-- the multiplier source name. it is deliberately NOT in
			-- MultiplierSources, so it applies without taking a hud row -- the cape
			-- panel is where a player reads what their cape is worth
			Source = "Cape",

			Owned = "Owned",
			Equipped = "Equipped",
			Unequip = "Unequip",

			-- the row's two states, and the labels that carry them.
			--
			-- PRICE and WORD are separate labels, because they are laid out
			-- differently -- the price sits right of the cash icon and the word is
			-- centred across the whole button. reusing one for both meant a centred
			-- price or an off-centre word.
			-- EITHER NAME, first one found wins. the authored rows disagree with each
			-- other: Rainbow calls its label "Price" and the other eleven call theirs
			-- "Value", and eleven silently unpriced rows is what a single name buys.
			--
			-- accepting both is not tidiness -- a name that resolves on one row and
			-- not the rest fails exactly like a feature that is switched off, with the
			-- authored placeholder left sitting there looking like a real price.
			PriceLabel = { "Value", "Price" },

			-- the cash icon beside a price. absent on the robux row, which is correct
			-- -- it is not a cash price -- so this is allowed to find nothing.
			PriceIcon = "Icon",
			WordLabel = "Equip",
			EquipText = "Equip",
			EquippedText = "Equipped",

			-- the button turns red once it is ON, so a glance down the list says which
			-- cape is being worn without reading any of it.
			--
			-- the AUTHORED gradient is what it goes back to -- taken off the template
			-- on the way in rather than written here, so restyling the button in Studio
			-- needs no config edit. only the equipped look is named.
			-- and the OUTLINE goes with it -- on the word and on the button around
			-- it. a near black red against the equipped gradient, so the row reads as
			-- one deliberate state rather than a green button that changed its mind.
			--
			-- the authored colour is what it goes back to, taken off each stroke the
			-- first time that row is drawn rather than named here -- so restyling in
			-- Studio needs no config edit and only the equipped look is described.
			EquippedStroke = Color3.fromRGB(39, 0, 0),

			EquippedGradient = {
				Color3.fromRGB(255, 46, 46),
				Color3.fromRGB(255, 138, 0),
			},
		},

		Catalogue = {
			-- ============================================================
			-- TO ADD A CAPE: copy a line, and make the key match THREE
			-- things that already exist -- the model in ServerStorage.Capes,
			-- the row in the Capes panel, and nothing else. that is the
			-- whole wiring.
			--
			--   <Key>       the id. never rename one that is live -- it is
			--               what a player's save points at, and renaming it
			--               takes their cape away with no way to tell.
			--   Multiplier  STRENGTH while worn. shown as "x6 Strength".
			--   Price       cash. 0 is free.
			--   Pass        a GAMEPASS id INSTEAD of Price. the cape is then
			--               bought with robux and Price is ignored.
			--
			--               a gamepass, not a dev product, and the difference is
			--               not cosmetic: the two live in different lists on the
			--               dashboard, need different prompts, and answer to
			--               different InfoTypes. asking for product info about a
			--               pass fails outright -- which showed up as the panel
			--               quoting whatever number was authored into it and the
			--               purchase erroring with "something went wrong".
			--
			--               a pass is also OWNED FOREVER by roblox rather than by
			--               us, so ProductService re-grants it on every join and
			--               the cape cannot be lost.
			--   Order       position in the list, low to high.
			--
			-- NO Name AND NO Image. the panel already carries both on its
			-- own rows, so putting them here would be a second copy to keep
			-- in step -- and the one that drifts is always the invisible one.
			--
			-- THE NUMBERS BELOW ARE A STARTING LADDER, not a balance pass.
			-- multipliers roughly double every three rungs and prices run
			-- ahead of them on purpose, so a later cape is a goal rather
			-- than an upgrade you drift into.
			-- ============================================================

			-- free, and granted on first join -- see Capes.Starter
			White = { Multiplier = 1.5, Price = 10000, Order = 2 },

			Red = { Multiplier = 3, Price = 30000, Order = 3 },
			Orange = { Multiplier = 10, Price = 100000, Order = 4 },
			Blue = { Multiplier = 25, Price = 250000, Order = 5 },
			Black = { Multiplier = 50, Price = 500000, Order = 6 },
			Purple = { Multiplier = 75, Price = 1300000, Order = 7 },
			Green = { Multiplier = 100, Price = 2500000, Order = 8 },
			Yellow = { Multiplier = 125, Price = 5000000, Order = 9 },
			Cyan = { Multiplier = 150, Price = 10000000, Order = 10 },
			Lime = { Multiplier = 300, Price = 25000000, Order = 11 },
			Pink = { Multiplier = 600, Price = 65000000, Order = 12 },

			-- ROBUX, and the key is SixSeven because that is what the row in the
			-- panel is called -- the label on it reads "67 Cape", but a key has to
			-- be a lua identifier and "67" is not one.
			--
			-- x200 lands between Cyan and Lime on the cash ladder, which is the
			-- point of a bought cape: a shortcut past the middle of the list rather
			-- than the end of it.
			--
			-- ORDER 1.5, so it sits between Rainbow and White without renumbering
			-- the nine capes under it. Order only sorts the snapshot -- the panel's
			-- rows carry their own LayoutOrder -- so a fraction is free here.
			SixSeven = { Multiplier = 200, Pass = 0, Order = 1.5 }, -- Pass = 1968955614

			-- ROBUX, AND FIRST IN THE LIST rather than last. it is not the
			-- end of the cash ladder, it sits beside it -- which is why its
			-- multiplier is ahead of Pink's and its row is pinned to the top.
			--
			-- the Rainbow BLOCK (not the key) turns on the scrolling gradient. any cape
			-- may have one -- it is not special-cased by name anywhere, so a second
			-- animated cape needs no code.
			--
			--   Height      pixels down the cape. a continuous hue ramp rather than
			--               bands, so 128 is under three degrees a step and there are
			--               no seams between colours to see.
			--   Cycles      how many full spectrums fit down the cape at once
			--   Speed       spectrums per second
			--   Rate        redraws a second. the eye cannot tell 30 from 60 on a slow
			--               hue crawl, and this runs per client per frame otherwise.
			Rainbow = {
				Multiplier = 1000,
				Pass = 0, -- Pass = 1954980251
				Order = 1,
				Rainbow = {
					-- "Auto", "Gradient" or "Colour".
					--
					-- AUTO TRIES THE GRADIENT AND FALLS BACK ON ITS OWN. the scrolling
					-- texture needs the Mesh & Image API, which is a per experience
					-- security setting and is OFF until somebody with owner rights
					-- turns it on -- so the good version cannot simply be assumed.
					--
					-- with Auto there is nothing to remember: the cape cycles colour
					-- today and starts scrolling the moment that switch is flipped,
					-- with no config edit and no deploy. force either name to pin it.
					Mode = "Auto",

					-- WHICH WAY THE BANDS RUN AND TRAVEL, in degrees.
					--
					-- DERIVED FROM WHAT THE MESH ACTUALLY DID, not from the maths.
					-- 45 was tried and came out 2 o'clock to 7 o'clock -- so this
					-- mesh's U axis runs RIGHT TO LEFT across the cloth, and every
					-- angle below is mirrored from what the formula alone would say.
					-- nothing about the mesh exposes that; it had to be looked at.
					--
					-- where the colours TRAVEL to:
					--     0   straight down
					--   -45   bottom right   (10 o'clock -> 5 o'clock)
					--   -90   straight right (3 o'clock)
					--    45   bottom left    (2 o'clock -> 7 o'clock)
					--    90   straight left  (9 o'clock)
					--   180   straight up
					--
					-- 135 is NOT the mirror of 45 -- it flips the vertical component
					-- and sends it up and right. mirroring left to right is the sign
					-- on the angle.
					--
					-- a cape unwrapped the other way needs these mirrored again, so
					-- this table is true for THIS mesh rather than for capes.
					Angle = -45,

					-- the texture is SQUARE now, because a diagonal needs both axes.
					-- it was 4 wide when the gradient only ran down the cape.
					--
					-- every pixel is recomputed each repaint, so this is the cost dial:
					-- 64 is 4k pixels a paint, 128 is 16k for a smoothness nobody can
					-- see on a hue this gradual.
					Resolution = 64,
					Cycles = 1,
					Speed = 0.36,
					-- Saturation and Brightness are HSV, the same two sliders as the
					-- Studio colour picker -- Brightness IS the vertical bar on its
					-- right, where 1 is the top.
					--
					-- PULLED DOWN, BUT NOT HALVED, because the cape is Neon. neon
					-- treats colour as emitted light rather than as paint, so a full
					-- value hue does not read as "bright red" -- it reads as a white
					-- hot shape with a red edge, and the hue is lost inside the
					-- blowout.
					--
					-- 0.5 fixed that and took the glow with it: on neon the value IS
					-- the light, so halving it made the cape look like painted plastic
					-- pretending to glow. 0.7 is where the colours survive and the
					-- thing still emits.
					--
					-- saturation stays at 1: pulling THAT down is what would wash the
					-- colours out, which is the opposite of what is wanted.
					Saturation = 1,
					Brightness = 0.7,
					Rate = 30,
				},
			},
		},
	},

	Gift = {
		Perk = "FreeGift",

		GroupId = 197663169,

		-- seconds, not minutes, because that is what the profile accumulates. the
		-- panel divides for display
		FriendSeconds = 10 * 60,
		Seconds = 30 * 60,

		-- how often playtime is banked to the profile. a write per second would be a
		-- datastore-backed table churned sixty times a minute per player for a number
		-- nothing reads in between
		TickSeconds = 5,

		-- the tick and cross already authored on the task rows
		DoneImage = "rbxassetid://104131783478694",
		TodoImage = "rbxassetid://87230207141737",

		-- the two moments the golden trainer is worth hearing about.
		--
		-- ReadySound is the tasks finishing -- said once ever, tracked on the profile
		-- at Stats.GiftReadyTold, because the tasks stay finished and a session flag
		-- would re-announce it on every rejoin until they claimed.
		--
		-- ClaimSound is the reward actually landing.
		--
		-- both are names in VFX.Sounds, and both ship with a BLANK SoundId for the
		-- ids to be dropped in from Studio. a blank one is treated as silent, so
		-- nothing here breaks while they are empty.
		ReadySound = "GiftReady",
		ClaimSound = "GiftClaim",
		ReadyMessage = "Your Golden Trainer is ready to claim!",
	},

	-- the transient message strip above the hotbar
	Notifications = {
		-- seconds a message stays up. repeating a message re-arms this rather than
		-- adding a second copy
		Duration = 3,

		-- how many can be on screen at once. past this the oldest is recycled, so a
		-- burst cannot push the strip over the rest of the hud
		Max = 4,

		-- how long the same message keeps counting up rather than starting over. the
		-- authored labels show "(x2)" and "(x4)", so the count is the design, not an
		-- addition -- without it, spamming a button that cannot be afforded prints
		-- the same line four times and reads as a bug
		DedupeWindow = 4,

		-- WHAT A MESSAGE MEANS, IN COLOUR.
		--
		-- the strip carries three different kinds of news and they were all arriving
		-- in one colour: something refused, something gained, and something rare
		-- unlocked. a player reading a line has to work out which before the words
		-- even register, and the colour answers that before they are read at all.
		--
		-- Kind is the only thing a caller passes. everything else about the label --
		-- the font, the size, the stroke thickness -- stays authored on the template
		-- in HUD.Notifications, and only the two colours are written here.
		--
		-- Deny is the default, because a message with no kind is nearly always
		-- something that did not happen.
		-- STROKES ARE NEVER BLACK, AND SPECIAL DOES NOT FOLLOW THE RULE.
		--
		-- red and green take their own hue darkened -- the authored template ships
		-- red 255,0,0 over 56,0,0, the same hue at about a fifth of the brightness,
		-- and green mirrors it.
		--
		-- SPECIAL DOES NOT. the gold line is yellow over the SAME DARK RED as the
		-- refusals, not over a dark yellow. that is deliberate on his part and it is
		-- the thing to preserve: a dark yellow outline on yellow text has almost no
		-- contrast and the words go soft, where the red edge holds them hard against
		-- a bright sky. it is also what makes the gold line look like an event rather
		-- than a louder success.
		--
		-- read off his reference sheet, so the hues are as close as an image allows.
		-- the PAIRINGS are the part that is certain.
		-- SOUND IS PART OF THE STYLE, keyed by name in VFX.Sounds.
		--
		-- one per kind rather than one for all of them: the three already say
		-- different things with colour, and a refusal and a rare unlock arriving with
		-- the same noise would undo that. set a Sound to nil to leave that kind silent.
		Styles = {
			-- refusals. "You can't afford this!", "You don't own this"
			Deny = {
				Text = Color3.fromRGB(255, 0, 0),
				Stroke = Color3.fromRGB(56, 0, 0),
				-- the existing buzzer, already used for refused purchases
				Sound = "UIDeny",
			},
			-- anything that went right. "Upgraded!", "You can now afford ...",
			-- "You can now rebirth", "Player2 Bought Server Luck!",
			-- "Successfuly Bought x2 Cash"
			Good = {
				Text = Color3.fromRGB(0, 255, 0),
				Stroke = Color3.fromRGB(0, 56, 0),
				Sound = "NotifyGood",
			},
			-- the rare ones worth looking up for. "You have unlocked the Golden
			-- Trainer" -- gold, and reserved for it, or it stops meaning rare.
			-- the red stroke is not a mistake. see above.
			Special = {
				Text = Color3.fromRGB(255, 255, 0),
				Stroke = Color3.fromRGB(56, 0, 0),
				Sound = "NotifySpecial",
			},
		},
		DefaultStyle = "Deny",

		-- shortest gap between two notification sounds, whatever kind they are.
		--
		-- the strip can take several lines in one frame -- a level up crossing an
		-- unlock and a rebirth becoming available all land together -- and three
		-- stings on the same frame is a chord rather than three messages. the lines
		-- still all appear; only the noise is thinned.
		SoundCooldown = 0.12,

		-- how a line arrives and how it leaves, as a share of its authored size.
		--
		-- it POPS IN from small and SHRINKS AWAY on the way out, rather than blinking
		-- on and off. the strip is a stack, so several lines share the eye at once --
		-- growing in is what says "this one is new" without moving the others.
		--
		-- PopFrom is where the pop starts. under about 0.4 it reads as a zoom rather
		-- than a pop; at 1 there is no animation at all.
		PopFrom = 0.55,

		-- the shrink on the way out. it does not go to 0 -- a line that vanishes at
		-- full speed reads as a glitch, where one that eases down to a quarter and
		-- then goes is clearly leaving.
		HideTo = 0.25,
		HideTime = 0.16,
	},

	-- device tiers. a destruction game earns more from this than most, because the
	-- thing that costs frames is the thing the player came for
	Quality = {
		-- ejecta and debris are the first things to go on a weak device
		LowEjectaShare = 0.4,
		LowDebrisShare = 0.5,
	},
}

-- balance variant overlay
--
-- a second dev tunes numbers directly in studio, and anything under the paths argon
-- owns is overwritten by the next file push. so their values live outside those
-- paths, in ReplicatedStorage.Balance, which is part of the place file only.
--
-- the merge rules and the switch live in Shared/Util/Variant, shared with
-- VoxelConfig, so there is one implementation of "what a patch means" rather than
-- two that can drift apart..
--
-- EVERY block here is tunable. this file holds only numbers that decide how the game
-- plays -- getting one wrong costs a bad economy, never a broken game -- so unlike
-- VoxelConfig it needs no allow list.
--
-- the client and the server both read this module, so they can never balance against
-- different numbers.
local authoredMaxLevel = GameCache.Progression.MaxLevel

require(script.Parent.Parent.Util.Variant).Apply(GameCache, "GameCache")

-- === THE LEVEL LADDER, DERIVED ===
--
-- the ladder is owned by VoxelConfig.Power.PlayerLevel and read here, rather than
-- written down twice and held together by a comment. raising the cap is one edit in
-- one file, and the rank ceiling follows on its own.
--
-- the direction is forced and worth knowing: this file may require VoxelConfig, never
-- the reverse. so the shared numbers live on the engine side and the game side reads
-- them, not the other way round.
local Power = require(script.Parent.Parent.Voxel.VoxelConfig).Power

if GameCache.Progression.MaxLevel ~= authoredMaxLevel then
	warn(
		"[GameCache] Progression.MaxLevel is derived from VoxelConfig.Power.PlayerLevel.Max"
			.. " -- setting it here has no effect. change PlayerLevel.Max instead."
	)
end
GameCache.Progression.MaxLevel = Power.PlayerLevel.Max

return GameCache
