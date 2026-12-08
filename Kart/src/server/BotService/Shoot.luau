--!nonstrict
-- Shoot: when a bot uses its card (GDD v2 §5 — each card used where it makes sense):
-- MachineGun / FrostCannon — rival in the cone and in sight; BowlingBall — rival on the ball's line; SkyHammer — a
-- rival in its homing cone ahead; Turret — any rival in its range and in sight; HomingRockets — a rival in the salvo's cone ahead within homing range; BlackHole —
-- a rival close ahead on the sphere's path;
-- TrampolineMine — someone chasing close behind (or held too long); MeteorRain — several rivals around.
-- v8: SpiritWave — rival on the beam line after the charge; RubberFist — rival on the punch line within reach;
-- SwordRain — any rival on the arena.
-- v10: Shotgun — rival close ahead in sight; Rocket — rival on the rocket's line; SeekerMissile — the locked rival in
-- sight; TeslaCoil — a rival already within the coil's reach.
-- v12: BarrelBomb / SpikeTrap — like the mine (someone chasing close behind, or held too long); Firework /
-- LightningStorm — arena-wide, like SwordRain (any rival on the arena).
-- A protected player (grace / fire gap) in the line of fire holds the shot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.ItemConfig)
local Cards = require(Shared.CardConfig).Cards
local Geo = require(script.Parent.Geo)
local Targets = require(script.Parent.Targets)
local Nav = require(script.Parent.Nav)
local CardTarget = require(Shared.CardTarget)

local B = Config.Bot
local Shoot = {}
local BEHIND = { TrampolineMine = true, BarrelBomb = true, SpikeTrap = true } -- dropped behind the bot (v12)

local function rivals(items, kart: Model)
	local out = {}
	for _, e in items.Projectiles.Karts() do
		if e.Kart ~= kart and e.Kart:GetAttribute("Invulnerable") ~= true then
			table.insert(out, e)
		end
	end
	return out
end

-- returns (fire?, victim) for the card in hand
function Shoot.Choose(round, items, kart: Model, c: BasePart, st): (boolean, Model?)
	local card = kart:GetAttribute("Card") or ""
	if card == "" then
		return false, nil
	end
	local lvl = B.Levels[B.Difficulty]
	-- v11: aim error — the bot shoots when its target is err° off its real nose (the shot flies along the real nose);
	-- one random error per shot opportunity (Brain resets it), so the miss is consistent, not jitter
	local W = B.Weak
	if not st.AimErr then
		st.AimErr = (math.random() < 0.5 and -1 or 1) * (W.AimErrMin + math.random() * (W.AimErrMax - W.AimErrMin))
	end
	local err = st.AimErr
	local fwd = Geo.Unit(CFrame.Angles(0, math.rad(-err), 0):VectorToWorldSpace(Geo.Unit(c.CFrame.LookVector)))
	local list = rivals(items, kart)
	local blocked = false
	local pick = nil
	-- v9: homing cards fire at the car the shared rule would lock onto (same as the player's lock frame)
	local selfPick = (card == "ShadowClones" or card == "ChainLightning" or card == "SeekerMissile")
		and CardTarget.Pick(card, kart, c) or nil
	for _, e in list do
		local p = e.Chassis.Position
		local dist = (p - c.Position).Magnitude
		local ang = math.abs(Geo.AngleTo(c, p) - err)
		local want = false
		if card == "MachineGun" then
			want = ang < lvl.Aim and dist < B.MachineGunRange and Nav.Visible(c.Position, p)
		elseif card == "FrostCannon" then
			-- slow ice ball (50 studs/s since 04.11): only at a rival close enough not to just drive away
			want = ang < Cards.FrostCannon.ConeDeg - 3 and dist < math.min(B.FrostRange, B.FrostSlowRange or 70) and Nav.Visible(c.Position, p)
		elseif card == "Turret" then
			want = dist < Cards.Turret.Range * 0.8 and Nav.Visible(c.Position, p)
		elseif card == "BowlingBall" then
			local lane, along = Geo.Lane(c.Position, fwd, Geo.Predict(e.Chassis, math.min(dist / Cards.BowlingBall.Speed, 1.2) * 0.5))
			want = along > 8 and along < B.BallRange and lane < B.BallLane and Nav.Visible(c.Position, p)
		elseif card == "SkyHammer" then
			-- homing: fire when the hammer would lock onto this rival (it picks the nearest in the cone ahead)
			local H = items.Cards and items.Cards.SkyHammer
			want = H ~= nil and H.Pick(kart, c, list) == e.Kart and ang < Cards.SkyHammer.ConeDeg * 0.5
		elseif card == "HomingRockets" then
			local R = Cards.HomingRockets
			want = ang < R.SpreadDeg + R.ConeDeg * 0.25 and dist > 6 and dist < R.Range and Nav.Visible(c.Position, p)
		elseif card == "BlackHole" then
			-- slow sphere: fire only when the rival is close ahead, so it cannot just drive out of the way
			local BH = Cards.BlackHole
			local lane, along = Geo.Lane(c.Position, fwd, Geo.Predict(e.Chassis, math.min(dist / BH.Speed, BH.Life) * 0.4))
			want = along > 6 and along < BH.Speed * BH.Life * 0.7 and lane < BH.BlastRadius and Nav.Visible(c.Position, p)
		elseif card == "SpiritWave" then
			-- v8: beam along the nose after the charge (the bot keeps steering at its target, the beam rides along)
			local SW = Cards.SpiritWave
			local lane, along = Geo.Lane(c.Position, fwd, Geo.Predict(e.Chassis, SW.Charge))
			want = along > 4 and along < SW.Range * 0.9 and lane < SW.Width * 0.5 + 2.5 and ang < 25
		elseif card == "RubberFist" then
			-- v8: short straight punch, contact ~0.36 s after the cast
			local RF = Cards.RubberFist
			local lane, along = Geo.Lane(c.Position, fwd, Geo.Predict(e.Chassis, RF.Inflate + RF.Shoot * 0.5))
			want = along > 3 and along < RF.Range + 2 and lane < RF.HitRadius + 1.5
		elseif card == "ShadowClones" then
			-- v9: homing clones chase the locked rival (they slide along walls, so no line of sight needed)
			want = e.Kart == selfPick
		elseif card == "ChainLightning" then
			-- v9: instant bolt on the locked rival (in sight, so it does not look like it struck through a wall)
			want = e.Kart == selfPick and Nav.Visible(c.Position, p)
		elseif card == "LaserRifle" then
			-- v9: instant beam along the nose after the charge, no auto-aim
			local LR = Cards.LaserRifle
			local lane, along = Geo.Lane(c.Position, fwd, Geo.Predict(e.Chassis, LR.Charge))
			want = along > 4 and along < 160 and lane < LR.HitRadius + 2 and ang < LR.ConeDeg and Nav.Visible(c.Position, p)
		elseif card == "SawBoomerang" then
			-- v9: saw along the nose; hits on the way out (and maybe back)
			local SB = Cards.SawBoomerang
			local lane, along = Geo.Lane(c.Position, fwd, Geo.Predict(e.Chassis, math.min(dist / SB.Speed, SB.OutTime) * 0.5))
			want = along > 4 and along < SB.Speed * SB.OutTime and lane < SB.HitRadius + 3 and Nav.Visible(c.Position, p)
		elseif card == "Shotgun" then
			-- v10: close-range fan along the nose (no auto-aim)
			local SG = Cards.Shotgun
			want = ang < SG.ConeDeg and dist < SG.BotRange and Nav.Visible(c.Position, p)
		elseif card == "Rocket" then
			-- v10: one straight rocket; blast radius forgives a little lead error
			local RK = Cards.Rocket
			local lane, along = Geo.Lane(c.Position, fwd, Geo.Predict(e.Chassis, math.min(dist / RK.Speed, RK.Life)))
			want = along > 6 and along < RK.Speed * RK.Life * 0.6 and lane < RK.BlastRadius * 0.6 and Nav.Visible(c.Position, p)
		elseif card == "SeekerMissile" then
			-- v10: homing missile at the locked rival (in sight, so it does not fly into the wall first)
			want = e.Kart == selfPick and Nav.Visible(c.Position, p)
		elseif card == "TeslaCoil" then
			-- v10: the coil stays behind the bot: drop it when a rival is already close
			want = dist < Cards.TeslaCoil.Radius * 0.8 and Nav.Visible(c.Position, p)
		elseif card == "TrampolineMine" or card == "BarrelBomb" or card == "SpikeTrap" then
			local closing = (e.Chassis.AssemblyLinearVelocity - c.AssemblyLinearVelocity):Dot(Geo.Unit(c.Position - p))
			want = ang > 135 and dist < B.MineChaseRange and closing > -5
		end
		if want then
			if not Targets.CanShootAt(round, e.Kart) and not BEHIND[card] then
				blocked = true
			elseif not pick then
				pick = e.Kart
			end
		end
	end
	if card == "SwordRain" or card == "Firework" or card == "LightningStorm" then
		-- v8: arena-wide, aims at every rival by itself: any rival alive is enough
		if Targets.InGrace() and #list > 0 then
			return false, nil
		end
		return #list >= 1, nil
	end
	if card == "MeteorRain" then
		if Targets.InGrace() and #list > 0 then
			return false, nil
		end
		local near = 0
		for _, e in list do
			if (e.Chassis.Position - c.Position).Magnitude < B.MeteorRange then
				near += 1
			end
		end
		return near >= B.MeteorMinRivals or os.clock() - (st.CardSince or os.clock()) > 6, nil
	end
	if blocked then
		return false, nil
	end
	if pick then
		return true, pick
	end
	local held = os.clock() - (st.CardSince or os.clock())
	if BEHIND[card] and held > B.MineHoldMax then
		return true, nil
	end
	-- held far too long (no clean chance came): use it at whoever is roughly ahead
	if held > B.CardHoldMax and not Targets.InGrace() then
		for _, e in list do
			if math.abs(Geo.AngleTo(c, e.Chassis.Position)) < 35 and (e.Chassis.Position - c.Position).Magnitude < 90 then
				return true, e.Kart
			end
		end
	end
	return false, nil
end

return Shoot
