--!strict
-- Глобальные балансовые числа. В логике — ссылки, не литералы.

local Constants = {}

Constants.REBIRTH_BASE_COST = 50000
Constants.REBIRTH_EXPONENT = 5
Constants.REBIRTH_MULT_PER = 0.1

Constants.UPGRADE_COST_MULT = 1.15

Constants.MINE_COOLDOWN_SEC = 0.08
Constants.MAX_MINE_BATCH = 8

-- USP hitscan, carried from Aim Map. The carve is the only new number:
-- small on purpose so a shot opens a hole without rebuilding the chunk like a punch.
Constants.USP_DAMAGE_BODY = 34
Constants.USP_DAMAGE_HEAD = 100
Constants.USP_FIRE_COOLDOWN_SEC = 0.22
Constants.USP_MAX_RANGE_STUDS = 400
Constants.USP_ORIGIN_SLACK_STUDS = 8
Constants.BULLET_CARVE_RADIUS = 1.6
Constants.FIRE_RATE_MAX_PER_SEC = 8

return Constants
