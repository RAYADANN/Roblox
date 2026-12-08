--!strict
-- PlaytimeRewardsConfig (shared): the 12-slot timed track (React window Rewards).
-- Unlock times are minutes of cumulative playtime, not wall-clock and not a login streak.
-- Same slot pattern as Anime Tycoon: money, money, golden case, then the rest of that track.
-- Kart has no golden / diamond / galaxy cases, so those tiers grant the existing bucks-shop cases:
--   golden → SkillCase, diamond → KillFxCase, galaxy → BucksCarCase.
-- Bucks amounts are the tycoon coin values / 1000, so they sit next to the daily calendar (100–350).
local PlaytimeRewardsConfig = {}

export type Slot = {
	id: string,
	offsetMin: number,
	kind: "Bucks" | "Case",
	amount: number?,
	caseId: string?,
	tier: "golden" | "diamond" | "galaxy"?,
}

PlaytimeRewardsConfig.Slots = {
	{ id = "r1", offsetMin = 0, kind = "Bucks", amount = 50 },
	{ id = "r2", offsetMin = 5, kind = "Bucks", amount = 120 },
	{ id = "r3", offsetMin = 10, kind = "Case", tier = "golden", caseId = "SkillCase" },
	{ id = "r4", offsetMin = 15, kind = "Bucks", amount = 280 },
	{ id = "r5", offsetMin = 25, kind = "Bucks", amount = 450 },
	{ id = "r6", offsetMin = 35, kind = "Case", tier = "diamond", caseId = "KillFxCase" },
	{ id = "r7", offsetMin = 45, kind = "Bucks", amount = 750 },
	{ id = "r8", offsetMin = 60, kind = "Bucks", amount = 1100 },
	{ id = "r9", offsetMin = 75, kind = "Bucks", amount = 1600 },
	{ id = "r10", offsetMin = 90, kind = "Case", tier = "galaxy", caseId = "BucksCarCase" },
	{ id = "r11", offsetMin = 105, kind = "Case", tier = "diamond", caseId = "KillFxCase" },
	{ id = "r12", offsetMin = 120, kind = "Case", tier = "galaxy", caseId = "BucksCarCase" },
} :: { Slot }

local byId: { [string]: Slot } = {}
for _, slot in PlaytimeRewardsConfig.Slots do
	byId[slot.id] = slot
end

function PlaytimeRewardsConfig.Get(id: string): Slot?
	return byId[id]
end

return PlaytimeRewardsConfig
