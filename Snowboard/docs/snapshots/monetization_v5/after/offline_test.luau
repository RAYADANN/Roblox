local CC, BC, PC, WC, BU, EC, CO = M.CaseConfig, M.BoardConfig, M.ProductConfig, M.WeeklyConfig, M.BundleConfig, M.EconomyConfig, M.CosmeticConfig
for _, c in CC.List do
	local sum = 0
	local parts = {}
	for _, it in c.Items do
		sum += it.Chance
		table.insert(parts, ("%s(%s) %.2f%%"):format(it.Id, it.Rarity, it.Chance))
	end
	print(c.Id, c.Kind, #c.Items, ("sum=%.3f"):format(sum), "pity", c.PityMin)
	if c.Id == "Secret" then print("  " .. table.concat(parts, ", ")) end
	-- roll test
	local cnt = {}
	local seed = 12345; local rng = { NextNumber = function() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end }
	for i = 1, 100000 do
		local it = CC.Roll(c, rng:NextNumber(), false)
		cnt[it.Rarity] = (cnt[it.Rarity] or 0) + 1
	end
	local s = {}
	for r, n in cnt do table.insert(s, r .. "=" .. n) end
	print("  roll:", table.concat(s, " "))
	local p = CC.Roll(c, 0.999, true)
	print("  pity sample:", p.Id, p.Rarity)
end
print("products", #PC.List)
for _, p in PC.List do io = nil; print("  ", p.Key, p.Kind, p.PriceR, p.OneTime) end
for _, t in { 1762819200, 1762819200 + 604800, 1762819200 + 2 * 604800, 1762819200 + 3*604800 } do
	local r = WC.Current(t)
	local ids = {}
	for _, e in r.items do table.insert(ids, e.Id .. (e.Cash and ("/$" .. e.Cash) or ("/R" .. e.PriceR))) end
	print("week", r.week, table.concat(ids, ", "), "endsAt", r.endsAt, "left h", (r.endsAt - t) / 3600)
end
for _, b in BU.List do
	for _, id in b.Boards do assert(BC.ById[id], "bundle board " .. id) end
	for _, id in b.Items do assert(CO.ById[id], "bundle item " .. id) end
	print("bundle", b.Id, b.PriceR, b.ValueR, "-" .. BU.Savings(b.Id) .. "%")
end
for _, id in EC.Robux.StarterPack.BoardPool do assert(BC.ById[id]) end
for _, id in EC.Robux.StarterPack.Items do assert(CO.ById[id]) end
for _, e in WC.Pool do assert(if e.Kind == "Board" then BC.ById[e.Id] else CO.ById[e.Id], e.Id) end
local best = { MaxSpeed = 0, Stability = 0, Grip = 0 }
for _, b in BC.List do if not b.RobuxOnly then for k in best do best[k] = math.max(best[k], b[k]) end end end
for _, b in BC.List do if b.RobuxOnly then for k in best do assert(b[k] <= best[k], b.Id .. " p2w " .. k) end end end
print("boards", #BC.List, "OK")
