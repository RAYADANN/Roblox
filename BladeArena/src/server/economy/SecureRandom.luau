--!strict
-- Криптостойкая случайность для кейсов (сервер). У Roblox нет CSPRNG-API, но GUID v4 (HttpService:GenerateGUID)
-- — 122 случайных бита из криптографического источника ОС. Берём 52 бита (13 hex-цифр, без нибла версии)
-- → равномерное число [0, 1) с точностью double. Не сидируется, не предсказывается по прошлым броскам.

local HttpService = game:GetService("HttpService")

local SecureRandom = {}

local TWO52 = 2 ^ 52

function SecureRandom.float(): number
	local hex = string.gsub(HttpService:GenerateGUID(false), "-", "") -- 32 hex; [13] — версия "4", [17] — вариант
	local bits = string.sub(hex, 1, 12) .. string.sub(hex, 14, 14)
	local n = tonumber(bits, 16) :: number
	return n / TWO52
end

-- Целое [lo, hi].
function SecureRandom.int(lo: number, hi: number): number
	return lo + math.min(math.floor(SecureRandom.float() * (hi - lo + 1)), hi - lo)
end

return SecureRandom
