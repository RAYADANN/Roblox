-- coder-products-v2 14.11: прогон всех developer products через настоящий ProcessReceipt (тест-хук Studio).
-- Запуск: execute_luau (Server, в Play). KEYS = список ключей ProductConfig; FAST = nil.
local KEYS = ...
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local PC = require(Shared.ProductConfig)
local E = require(Shared.EconomyConfig)
local BC = require(Shared.BundleConfig)
local WC = require(Shared.WeeklyConfig)
local CC = require(Shared.CaseConfig)
local Cos = require(Shared.CosmeticConfig)
local hook = SS:WaitForChild("__MonetizationTest")
local plr = Players:GetPlayers()[1]
local uid = plr.UserId
local R = E.Robux
local function set(list) local t = {} for _, v in list do t[v] = true end return t end
local function diff(a, b) -- новые в b
	local sa, out = set(a), {}
	for _, v in b do if not sa[v] then table.insert(out, v) end end
	table.sort(out) return out
end
local function eq(a, b) table.sort(a) table.sort(b) return table.concat(a, ",") == table.concat(b, ",") end
local seq = 0
local function buy(id)
	seq += 1
	local pid = ("TEST-%d-%d-%d"):format(os.time(), seq, math.random(1e6))
	local t0 = os.clock()
	local dec = hook:Invoke("receipt", { PlayerId = uid, ProductId = id, PurchaseId = pid, CurrencySpent = 0 })
	return dec, pid, os.clock() - t0
end
local function same(pid, id)
	return hook:Invoke("receipt", { PlayerId = uid, ProductId = id, PurchaseId = pid, CurrencySpent = 0 })
end
local lines = {}
for _, key in KEYS do
	local p = PC.ByKey[key]
	hook:Invoke("wipe", uid)
	task.wait()
	local s0 = hook:Invoke("state", uid)
	local dec, pid, dt = buy(p.Id)
	local s1 = hook:Invoke("state", uid)
	local nb, ni, nbu = diff(s0.Boards, s1.Boards), diff(s0.Items, s1.Items), diff(s0.Bundles, s1.Bundles)
	local dc, dtok = s1.Cash - s0.Cash, s1.ReviveTokens - s0.ReviveTokens
	local okv, exp = false, ""
	local kind, rest = string.match(key, "^(%w+)%.?(.*)$")
	if kind == "Board" or kind == "Offer" then
		exp = "board " .. rest
		okv = eq(nb, { rest }) and #ni == 0 and dc == 0
	elseif kind == "Bundle" then
		local b = BC.ById[rest]
		exp = ("boards %s items %s +%d"):format(table.concat(b.Boards, "/"), table.concat(b.Items, "/"), b.Cash)
		okv = eq(nb, table.clone(b.Boards)) and eq(ni, table.clone(b.Items)) and dc == b.Cash and eq(nbu, { rest })
	elseif kind == "Starter" then
		exp = "1 board of pool + TrailFire +80000, flag"
		okv = #nb == 1 and set(R.StarterPack.BoardPool)[nb[1]] and eq(ni, table.clone(R.StarterPack.Items)) and dc == R.StarterPack.Cash and s1.StarterPack
	elseif kind == "Cash" then
		local c = R.CashPacks[tonumber(rest)].Cash
		exp = "+" .. c
		okv = dc == c and #nb == 0 and #ni == 0
	elseif kind == "Weekly" then
		local e = WC.ById[rest]
		exp = e.Kind .. " " .. rest
		okv = (if e.Kind == "Board" then eq(nb, { rest }) and #ni == 0 else eq(ni, { rest }) and #nb == 0) and dc == 0
	elseif kind == "Item" then
		exp = "item " .. rest
		okv = eq(ni, { rest }) and dc == 0
	elseif kind == "Case" then
		local cid, n = string.match(rest, "^(%w+)%.(%d+)$")
		n = tonumber(n)
		local c = CC.ById[cid]
		local newc = if c.Kind == "Board" then #nb else #ni
		local refunds = if c.RobuxRefund > 0 then dc / c.RobuxRefund else 0
		exp = ("%d opens (new+dupes)"):format(n)
		okv = newc + refunds == n
		if cid == "Secret" and n == 10 then
			exp ..= ", Seraph"
			okv = okv and set(s1.Boards)[c.Guarantee] == true
		end
		exp ..= (" got new=%d dupes=%s"):format(newc, tostring(refunds))
	elseif kind == "Revive" then
		exp = "ReviveTokens +1 (no run)"
		okv = dtok == 1 and dc == 0
	end
	-- повтор того же PurchaseId
	local s2b = hook:Invoke("state", uid)
	local dec2 = same(pid, p.Id)
	local s2 = hook:Invoke("state", uid)
	local noDouble = s2.Cash == s2b.Cash and #s2.Boards == #s2b.Boards and #s2.Items == #s2b.Items and s2.ReviveTokens == s2b.ReviveTokens
	-- разовые: новая оплата того же → компенсация
	local comp = "-"
	if p.OneTime then
		local dec3 = buy(p.Id)
		local s3 = hook:Invoke("state", uid)
		local want = math.floor(p.PriceR * R.CashPerRobux * R.DupeRefundShare + 0.5)
		local good = s3.Cash - s2.Cash == want and #s3.Boards == #s2.Boards and #s3.Items == #s2.Items
		comp = (if good then "OK +" else "BAD +") .. (s3.Cash - s2.Cash) .. "/" .. want .. " " .. dec3
	end
	table.insert(lines, ("%s | %s | %s | exp: %s | got: boards[%s] items[%s] cash%+d tok%+d | repeat %s %s | dupe %s | %.1fs"):format(
		(okv and noDouble and dec == "PurchaseGranted" and dec2 == "PurchaseGranted") and "OK" or "FAIL",
		key, dec, exp, table.concat(nb, ","), table.concat(ni, ","), dc, dtok, dec2, noDouble and "no-regrant" or "REGRANT!", comp, dt))
end
return table.concat(lines, "\n")
