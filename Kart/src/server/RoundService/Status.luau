--!nonstrict
-- Status (server): timed effects on a kart, on top of Health. Daniil 03.11 23:44: every card deals damage; some
-- also apply a status.
--   Burn(victim, attacker, card, perTick, ticks, interval) — damage over time. Attribute Burning = server time
--     the burn ends (0 = none). A new burn replaces the old one (no stacking).
--   Freeze(victim, seconds) — the kart stops, steering locked, cannot fire. Attribute FrozenUntil = server time.
--     Interim: pinned through KartService.SetFrozen (attribute Frozen) until coder-kart ships a status API
--     (requested in docs/reports/coder-combat.md v3). Never unfreezes outside the live match or a dead kart.
--   Ram kill (v6, Daniil 04.11 16:01): a rival kart that drives into a frozen kart (FrozenUntil active) destroys
--     it; the kill goes to the rammer (card id "FrostCannon" in the feed). Status.Start runs the check.
-- Death, respawn and a new match clear everything (Status.Clear). Owner: coder-combat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FROST = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CardConfig")).Cards.FrostCannon

local Status = {}
Status.Round = nil -- RoundService
Status.KartService = nil

local burnToken: { [Model]: number } = {}
local freezeToken: { [Model]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

function Status.Clear(kart: Model)
	burnToken[kart] = (burnToken[kart] or 0) + 1
	local wasFrozen = (kart:GetAttribute("FrozenUntil") or 0) > 0
	freezeToken[kart] = (freezeToken[kart] or 0) + 1
	kart:SetAttribute("Burning", 0)
	kart:SetAttribute("FrozenUntil", 0)
	return wasFrozen
end

function Status.Reset()
	table.clear(burnToken)
	table.clear(freezeToken)
end

local function alive(kart: Model): boolean
	return kart.Parent ~= nil and kart:GetAttribute("Dead") ~= true and kart:GetAttribute("Alive") == true
end

function Status.Burn(victim: Model, attacker: Model?, card: string, perTick: number, ticks: number, interval: number)
	if not alive(victim) or ticks <= 0 then
		return
	end
	local t = (burnToken[victim] or 0) + 1
	burnToken[victim] = t
	victim:SetAttribute("Burning", now() + ticks * interval)
	task.spawn(function()
		for _ = 1, ticks do
			task.wait(interval)
			if burnToken[victim] ~= t or not alive(victim) or not Status.Round.IsLive() then
				return
			end
			Status.Round.Damage(victim, attacker and attacker.Parent and attacker or nil, perTick, card, { Burn = true })
		end
		if burnToken[victim] == t and victim.Parent then
			victim:SetAttribute("Burning", 0)
		end
	end)
end

function Status.Freeze(victim: Model, seconds: number)
	if not alive(victim) or seconds <= 0 then
		return
	end
	local t = (freezeToken[victim] or 0) + 1
	freezeToken[victim] = t
	victim:SetAttribute("FrozenUntil", now() + seconds)
	Status.KartService.SetFrozen(victim, true)
	local c = victim:FindFirstChild("Chassis") :: BasePart?
	if c and victim:GetAttribute("IsBot") then
		c.AssemblyLinearVelocity = Vector3.new(0, c.AssemblyLinearVelocity.Y, 0) -- players: their controller stops it
	end
	task.delay(seconds, function()
		if freezeToken[victim] ~= t or not victim.Parent then
			return
		end
		victim:SetAttribute("FrozenUntil", 0)
		if alive(victim) and Status.Round.IsLive() then
			Status.KartService.SetFrozen(victim, false)
		end
	end)
end

-- ram kill: frozen victim × every other living kart; edge gap from the chassis sizes, closing speed of the rammer
local function ramTick()
	if not Status.Round.IsLive() then
		return
	end
	local t = now()
	local list = Status.Round.AliveKarts()
	for _, victim in list do
		if (victim:GetAttribute("FrozenUntil") or 0) > t then
			local vc = victim:FindFirstChild("Chassis") :: BasePart?
			for _, rammer in list do
				local rc = rammer ~= victim and rammer:FindFirstChild("Chassis") :: BasePart?
				if vc and rc and (rammer:GetAttribute("FrozenUntil") or 0) <= t then
					local d = vc.Position - rc.Position
					local reach = (vc.Size.Magnitude + rc.Size.Magnitude) * 0.35 + FROST.RamReach
					if d.Magnitude < reach and d.Magnitude > 1e-3 then
						local closing = (rc.AssemblyLinearVelocity - vc.AssemblyLinearVelocity):Dot(d.Unit)
						if closing >= FROST.RamMinSpeed then
							local _, out = Status.Round.Damage(victim, rammer, 9999, "FrostCannon",
								{ Pos = rc.Position + d * 0.5, IgnoreShield = true, Ram = true })
							if out then
								print(("[Status] ram kill %s by %s"):format(victim.Name, rammer.Name))
								break
							end
						end
					end
				end
			end
		end
	end
end

function Status.Start()
	task.spawn(function()
		while true do
			task.wait(FROST.RamCheck)
			local ok, err = pcall(ramTick)
			if not ok then
				warn("[Status] ram", err)
			end
		end
	end)
end

return Status
