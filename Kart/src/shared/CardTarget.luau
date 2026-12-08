--!strict
-- CardTarget (shared, v7 Daniil 04.11 16:34): ONE target rule for every card that picks its target by itself.
-- The server fires at it (ItemService / Cards) and the client draws the lock frame on it (ItemClient/TargetLock),
-- so the frame always shows the car the shot will fly at.
--   CardTarget.Supports(cardId) -> boolean
--   CardTarget.Karts() -> { { Kart, Chassis } }            living karts (same list on server and client)
--   CardTarget.Pick(cardId, kart, chassis, list?) -> Model? the car this card will lock onto now
--   CardTarget.Validate(cardId, kart, chassis, claimed, list?) -> Model?
--       server check of the client's choice (UseItem 2nd arg): claimed is kept when it passes the same rule with a
--       small latency margin (Slack*), otherwise nil (the server then uses Pick).
-- Never targets the owner, a dead car or a car with Invulnerable (respawn protection).
local CardConfig = require(script.Parent:WaitForChild("CardConfig"))
local Cards = CardConfig.Cards

local CardTarget = {}

CardTarget.SlackDeg = 12 -- extra half-angle the server accepts for the client's lock (it sees rivals ~0.1 s late)
CardTarget.SlackRange = 1.15

type Entry = { Kart: Model, Chassis: BasePart }

-- per card: half-angle of the pick cone (deg), range, and (SkyHammer) a wider fallback
type Rule = { Half: number, Range: number, FbHalf: number?, FbRange: number? }
local function rule(cardId: string): Rule?
	local c = Cards[cardId] :: any
	if not c then
		return nil
	end
	if cardId == "MachineGun" then
		return { Half = c.ConeDeg, Range = c.Range } -- MachineGun ConeDeg is a half-angle
	elseif cardId == "HomingRockets" or cardId == "BlackHole" or cardId == "SeekerMissile" then -- v10: + Seeker Missile
		return { Half = c.ConeDeg * 0.5, Range = c.Range } -- full angles in CardConfig
	elseif cardId == "ChainLightning" then
		return { Half = c.ConeDeg * 0.5, Range = c.Range } -- v9: full angle in CardConfig
	elseif cardId == "SkyHammer" or cardId == "ShadowClones" then -- v9: ShadowClones = same shape (cone + front fallback)
		return { Half = c.ConeDeg * 0.5, Range = c.Range, FbHalf = c.FallbackDeg * 0.5, FbRange = c.FallbackRange }
	end
	return nil
end

function CardTarget.Supports(cardId: string?): boolean
	return cardId ~= nil and rule(cardId) ~= nil
end

function CardTarget.Karts(): { Entry }
	local out = {}
	local f = workspace:FindFirstChild("Karts")
	for _, k in f and f:GetChildren() or {} do
		local c = k:FindFirstChild("Chassis")
		if c and c:IsA("BasePart") and k:IsA("Model") and k:GetAttribute("Alive") == true and k:GetAttribute("Dead") ~= true then
			table.insert(out, { Kart = k, Chassis = c })
		end
	end
	return out
end

local function flatFwd(c: BasePart): Vector3
	local lv = c.CFrame.LookVector
	local f = Vector3.new(lv.X, 0, lv.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end

local function targetable(kart: Model, k: Model): boolean
	return k ~= kart and k.Name ~= kart.Name and k:GetAttribute("Invulnerable") ~= true
		and k:GetAttribute("Dead") ~= true and k:GetAttribute("Alive") == true
end

-- (flat distance, cos of the angle to the nose); distance nil when out of the vertical window
local function measure(c: BasePart, fwd: Vector3, tc: BasePart): (number?, number)
	local d = tc.Position - c.Position
	if math.abs(d.Y) > 30 then
		return nil, -1
	end
	local flat = Vector3.new(d.X, 0, d.Z)
	local dist = flat.Magnitude
	if dist <= 1 then
		return nil, -1
	end
	return dist, flat.Unit:Dot(fwd)
end

local function pickWith(r: Rule, kart: Model, c: BasePart, list: { Entry }, slackDeg: number, slackRange: number): (Model?, Model?)
	local fwd = flatFwd(c)
	local cone = math.cos(math.rad(math.min(r.Half + slackDeg, 179)))
	local wide = r.FbHalf and math.cos(math.rad(math.min(r.FbHalf + slackDeg, 180))) or 2
	local best, bestD, fb, fbD = nil, math.huge, nil, math.huge
	for _, e in list do
		if targetable(kart, e.Kart) then
			local dist, dot = measure(c, fwd, e.Chassis)
			if dist then
				if dot >= cone and dist <= r.Range * slackRange and dist < bestD then
					best, bestD = e.Kart, dist
				elseif r.FbRange and dot >= wide - 1e-3 and dist <= r.FbRange * slackRange and dist < fbD then
					fb, fbD = e.Kart, dist
				end
			end
		end
	end
	return best, fb
end

function CardTarget.Pick(cardId: string, kart: Model, c: BasePart, list: { Entry }?): Model?
	local r = rule(cardId)
	if not r then
		return nil
	end
	local best, fb = pickWith(r, kart, c, list or CardTarget.Karts(), 0, 1)
	return best or fb
end

function CardTarget.Validate(cardId: string, kart: Model, c: BasePart, claimed: any, list: { Entry }?): Model?
	local r = rule(cardId)
	if not r or typeof(claimed) ~= "Instance" then
		return nil
	end
	local k = claimed :: Instance
	if not k:IsA("Model") or not targetable(kart, k :: Model) then
		return nil
	end
	local tc = k:FindFirstChild("Chassis")
	if not (tc and tc:IsA("BasePart")) then
		return nil
	end
	-- the claimed car must pass the same cone / range rule (with slack). "Nearest" is not re-checked on purpose:
	-- the car the player saw framed wins over one that slid a stud closer on the server.
	local one = { { Kart = k :: Model, Chassis = tc } }
	local best, fb = pickWith(r, kart, c, one, CardTarget.SlackDeg, CardTarget.SlackRange)
	return best or fb
end

return CardTarget
