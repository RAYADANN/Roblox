--!strict
-- DevService (coder-systems): Studio-only отладка через Zap DevAction (вне Studio — игнор).
-- Ключи: Cash.Add (+10000), Daily.Reset, Data.Reset, Zones.All, Boards.All,
--        Robux.X2 / Robux.VIP / Robux.Comet / Robux.Pack1..3 (только пока ID товара = 0).
--        v3: Xp.Add (+1000 XP), Items.All, Case.<Id>.<1|3|10> (Robux-кейс бесплатно), Revive.Token (+1 жетон).
--        v5: Buy.<ключ ProductConfig> — бесплатная выдача любого Robux-товара, пока его Id = 0 (Robux.XP2 = Pass.XpX2).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local ProductService = require(script.Parent:WaitForChild("ProductService"))
local ProductConfig = require(Shared:WaitForChild("ProductConfig"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local ProgressionService = require(script.Parent:WaitForChild("ProgressionService"))

local DevService = {}

local function onAction(player: Player, v: { key: string })
	local key = v.key
	if not RunService:IsStudio() then
		return
	end
	print("[Dev]", player.Name, key)
	if key == "Cash.Add" then
		DataService.AddCash(player, 10000)
	elseif key == "Daily.Reset" then
		EconomyService.DevResetDaily(player)
	elseif key == "Data.Reset" then
		DataService.DevReset(player)
	elseif key == "Zones.All" then
		DataService.Mutate(player, function(d)
			d.UnlockedZones = RunConfig.ZoneCount
			d.Starts = {}
			for z, list in EconomyConfig.StartUnlocks do
				d.Starts[tostring(z)] = #list -- play_unlocks: все старты
			end
		end)
	elseif key == "Boards.All" then
		DataService.Mutate(player, function(d)
			for _, b in BoardConfig.List do
				d.OwnedBoards[b.Id] = true
			end
		end)
	elseif key == "Xp.Add" then
		ProgressionService.Grant(player, 1000)
	elseif key == "Items.All" then
		DataService.Mutate(player, function(d)
			for _, it in CosmeticConfig.List do
				d.Cosmetics.Owned[it.Id] = true
			end
		end)
	elseif key == "Revive.Token" then
		DataService.Mutate(player, function(d)
			d.ReviveTokens = math.min(d.ReviveTokens + 1, 255)
		end)
	elseif string.match(key, "^Buy%.") then -- v5: любой товар ProductConfig, только пока его Id = 0
		local pk = string.sub(key, 5)
		local p = ProductConfig.Get(pk)
		if p and p.Id == 0 then
			ProductService.Grant(player, pk)
		else
			warn("[Dev] unknown product or id is set:", pk)
		end
	else
		-- старые ключи ui (v3): Case.<Id>.<n>, Robux.X2/VIP/Comet/Pack<i>, Revive — через ProductConfig
		local legacy = ({ ["Robux.X2"] = "Pass.CashX2", ["Robux.XP2"] = "Pass.XpX2", ["Robux.VIP"] = "Pass.VIP", ["Robux.Comet"] = "Board.Comet" } :: any)[key]
			or (if string.match(key, "^Case%.") then key else nil)
		local i = string.match(key, "^Robux%.Pack(%d)$")
		if i then
			legacy = "Cash." .. i
		end
		local p = legacy and ProductConfig.Get(legacy)
		if p and p.Id == 0 then
			ProductService.Grant(player, legacy)
		else
			warn("[Dev] unknown key or product id is set:", key)
		end
	end
end

function DevService.Start()
	if RunService:IsStudio() then
		Net.DevAction.On(onAction)
	end
end

return DevService
