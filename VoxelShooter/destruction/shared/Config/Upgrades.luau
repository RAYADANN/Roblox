-- the permanent upgrade tracks, in the order they appear on the panel.
--
-- a MAPPING module: every number lives in GameCache.Upgrades and this only gives
-- each track the identity a service and a UI row need -- an id, a label, and what
-- the effect actually does. retune in GameCache, restructure here.
--
-- Category tracks register a multiplier under that name and anything reading that
-- category picks them up. Kind tracks are read by one named consumer instead,
-- because their effect is not a multiplier on anything.
local Tune = require(script.Parent.GameCache).Upgrades

-- COPIES EVERY TUNED KEY, not a named list of them.
--
-- it used to name five, which made this module a silent filter on GameCache: adding
-- Bands there did nothing at all, because the service reads THIS table and Bands never
-- crossed. nothing errored -- the cost curve simply ignored a table that was sitting
-- right there in config looking like it worked.
--
-- the identity fields are set on `base` before this runs, so a tune key can never
-- overwrite an Id, a Name, a Category or a Kind: those are named here and the loop
-- only fills what the track does not already carry a meaning for.
local IDENTITY = { Id = true, Name = true, Category = true, Kind = true }

local function withTune(base, tune)
	for key, value in tune do
		if not IDENTITY[key] then
			base[key] = value
		end
	end

	base.RequiresRebirth = tune.RequiresRebirth or 0
	return base
end

return {
	withTune({ Id = "CashMultiplier", Name = "Cash", Category = "Cash" }, Tune.CashMultiplier),
	withTune({ Id = "StrengthMultiplier", Name = "Power", Category = "Strength" }, Tune.StrengthMultiplier),
	withTune({ Id = "Speed", Name = "Speed", Kind = "walkspeed" }, Tune.Speed),
	withTune({ Id = "PunchRate", Name = "Punch Rate", Kind = "punchRate" }, Tune.PunchRate),
}
