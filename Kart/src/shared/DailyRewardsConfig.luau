--!strict
-- DailyRewardsConfig (shared, ui-react 07.11): the 7-day login calendar (React window src/client/ui/windows/Rewards).
-- MOCK rewards — wait for Daniil. kind = "Bucks" (amount) | "Case" (caseId → BucksShopConfig.Cases, one case).
-- The server (coder: Net ClaimDaily + profile field DailyRewards) must read THIS table.
local DailyRewardsConfig = {}

DailyRewardsConfig.Days = {
	{ kind = "Bucks", amount = 100 },
	{ kind = "Bucks", amount = 150 },
	{ kind = "Case", caseId = "SkillCase" },
	{ kind = "Bucks", amount = 250 },
	{ kind = "Bucks", amount = 350 },
	{ kind = "Case", caseId = "KillFxCase" },
	{ kind = "Case", caseId = "BucksCarCase", big = true }, -- day 7: the big prize (tall tile)
}

-- the streak resets if a day is missed (proposal; Daniil decides) — the window only shows what the server says
DailyRewardsConfig.ResetOnMiss = true

return DailyRewardsConfig
