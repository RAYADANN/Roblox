--!strict
-- ui-freeskin 01.12: награда окна FREE EPIC SKIN (как RA). Клиент проходит 3 шага (лайк — доверительно, избранное —
-- AvatarEditorService, группа — GroupService) и шлёт FreeSkinClaim. Сервер НЕ доверяет клиенту и проверяет сам:
--   * флаг профиля freeSkin (награда одна на аккаунт);
--   * членство в группе EconomyConfig.FreeSkin.groupId (Player:IsInGroupAsync).
-- Лайк и избранное Roblox серверу проверить не даёт — их засчитывает клиент (как в RA).
-- Выдача: CaseLogic.grantItem (скин + нож Dragon, если не куплен — EconomyConfig.GrantKnifeWithSkin).
-- Атрибут Player BA_FreeSkin = true — награда получена (клиент прячет кнопку/подарок). Итог — ShopResult "freeSkin".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.shared.config.EconomyConfig)
local LoadoutConfig = require(ReplicatedStorage.shared.config.LoadoutConfig)
local CaseLogic = require(ReplicatedStorage.shared.economy.CaseLogic)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local Catalog = require(script.Parent.Parent.economy.Catalog)
local RateLimiter = require(script.Parent.Parent.util.RateLimiter)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = {
	profileManager: any,
	economy: any, -- EconomyServer: result(), refresh() (HUD + LoadoutSync + EconomySync)
}

local FreeSkinServer = {}

local CFG = EconomyConfig.FreeSkin
local ATTR = "BA_FreeSkin"
local limiter = RateLimiter.new(3, 10)
local busy: { [Player]: boolean } = {}

local function inGroup(player: Player): boolean
	local ok, res = pcall(function()
		return player:IsInGroupAsync(CFG.groupId)
	end)
	if not ok then
		Logger.warn("FreeSkin", `IsInGroupAsync failed: {res}`)
		return false
	end
	return res == true
end

local function claim(deps: Deps, player: Player)
	if busy[player] or not limiter:allow(player) then
		deps.economy.result(player, "freeSkin", false, "busy")
		return
	end
	local data = deps.profileManager:get(player)
	if not data then
		deps.economy.result(player, "freeSkin", false, "failed")
		return
	end
	if data.freeSkin then
		player:SetAttribute(ATTR, true)
		deps.economy.result(player, "freeSkin", false, "claimed")
		return
	end
	busy[player] = true
	local member = inGroup(player) -- yields
	busy[player] = nil
	if not player.Parent then
		return
	end
	if not member then
		deps.economy.result(player, "freeSkin", false, "group")
		return
	end
	local item = LoadoutConfig.get("Skin", CFG.skin)
	if not item then
		Logger.warn("FreeSkin", `no skin {CFG.skin} in LoadoutConfig`)
		deps.economy.result(player, "freeSkin", false, "failed")
		return
	end
	local granted = false
	local ok = deps.profileManager:mutate(player, function(d)
		if d.freeSkin then
			return
		end
		d.freeSkin = true
		local g = CaseLogic.grantItem(
			d.loadout,
			{ kind = "Skin", id = CFG.skin, rarity = item.rarity } :: any,
			EconomyConfig.DuplicateCoins,
			EconomyConfig.GrantKnifeWithSkin,
			Catalog.knifeIsFree
		)
		if g.duplicate then
			d.coins += g.coins -- скин уже был (выпал из кейса) — компенсация как у кейсов
		end
		granted = true
	end)
	if not ok or not granted then
		deps.economy.result(player, "freeSkin", false, if ok then "claimed" else "failed")
		return
	end
	player:SetAttribute(ATTR, true)
	deps.economy.refresh(player)
	deps.economy.result(player, "freeSkin", true, nil, CFG.skin)
	Logger.info("FreeSkin", `{player.Name} claimed {CFG.skin}`)
end

function FreeSkinServer.start(deps: Deps)
	deps.profileManager:onLoaded(function(player: Player, data: any)
		player:SetAttribute(ATTR, data.freeSkin == true)
	end)
	Zap.FreeSkinClaim.SetCallback(function(player: Player, _data: any)
		task.spawn(claim, deps, player)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		busy[p] = nil
		limiter:clear(p)
	end)
	-- Studio: сбросить награду для повторной проверки — workspace:SetAttribute("BA_FreeSkinReset", true)
	if game:GetService("RunService"):IsStudio() then
		workspace:GetAttributeChangedSignal("BA_FreeSkinReset"):Connect(function()
			if workspace:GetAttribute("BA_FreeSkinReset") ~= true then
				return
			end
			workspace:SetAttribute("BA_FreeSkinReset", nil)
			for _, p in game:GetService("Players"):GetPlayers() do
				deps.profileManager:mutate(p, function(d)
					d.freeSkin = nil
				end)
				p:SetAttribute(ATTR, false)
			end
		end)
	end
end

return FreeSkinServer
