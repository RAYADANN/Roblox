--!nonstrict
-- DEV autotest (Studio only, workspace.CombatAutotest = true): once per match after GO, freezes the field and fires
-- every card at stationary bots on the bowl floor, then checks the mine takes no coins, Boss after 6 KOs,
-- fixed KO reward (+PerKO MatchCoins, no bounty/piles, v6), respawn and lava. Logs "[Autotest]" lines + workspace.CombatAutotestResult.
-- Dev commands: ServerStorage.CombatDev:Invoke("speed", seconds) → bot speed stats; ("level", kartName, n); ("fire", kartName, card).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KartService = require(script.Parent:WaitForChild("KartService"))
local Cards = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards
local Config = require(ReplicatedStorage.Shared.ItemConfig)
local KartConfig = require(ReplicatedStorage.Shared.KartConfig)

local Autotest = {}

local function groundAt(x: number, z: number): Vector3
	local r = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0))
	return Vector3.new(x, r and r.Position.Y or 1, z)
end

local function place(kart: Model, pos: Vector3, look: Vector3)
	KartService.ResetTo(kart, CFrame.lookAt(pos, pos + look))
end

local function fresh(round, k: Model)
	if k:GetAttribute("Dead") == true then
		round.Health.Respawn(k)
	end
	k:SetAttribute("HP", k:GetAttribute("MaxHP"))
	k:SetAttribute("Invulnerable", false)
	k:SetAttribute("Shield", false)
	KartService.SetFrozen(k, true)
	KartService.SetBotInput(k, 0, 0, false)
end

function Autotest.Run(round, items)
	local results = {}
	local function log(name, ok, extra)
		local line = ("%s %s %s"):format(name, ok and "PASS" or "FAIL", extra or "")
		table.insert(results, line)
		print("[Autotest] " .. line)
	end
	round.OnPhase.Event:Connect(function(phase)
		if phase ~= "Play" or workspace:GetAttribute("CombatAutotestDone") then
			return
		end
		workspace:SetAttribute("CombatAutotestDone", true)
		task.spawn(function()
			task.wait(0.5)
			local bots = {}
			for kart, e in round.Participants do
				if not e.Player then
					table.insert(bots, kart)
				end
			end
			table.sort(bots, function(a, b)
				return a.Name < b.Name
			end)
			for _, k in bots do
				k:SetAttribute("BotManual", true)
				fresh(round, k)
			end
			local A = bots[1]
			KartService.SetFrozen(A, false) -- a frozen kart may not fire; zero input keeps it parked
			local X = Vector3.new(1, 0, 0)
			local aPos = groundAt(-30, -40)
			local park = 0
			local function parkAway(k)
				park += 1
				place(k, groundAt(-70 + (park % 6) * 14, 40 + (park // 6) * 14), X)
			end
			for i = 2, #bots do
				parkAway(bots[i])
			end
			task.wait(0.5)
			local function setup(V, vpos, look)
				items.Projectiles.Clear() -- a ball from the previous shot still rolls
				fresh(round, V)
				place(A, aPos, X)
				place(V, vpos, look or -X)
				task.wait(0.6)
			end
			local function hpLoss(V, before)
				return before - (V:GetAttribute("HP") or 0)
			end
			-- 1) direct cards on a stationary victim ahead
			local direct = {
				{ "MachineGun", 40, Cards.MachineGun.Damage * Cards.MachineGun.Bullets, 1.6 },
				{ "FrostCannon", 40, Cards.FrostCannon.Damage, 1.6 }, -- slow ball since v5b
				{ "BowlingBall", 40, Cards.BowlingBall.Damage, 1.5 },
				{ "SkyHammer", Cards.SkyHammer.Ahead, Cards.SkyHammer.Damage, 1.2 },
				{ "HomingRockets", 50, Cards.HomingRockets.Damage * Cards.HomingRockets.Count, 1.6 },
				{ "BlackHole", 30, Cards.BlackHole.Damage, 2.0 },
			}
			for i, t in direct do
				local V = bots[2 + (i - 1) % 3]
				setup(V, aPos + X * t[2])
				V:SetAttribute("HP", 1000) -- one-hit cards would kill: measure the raw damage on a sponge
				local before = V:GetAttribute("HP")
				local used = items.ForceFire(A, t[1])
				task.wait(t[4])
				local loss = hpLoss(V, before)
				local extra = ""
				local ok = used and loss == t[3]
				if t[1] == "FrostCannon" then
					local fu = (V:GetAttribute("FrozenUntil") or 0) - workspace:GetServerTimeNow()
					extra = (" frozen=%s left=%.1f"):format(tostring(V:GetAttribute("Frozen")), fu)
					ok = ok and fu > 0
				elseif t[1] == "SkyHammer" then
					extra = " flattened=" .. tostring(V:GetAttribute("Flattened"))
					ok = ok and V:GetAttribute("Flattened") ~= true
				end
				log(t[1], ok, ("used=%s dmg=%d/%d victim=%s%s"):format(tostring(used), loss, t[3], V.Name, extra))
				parkAway(V)
			end
			-- 2) trampoline: mine behind A, victim drives over it
			do
				local V = nil
				for i = 2, #bots do
					if bots[i]:GetAttribute("Hover") ~= true then
						V = bots[i]
						break
					end
				end
				setup(V, aPos - X * 40, X)
				V:SetAttribute("HP", 1000)
				local before = V:GetAttribute("HP")
				V:SetAttribute("MatchCoins", 100)
				local used = items.ForceFire(A, "TrampolineMine")
				task.wait(0.4)
				KartService.SetFrozen(V, false)
				KartService.SetBotInput(V, 1, 0, false)
				local y0, peak = V.Chassis.Position.Y, 0
				local burning, minCoins, hitAt = false, 100, nil
				for i = 1, 45 do
					task.wait(0.1)
					minCoins = math.min(minCoins, V:GetAttribute("MatchCoins") or 0) -- v6: a mine never takes coins
					if not hitAt and (V:GetAttribute("HP") or 0) < before then
						hitAt = i
						KartService.SetBotInput(V, 0, 0, false) -- stop: driving on into A/cover would read as a jump
					end
					if hitAt and i - hitAt <= 10 then
						peak = math.max(peak, V.Chassis.Position.Y - y0)
					end
					burning = burning or (V:GetAttribute("Burning") or 0) > 0
				end
				KartService.SetBotInput(V, 0, 0, false)
				local loss = hpLoss(V, before)
				local TM = Cards.TrampolineMine
				local expect = TM.Damage + TM.BurnTick * TM.BurnTicks
				log("TrampolineMine", used and loss == expect and peak < 3 and burning,
					("dmg=%d/%d (blast %d + burn %d) peak=%.1f burning=%s"):format(loss, expect, TM.Damage, TM.BurnTick * TM.BurnTicks, peak, tostring(burning)))
				log("mine_no_coin_loss", minCoins == 100, ("match coins 100→%d"):format(minCoins))
				parkAway(V)
			end
			-- 2a) rule 70% (Daniil 04.11 16:01): hits needed to kill 100 HP ≤ ceil(70% of the projectiles)
			do
				local HP = 100
				local rule = {
					{ "MachineGun", Cards.MachineGun.Bullets }, { "HomingRockets", Cards.HomingRockets.Count },
					{ "Turret", Cards.Turret.Life * Cards.Turret.FireRate }, { "TrampolineMine", 1 }, { "MeteorRain", 1 },
					{ "BowlingBall", 1 }, { "SkyHammer", 1 }, { "BlackHole", 1 },
					{ "Shotgun", Cards.Shotgun.Pellets }, { "Rocket", 1 }, { "SeekerMissile", 1 }, -- v10
					{ "TeslaCoil", math.floor(Cards.TeslaCoil.Life / Cards.TeslaCoil.ZapEvery) },
					{ "BarrelBomb", 1 }, { "SpikeTrap", 1 }, { "Firework", 1 }, { "LightningStorm", 1 }, -- v12
				}
				local bad = {}
				for _, t in rule do
					local need = math.ceil(HP / Cards[t[1]].Damage)
					if need > math.ceil(t[2] * 0.7) then
						table.insert(bad, ("%s %d/%d"):format(t[1], need, t[2]))
					end
				end
				log("rule70", #bad == 0 and Cards.FrostCannon.Damage == 0, #bad == 0 and "all cards kill at 70%" or table.concat(bad, ", "))
			end
			-- 2b) kills: a fresh 100 HP kart dies to one salvo / one hit of every card
			do
				local kills = {
					{ "MachineGun", 1, 40 }, { "BowlingBall", 1, 40 },
					{ "SkyHammer", 1, Cards.SkyHammer.Ahead }, { "HomingRockets", 1, 50 }, { "BlackHole", 1, 30 },
				}
				for i, t in kills do
					local V = bots[2 + (i - 1) % 3]
					setup(V, aPos + X * t[3])
					V:SetAttribute("Shield", false)
					V:SetAttribute("HP", 100)
					local shots, hpAfter1 = 0, nil
					for s = 1, t[2] do
						if V:GetAttribute("Dead") == true then
							break
						end
						place(A, aPos, X)
						items.ForceFire(A, t[1])
						shots += 1
						task.wait((t[1] == "BlackHole" or t[1] == "HomingRockets" or t[1] == "FrostCannon") and 1.8 or 1.3)
						if s == 1 then
							hpAfter1 = V:GetAttribute("HP")
						end
					end
					local dead = V:GetAttribute("Dead") == true
					log("kill_" .. t[1], dead and shots == t[2] and (t[2] == 1 or (hpAfter1 or 0) > 0),
						("shots=%d dead=%s hp_after_1=%s"):format(shots, tostring(dead), tostring(hpAfter1)))
					task.wait(Config.Health.RespawnTime + 0.3)
					parkAway(V)
				end
			end
			-- 2b') frost ram: freeze V, a rival drives into it → V destroyed, the kill credited to the rammer
			do
				local V, K = bots[2], bots[3]
				fresh(round, V)
				fresh(round, K)
				setup(V, aPos + X * 30, X)
				setup(K, aPos + X * 12, X)
				KartService.SetFrozen(V, false)
				round.Status.Freeze(V, Cards.FrostCannon.FreezeTime)
				KartService.SetFrozen(K, false)
				local k0 = K:GetAttribute("Kills") or 0
				KartService.SetBotInput(K, 1, 0, false)
				local t0 = os.clock()
				while V:GetAttribute("Dead") ~= true and os.clock() - t0 < Cards.FrostCannon.FreezeTime do
					task.wait(0.05)
				end
				KartService.SetBotInput(K, 0, 0, false)
				log("frost_ram", V:GetAttribute("Dead") == true and (K:GetAttribute("Kills") or 0) == k0 + 1,
					("dead=%s rammer_kills +%d in %.2f s"):format(tostring(V:GetAttribute("Dead")), (K:GetAttribute("Kills") or 0) - k0, os.clock() - t0))
				task.wait(Config.Health.RespawnTime + 0.3)
				parkAway(V)
				parkAway(K)
			end
			-- 2c) moving target: a rival crossing ~42 studs ahead at full speed; aim assist must land most bullets
			for _, card in { "MachineGun", "FrostCannon", "FrostCannon", "FrostCannon" } do
				local V = bots[2]
				local Z = Vector3.new(0, 0, 1)
				setup(V, aPos + X * 42 - Z * 35, Z) -- 60 put a Cover crate (x≈23) on the firing line
				V:SetAttribute("HP", 1000)
				V:SetAttribute("Shield", false)
				KartService.SetFrozen(V, false)
				KartService.SetBotInput(V, 1, 0, false)
				task.wait(1.1)
				local sp = V.Chassis.AssemblyLinearVelocity.Magnitude
				local before = V:GetAttribute("HP")
				place(A, aPos, (V.Chassis.Position - aPos) * Vector3.new(1, 0, 1))
				items.ForceFire(A, card)
				task.wait(1.2)
				KartService.SetBotInput(V, 0, 0, false)
				local loss = before - V:GetAttribute("HP")
				local per = Cards[card].Damage
				local hits = per > 0 and loss // per or (((V:GetAttribute("FrozenUntil") or 0) > 0) and 1 or 0)
				local need = card == "MachineGun" and 6 or 1
				log("moving_" .. card, hits >= need, ("hits=%d/%d (need %d) target_speed=%.0f"):format(hits,
					card == "MachineGun" and Cards.MachineGun.Bullets or 1, need, sp))
				parkAway(V)
			end
			-- 3) strike: three karts in a row
			do
				local vs = { bots[2], bots[3], bots[4] }
				local hp = {}
				for i, V in vs do
					fresh(round, V)
					place(V, aPos + X * (25 + i * 14) + Vector3.new(0, 0, (i - 2) * 1.5), -X)
				end
				place(A, aPos, X)
				task.wait(0.6)
				for i, V in vs do
					hp[i] = V:GetAttribute("HP")
				end
				local s0 = A:GetAttribute("Strikes") or 0
				items.ForceFire(A, "BowlingBall")
				task.wait(1.6)
				local losses = {}
				for i, V in vs do
					table.insert(losses, hp[i] - V:GetAttribute("HP"))
				end
				log("bowling_strike", (A:GetAttribute("Strikes") or 0) == s0 + 1, "losses=" .. table.concat(losses, ","))
				for _, V in vs do
					parkAway(V)
				end
			end
			-- 4) meteors: everyone else frozen; damage must come in 30s, never on the caster
			do
				local hp = {}
				for i = 2, #bots do
					fresh(round, bots[i])
					hp[bots[i]] = bots[i]:GetAttribute("HP")
				end
				place(A, aPos, X)
				local aHP = A:GetAttribute("HP")
				local aKills = A:GetAttribute("Kills") or 0
				task.wait(0.4)
				items.ForceFire(A, "MeteorRain")
				task.wait(Cards.MeteorRain.Duration + Cards.MeteorRain.WarnTime + Cards.MeteorRain.PatchTime + 1.2)
				local total, bad = 0, 0
				for k, h in hp do
					local loss = h - (k:GetAttribute("HP") or 0)
					if k:GetAttribute("Dead") == true then
						loss = h
					end
					total += loss
					if loss % Cards.MeteorRain.BurnTick ~= 0 and k:GetAttribute("Dead") ~= true then
						bad += 1
					end
				end
				-- v6: a meteor kills, and the victim is back (respawn 2 s) before this check → count the caster's KOs
				local kos = (A:GetAttribute("Kills") or 0) - aKills
				log("MeteorRain", (kos >= 1 or total >= Cards.MeteorRain.Damage) and bad == 0 and A:GetAttribute("HP") == aHP,
					("kos=%d total=%d caster_loss=%d"):format(kos, total, aHP - A:GetAttribute("HP")))
			end
			-- 5) Boss (KING) after 6 KOs: status only, fixed KO reward (no bounty, v6), respawn
			do
				for _, k in bots do
					fresh(round, k)
				end
				A:SetAttribute("Streak", 0)
				round.Growth.Reset(A)
				for i = 2, 7 do
					round.Damage(bots[i], A, 9999, "MachineGun")
					task.wait(0.05)
				end
				log("boss_after_6", A:GetAttribute("GrowthLevel") == 3 and workspace:GetAttribute("BossKart") == A.Name
					and A:GetAttribute("Bounty") == nil and math.abs((A:GetAttribute("ScaleMult") or 1) - 1) < 0.01
					and A:GetAttribute("MaxHP") == 100, -- v6: the King has no size / HP edge
					("level=%s boss=%s scale=%s maxHP=%s"):format(tostring(A:GetAttribute("GrowthLevel")), tostring(workspace:GetAttribute("BossKart")),
						tostring(A:GetAttribute("ScaleMult")), tostring(A:GetAttribute("MaxHP"))))
				local K = bots[8] or bots[2]
				fresh(round, K)
				local c0 = K:GetAttribute("MatchCoins") or 0
				local aCoins = A:GetAttribute("MatchCoins") or 0
				A:SetAttribute("Shield", false)
				A:SetAttribute("Invulnerable", false)
				local t0 = os.clock()
				round.Damage(A, K, 9999, "SkyHammer")
				local gain = (K:GetAttribute("MatchCoins") or 0) - c0
				local aAfter = A:GetAttribute("MatchCoins") or 0
				log("ko_reward", gain == Config.Coins.PerKO and aAfter == aCoins and workspace:GetAttribute("BossKart") == ""
					and workspace:FindFirstChild("CoinPiles") == nil and (workspace:GetAttribute("RichestKart") or "") == "",
					("killer +%d (expect %d), victim keeps %d→%d, no piles"):format(gain, Config.Coins.PerKO, aCoins, aAfter))
				local perk = KartConfig.Perks[A:GetAttribute("Perk") or ""]
				local expect = math.max(Config.Health.MinRespawn or 0, Config.Health.RespawnTime - (perk and perk.RespawnFaster or 0))
				while A:GetAttribute("Dead") == true and os.clock() - t0 < 6 do
					task.wait(0.05)
				end
				local dt = os.clock() - t0
				log("respawn", math.abs(dt - expect) < 0.25 and A:GetAttribute("HP") == A:GetAttribute("MaxHP")
					and A:GetAttribute("Invulnerable") == true and (A:GetAttribute("GrowthLevel") or 0) == 0,
					("%.2f s (expect %.1f) hp=%s/%s inv=%s"):format(dt, expect, tostring(A:GetAttribute("HP")), tostring(A:GetAttribute("MaxHP")), tostring(A:GetAttribute("Invulnerable"))))
			end
			-- 6) lava: 40 damage + back on the edge
			local pit = CollectionService:GetTagged("Hazard")[1]
			if pit then
				local V = nil
				for i = 2, #bots do
					if bots[i]:GetAttribute("Hover") ~= true and bots[i]:GetAttribute("Dead") ~= true then
						V = bots[i]
						break
					end
				end
				task.wait(2.2)
				fresh(round, V)
				local before = V:GetAttribute("HP")
				place(V, pit.Position + Vector3.new(0, pit.Size.Y * 0.5 + 0.5, 0), Vector3.new(0, 0, 1))
				task.wait(1.5)
				local c = V:FindFirstChild("Chassis")
				log("hazard", hpLoss(V, before) == Config.Health.HazardDamage and c and (c.Position - pit.Position).Magnitude > 6,
					("hp %s→%s at=%s"):format(tostring(before), tostring(V:GetAttribute("HP")), c and tostring(c.Position) or "?"))
			end
			workspace:SetAttribute("CombatAutotestResult", table.concat(results, " | "))
			for _, k in bots do
				if k.Parent then
					k:SetAttribute("BotManual", nil)
					KartService.SetFrozen(k, false)
				end
			end
			print("[Autotest] DONE")
		end)
	end)
end

-- bot speed sampler: average flat speed of living, unfrozen bots every 0.1 s
local function speedStats(round, seconds: number): string
	local sum, n, fast, slowTop = 0, 0, 0, 0
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		task.wait(0.1)
		-- steady driving only: not during podium/intro/countdown or the first 4 s after GO
		if workspace:GetAttribute("MatchPhase") ~= "Play" or workspace:GetServerTimeNow() - (workspace:GetAttribute("GoTime") or 0) < 4 then
			continue
		end
		for kart, e in round.Participants do
			local c = kart.Parent and not e.Player and kart:GetAttribute("Dead") ~= true and kart:GetAttribute("Frozen") ~= true
				and kart:FindFirstChild("Chassis")
			if c and not kart:GetAttribute("BotManual") then
				local v = c.AssemblyLinearVelocity
				local s = Vector3.new(v.X, 0, v.Z).Magnitude
				sum += s
				n += 1
				if s >= 45 then
					fast += 1
				elseif c.Position.Y > 6 then
					slowTop += 1
				end
			end
		end
	end
	return ("avg=%.1f samples=%d share>=45=%.0f%% slow_on_top=%d"):format(n > 0 and sum / n or 0, n, n > 0 and fast / n * 100 or 0, slowTop)
end

function Autotest.Dev(round, items, cmd, a, b, ...)
	if cmd == "speed" then
		return speedStats(round, tonumber(a) or 20)
	elseif cmd == "level" then
		local k = workspace.Karts:FindFirstChild(a)
		if k then
			round.Growth.SetLevel(k, tonumber(b) or 3)
		end
		return k and "ok" or "no kart"
	elseif cmd == "fire" then
		local k = workspace.Karts:FindFirstChild(a)
		return k and tostring(items.ForceFire(k, b)) or "no kart"
	elseif cmd == "hammer" then
		-- homing SkyHammer check: victim b parked 30 ahead / 10 aside of shooter a; dodge = "1" moves it 20 aside at 0.65 s
		local A, V = workspace.Karts:FindFirstChild(a), workspace.Karts:FindFirstChild(b)
		if not (A and V) then
			return "no kart"
		end
		local dodge = select(1, ...) == "1"
		local ac = A.Chassis
		local look = Vector3.new(ac.CFrame.LookVector.X, 0, ac.CFrame.LookVector.Z).Unit
		local side = look:Cross(Vector3.yAxis)
		fresh(round, A)
		fresh(round, V)
		local p = groundAt((ac.Position + look * 30 + side * 10).X, (ac.Position + look * 30 + side * 10).Z) + Vector3.new(0, 2, 0)
		place(V, p, look)
		V:SetAttribute("HP", 1000)
		task.wait(0.3)
		local pick = items.Cards.SkyHammer.Pick(A, ac, items.Projectiles.Karts())
		KartService.SetFrozen(A, false) -- Use() refuses a Frozen shooter
		local used = items.ForceFire(A, "SkyHammer")
		if dodge then
			task.delay(Cards.SkyHammer.TrackTime + 0.05, function()
				place(V, V.Chassis.Position + side * 20, look)
			end)
		end
		task.wait(Cards.SkyHammer.WarnTime + 0.3)
		local loss = 1000 - (V:GetAttribute("HP") or 0)
		KartService.SetFrozen(A, false)
		KartService.SetFrozen(V, false)
		V:SetAttribute("HP", V:GetAttribute("MaxHP"))
		return ("pick=%s used=%s loss=%d dodge=%s"):format(pick and pick.Name or "nil", tostring(used), loss, tostring(dodge))
	elseif cmd == "v5" then
		-- v5 cards check: ("v5", shooter, card, "victim:ahead:side", ...) parks each victim (HP 1000) relative to the
		-- shooter's nose, fires `card`, waits 2.2 s and returns each victim's HP loss
		local A = workspace.Karts:FindFirstChild(a)
		if not (A and Cards[b]) then
			return "no kart / card"
		end
		local ac = A.Chassis
		local look = Vector3.new(ac.CFrame.LookVector.X, 0, ac.CFrame.LookVector.Z).Unit
		local side = look:Cross(Vector3.yAxis)
		fresh(round, A)
		-- v12: a frozen bot still coasts; park the shooter on the spot first, else victims placed "behind" it end up
		-- metres off the barrel / trap it drops (v10 "unclear zeros")
		place(A, ac.Position, look)
		ac.AssemblyLinearVelocity = Vector3.zero
		task.wait(0.15)
		-- the match is live: freeze everyone else (no driving / firing) and shield the bystanders for the test
		local others = {}
		for _, k in workspace.Karts:GetChildren() do
			if k ~= A then
				others[k] = true
				KartService.SetFrozen(k, true)
				k:SetAttribute("Invulnerable", true)
			end
		end
		local vs = {}
		for _, spec in { ... } do
			local n, ah, sd = string.match(spec, "([^:]+):([%-%d%.]+):([%-%d%.]+)")
			local V = n and workspace.Karts:FindFirstChild(n)
			if V then
				fresh(round, V)
				local q = ac.Position + look * tonumber(ah) + side * tonumber(sd)
				place(V, groundAt(q.X, q.Z) + Vector3.new(0, 2, 0), look)
				V:SetAttribute("HP", 1000)
				V:SetAttribute("Invulnerable", false)
				table.insert(vs, V)
			end
		end
		task.wait(0.3)
		KartService.SetFrozen(A, false)
		A:SetAttribute("HP", 1000)
		local used = items.ForceFire(A, b)
		task.wait(Cards[b].TestWait or math.max(2.2, (Cards[b].Duration or 0) + (Cards[b].Charge or 0) + 1.2)) -- v8: long cards (Sword Rain 6 s)
		local out = { ("used=%s shooterLoss=%d"):format(tostring(used), 1000 - (A:GetAttribute("HP") or 0)) }
		for _, V in vs do
			table.insert(out, ("%s loss=%d"):format(V.Name, 1000 - (V:GetAttribute("HP") or 0)))
			V:SetAttribute("HP", V:GetAttribute("MaxHP"))
		end
		for k in others do
			KartService.SetFrozen(k, false)
			k:SetAttribute("Invulnerable", false)
		end
		A:SetAttribute("HP", A:GetAttribute("MaxHP"))
		KartService.SetFrozen(A, false)
		return table.concat(out, " | ")
	elseif cmd == "hit" then
		local k = workspace.Karts:FindFirstChild(a)
		return k and tostring(round.Damage(k, nil, tonumber(b) or 20, "MachineGun")) or "no kart"
	end
	return "unknown cmd"
end

return Autotest
