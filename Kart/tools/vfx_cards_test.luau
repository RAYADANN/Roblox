-- vfx dev test (Studio only, owner: vfx). Kept in tools/vfx_cards_test.luau; copied to src/server/_VfxTest.luau only
-- while testing. Usage on the Server in Play (workspace.KartTestSpawn = true, KartTestLineup = "park"):
--   require(game.ServerScriptService.Server._VfxTest).run("all" | "beam" | "meteor" | "hammer" | "harpoon" | ...)
-- Calls Fx on the server = the real relay path to every client, with real kart positions; fakes projectiles like
-- coder-combat would (template clones in workspace.Projectiles, CFramed on Heartbeat).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Fx = require(RS.Shared.Fx)
local T = {}

local function karts()
	local f = workspace:FindFirstChild("Karts")
	local me, others = nil, {}
	for _, k in f and f:GetChildren() or {} do
		if Players:GetPlayerByUserId(tonumber(k.Name) or 0) then me = k else table.insert(others, k) end
	end
	table.sort(others, function(a, b)
		return (a.Chassis.Position - me.Chassis.Position).Magnitude < (b.Chassis.Position - me.Chassis.Position).Magnitude
	end)
	return me, others
end

local function projectile(cardId, owner, target)
	local m = RS.Assets.Cards[cardId]:Clone()
	m:SetAttribute("Card", cardId)
	m:SetAttribute("Owner", owner.Name)
	if target then m:SetAttribute("Target", target.Name) end
	m.PrimaryPart.Anchored = true
	local pf = workspace:FindFirstChild("Projectiles") or Instance.new("Folder")
	pf.Name = "Projectiles"
	pf.Parent = workspace
	m.Parent = pf
	return m
end
-- move a projectile along points at speed (server-side, like ItemService would)
local function fly(m, from, to, speed)
	local d = (to - from)
	local L = d.Magnitude
	local t0 = os.clock()
	while m.Parent do
		local k = math.min((os.clock() - t0) * speed / L, 1)
		m:PivotTo(CFrame.lookAt(from + d * k, to))
		if k >= 1 then break end
		RunService.Heartbeat:Wait()
	end
end

local S = {}
function S.beam(me, v)
	Fx.CardCast(me, "EnergyWave")
	Fx.EnergyWaveCharge(me, 0.6)
	task.wait(0.6)
	local c = me.Chassis
	local from = c.Position + c.CFrame.LookVector * 7 + Vector3.new(0, 0.6, 0)
	local to = from + c.CFrame.LookVector * 160
	Fx.EnergyWaveBeam(from, to, 6, 3)
	task.wait(0.3)
	for i = 1, 2 do
		if v[i] then
			Fx.CardHit("EnergyWave", v[i].Chassis.Position, v[i])
			Fx.Damage(v[i], 60)
			Fx.HitConfirm(me, v[i], 60)
		end
	end
end
function S.meteor(me, v)
	Fx.CardCast(me, "MeteorRain")
	Fx.MeteorRainStart(me, 6)
	local c = me.Chassis
	for i = 1, 18 do
		local base = (v[(i % 4) + 1] and v[(i % 4) + 1].Chassis.Position) or (c.Position + c.CFrame.LookVector * 40)
		local p = base + Vector3.new(math.random(-8, 8), 0, math.random(-8, 8))
		Fx.MeteorWarn(p, 0.7)
		task.delay(0.7, function() Fx.MeteorImpact(p) end)
		task.wait(1 / 3)
	end
end
function S.hammer(me, v, warn)
	local c = me.Chassis
	local p = v[1] and v[1].Chassis.Position or c.Position + c.CFrame.LookVector * 25
	Fx.CardCast(me, "SkyHammer")
	Fx.SkyHammerWarn(p, 9, warn or 0.5)
	task.wait(warn or 0.5)
	Fx.SkyHammerSlam(p, 9)
	if v[1] then
		Fx.CardHit("SkyHammer", v[1].Chassis.Position, v[1])
		Fx.Damage(v[1], 50)
	end
end
function S.harpoon(me, v, speed)
	local tgt = v[1]
	if not tgt then return end
	Fx.CardCast(me, "Harpoon")
	local m = projectile("Harpoon", me, tgt)
	local from = me.Chassis.Position + me.Chassis.CFrame.LookVector * 6
	m:PivotTo(CFrame.lookAt(from, tgt.Chassis.Position))
	Fx.HarpoonFly(m)
	fly(m, from, tgt.Chassis.Position, speed or 160)
	m:Destroy()
	Fx.CardHit("Harpoon", tgt.Chassis.Position, tgt)
	Fx.Damage(tgt, 20)
	Fx.HitConfirm(me, tgt, 20)
	Fx.HarpoonPull(me, tgt, speed and 3 or 0.6)
end
function S.mg(me, v)
	Fx.CardCast(me, "MachineGun")
	local c = me.Chassis
	for _ = 1, 8 do
		local from = c.Position + c.CFrame.LookVector * 5 + Vector3.new(0, 1, 0)
		local dir = v[1] and (v[1].Chassis.Position - from).Unit or c.CFrame.LookVector
		Fx.MachineGunShot(me, from, dir)
		task.wait(0.08)
	end
	if v[1] then Fx.CardHit("MachineGun", v[1].Chassis.Position, v[1]) Fx.Damage(v[1], 6) end
end
function S.mine(me, v)
	local c = me.Chassis
	local m = projectile("TrampolineMine", me)
	m:PivotTo(CFrame.new(c.Position + c.CFrame.LookVector * 16 + Vector3.new(0, -1.2, 0)))
	Fx.TrampolineMine(m)
	task.wait(1.5)
	if v[1] then
		Fx.TrampolineLaunch(v[1])
		Fx.CardHit("TrampolineMine", v[1].Chassis.Position, v[1])
		Fx.Damage(v[1], 25)
		Fx.CoinsDrop(v[1].Chassis.Position, 20)
	end
	task.wait(1)
	m:Destroy()
end
function S.bowling(me, v)
	local c = me.Chassis
	Fx.CardCast(me, "BowlingBall")
	local m = projectile("BowlingBall", me)
	local from = c.Position + c.CFrame.LookVector * 6
	local mid = from + c.CFrame.LookVector * 30 + c.CFrame.RightVector * 20
	m:PivotTo(CFrame.new(from))
	Fx.BowlingRoll(m)
	fly(m, from, mid, 90)
	fly(m, mid, mid + c.CFrame.LookVector * 30 - c.CFrame.RightVector * 25, 90)
	m:Destroy()
	if v[1] then Fx.CardHit("BowlingBall", v[1].Chassis.Position, v[1]) end
	Fx.BowlingStrike(mid + c.CFrame.LookVector * 20)
end
function S.general(me, v)
	local k = v[1] or me
	Fx.KartExplode(k)
	Fx.CoinsDrop(k.Chassis.Position, 60)
	task.wait(1.5)
	k:SetAttribute("Dead", false)
	Fx.Respawn(k)
	Fx.CoinPickup(me, 25)
	task.wait(0.2)
	Fx.CoinPickup(me, 5)
	for lvl = 1, 3 do
		Fx.GrowthUp(me, lvl)
		task.wait(0.8)
	end
	workspace:SetAttribute("RichestKart", me.Name)
	Fx.BossKilled(k.Chassis.Position)
	task.wait(1)
	Fx.GrowthUp(me, 0)
	workspace:SetAttribute("RichestKart", nil)
	Fx.SkidMarks(me, true)
	task.wait(1)
	Fx.SkidMarks(me, false)
	Fx.Boost(me, 1.3)
	Fx.Podium({ me, v[1], v[2] })
end
function S.all(me, v)
	for _, n in { "mg", "harpoon", "mine", "bowling", "hammer", "beam", "meteor", "general" } do
		S[n](me, v)
		task.wait(1.2)
	end
end

function T.run(name, ...)
	local me, others = karts()
	if not me then return "no player kart" end
	local fn = S[name]
	if not fn then return "no scenario " .. tostring(name) end
	local args = { ... }
	task.spawn(function()
		local ok, err = pcall(fn, me, others, table.unpack(args))
		if not ok then warn("[VfxTest] " .. name .. ": " .. tostring(err)) end
		workspace:SetAttribute("VfxTestDone", name)
	end)
	return ("running %s: me=%s, %d other karts"):format(name, me.Name, #others)
end
return T
