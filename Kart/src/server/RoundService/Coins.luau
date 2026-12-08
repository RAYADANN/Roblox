--!nonstrict
-- Coins (server). Daniil 04.11 15:58: the only coin mechanic in a match is a fixed reward per knockout.
-- No coins on board, no piles, no drops/steals/magnet/richest. Killer gets Config.Coins.PerKO into the kart
-- attribute MatchCoins (bots too); at the end of the match players' MatchCoins go to the saved profile
-- (PlayerData.Coins, ProfileStore; stack stage 1, 05.11) + Stats.Kills / Stats.Matches. leaderstats.Coins is a
-- mirror of the profile written by PlayerData. A player who leaves before the podium keeps nothing (as before).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").ItemConfig)
local PlayerData = require(script.Parent.Parent:WaitForChild("PlayerData"))
local ProductConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ProductConfig"))

local Coins = {}
Coins.Round = nil
Coins.Attr = "MatchCoins"

function Coins.Get(kart: Model): number
	return kart:GetAttribute(Coins.Attr) or 0
end

function Coins.Reset(kart: Model)
	kart:SetAttribute(Coins.Attr, 0)
end

function Coins.Add(kart: Model, n: number)
	n = math.floor(n)
	if n <= 0 then
		return
	end
	kart:SetAttribute(Coins.Attr, Coins.Get(kart) + n)
end

-- knockout reward; returns the amount (HUD shows it via LastKOReward)
function Coins.RewardKO(killer: Model): number
	local n = Config.Coins.PerKO
	Coins.Add(killer, n)
	return n
end

-- end of match: MatchCoins → PlayerData (players only; mirror → leaderstats.Coins). Returns { [kart] = earned }
function Coins.Payout(): { [Model]: number }
	local paid = {}
	for kart, e in Coins.Round.Participants do
		local n = kart.Parent and Coins.Get(kart) or 0
		local p = e.Player
		local d = p and PlayerData.Get(p)
		if d and d.Vip and n > 0 then -- VIP Game Pass: +50% bucks per match (ProductConfig.VIP.BucksMultiplier; podium shows the total)
			n = math.floor(n * (ProductConfig.VIP.BucksMultiplier or 1))
		end
		paid[kart] = n
		if p and p.Parent then
			if n > 0 and not PlayerData.AddCoins(p, n) then
				warn("[Coins] payout lost: profile not loaded for", p.Name, n)
			end
			local win = kart.Parent and kart:GetAttribute("Rank") == 1 and 1 or 0 -- Ranking() ran just before
			PlayerData.AddStats(p, kart.Parent and (kart:GetAttribute("Kills") or 0) or 0, 1, win)
		end
	end
	return paid
end

function Coins.EnsureLeaderstats(p: Player)
	local ls = p:FindFirstChild("leaderstats") or Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = p
	if not ls:FindFirstChild("Bucks") then -- ui-hud2 07.11: currency = BUCKS (PlayerData mirrors Data.Bucks here)
		local v = Instance.new("IntValue")
		v.Name = "Bucks"
		v.Parent = ls
	end
end

Players.PlayerAdded:Connect(Coins.EnsureLeaderstats)
for _, p in Players:GetPlayers() do
	Coins.EnsureLeaderstats(p)
end

return Coins
