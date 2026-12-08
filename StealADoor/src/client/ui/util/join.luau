--!strict
-- join (ui v1): shallow merge of prop tables (later wins).
local function join(...: { [any]: any }?): { [any]: any }
	local out = {}
	for i = 1, select("#", ...) do
		local t = select(i, ...)
		if t then
			for k, v in t do
				out[k] = v
			end
		end
	end
	return out
end

return join
