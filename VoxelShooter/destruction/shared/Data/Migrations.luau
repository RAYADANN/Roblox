-- profile shape changes, applied in order on load.
--
-- a new KEY needs no migration. the template is reconciled into every profile on
-- load, so an added field arrives at its default on its own. what needs a step here
-- is anything the default cannot express: a key renamed, a scalar becoming a table,
-- a unit changing, or a value that has to be computed from what is already saved.
--
-- steps run from the profile's stored version up to CurrentVersion, so a profile
-- three versions behind runs three steps in order. never edit an existing step once
-- players have run it; add another.
return {
	CurrentVersion = 2,

	steps = {
		-- the starter hero's id became Laser, to match its row in the Heroes panel and
		-- the ability that names it. the id is what a player's Strength, Level and
		-- Rebirth are filed under, so the record has to be carried across by hand --
		-- letting the template reconcile a fresh Laser in would wipe every existing
		-- player's progression and look exactly like a data loss bug.
		--
		-- IT OVERWRITES RATHER THAN FILLING A GAP, and that is the whole point of the
		-- order: profile:Reconcile() runs BEFORE these steps, so by the time this is
		-- reached the template has already put an empty level 1 Laser record in. a
		-- "keep whichever is already there" version of this would keep the empty one
		-- and throw away everything that was earned.
		[2] = function(data)
			local old = data.Heroes and data.Heroes.Superman
			if old then
				data.Heroes.Laser = old
				data.Heroes.Superman = nil
			end

			if data.Equipped == "Superman" or data.Equipped == nil then
				data.Equipped = "Laser"
			end

			data.Unlocked = data.Unlocked or {}
			data.Unlocked.Laser = true
		end,
	},
}
