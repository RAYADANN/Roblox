local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
local ROBUX = utf8.char(0xE002)

-- a multiplier, exactly, with trailing zeros trimmed. 1, 1.1, 1.06, 4.
--
-- NOT RoundNice, which snaps to halves for display and turns both 1.06 and 1.1
-- into "1" -- so every upgrade row read x1 -> x1 and looked like the button did
-- nothing. rounding is right for a headline number and wrong for a value the
-- player is being asked to buy.
function Format.Multiplier(value: number): string
	local text = string.format("%.2f", value)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	return text
end

function Format.Robux(price): string
	local number = tonumber(price)
	if not number then
		return ROBUX .. tostring(price)
	end
	return ROBUX .. Format.Commas(number)
end

function Format.PetName(id: string?, variant: string?): string
	local base = tostring(id or ""):gsub("(%l)(%u)", "%1 %2")
	if variant and variant ~= "" then
		return variant .. " " .. base
	end
	return base
end

function Format.Abbreviate(value: number): string
	if value < 1000 then
		return tostring(math.floor(value))
	end

	local tier = math.floor(math.log(value, 1000))
	tier = math.clamp(tier, 1, #SUFFIXES - 1)

	local scaled = value / (1000 ^ tier)
	local text = string.format("%.1f", scaled):gsub("%.0$", "")
	return text .. SUFFIXES[tier + 1]
end

function Format.Commas(value: number): string
	local whole = tostring(math.floor(value))
	local formatted = whole:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

function Format.RoundNice(value: number): number
	if value <= 0 then
		return 0
	end
	local exp = math.floor(math.log(value, 10))
	local pow = 10 ^ (exp - 1)
	local lead = math.floor(value / pow / 5 + 0.5) * 5
	return lead * pow
end

function Format.Time(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	local secs = seconds % 60

	if hours > 0 then
		return string.format("%d:%02d:%02d", hours, minutes, secs)
	end
	return string.format("%d:%02d", minutes, secs)
end

-- a countdown, always HH:MM:SS.
--
-- NOT Format.Time, which drops the hours once there are none left. a row that reads
-- 1:00:05 and then 59:58 a moment later has changed width and meaning at the same
-- time, and the eye reads the second one as an hour until it catches up.
function Format.Clock(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d:%02d", math.floor(seconds / 3600), math.floor((seconds % 3600) / 60), seconds % 60)
end

return Format

