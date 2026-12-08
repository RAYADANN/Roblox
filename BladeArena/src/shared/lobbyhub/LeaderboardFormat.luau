--!strict
-- Подписи значений лидербордов (clientside и тесты). Чистые функции.

local LeaderboardFormat = {}

LeaderboardFormat.ROBUX = "\u{E002}" -- значок Robux в шрифтах Roblox

function LeaderboardFormat.comma(n: number): string
	local s = tostring(math.floor(math.abs(n) + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return if n < 0 then "-" .. out else out
end

-- 0 → "0m", 59 мин → "59m", 125 мин → "2h 5m", ≥ 1000 ч → "1,234h"
function LeaderboardFormat.time(seconds: number): string
	local m = math.floor(math.max(seconds, 0) / 60)
	local h = m // 60
	if h >= 1000 then
		return LeaderboardFormat.comma(h) .. "h"
	elseif h > 0 then
		return `{h}h {m % 60}m`
	end
	return `{m}m`
end

function LeaderboardFormat.value(kind: string, v: number): string
	if kind == "time" then
		return LeaderboardFormat.time(v)
	elseif kind == "robux" then
		return LeaderboardFormat.ROBUX .. " " .. LeaderboardFormat.comma(v)
	elseif kind == "elo" then
		return LeaderboardFormat.comma(v)
	end
	return LeaderboardFormat.comma(v)
end

return LeaderboardFormat
