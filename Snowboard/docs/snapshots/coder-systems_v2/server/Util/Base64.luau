--!strict
-- Base64 для buffer ↔ string: DataStore хранит JSON, бинарная строка может быть не UTF-8 → запись упадёт.
-- Призрак (buffer от coder-ride) хранится в профиле только в base64.
local Base64 = {}

local ALPHA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local enc: { number } = {}
local dec: { [number]: number } = {}
for i = 1, 64 do
	local c = string.byte(ALPHA, i)
	enc[i - 1] = c
	dec[c] = i - 1
end
local PAD = string.byte("=")

function Base64.Encode(b: buffer): string
	local len = buffer.len(b)
	local out = buffer.create(math.ceil(len / 3) * 4)
	local o = 0
	for i = 0, len - 1, 3 do
		local a = buffer.readu8(b, i)
		local c1 = if i + 1 < len then buffer.readu8(b, i + 1) else 0
		local c2 = if i + 2 < len then buffer.readu8(b, i + 2) else 0
		local n = bit32.bor(bit32.lshift(a, 16), bit32.lshift(c1, 8), c2)
		buffer.writeu8(out, o, enc[bit32.extract(n, 18, 6)])
		buffer.writeu8(out, o + 1, enc[bit32.extract(n, 12, 6)])
		buffer.writeu8(out, o + 2, if i + 1 < len then enc[bit32.extract(n, 6, 6)] else PAD)
		buffer.writeu8(out, o + 3, if i + 2 < len then enc[bit32.extract(n, 0, 6)] else PAD)
		o += 4
	end
	return buffer.tostring(out)
end

-- nil = битая строка (старое/испорченное сохранение не ломает игру)
function Base64.Decode(s: string): buffer?
	local n = #s
	if n == 0 or n % 4 ~= 0 then
		return nil
	end
	local pad = 0
	if string.byte(s, n) == PAD then
		pad += 1
	end
	if string.byte(s, n - 1) == PAD then
		pad += 1
	end
	local out = buffer.create(n // 4 * 3 - pad)
	local o = 0
	for i = 1, n, 4 do
		local v = 0
		for k = 0, 3 do
			local c = string.byte(s, i + k)
			local d = dec[c]
			if c == PAD then
				d = 0
			elseif d == nil then
				return nil
			end
			v = bit32.bor(bit32.lshift(v, 6), d :: number)
		end
		for k = 0, 2 do
			if o < buffer.len(out) then
				buffer.writeu8(out, o, bit32.extract(v, 16 - k * 8, 8))
				o += 1
			end
		end
	end
	return out
end

return Base64
