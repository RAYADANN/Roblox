--!strict
-- PlaytimeRewardsLogic (shared): unlock math for the timed track. Cumulative seconds, not a session clock.
-- A slot unlocks when played seconds >= offsetMin * 60. Only the first unlocked, unclaimed slot can be claimed.
local PlaytimeRewardsConfig = require(script.Parent:WaitForChild("PlaytimeRewardsConfig"))

local PlaytimeRewardsLogic = {}

function PlaytimeRewardsLogic.played(seconds: number, at: number, now: number): number
	local base = math.max(0, math.floor(seconds or 0))
	if type(at) ~= "number" or type(now) ~= "number" then
		return base
	end
	return math.max(0, math.floor(base + (now - at)))
end

function PlaytimeRewardsLogic.remaining(offsetMin: number, played: number): number
	return math.max(0, offsetMin * 60 - played)
end

-- Seconds at which the last slot unlocks. Skip All sets the clock to this.
function PlaytimeRewardsLogic.maxOffsetSec(): number
	local maxMin = 0
	for _, slot in PlaytimeRewardsConfig.Slots do
		if slot.offsetMin > maxMin then
			maxMin = slot.offsetMin
		end
	end
	return maxMin * 60
end

function PlaytimeRewardsLogic.claimedSet(ids: { string }?): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, id in ids or {} do
		if type(id) == "string" then
			set[id] = true
		end
	end
	return set
end

-- index of the only slot that may be claimed right now, or nil
function PlaytimeRewardsLogic.firstClaimable(played: number, claimed: { [string]: boolean }): number?
	for i, slot in PlaytimeRewardsConfig.Slots do
		if not claimed[slot.id] then
			if played >= slot.offsetMin * 60 then
				return i
			end
			return nil
		end
	end
	return nil
end

function PlaytimeRewardsLogic.canClaim(id: string, played: number, claimed: { [string]: boolean }): (boolean, string?)
	local slot = PlaytimeRewardsConfig.Get(id)
	if not slot then
		return false, "unknown"
	end
	if claimed[id] then
		return false, "claimed"
	end
	local idx = PlaytimeRewardsLogic.firstClaimable(played, claimed)
	if idx == nil then
		return false, "nothing_claimable"
	end
	if PlaytimeRewardsConfig.Slots[idx].id ~= id then
		return false, "out_of_order"
	end
	return true, nil
end

function PlaytimeRewardsLogic.format(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local h = s // 3600
	local m = (s % 3600) // 60
	local sec = s % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, sec)
	end
	return string.format("%02d:%02d", m, sec)
end

return PlaytimeRewardsLogic
