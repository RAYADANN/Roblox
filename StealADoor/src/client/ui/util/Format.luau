--!strict
-- Format (ui v1): numbers and time for every label. Big numbers like Steal An Egg: 950, 5.9K, 2.5M, 100M, 1.2B, 300T.
local Format = {}

local STEPS = { 1e18, 1e15, 1e12, 1e9, 1e6, 1e3 }
local NAMES = { "Qn", "Qd", "T", "B", "M", "K" }

function Format.Short(n: number): string
	if n ~= n then
		return "0"
	end
	local neg = n < 0
	n = math.abs(n)
	local out: string? = nil
	for i, step in STEPS do
		if n >= step then
			local v = n / step
			local s = if v >= 100 then ("%d"):format(math.floor(v)) else ("%.1f"):format(math.floor(v * 10) / 10)
			out = (s:gsub("%.0$", "")) .. NAMES[i]
			break
		end
	end
	if not out then
		if n < 10 and n ~= math.floor(n) then
			out = (("%.1f"):format(math.floor(n * 10) / 10):gsub("%.0$", ""))
		else
			out = tostring(math.floor(n))
		end
	end
	return (if neg then "-" else "") .. (out :: string)
end

function Format.Money(n: number): string
	return "$" .. Format.Short(n)
end

function Format.PerSec(n: number): string
	return "$" .. Format.Short(n) .. "/s"
end

-- 1,234,567
function Format.Commas(n: number): string
	local s = tostring(math.floor(math.abs(n)))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return (if n < 0 then "-" else "") .. out
end

-- 0:45 · 5:07 · 1:02:03
function Format.Clock(sec: number): string
	sec = math.max(0, math.ceil(sec))
	local h, m, s = sec // 3600, sec % 3600 // 60, sec % 60
	if h > 0 then
		return ("%d:%02d:%02d"):format(h, m, s)
	end
	return ("%d:%02d"):format(m, s)
end

-- 45s · 5m 07s · 2h 05m
function Format.Span(sec: number): string
	sec = math.max(0, math.ceil(sec))
	if sec < 60 then
		return ("%ds"):format(sec)
	elseif sec < 3600 then
		return ("%dm %02ds"):format(sec // 60, sec % 60)
	end
	return ("%dh %02dm"):format(sec // 3600, sec % 3600 // 60)
end

-- x1.5 · x2 · x14
function Format.Mult(m: number): string
	local s = ("%.2f"):format(m):gsub("0+$", ""):gsub("%.$", "")
	return "x" .. s
end

return Format
