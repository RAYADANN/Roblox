--!strict
-- Studio-only тест-хук Battle Pass (в игре не создаётся). Консоль сервера (Play → Server, execute_luau):
--   game.ServerScriptService.PassDev:Invoke("xp", 2500)            -- +Pass XP первому игроку
--   game.ServerScriptService.PassDev:Invoke("claim", 1, "free")     -- забрать награду (как кнопка CLAIM)
--   game.ServerScriptService.PassDev:Invoke("buy", "bp:Premium")    -- покупка через PurchaseServer (Studio: без окна)
--   game.ServerScriptService.PassDev:Invoke("state")                -- тир, XP, премиум, маски
--   game.ServerScriptService.PassDev:Invoke("reset")                -- сезон с нуля
-- Чат: /passxp N.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextChatService = game:GetService("TextChatService")

local PassConfig = require(ReplicatedStorage.shared.config.PassConfig)
local PassLogic = require(ReplicatedStorage.shared.pass.PassLogic)
local PassServer = require(script.Parent.PassServer)

export type Deps = { purchase: (player: Player, offer: string) -> () }

local PassDev = {}

local function run(deps: Deps, player: Player, cmd: string, a: any, b: any): any
	if cmd == "xp" then
		return { ok = true, added = PassServer.addXp(player, tonumber(a) or 1000, "dev") }
	elseif cmd == "claim" then
		return { ok = PassServer.claim(player, tonumber(a) or 1, tostring(b or "free")) }
	elseif cmd == "buy" then
		deps.purchase(player, tostring(a or "bp:Premium"))
		return { ok = true }
	elseif cmd == "reset" then
		PassServer.with(player, function(s)
			s.xp, s.premium = 0, false
			s.free, s.prem = string.rep("0", PassConfig.Tiers), string.rep("0", PassConfig.Tiers)
		end)
		PassServer.sync(player)
		return { ok = true }
	elseif cmd == "state" then
		local _, r = PassServer.with(player, function(s)
			return {
				ok = true,
				tier = PassLogic.tier(s.xp, PassConfig :: any),
				xp = s.xp,
				premium = s.premium,
				claimable = PassLogic.countClaimable(s, PassConfig :: any),
				free = s.free,
				prem = s.prem,
			}
		end)
		return r
	end
	return { ok = false, reason = "unknown command" }
end

function PassDev.start(deps: Deps)
	if not RunService:IsStudio() then
		return
	end
	local bf = Instance.new("BindableFunction")
	bf.Name = "PassDev"
	bf.OnInvoke = function(cmd: string, a: any, b: any, userId: number?)
		local player = if userId then Players:GetPlayerByUserId(userId) else Players:GetPlayers()[1]
		if not player then
			return { ok = false, reason = "no player" }
		end
		return run(deps, player, cmd, a, b)
	end
	bf.Parent = ServerScriptService
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local c = Instance.new("TextChatCommand")
		c.Name = "PassDevXp"
		c.PrimaryAlias = "/passxp"
		c.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			if player then
				run(deps, player, "xp", string.split(text, " ")[2], nil)
			end
		end)
		c.Parent = TextChatService
	end
end

return PassDev
