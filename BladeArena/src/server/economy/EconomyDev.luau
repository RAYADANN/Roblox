--!strict
-- Studio-only проверка экономики без UI.
-- Консоль сервера (Play → Server, command bar / execute_luau):
--   game.ServerScriptService.EconomyDev:Invoke("open", "Rookie", 3)        -- выдать и открыть 3 кейса первому игроку
--   game.ServerScriptService.EconomyDev:Invoke("state")                    -- кейсы/монеты/гемы/число скинов
--   game.ServerScriptService.EconomyDev:Invoke("gems", 500) / ("cases", "Ronin", 2) / ("buy", "set:Shadow")
-- Чат: /gems N, /case <id> N, /open <id> N. BindableFunction — потому что модули из command bar грузятся отдельной копией.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextChatService = game:GetService("TextChatService")

local EconomyServer = require(script.Parent.EconomyServer)

export type Deps = { profileManager: any, purchase: (player: Player, offer: string) -> () }

local EconomyDev = {}

local function countSkins(d: any): number
	local n = 0
	for _ in d.loadout.owned.Skin or {} do
		n += 1
	end
	return n
end

local function run(deps: Deps, player: Player, cmd: string, a: any, b: any): any
	local pm = deps.profileManager
	if cmd == "open" then
		local caseId, n = tostring(a or "Rookie"), tonumber(b) or 1
		EconomyServer.grantCases(player, caseId, n)
		local opened = 0
		local out = {}
		while opened < n do
			local step = if n - opened >= 3 then 3 else 1
			local ok, why, results = EconomyServer.openCases(player, caseId, step)
			if not ok then
				return { ok = false, reason = why }
			end
			for _, r in results or {} do
				table.insert(out, `{r.kind}:{r.id} {r.rarity}{if r.duplicate then " DUP +" .. r.coins else ""}`)
			end
			opened += step
		end
		return { ok = true, results = out }
	elseif cmd == "state" then
		local d = pm:get(player)
		if not d then
			return { ok = false }
		end
		local cases = {}
		for id, c in d.cases.owned do
			table.insert(cases, `{id}={c}`)
		end
		return { ok = true, coins = d.coins, gems = d.gems, opened = d.cases.opened, skins = countSkins(d), cases = table.concat(cases, ","), purchases = #d.purchaseIds }
	elseif cmd == "gems" then
		pm:mutate(player, function(d: any)
			d.gems = (d.gems or 0) + (tonumber(a) or 100)
		end)
		EconomyServer.refresh(player)
		return { ok = true }
	elseif cmd == "cases" then
		return { ok = EconomyServer.grantCases(player, tostring(a), tonumber(b) or 1) }
	elseif cmd == "buy" then
		deps.purchase(player, tostring(a))
		return { ok = true }
	end
	return { ok = false, reason = "unknown command" }
end

function EconomyDev.start(deps: Deps)
	if not RunService:IsStudio() then
		return
	end
	local bf = Instance.new("BindableFunction")
	bf.Name = "EconomyDev"
	bf.OnInvoke = function(cmd: string, a: any, b: any, userId: number?)
		local player = if userId then Players:GetPlayerByUserId(userId) else Players:GetPlayers()[1]
		if not player then
			return { ok = false, reason = "no player" }
		end
		return run(deps, player, cmd, a, b)
	end
	bf.Parent = ServerScriptService

	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	for _, alias in { "/gems", "/case", "/open" } do
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "EconomyDev" .. string.sub(alias, 2)
		cmd.PrimaryAlias = alias
		cmd.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if not player then
				return
			end
			local parts = string.split(text, " ")
			if alias == "/gems" then
				run(deps, player, "gems", parts[2], nil)
			elseif alias == "/case" then
				run(deps, player, "cases", parts[2] or "Rookie", parts[3])
			else
				run(deps, player, "open", parts[2] or "Rookie", parts[3])
			end
		end)
		cmd.Parent = TextChatService
	end
end

return EconomyDev
