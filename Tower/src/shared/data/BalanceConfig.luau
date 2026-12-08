--!strict
-- All balance numbers (GDD 3, 5, 6). Logic reads from here; no literals in code.

export type RarityId = "common" | "rare" | "epic" | "legendary" | "mythic"
export type MutationId = "normal" | "gold" | "shadow" | "celestial"
export type Grade = "perfect" | "good" | "auto"

local BalanceConfig = {}

-- Multiplies every power number equally; balance is unchanged (GDD 5.2).
BalanceConfig.POWER_SCALE = 1

-- Floor requirement (GDD 5.2)
BalanceConfig.EARLY_FLOOR_REQ = { 30, 55, 90 }
BalanceConfig.FLOOR_REQ_BASE = 90
BalanceConfig.FLOOR_REQ_GROWTH = 1.55
BalanceConfig.BOSS_REQ_MULT = 2
BalanceConfig.BOSS_EVERY = 10
BalanceConfig.MVP_MAX_FLOOR = 30

-- Fighter power (GDD 6.2)
BalanceConfig.FIGHTER_BASE_POWER = 60
BalanceConfig.FIGHTER_GROWTH = 1.30
BalanceConfig.BOSS_FIGHTER_MULT = 1.5
BalanceConfig.STARTER_POWER = 35

BalanceConfig.RARITY_ORDER = { "common", "rare", "epic", "legendary", "mythic" } :: { RarityId }

BalanceConfig.RARITY_MULT = {
    common = 0.30,
    rare = 0.45,
    epic = 0.70,
    legendary = 1.10,
    mythic = 2.00,
} :: { [RarityId]: number }

BalanceConfig.MUTATION_ORDER = { "normal", "gold", "shadow", "celestial" } :: { MutationId }

BalanceConfig.MUTATIONS = {
    normal = { chance = 0.923, mult = 1 },
    gold = { chance = 0.06, mult = 2 },
    shadow = { chance = 0.015, mult = 3 },
    celestial = { chance = 0.002, mult = 6 },
} :: { [MutationId]: { chance: number, mult: number } }

-- Recruit tables by floor position inside a world (GDD 6.3): 1–3, 4–6, 7–9, boss.
BalanceConfig.RECRUIT_TABLES = {
    early = { common = 0.80, rare = 0.18, epic = 0.02, legendary = 0, mythic = 0 },
    mid = { common = 0.60, rare = 0.30, epic = 0.09, legendary = 0.01, mythic = 0 },
    late = { common = 0.45, rare = 0.35, epic = 0.15, legendary = 0.045, mythic = 0.005 },
    boss = { common = 0.30, rare = 0.35, epic = 0.22, legendary = 0.11, mythic = 0.02 },
} :: { [string]: { [RarityId]: number } }

-- Team (GDD 3): base slots, +1 after each listed floor is cleared.
BalanceConfig.TEAM_SLOTS_BASE = 3
BalanceConfig.TEAM_SLOT_FLOORS = { 10, 20 }

-- Training (GDD 6.5): next level costs TRAIN_COST_BASE × GROWTH^L, multiplier TRAIN_MULT^L.
BalanceConfig.TRAIN_COST_BASE = 30
BalanceConfig.TRAIN_COST_GROWTH = 2
BalanceConfig.TRAIN_MULT = 1.15

-- Dojo (GDD 6.4)
BalanceConfig.PEDESTALS_START = 6
BalanceConfig.PEDESTALS_MAX = 20
BalanceConfig.PEDESTAL_COST_BASE = 150
BalanceConfig.PEDESTAL_COST_GROWTH = 2
BalanceConfig.INCOME_PER_POWER = 0.02 -- coins per second per point of power on a pedestal
BalanceConfig.INCOME_TICK_SEC = 1
BalanceConfig.INVENTORY_MAX = 60
BalanceConfig.RELEASE_INCOME_SEC = 30
BalanceConfig.DOJO_REACH_STUDS = 20

-- Rewards (GDD 5.4, 6.4)
BalanceConfig.FARM_COIN_FRACTION = 0.10 -- of a fresh Common's power on this floor
BalanceConfig.FARM_COIN_MULT = 3
BalanceConfig.FIRST_CLEAR_COIN_MULT = 3 -- × farm reward
BalanceConfig.FARM_RECRUIT_CHANCE = 0.12

-- Fight (GDD 5.1, 13.2)
BalanceConfig.FIGHT_DURATION_SEC = 15
BalanceConfig.TIMING_BONUS_MAX = 0.30 -- whole team; split evenly across ults
BalanceConfig.GOOD_BONUS_FRACTION = 0.5 -- Good = half of Perfect
BalanceConfig.ULT_RING_SEC = 1.2
BalanceConfig.ULT_AUTO_SEC = 2.0 -- an unpressed ult fires itself, no bonus
BalanceConfig.ULT_FIRST_READY_SEC = 2.5
BalanceConfig.ULT_LAST_READY_MARGIN_SEC = 3.5 -- last ult auto-fires before the fight ends
BalanceConfig.ULT_JITTER_SEC = 0.4
-- Ring progress p = (t − readyAt) / ULT_RING_SEC. Perfect around the close, Good before it.
BalanceConfig.PERFECT_FROM = 0.80
BalanceConfig.PERFECT_TO = 1.10
BalanceConfig.GOOD_FROM = 0.45
BalanceConfig.PING_TOLERANCE_SEC = 0.15
BalanceConfig.CHALLENGE_REACH_STUDS = 40
BalanceConfig.CHALLENGE_COOLDOWN_SEC = 1

-- Onboarding (GDD 7): floors up to this are always won while the player is new.
BalanceConfig.ONBOARDING_SAFE_FLOOR = 3

return BalanceConfig
