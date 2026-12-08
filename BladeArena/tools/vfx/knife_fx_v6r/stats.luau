-- vfx-v6r: количественное сравнение рецептов (Edit, на клонах шаблонов скинов, ничего не оставляет в DataModel)
local M = require(game.ReplicatedStorage.shared.vfx.KnifeFxV5:Clone())
local KS = game.ReplicatedStorage.Assets.KnifeSkins
local LIST = { { "Grave", "Kunai", "Grave" }, { "Galaxy", "Kunai", "Galaxy" }, { "Whirlwind", "Kunai", "Whirlwind" }, { "Unicorn", "RoyalStiletto", "Unicorn" },
	{ "Ripper", "Tactical", "Ripper" }, { "Chandelier", "RoyalStiletto", "Chandelier" }, { "Rift", "Fang", "Rift" }, { "Legion", "Fang", "Legion" },
	{ "Prism_AmethystFrost", "TwinFang", "AmethystFrost" }, { "FrostDemon", "Dragon", "FrostDemon" }, { "SugarRush", "Dragon", "SugarRush" }, { "Boo", "Dragon", "Boo" } }
local out = { "name|layers(PE/Trail/Beam)|live full/lite|maxSize|heroSize>=0.2 count|meanLE|minAlpha(avg)|zones blade/hilt/whole/other (live)|trail len×spd|beams" }
local function peak(seq) local m = 0 for _, k in seq.Keypoints do m = math.max(m, k.Value) end return m end
local function minA(seq) local m = 1 for _, k in seq.Keypoints do m = math.min(m, k.Value) end return m end
for _, e in LIST do
	local row = {}
	for pass = 1, 2 do
		local m = KS[e[2]][e[3]]:Clone()
		local f = M.apply(m, e[1], { lite = pass == 2 })
		local k = f:GetAttribute("FxScale") * (f:GetAttribute("SizeMul") or M.SIZE_MUL)
		local pe, tr, bm, live, mx, hero, le, al, n = 0, 0, 0, 0, 0, 0, 0, 0, 0
		local z = { blade = 0, hilt = 0, whole = 0, other = 0 }
		local tl = {}
		for _, d in M.allItems(f) do
			if d:IsA("ParticleEmitter") then
				pe += 1
				local l = d.Rate * (d.Lifetime.Min + d.Lifetime.Max) / 2
				live += l
				local s = peak(d.Size) / k
				mx = math.max(mx, s)
				if s >= 0.2 then hero += 1 end
				le += d.LightEmission; al += minA(d.Transparency); n += 1
				local p = d.Parent.Name
				local zn = p:find("Blade") and "blade" or p:find("Hilt") and "hilt" or p:find("KnifeVolume") and "whole" or "other"
				z[zn] += l
			elseif d:IsA("Trail") then tr += 1; table.insert(tl, ("%.2f"):format(d.Lifetime))
			elseif d:IsA("Beam") then bm += 1 end
		end
		local hs = {}
		for _, r in f:GetChildren() do
			local a = r.Name == "AttRef" and r.Value
			if a and a:GetAttribute("O_HSpd") and a.Name:sub(-1) == "a" then table.insert(hs, ("%.2f/%.1fturn"):format(a:GetAttribute("O_HSpd"), a:GetAttribute("O_HTw") * a:GetAttribute("O_HLen") / (2 * math.pi))) end
		end
		if pass == 1 then
			row = { e[1], ("%d (%d/%d/%d)"):format(pe + tr + bm, pe, tr, bm), ("%.0f"):format(live), ("%.2f"):format(mx), tostring(hero),
				("%.2f"):format(le / n), ("%.2f"):format(al / n), ("%.0f/%.0f/%.0f/%.0f"):format(z.blade, z.hilt, z.whole, z.other), table.concat(hs, " "), tostring(bm) }
		else
			row[3] = row[3] .. "/" .. ("%.0f"):format(live)
		end
		m:Destroy()
	end
	table.insert(out, table.concat(row, "|"))
end
return table.concat(out, "\n")
