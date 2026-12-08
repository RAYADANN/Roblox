-- the saved shape of a player. every key here is what a brand new profile starts as.
--
-- the one structural idea: Heroes is a dict keyed by hero id and holds the ONLY per
-- hero data. everything else in this file is global, because everything else is.
--
-- that split is the whole cross hero design. starting a second hero gives a fresh
-- Strength curve but inherits every upgrade, every purchase and the full cash
-- income -- which is what makes a later hero less of a grind rather than a restart.
return {
	-- global currency. earned in rounds, never wiped by rebirth, spends on
	-- everything: upgrades, abilities, heroes
	Cash = 0,

	-- upgrade levels by track id, global. these are the carry over that makes a
	-- second hero cheaper
	Upgrades = {},

	-- highest tier owned, not a count. a tier ladder REPLACES rather than stacks,
	-- so only the top one is ever saved.
	--
	-- Potions is category -> UNIX EXPIRY, not a remaining duration, so an hour bought
	-- with robux keeps running across a rejoin or a server hop. duration stacks by
	-- pushing the expiry further out; the multiplier never compounds.
	Boosts = { StrengthTier = 0, Potions = {} },
	DailyLogin = { StartedAt = 0, LastClaimAt = 0, Streak = 0, BoostUntil = 0, BonusPercent = 0 },

	-- things unlocked rather than bought with cash. BagService reads a bag tier's
	-- Task straight out of here, so the key name IS the contract between the gift
	-- panel and the golden bag
	Perks = {
		DoubleCash = false,
		DoubleStrength = false,
		Vip = false,
		FreeGift = false,
	},

	-- capes bought with cash, and which one is on.
	--
	-- GLOBAL, not per hero: a cape is a cosmetic bought with global cash, so it should
	-- not vanish when a player starts a second hero -- the same reason Upgrades sit out
	-- here rather than in Heroes.
	--
	-- Owned is keyed by the CATALOGUE ID, which is why those ids must never be renamed
	-- once they are live: the key is what a player's purchase points at, and renaming
	-- one takes their cape away with no way to tell it happened.
	--
	-- Equipped is "" for none. it is checked against the catalogue on load, so a cape
	-- that gets removed leaves the player bare rather than erroring.
	Capes = { Owned = {}, Equipped = "" },

	-- the one aura worn, and the lucky rolls banked. Equipped is "" for none and is
	-- checked against the catalogue on load, the same as a cape. there is no Owned:
	-- an aura is REPLACED by the next roll, which is the whole gamble of rolling.
	--
	-- global, not per hero, for the same reason capes are.
	Auras = { Equipped = "", LuckyRolls = 0 },

	-- THE ROUND SUMMARY THEY HAVE NOT COLLECTED YET, kept whole rather than as a
	-- number, because the panel has to be rebuildable from it after a rejoin.
	--
	-- this is deliberately UNLIKE the mid-round bank, which lives in memory and is
	-- forfeited by leaving -- see CashService, which is explicit that unearned money
	-- should never be clawed back through a datastore. the difference is settlement:
	-- once the round has ended the amount is fixed and owed, so holding it here is
	-- recording a debt rather than banking a maybe.
	--
	-- Cash of 0 means there is nothing waiting and the panel stays shut.
	Winnings = {
		Cash = 0,
		Share = 0,
		Destroyed = 0,
		Mvp = "",
		MvpUserId = 0,
		MvpShare = 0,
		IsMvp = false,
	},

	-- per hero, and nothing else is.
	--
	-- Strength is XP and is never spent -- it only feeds Level. Level drives ability
	-- rank and size through VoxelConfig.Power. Rebirth wipes Strength and Level for a
	-- permanent multiplier on Strength only, never on Cash
	Heroes = {
		Tanjiro = { Strength = 0, Level = 1, Rebirth = 0 },
	},
	Equipped = "Tanjiro",

	-- WHICH HEROES MAY BE EQUIPPED, which is a different question from which ones have
	-- a record above.
	--
	-- DataService:Hero seeds a record for any id it is asked about, so the moment
	-- anything mentions Smash a Smash record exists -- "has an entry in Heroes" can
	-- therefore never mean "owns it". entitlement has to be its own fact, and this is it.
	--
	-- the starter hero is unlocked here rather than granted on join, so there is no
	-- window where a player owns no hero at all.
	Unlocked = { Tanjiro = true },

	-- HERO SUMMONS. Pity counts rolls since the last Legendary-or-better, EpicPity since
	-- the last Epic-or-better. Tickets are rolls bought with Robux and not yet used.
	Summon = { Pity = 0, EpicPity = 0, Tickets = 0, Total = 0 },

	-- the hero look (true) or the player's own avatar (false)
	HeroLook = true,

	-- Purchased is every receipt ever granted, so a repeat grant can be refused.
	-- Claimed is for grants that are held until the player collects them
	Products = { Purchased = {}, Claimed = {} },

	-- Playtime and FriendPlaytime are SECONDS, accumulated by GiftService. friend time
	-- only counts while someone on the player's friends list is in the same server,
	-- which is the whole point of that task
	-- TotalStrength is a LIFETIME total and is never reset, which is the whole reason
	-- it exists separately from the hero's Strength. that one is the current rebirth's
	-- xp and goes back to zero every rebirth -- ranking on it would drop the most
	-- committed players off the board the moment they rebirthed, which is exactly
	-- backwards.
	-- LastBag is the punching bag TIER they were training at when they left, by its
	-- model name, so rejoining puts them back in front of it. a tier rather than a
	-- specific pillar because three of them are called StarterBag -- the name cannot
	-- identify which, and a player who wanted the x1 bag does not care which x1 bag.
	-- GiftReadyTold is whether the player has been told the golden trainer is
	-- claimable. saved rather than kept per session because the announcement is a
	-- one-off: the tasks finish once and stay finished, so a session flag would
	-- re-announce it on every rejoin until they got round to claiming
	Stats = {
		Playtime = 0,
		FriendPlaytime = 0,
		RobuxSpent = 0,
		LastSeen = 0,
		BestRound = 0,
		TotalStrength = 0,
		LastBag = "",
		GiftReadyTold = false,
	},

	Settings = { Music = true, SFX = true, VFX = "High" },

	-- how far through the opening tutorial this player got.
	--
	-- Step is the INDEX into GameCache.Tutorial.Steps that they are currently on, so
	-- 1 is the first beat and Done is what marks the end -- a step count past the end
	-- of the list would go wrong the moment a beat is added or removed.
	--
	-- persisted rather than restarted per session, because the middle beat asks for
	-- level 10 and that is not a one-sitting ask. a player who logs off at 6/10 comes
	-- back to 6/10.
	-- Favourited is whether the favourite nudge has been SHOWN, not whether they
	-- actually favourited -- nothing can tell us that. it exists so the ask happens
	-- once in a player's life rather than every session.
	-- Started is what separates "has progress" from "is mid tutorial".
	--
	-- the skip heuristics ask whether a player already has levels or upgrades, which
	-- is the right question for somebody who predates the tutorial and the wrong one
	-- for somebody currently DOING it -- its own steps tell them to go and level up
	-- and to buy an upgrade, so following it makes them look exactly like a player who
	-- should never have been shown it. once this is set the heuristics are not asked
	-- again and the tutorial resumes where it left off.
	Tutorial = { Step = 1, Done = false, Favourited = false, Started = false },

	-- the highest funnel STEP already reported for this player, per funnel.
	--
	-- saved because both funnels are once-per-player-for-life: the session id is the
	-- user id, so Roblox ignores a step it has already seen from them and re-sending
	-- one is pure waste. levels reset on every rebirth, so without this a player who
	-- rebirths twenty times re-crosses level 5 twenty times and reports it each time.
	--
	-- it is a HIGH WATER MARK, never lowered. that is what makes the Levels funnel
	-- read as "the furthest this player ever got" rather than "where they are now".
	Funnels = { Level = 0, Rebirth = 0 },

	Meta = { FirstJoinUtc = 0, Version = 1 },
}
