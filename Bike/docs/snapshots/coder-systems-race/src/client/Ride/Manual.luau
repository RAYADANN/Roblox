--!strict
-- Manual (bike v2, GDD §4.4): TRICK held on the ground = a wheelie on the back wheel. Balance Bal −1..1 (+ = too far
-- back) is an inverted pendulum with smooth noise that grows with time; the stick Y moves the body (W pushes the
-- front down, S pulls it up). TRICK let go, |Bal| = 1, the air / a rail / a wall / too slow = the front wheel comes
-- down — never a crash (riding stays forgiving, GDD §4.2). The combo window waits while in a manual (Tricks).
-- State c.Manual = { T, Bal, BalVel, Lift 0..1, Pitch °, Seed } or nil; Lift / Pitch go on easing down for a moment
-- after the end through c.ManualFade (pose only). Events: "ManualStart", "ManualEnd" { time, how }.
-- `c` = the Controller.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Trick = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("TrickConfig"))

local Manual = {}

export type State = { T: number, Bal: number, BalVel: number, Lift: number, Pitch: number, Seed: number }

local function finish(c: any, how: string)
	local m: State? = c.Manual
	if not m then
		return
	end
	c.Manual = nil
	c.ManualFade = { Lift = m.Lift, Pitch = m.Pitch }
	c.OnEvent("ManualEnd", { time = m.T, how = how })
end
Manual.Finish = finish

-- onGround = on the terrain (not air / rail / wall). inp.grab = TRICK held, inp.weight = stick Y.
function Manual.Step(c: any, dt: number, inp: any, onGround: boolean)
	local m: State? = c.Manual
	local held = inp.grab == true
	if not m then
		-- fade of the last one (the front wheel coming down)
		local f = c.ManualFade
		if f then
			f.Lift = math.max(0, f.Lift - dt / Trick.ManualLiftTime)
			if f.Lift <= 0 then
				c.ManualFade = nil
			end
		end
		-- start: a fresh press on the ground (holding TRICK through a landing does not start one)
		if held and not c.ManualHeld and onGround and c.Speed >= Trick.ManualMinSpeed and not c.Braking and not c.Finished then
			c.Manual = {
				T = 0, Bal = Trick.ManualStartBal, BalVel = 0, Lift = if f then f.Lift else 0,
				Pitch = Trick.ManualPitchDeg, Seed = (c.Time * 3.7) % 50,
			} :: State
			c.ManualFade = nil
			c.OnEvent("ManualStart", nil)
		end
		c.ManualHeld = held
		return
	end
	c.ManualHeld = held
	if not onGround then
		finish(c, "air")
		return
	elseif not held then
		finish(c, "release")
		return
	elseif c.Speed < Trick.ManualMinSpeed * 0.5 or c.Braking then
		finish(c, "slow")
		return
	end
	m.T += dt
	m.Lift = math.min(1, m.Lift + dt / Trick.ManualLiftTime)
	local wob = Trick.ManualWobble * (1 + Trick.ManualWobbleGrow * m.T)
	local noise = math.noise(m.T * Trick.ManualWobbleFreq, m.Seed) * 2
	local acc = Trick.ManualTopple * m.Bal + noise * wob - math.clamp(inp.weight or 0, -1, 1) * Trick.ManualInputAccel
	m.BalVel = (m.BalVel + acc * dt) * math.exp(-Trick.ManualDamping * dt)
	m.Bal += m.BalVel * dt
	m.Pitch = Trick.ManualPitchDeg + Trick.ManualPitchPerBal * math.clamp(m.Bal, -1, 1)
	if math.abs(m.Bal) >= 1 then
		finish(c, if m.Bal > 0 then "back" else "front")
	end
end

-- Extra slow-down on the back wheel (studs/s²), 0 when not in a manual.
function Manual.Drag(c: any): number
	return if c.Manual then Trick.ManualDrag else 0
end

-- Pose: (lift 0..1, nose-up pitch °) of the bike, including the fade after the end.
function Manual.Pose(c: any): (number, number)
	local m: State? = c.Manual
	if m then
		return m.Lift, m.Pitch * m.Lift
	end
	local f = c.ManualFade
	if f then
		return f.Lift, f.Pitch * f.Lift
	end
	return 0, 0
end

-- −1..1 live balance for the HUD (+ = too far back), nil when not in a manual.
function Manual.Balance(c: any): number?
	local m: State? = c.Manual
	return if m then math.clamp(m.Bal, -1, 1) else nil
end

return Manual
