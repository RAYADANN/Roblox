--!strict
-- Уровни игрока на сервере (UI v4 этап 6, RA C8/E2). Профиль: level, xp. Атрибуты Player (ставит только сервер):
-- Level, XP, XPNeed — их читают HUD (полоса XP), сервер-лист и звезда уровня. Повышение → рулетка: выигрыш выбран
-- здесь (SecureRandom), награда сразу выдана (монеты — EconomyServer.addCoins "Level", кейс — grantCases);
-- клиенту уходит QuestEvent "levelUp" { level, case, tiles, win } — HUD только прокручивает ленту до выигрыша.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LevelConfig = require(ReplicatedStorage.shared.config.LevelConfig)
local CasesConfig = require(ReplicatedStorage.shared.config.CasesConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local SecureRandom = require(script.Parent.Parent.economy.SecureRandom)
local Zap = require(script.Parent.Parent.net.NetServer)

export type Deps = { profileManager: any, economy: any }

local LevelServer = {}
local deps: Deps? = nil

local function pm(): any
	return (deps :: Deps).profileManager
end

function LevelServer.applyAttributes(player: Player)
	local d = pm():get(player)
	if not d then
		return
	end
	local level = d.level or 1
	player:SetAttribute("Level", level)
	player:SetAttribute("XP", d.xp or 0)
	player:SetAttribute("XPNeed", LevelConfig.need(level))
end

local function tileOf(entry: any, featured: string): LevelConfig.Tile
	if entry.kind == "featured" then
		local c = CasesConfig.get(featured)
		return { kind = "case", amount = 1, rarity = if c then c.rarity else "Rare", case = featured }
	end
	return { kind = entry.kind, amount = entry.amount, rarity = entry.rarity }
end

local function pick(pool: { any }, roll: number): any
	local total = 0
	for _, p in pool do
		total += p.weight
	end
	local x = roll * total
	for _, p in pool do
		x -= p.weight
		if x < 0 then
			return p
		end
	end
	return pool[#pool]
end

-- Лента рулетки: выигрыш — криптостойкий бросок, остальные плитки — для вида (по тем же весам).
function LevelServer.roll(level: number): ({ LevelConfig.Tile }, number, string)
	local cfg = LevelConfig.Roulette
	local featured = LevelConfig.caseFor(level - 1)
	local rng = Random.new()
	local tiles = {}
	for i = 1, cfg.tiles do
		tiles[i] = tileOf(pick(cfg.pool, rng:NextNumber()), featured)
	end
	tiles[cfg.win] = tileOf(pick(cfg.pool, SecureRandom.float()), featured)
	return tiles, cfg.win, featured
end

local function grant(player: Player, tile: LevelConfig.Tile)
	local eco = (deps :: Deps).economy
	if tile.kind == "case" and tile.case then
		eco.grantCases(player, tile.case, tile.amount)
	elseif tile.kind == "coin" then
		eco.addCoins(player, tile.amount, "Level")
	end
end

-- +XP (сервер решил, за что). Повышения выдают награды и шлют рулетку (по событию на каждый уровень).
function LevelServer.addXp(player: Player, amount: number, reason: string)
	if amount <= 0 then
		return
	end
	local ups: { number } = {}
	local ok = pm():mutate(player, function(d: any)
		local level, xp = d.level or 1, (d.xp or 0) + amount
		while xp >= LevelConfig.need(level) and level < LevelConfig.MaxLevel do
			xp -= LevelConfig.need(level)
			level += 1
			table.insert(ups, level)
		end
		d.level, d.xp = level, xp
	end)
	if not ok then
		return
	end
	LevelServer.applyAttributes(player)
	for _, level in ups do
		local tiles, win, featured = LevelServer.roll(level)
		grant(player, tiles[win])
		Logger.info("Level", `{player.Name} → {level} ({reason}), reward {tiles[win].kind} {tiles[win].amount} {tiles[win].case or ""}`)
		Zap.QuestEvent.Fire(player, {
			kind = "levelUp",
			json = HttpService:JSONEncode({ level = level, case = featured, tiles = tiles, win = win }),
		})
	end
end

function LevelServer.start(d: Deps)
	deps = d
	d.profileManager:onLoaded(function(player: Player, _data: any)
		d.profileManager:mutate(player, function(data: any)
			data.level = if type(data.level) == "number" and data.level >= 1 then math.floor(data.level) else 1
			data.xp = if type(data.xp) == "number" and data.xp >= 0 then data.xp else 0
		end)
		LevelServer.applyAttributes(player)
	end)
end

return LevelServer
