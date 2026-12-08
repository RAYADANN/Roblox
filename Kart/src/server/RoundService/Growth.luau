--!nonstrict
-- Growth (server, GDD v2 §4): knockout streak without dying → level 1 / 2 / 3 = Boss (shown to players as KING).
-- v6 (Daniil 04.11): status only — no bounty, no extra HP, no size growth, no ram damage (Levels / RamEnabled in
-- ItemConfig.Growth). Code ids stay Boss / BossKart / GrowthLevel.
-- Attributes: Streak, GrowthLevel (0–3), HPMul; workspace.BossKart. Size via KartService.SetScale.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local fx = require(Shared.CombatFx)

local G = Config.Growth
local Growth = {}
Growth.Round = nil
Growth.Health = nil
Growth.KartService = nil
Growth.Feed = nil :: any -- NetServer.Feed (Zap), set by RoundService.Start

local ramAt: { [Model]: { [Model]: number } } = {}

local function levelFor(streak: number): number
	local lvl = 0
	for i, l in G.Levels do
		if streak >= l.Streak then
			lvl = i
		end
	end
	return lvl
end

function Growth.UpdateBoss()
	local best, bs = nil, -1
	for kart in Growth.Round.Participants do
		if kart.Parent and (kart:GetAttribute("GrowthLevel") or 0) >= G.BossLevel and kart:GetAttribute("Dead") ~= true then
			local s = kart:GetAttribute("Streak") or 0
			if s > bs then
				best, bs = kart, s
			end
		end
	end
	local name = best and best.Name or ""
	if workspace:GetAttribute("BossKart") ~= name then
		workspace:SetAttribute("BossKart", name)
	end
end

local function apply(kart: Model, level: number)
	local before = kart:GetAttribute("GrowthLevel") or 0
	local l = G.Levels[level]
	kart:SetAttribute("GrowthLevel", level)
	kart:SetAttribute("HPMul", l and l.HP or 1)
	Growth.Health.Rescale(kart)
	Growth.KartService.SetScale(kart, l and l.Scale or 1)
	if level > before then
		fx("GrowthUp", kart, level)
		if level >= G.BossLevel and Growth.Feed then
			local name = kart:GetAttribute("DisplayName") or kart.Name
			Growth.Feed.FireAll({ text = ("NEW KING: %s"):format(name), boss = kart.Name })
		end
		print(("[Growth] %s → level %d"):format(kart.Name, level))
	end
	Growth.UpdateBoss()
end

function Growth.OnKill(killer: Model)
	local s = (killer:GetAttribute("Streak") or 0) + 1
	killer:SetAttribute("Streak", s)
	local lvl = levelFor(s)
	if lvl ~= (killer:GetAttribute("GrowthLevel") or 0) then
		apply(killer, lvl)
	end
end

function Growth.Reset(kart: Model)
	kart:SetAttribute("Streak", 0)
	if (kart:GetAttribute("GrowthLevel") or 0) ~= 0 or kart:GetAttribute("GrowthLevel") == nil then
		apply(kart, 0)
	end
	ramAt[kart] = nil
	Growth.UpdateBoss()
end

-- dev/test: force a level
function Growth.SetLevel(kart: Model, level: number)
	kart:SetAttribute("Streak", level > 0 and G.Levels[level].Streak or 0)
	apply(kart, level)
end

local function ramTick()
	if not Growth.Round.IsLive() or not G.RamEnabled then
		return
	end
	local now = os.clock()
	for boss in Growth.Round.Participants do
		if (boss:GetAttribute("GrowthLevel") or 0) < G.BossLevel or not Growth.Health.IsAlive(boss) then
			continue
		end
		local bc = boss:FindFirstChild("Chassis")
		if not bc then
			continue
		end
		local scale = boss:GetAttribute("ScaleMult") or 1
		local hits = ramAt[boss] or {}
		ramAt[boss] = hits
		for other in Growth.Round.Participants do
			local oc = other ~= boss and Growth.Health.IsAlive(other) and other:FindFirstChild("Chassis")
			if oc then
				local d = oc.Position - bc.Position
				local reach = (bc.Size.Magnitude + oc.Size.Magnitude) * 0.35 + G.RamReach * scale
				if d.Magnitude < reach and now - (hits[other] or 0) > G.RamCooldown then
					local closing = (bc.AssemblyLinearVelocity - oc.AssemblyLinearVelocity):Dot(d.Unit)
					if closing > G.RamMinSpeed then
						hits[other] = now
						Growth.Health.Damage(other, boss, G.RamPerMass * (boss:GetAttribute("Mass") or 3), "Ram",
							{ Pos = bc.Position + d * 0.5 })
					end
				end
			end
		end
	end
end

function Growth.Start()
	task.spawn(function()
		while true do
			task.wait(G.RamCheck)
			local ok, err = pcall(ramTick)
			if not ok then
				warn("[Growth] ram", err)
			end
		end
	end)
end

function Growth.Clear()
	table.clear(ramAt)
	workspace:SetAttribute("BossKart", "")
end

return Growth
