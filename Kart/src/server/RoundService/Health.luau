--!nonstrict
-- Health (server): HP, damage, the MiniTank shield, knockouts, 2 s respawn on the freest RespawnPoint, 1.5 s
-- invulnerability, lava (40 damage + back to the edge). Single source of truth: kart attributes HP / MaxHP / Dead /
-- Alive / RespawnAt / Invulnerable / Shield. Knockout consequences (score, coins, growth) are wired by RoundService
-- through Health.OnKO.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- flow 07.11: only the live arena in workspace (maps waiting in ServerStorage.Maps carry the same tags)
local function arenaTagged(tag: string): { Instance }
	local out = {}
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsDescendantOf(workspace) then
			table.insert(out, p)
		end
	end
	return out
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local KartConfig = require(Shared.KartConfig)
local CardConfig = require(Shared.CardConfig)
local fx = require(Shared.CombatFx)
local Fx = require(Shared.Fx)
local Hazard = require(script.Parent.Hazard)
local Status = require(script.Parent.Status)

local H = Config.Health
local Health = {}
Health.Round = nil -- RoundService
Health.KartService = nil
Health.OnKO = nil :: ((victim: Model, killer: Model?, card: string) -> ())?
Health.OnDamage = nil :: ((victim: Model, attacker: Model?, amount: number, card: string) -> ())?
Health.OnRespawn = nil :: ((kart: Model) -> ())? -- Monetization: a pending REVENGE kills the kart right after it respawns

-- network: Zap (net.zap). Hit / Feed S→C, RespawnRequest C→S.
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))

local token: { [Model]: number } = {}
local invulnToken: { [Model]: number } = {}
local lastHitBy: { [Model]: { Kart: Model, T: number } } = {}
local hazardLock: { [Model]: number } = {}

local function nameOf(kart: Model?): string
	return kart and (kart:GetAttribute("DisplayName") or kart.Name) or "?"
end
Health.NameOf = nameOf

function Health.Reset()
	table.clear(token)
	table.clear(invulnToken)
	table.clear(lastHitBy)
	table.clear(hazardLock)
	Status.Reset()
end

function Health.IsAlive(kart: Model?): boolean
	return kart ~= nil and kart.Parent ~= nil and kart:GetAttribute("Dead") ~= true and kart:GetAttribute("Alive") == true
end

function Health.SetInvulnerable(kart: Model, seconds: number)
	local t = (invulnToken[kart] or 0) + 1
	invulnToken[kart] = t
	kart:SetAttribute("Invulnerable", true)
	task.delay(seconds, function()
		if invulnToken[kart] == t and kart.Parent then
			kart:SetAttribute("Invulnerable", false)
		end
	end)
end

-- base HP of the car × growth HP multiplier (Growth sets HPMul)
function Health.MaxHP(kart: Model): number
	local car = KartConfig.Cars[kart:GetAttribute("Car") or ""] or KartConfig.Cars[KartConfig.DefaultCar]
	local base = math.clamp(car.MaxHP, H.MinCarHP or 1, H.MaxCarHP or math.huge)
	return math.floor(base * (kart:GetAttribute("HPMul") or 1) + 0.5)
end

-- new life: full HP, perks re-armed
function Health.Setup(kart: Model)
	kart:SetAttribute("HPMul", 1)
	local max = Health.MaxHP(kart)
	kart:SetAttribute("MaxHP", max)
	kart:SetAttribute("HP", max)
	kart:SetAttribute("Dead", false)
	kart:SetAttribute("Alive", true)
	kart:SetAttribute("RespawnAt", 0)
	kart:SetAttribute("Card", "")
	kart:SetAttribute("CardRolling", false)
	kart:SetAttribute("Item", "") -- legacy (v1 HUD/Fx read it)
	local perk = kart:GetAttribute("Perk")
	kart:SetAttribute("Shield", perk == "FirstHitShield")
	kart:SetAttribute("SeeThroughWalls", perk == "SeeBoss")
	kart:SetAttribute("Flattened", false)
	Status.Clear(kart)
end

-- MaxHP changes (growth): keep the same share of HP missing, never kill
function Health.Rescale(kart: Model)
	local old = kart:GetAttribute("MaxHP") or 1
	local new = Health.MaxHP(kart)
	if new ~= old then
		kart:SetAttribute("MaxHP", new)
		kart:SetAttribute("HP", math.max(1, (kart:GetAttribute("HP") or new) + (new - old)))
	end
end

local function chassisOf(kart: Model): BasePart?
	return kart:FindFirstChild("Chassis") :: BasePart?
end

local function hide(kart: Model, t: number)
	task.delay(H.HideDelay, function()
		local c = chassisOf(kart)
		if token[kart] == t and c and kart:GetAttribute("Dead") == true then
			c.AssemblyLinearVelocity = Vector3.zero
			c.Anchored = true
			c.CanCollide, c.CanQuery = false, false
		end
	end)
end

-- freest RespawnPoint: the furthest from living rivals among a few random good ones
local function respawnCF(kart: Model): CFrame?
	local pts = {}
	for _, p in arenaTagged("RespawnPoint") do
		if p:IsA("BasePart") then
			table.insert(pts, p)
		end
	end
	if #pts == 0 then
		return nil
	end
	local alive = {}
	for k in Health.Round.Participants do
		local c = k ~= kart and Health.IsAlive(k) and chassisOf(k)
		if c then
			table.insert(alive, c.Position)
		end
	end
	local scored = {}
	for _, p in pts do
		local d = math.huge
		for _, a in alive do
			d = math.min(d, (a - p.Position).Magnitude)
		end
		table.insert(scored, { p, d + math.random() * 15 })
	end
	table.sort(scored, function(a, b)
		return a[2] > b[2]
	end)
	local p = scored[math.random(1, math.min(3, #scored))][1]
	return CFrame.new(p.Position - Vector3.new(0, p.Size.Y * 0.5, 0)) * p.CFrame.Rotation
end

function Health.Respawn(kart: Model)
	if not kart.Parent then
		return
	end
	local KS = Health.KartService
	local cf = respawnCF(kart)
	local c = chassisOf(kart)
	if cf and c then
		c.CFrame = cf + Vector3.new(0, KartConfig.ChassisSize.Y * 0.5 + KartConfig.VisualHover, 0)
	end
	if c then
		c.Anchored = false
		c.CanCollide, c.CanQuery = true, true
		local owner = not kart:GetAttribute("IsBot") and Players:GetPlayerByUserId(tonumber(kart.Name) or 0) or nil
		pcall(function()
			c:SetNetworkOwner(owner)
		end)
	end
	-- coder 06.11: inventory Equip of a kart during the round → the respawn comes back as the new car
	local driver = not kart:GetAttribute("IsBot") and Players:GetPlayerByUserId(tonumber(kart.Name) or 0) or nil
	local want = driver and driver:GetAttribute("SelectedCar")
	if type(want) == "string" and want ~= kart:GetAttribute("Car") and KS.SetCar then
		KS.SetCar(kart, want)
	end
	if cf then
		KS.ResetTo(kart, cf)
	end
	Health.Setup(kart)
	Health.SetInvulnerable(kart, H.InvulnTime)
	KS.SetFrozen(kart, not Health.Round.IsLive())
	fx("Respawn", kart)
	KS.PerkTrigger(kart, "Respawn")
	print("[Round] respawn", kart.Name)
	if Health.OnRespawn then
		Health.OnRespawn(kart)
	end
end

local function knockout(victim: Model, killer: Model?, card: string, feedText: string?)
	local t = (token[victim] or 0) + 1
	token[victim] = t
	victim:SetAttribute("HP", 0)
	victim:SetAttribute("Dead", true)
	victim:SetAttribute("Alive", false)
	victim:SetAttribute("Card", "")
	victim:SetAttribute("CardRolling", false)
	victim:SetAttribute("Item", "")
	victim:SetAttribute("Invulnerable", false)
	victim:SetAttribute("Flattened", false)
	Status.Clear(victim)
	invulnToken[victim] = (invulnToken[victim] or 0) + 1
	local perk = KartConfig.Perks[victim:GetAttribute("Perk") or ""]
	local wait = math.max(H.MinRespawn or 0, H.RespawnTime - (perk and perk.RespawnFaster or 0))
	victim:SetAttribute("RespawnAt", workspace:GetServerTimeNow() + wait)
	victim:SetAttribute("KilledBy", killer and killer.Name or "") -- death screen: REVENGE only when a kart got me
	Health.KartService.SetFrozen(victim, true)
	fx("KartExplode", victim)
	if type(Fx.KartExplode) ~= "function" then
		fx("KartEliminated", victim) -- v1 wreck until vfx ships KartExplode
	end
	hide(victim, t)
	lastHitBy[victim] = nil
	local cardName = CardConfig.Cards[card] and CardConfig.Cards[card].Name or (card == "Hazard" and "lava" or card == "Ram" and "ram" or card)
	if feedText then
		Net.Feed.FireAll({ text = feedText }) -- custom system line (REVENGE): no card icon for it in the feed
	elseif killer then
		Net.Feed.FireAll({ text = ("%s knocked out %s: %s"):format(nameOf(killer), nameOf(victim), cardName),
			killer = killer.Name, victim = victim.Name, card = card })
	else
		Net.Feed.FireAll({ text = ("%s knocked out: %s"):format(nameOf(victim), cardName), victim = victim.Name, card = card })
	end
	print(("[Round] KO %s by %s (%s)"):format(victim.Name, killer and killer.Name or "-", card))
	if Health.OnKO then
		Health.OnKO(victim, killer, card)
	end
	-- players respawn by the RESPAWN button (RespawnRequest); the server waits at most AutoRespawn s. Bots: after `wait`.
	local auto = victim:GetAttribute("IsBot") == true and wait or math.max(wait, H.AutoRespawn or wait)
	task.delay(auto, function()
		if token[victim] == t and victim.Parent and victim:GetAttribute("Dead") == true then
			Health.Respawn(victim)
		end
	end)
end

-- Every damage source goes through here. opts: { Pos: Vector3?, IgnoreShield: boolean?, Force: boolean?, Feed: string? }
-- Force (paid REVENGE only): ignores Invulnerable and the shield. Feed: custom kill-feed line for the knockout.
-- Returns (applied, knockedOut). Shield absorbs the whole first hit (applied = true, no HP lost).
function Health.Damage(victim: Model, attacker: Model?, amount: number, card: string, opts: any?): (boolean, boolean)
	if not Health.Round.IsLive() or not Health.IsAlive(victim) then
		return false, false
	end
	local force = opts ~= nil and opts.Force == true
	if victim:GetAttribute("Invulnerable") == true and not force then
		return false, false
	end
	local c = chassisOf(victim)
	local pos = (opts and opts.Pos) or (c and c.Position) or Vector3.zero
	if attacker and attacker ~= victim then
		lastHitBy[victim] = { Kart = attacker, T = os.clock() }
	end
	if victim:GetAttribute("Shield") == true and not (opts and opts.IgnoreShield) and not force and card ~= "Hazard" then
		victim:SetAttribute("Shield", false)
		Net.Hit.FireAll({ victim = victim.Name, attacker = attacker and attacker.Name or nil, card = card,
			amount = 0, pos = pos, out = false, shield = true })
		fx("CardHit", card, pos, victim)
		print(("[Round] shield %s absorbed %s"):format(victim.Name, card))
		return true, false
	end
	amount = math.max(0, math.floor(amount + 0.5))
	local left = math.max(0, (victim:GetAttribute("HP") or 0) - amount)
	victim:SetAttribute("HP", left)
	local out = left <= 0
	fx("Damage", victim, amount)
	if attacker and attacker ~= victim then
		fx("HitConfirm", attacker, victim, amount) -- shooter's «ПОПАЛ!» + ping (vfx)
	end
	Net.Hit.FireAll({ victim = victim.Name, attacker = attacker and attacker.Name or nil, card = card,
		amount = math.clamp(amount, 0, 65535), pos = pos, out = out, shield = false })
	if Health.OnDamage then
		Health.OnDamage(victim, attacker, amount, card)
	end
	if out then
		local killer = attacker ~= victim and attacker or nil
		local last = lastHitBy[victim]
		if not killer and last and os.clock() - last.T <= H.AssistWindow and last.Kart.Parent then
			killer = last.Kart
		end
		knockout(victim, killer, card, opts and opts.Feed or nil)
	end
	return true, out
end

-- lava / void: 40 damage and back to the nearest edge point
function Health.OnHazard(kart: Model)
	if not Health.Round.IsLive() or not Health.IsAlive(kart) then
		return
	end
	local t = os.clock()
	if (hazardLock[kart] or 0) > t then
		return
	end
	hazardLock[kart] = t + H.HazardLock
	print("[Round] hazard", kart.Name)
	local c = chassisOf(kart)
	local pos = c and c.Position
	local _, out = Health.Damage(kart, nil, H.HazardDamage, "Hazard")
	if not out and pos and Health.IsAlive(kart) then
		local cf = Hazard.RespawnCF(pos)
		if cf then
			Health.KartService.ResetTo(kart, cf)
		end
	end
end

Net.RespawnRequest.On(function(player: Player)
	local f = workspace:FindFirstChild("Karts")
	local kart = f and f:FindFirstChild(tostring(player.UserId))
	if kart and kart:GetAttribute("Dead") == true and Health.Round and Health.Round.Participants[kart]
		and workspace:GetServerTimeNow() >= (kart:GetAttribute("RespawnAt") or 0) - 0.1 then
		Health.Respawn(kart)
	end
end)

-- debug: seconds until respawn (nil = alive)
function Health.RespawnIn(kart: Model): number?
	if kart:GetAttribute("Dead") ~= true then
		return nil
	end
	return math.max(0, (kart:GetAttribute("RespawnAt") or 0) - workspace:GetServerTimeNow())
end

return Health
